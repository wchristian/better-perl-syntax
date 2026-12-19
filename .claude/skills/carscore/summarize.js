// Groups the PPI-vs-grammar disagreements of compare-with-ppi.js into broad classes per grammar.
// Usage: node summarize.js [--table] <name>...   reads out-<name>.txt for each name.
// With --table it prints only the four classes, rounded, as the tab-separated table for the README and blog post,
// each count followed by its share of the largest count in its row, a first row with the average of those shares, and two last
// rows with the time each took to highlight, one per TextMate tokenizer of VS Code. The times come from the output of
// time-engines.js in time-js.txt, time-wasm.txt and time-tree-sitter.txt, plus the server's answer time for semantic tokens.
const fs = require("fs");
const table = process.argv[2] === "--table";
if (table) process.argv.splice(2, 1);
const textish = new Set(["pod", "comment", "data", "heredoc", "regexp", "string", "readline"]);
const ppiText = new Set([..."pcsrStdlhH"]);
const fits = { p: ["pod"], c: ["comment"], d: ["data", "pod", "comment"], s: ["string", "key"], r: ["regexp"], S: ["regexp"], t: ["regexp", "string"], h: ["heredoc", "string"], H: ["heredoc", "string", "punctuation", "word", "plain"], l: ["readline", "string"],
  n: ["number"], v: ["variable"], g: ["glob", "variable"] };
const names = { p: "POD", c: "comment", d: "__END__/__DATA__", s: "string", r: "regex", S: "s///", t: "tr///", h: "heredoc body", H: "heredoc end", l: "<readline>", n: "number", v: "variable", g: "glob" };
const rows = {};
for (const g of process.argv.slice(2)) {
  const r = rows[g] = { total: 0, codeAsText: 0, textAsCode: 0, wrongText: 0, byPpi: {}, worst: [] };
  for (const line of fs.readFileSync(`out-${g}.txt`, "utf8").split("\n")) {
    const semantic = line.match(/^#semantic-ms\s+(\d+)/); if (semantic) r.semanticSeconds = semantic[1] / 1000;
    const m = line.match(/^(\S) -> (\S+)\s+(\d+)/); if (!m) continue;
    const [, p, kind, n] = m, count = +n; r.total += count;
    if (fits[p] && !fits[p].includes(kind) || !fits[p] && textish.has(kind)) {
      let cls = ppiText.has(p) ? (textish.has(kind) ? "wrongText" : "textAsCode") : (textish.has(kind) ? "codeAsText" : null);
      if (!cls && fits[p]) cls = "codeMisc";
      if (cls) { r[cls] = (r[cls] || 0) + count; r.byPpi[p] = (r.byPpi[p] || 0) + count; r.worst.push([count, `${p} -> ${kind}`]); }
    }
  }
}
const g = Object.keys(rows);
const classes = [["codeAsText", "Code coloured as string/regex/comment"], ["textAsCode", "String/regex/POD/heredoc coloured as code"], ["wrongText", "Wrong kind of string"], ["codeMisc", "Numbers/variables coloured as other code"]];
if (table) {
  const headers = { "perl-lsp-rs": "perl-lsp-rs grammar alone", "perl-lsp-rs+sem": "+ semantic tokens (as shipped)", "perl-lsp-rs+sem-clipped": "+ tokens, perl-lsp#10191 fixed",
    "tree-sitter-perl": "tree-sitter-perl", jeff: "Better Perl Syntax", caravan: "Caravan" };
  const rounded = n => n < 1000 ? String(n) : n < 10000 ? `${(n / 1000).toFixed(1).replace(/\.0$/, "")}k` : `${Math.round(n / 1000)}k`;
  const seconds = s => s < 10 ? `${s.toFixed(1)} s` : `${Math.round(s)} s`;
  console.log(["Mistake Types", ...g.map(x => headers[x] || x)].join("\t"));
  const percent = share => share > 0 && Math.round(share) === 0 ? "<1%" : `${Math.round(share)}%`;
  const printRow = (label, counts, format) => {
    const worst = Math.max(...counts) || 1;
    console.log([label, ...counts.map(n => `${format(n)} (${percent(100 * n / worst)})`)].join("\t"));
  };
  const shares = classes.map(([k]) => { const counts = g.map(x => rows[x][k] || 0), worst = Math.max(...counts) || 1; return counts.map(n => 100 * n / worst); });
  console.log(["Average of the four accuracy percentages", ...g.map((_, column) => percent(shares.reduce((sum, row) => sum + row[column], 0) / shares.length))].join("\t"));
  for (const [k, label] of classes) printRow(label, g.map(x => rows[x][k] || 0), rounded);
  // Take the fastest round, because other load on the machine only ever adds time.
  const fastest = (engine, grammar) => {
    const line = fs.readFileSync(`time-${engine}.txt`, "utf8").split(/\r?\n/).find(l => l.startsWith("median") && l.includes(`${grammar}.`));
    if (!line) throw new Error(`time-${engine}.txt has no time for ${grammar}`);
    return +line.match(/fastest ([\d.]+) s/)[1];
  };
  // tree-sitter has a parser of its own, so its time is the same in both rows.
  const timeOf = (engine, x) => fastest(x === "tree-sitter-perl" ? "tree-sitter" : engine, x.replace(/\+.*/, "")) + rows[x].semanticSeconds;
  printRow("Time to highlight the corpus, JavaScript tokenizer", g.map(x => timeOf("js", x)), seconds);
  printRow("Time to highlight the corpus, WebAssembly tokenizer", g.map(x => timeOf("wasm", x)), seconds);
  process.exit();
}
console.log("class".padEnd(34) + g.map(x => x.padStart(12)).join(""));
for (const [k, label] of [["total", "PPI tokens compared"], ["codeAsText", "code coloured as string/regex/comment"], ["textAsCode", "string/regex/POD/heredoc coloured as code"], ["wrongText", "wrong kind of string-like"], ["codeMisc", "number/variable coloured as other code"]])
  console.log(label.padEnd(34) + g.map(x => String(rows[x][k] || 0).padStart(12)).join(""));
console.log("\nby what PPI saw:");
for (const p of Object.keys(names)) console.log(`  ${names[p].padEnd(32)}` + g.map(x => String(rows[x].byPpi[p] || 0).padStart(12)).join(""));
for (const x of g) console.log(`\n${x} worst:`, rows[x].worst.sort((a, b) => b[0] - a[0]).slice(0, 8).map(([c, k]) => `${k} ${c}`).join(" | "));
