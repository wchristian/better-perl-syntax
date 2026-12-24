// Compares what the grammar says about each character with what perl says (the masks from perl-masks.pl), on all CPUs.
// Reads the masks from the folder "masks" in the current directory; files that changed since their mask was made are counted as "#changed" and skipped.
// With SEMTOK=<folder of semantic-tokens.js output>, it lays the server's semantic tokens over the grammar's kinds, as VS Code does.
// A grammar ending in .wasm is a tree-sitter grammar, highlighted by tree-sitter-layers.js with the queries next to it.
// The "#semantic-ms" line gives the server's answer time for the semantic tokens, summed over all files, or 0 without SEMTOK.
// Usage, in a folder with node_modules from this skill's package.json (compute-table.ps1 sets one up):
//   node compare-with-masks.js <grammar.json or .wasm> [<regex that selects "perl kind -> grammar kind", like '^r -> '>] [<samples per kind>]
// The kinds are the letters in perl-masks.pl and the names in kindOf().
// Each mistake counts once, however many lines with the same text have it in the same place; the count with those repeats follows it.
const fs = require("fs"), path = require("path"), os = require("os"), { Worker, isMainThread, workerData, parentPort } = require("worker_threads");
const crypto = require("crypto"), mistakeClass = require("./mistake-class.js");
const vsctm = require("vscode-textmate"), oniguruma = require("vscode-oniguruma");
const toWindows = f => f.replace(/^\/cygdrive\/d\/cpan\/PPI\//, "/cygdrive/d/cpan/PPI-work/PPI/").replace(/^\/cygdrive\/(\w)\//, (_, d) => `${d}:/`).replace(/^\/(usr|home)\//, "C:/Cygwin/$1/");
const semKind = { comment: m => m.includes("documentation") ? "pod" : "comment", string: () => "string", number: () => "number", regexp: () => "regexp", operator: () => "operator",
    variable: () => "variable", parameter: () => "variable", property: () => "key" };
for (const t of ["keyword", "modifier", "namespace", "type", "class", "interface", "enum", "enumMember", "typeParameter", "function", "method", "macro", "label"]) semKind[t] = () => "word";
// With CLIP=1, function tokens are cut to the function's name, as a fix for EffortlessMetrics/perl-lsp#10191 would do.
function semanticOf(maskFile, source) {
    const lines = [];
    lines.ms = 0;
    if (!process.env.SEMTOK) return lines;
    const saved = JSON.parse(fs.readFileSync(`${process.env.SEMTOK}/${path.basename(maskFile)}.json`, "utf8"));
    if (!saved.tokens) return lines;
    lines.ms = saved.ms;
    for (let [line, start, length, type, mods] of saved.tokens) {
        const kindFor = semKind[type]; if (!kindFor) continue;
        if (process.env.CLIP && type === "function") length = Math.min(length, (source[line] || "").slice(start).match(/^&?[\w:']*/)[0].length || length);
        const row = lines[line] ||= [], kind = kindFor(mods.split(","));
        for (let i = start; i < start + length; i++) row[i] = { kind, start: i === start };
    }
    return lines;
}

// Counts the name in "&name" as a variable, like its "&", because perl reads "&name" as one symbol; the name alone has the same scopes as in
// "name()", so only the token before it tells them apart.
// Counts the "$x" in "*$x" as a variable, like the "$x" in "@$x", because both are a dereference of $x.
function kindOf(scopes, text, previousScopes = []) {
    const all = scopes.join(" ");
    const has = p => scopes.some(s => s.split(" ").some(x => x.startsWith(p)));
    const ampersandBefore = previousScopes.some(s => s.includes("punctuation.definition.function")) && previousScopes.some(s => s.includes("entity.name.function.call"));
    if (ampersandBefore && has("entity.name.function.call") && !has("punctuation")) return "variable";
    if (/^\$/.test(text) && /global\.glob/.test(all)) return "variable";
    if (has("comment.block")) return "pod"; if (has("comment.line")) return "comment";
    if (has("string.unquoted.data")) return "data"; if (/heredoc|\btext\.|source\.(sql|js|css|post)/.test(all)) return "heredoc";
    if (has("string.regexp") || has("punctuation.section.regexp")) return "regexp"; if (has("string")) return "string";
    if (has("constant.other.key")) return "key"; if (has("meta.readline") && has("punctuation.separator.readline")) return "readline";
    if (has("constant.numeric") || has("keyword.other.unit") || has("keyword.operator.minus.exponent") || has("keyword.operator.plus.exponent")) return "number"; if (has("invalid")) return "invalid";
    if (has("entity.name.function.call") && has("punctuation.definition.function")) return "variable"; if (has("variable.parameter")) return "word"; if (has("variable")) return all.includes("glob") && !all.includes("global") || /global\.glob/.test(all) ? "glob" : "variable";
    if (has("keyword.operator.filetest") || has("keyword.operator.alias") || has("keyword.operator.logical") && /logical/.test(all) && has("keyword.operator.alias")) return "wordoperator";
    if (has("keyword.operator")) return "operator"; if (has("punctuation")) return "punctuation";
    if (has("keyword") || has("support") || has("entity") || has("storage") || has("constant")) return "word";
    return "plain";
}

// Returns a function that gives each line's tokens, as { startIndex, endIndex, kind }.
async function loadHighlighter(grammarFile) {
    if (grammarFile.endsWith(".wasm")) return loadTreeSitter(grammarFile);
    await oniguruma.loadWASM(fs.readFileSync(path.join(__dirname, "node_modules/vscode-oniguruma/release/onig.wasm")).buffer);
    const onigLib = Promise.resolve({ createOnigScanner: p => new oniguruma.OnigScanner(p), createOnigString: s => new oniguruma.OnigString(s) });
    const grammar = await new vsctm.Registry({ onigLib, loadGrammar: async s => s === "source.perl" ? vsctm.parseRawGrammar(fs.readFileSync(grammarFile, "utf8"), grammarFile) : null }).loadGrammar("source.perl");
    return lines => {
        let stack = vsctm.INITIAL;
        return lines.map(line => {
            const r = grammar.tokenizeLine(line, stack); stack = r.ruleStack;
            return r.tokens.map((t, index) => ({ startIndex: t.startIndex, endIndex: t.endIndex, kind: kindOf(t.scopes, line.slice(t.startIndex, t.endIndex), r.tokens[index - 1]?.scopes) }));
        });
    };
}

// Turns the captures of a tree-sitter highlights query into the kinds of kindOf(). Where captures nest, the one earliest in this list
// wins, as the outermost scope does in kindOf(), so that a variable or an escape inside a string counts as string.
// Captures not listed count as "word", such as @preproc on __END__; a shebang line has @comment as well.
const captureKinds = [["text", "pod"], ["comment", "comment"], ["string.regex", "regexp"], ["character.special", "regexp"],
    ["string.special", "key"], ["string", "string"], ["number", "number"], ["error", "invalid"], ["variable", "variable"],
    ["keyword.operator", "operator"], ["operator", "operator"], ["punctuation", "punctuation"], ["", "word"]];
const captureRank = name => captureKinds.findIndex(([prefix]) => prefix === "" || name === prefix || name.startsWith(`${prefix}.`));

// Colours each character by the capture with the lowest priority number: first the ones of the innermost layer, and in a layer the ones
// earliest in captureKinds. The node around injected code, such as the replacement of an s///e, comes last, so that its colour, the one for
// strings, only shows where nothing else captures the code, as in editors.
async function loadTreeSitter(grammarFile) {
    const layersOf = await require("./tree-sitter-layers.js")(grammarFile);
    return lines => {
        const priorities = lines.map(line => new Uint16Array(line.length).fill(NO_CAPTURE));
        for (const { captures, injected, depth } of layersOf(lines.join("\n"))) {
            const holdsCode = new Set(injected.map(node => node.id));
            for (const { name, node } of captures) paint(priorities, node, captureRank(name) + 100 * (holdsCode.has(node.id) ? 99 : 98 - depth));
        }
        return priorities.map(tokensOf);
    };
}

const NO_CAPTURE = 65535;

function paint(priorities, { startPosition: from, endPosition: to }, priority) {
    for (let row = from.row; row <= Math.min(to.row, priorities.length - 1); row++)
        for (let i = row === from.row ? from.column : 0; i < (row === to.row ? to.column : priorities[row].length); i++)
            if (priority < priorities[row][i]) priorities[row][i] = priority;
}

function tokensOf(priorities) {
    const tokens = [];
    priorities.forEach((priority, i) => {
        const kind = priority === NO_CAPTURE ? "plain" : captureKinds[priority % 100][1];
        if (tokens.at(-1)?.kind === kind) tokens.at(-1).endIndex = i + 1; else tokens.push({ startIndex: i, endIndex: i + 1, kind });
    });
    return tokens;
}

async function check({ grammarFile, files, filter, samples }) {
    const highlight = await loadHighlighter(grammarFile);
    const result = {}, wanted = new RegExp(filter || "."); let semanticMs = 0;
    for (const maskFile of files) {
        const [name, ...mask] = fs.readFileSync(maskFile, "latin1").split("\n"); if (!fs.existsSync(toWindows(name))) { result["#skipped"] ||= { count: 0, files: new Set(), samples: [] }; result["#skipped"].count++; continue; } const lines = fs.readFileSync(toWindows(name), "latin1").split(/\r?\n/); if (mask.some((m, i) => (lines[i] ?? "").length !== m.length)) { result["#changed"] ||= { count: 0, files: new Set(), samples: [] }; result["#changed"].count++; continue; }
        const sem = semanticOf(maskFile, lines), tokensOfLine = highlight(lines); semanticMs += sem.ms;
        lines.forEach((line, n) => {
            let last = "";
            tokensOfLine[n].forEach(t => {
                const grammarKind = t.kind;
                for (let i = t.startIndex; i < Math.min(t.endIndex, line.length); i++) {
                    if (/\s/.test(line[i]) || mask[n]?.[i] === undefined) continue; const st = sem[n]?.[i], kind = st ? st.kind : grammarKind;
                    const key = `${mask[n][i]} -> ${kind}`, entry = result[key] ||= { count: 0, files: new Set(), samples: [] };
                    if (mask[n][i - 1] === mask[n][i] && i > t.startIndex && !st?.start && !!st === !!sem[n]?.[i - 1]) continue;
                    entry.count++; entry.files.add(name);
                    if (mistakeClass(mask[n][i], kind)) (entry.places ||= new Set()).add(placeOf(line, i));
                    if (wanted.test(key) && entry.samples.length < samples && last !== key) { last = key; entry.samples.push(`${line.slice(Math.max(0, i - 50), i)}⟦${line[i]}⟧${line.slice(i + 1, i + 40)}`.trim() + `    ${path.basename(name)}:${n + 1}`); }
                }
            });
        });
    }
    for (const k in result) result[k].files = result[k].files.size;
    result["#semantic-ms"] = { count: Math.round(semanticMs), files: 0, samples: [] };
    return result;
}

// Identifies a character by the text of its line and its position there, both without the indentation, as a 48-bit number, because the
// workers send up to a million of these to the main thread.
function placeOf(line, i) {
    return crypto.hash("md5", `${i - line.search(/\S/)} ${line.trim()}`, "buffer").readUIntBE(0, 6);
}

if (!isMainThread) check(workerData).then(r => parentPort.postMessage(r));
else {
    const [grammarFile, filter, count = "6"] = process.argv.slice(2), jobs = os.cpus().length, total = {};
    const files = fs.readdirSync("masks").filter(f => !f.endsWith(".tmp")).map(f => `masks/${f}`);
    Promise.all(Array.from({ length: jobs }, (_, job) => new Promise((resolve, reject) => {
        const w = new Worker(__filename, { workerData: { grammarFile, files: files.filter((_, i) => i % jobs === job), filter, samples: filter ? +count : 0 } });
        w.on("message", resolve); w.on("error", reject);
    }))).then(parts => {
        for (const part of parts) for (const k in part) { const e = total[k] ||= { count: 0, files: 0, samples: [] }; e.count += part[k].count; e.files += part[k].files; e.samples.push(...part[k].samples);
            if (part[k].places) { e.places ||= new Set(); part[k].places.forEach(place => e.places.add(place)); } }
        const wanted = new RegExp(filter || "."), distinct = e => e.places?.size ?? e.count;
        for (const [k, e] of Object.entries(total).sort((a, b) => a[0][0].localeCompare(b[0][0]) || distinct(b[1]) - distinct(a[1]))) {
            if (!wanted.test(k)) continue;
            console.log(`${k.padEnd(18)} ${String(distinct(e)).padStart(8)}  in ${e.files} files${e.places ? `, ${e.count} with repeats` : ""}`);
            const step = Math.max(1, Math.floor(e.samples.length / +count));
            if (filter) e.samples.filter((_, i) => i % step === 0).slice(0, +count).forEach(s => console.log(`      ${s}`));
        }
    });
}
