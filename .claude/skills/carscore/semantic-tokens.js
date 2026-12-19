// Collects the semantic tokens that the perl-lsp-rs server (perllsp --stdio) gives for each file of the PPI-masked corpus,
// and keeps them in semtok/<mask name>.json, with the time the server took to answer, so that a rerun skips finished files.
// Runs one server per physical core (assuming two logical CPUs per core), because servers that share a core answer more slowly.
// Run it in a folder with node_modules from this skill's package.json and the masks in "masks", as compute-table.ps1 does.
// Usage: node semantic-tokens.js <perllsp.exe> [<number of files, for a trial run>]
const fs = require("fs"), path = require("path"), os = require("os"), { spawn } = require("child_process");
const { Worker, isMainThread, workerData, parentPort } = require("worker_threads");
const rpc = require("vscode-jsonrpc/node");
const toWindows = f => f.replace(/^\/cygdrive\/d\/cpan\/PPI\//, "/cygdrive/d/cpan/PPI-work/PPI/").replace(/^\/cygdrive\/(\w)\//, (_, d) => `${d}:/`).replace(/^\/(usr|home)\//, "C:/Cygwin/$1/");
const tokenTypes = ["namespace", "type", "class", "enum", "interface", "struct", "typeParameter", "parameter", "variable", "property", "enumMember", "event", "function", "method", "macro", "keyword", "modifier", "comment", "string", "number", "regexp", "operator", "decorator", "label"];
const tokenModifiers = ["declaration", "definition", "readonly", "static", "deprecated", "abstract", "async", "modification", "documentation", "defaultLibrary"];

async function startServer(exe) {
    const child = spawn(exe, ["--stdio"], { windowsHide: true, stdio: ["pipe", "pipe", "ignore"] });
    const conn = rpc.createMessageConnection(new rpc.StreamMessageReader(child.stdout), new rpc.StreamMessageWriter(child.stdin));
    conn.onRequest((method, params) => method === "workspace/configuration" ? params.items.map(() => null) : null);
    conn.onNotification(() => {});
    conn.listen();
    const init = await conn.sendRequest("initialize", {
        processId: process.pid, rootUri: null, workspaceFolders: null,
        capabilities: { textDocument: { semanticTokens: { requests: { full: true }, tokenTypes, tokenModifiers, formats: ["relative"], dynamicRegistration: false } }, workspace: { configuration: true } },
    });
    conn.sendNotification("initialized", {});
    return { child, conn, legend: init.capabilities.semanticTokensProvider?.legend };
}

function withTimeout(promise, ms) {
    let timer;
    return Promise.race([promise, new Promise((_, reject) => timer = setTimeout(() => reject(new Error("timeout")), ms))]).finally(() => clearTimeout(timer));
}

async function collect({ exe, files }) {
    let server = await startServer(exe), done = 0, failed = 0;
    for (const maskFile of files) {
        const target = `semtok/${path.basename(maskFile)}.json`;
        if (fs.existsSync(target)) { done++; continue; }
        const name = fs.readFileSync(maskFile, "latin1").split("\n", 1)[0], file = toWindows(name);
        if (!fs.existsSync(file)) continue;
        const uri = "file:///" + file.replace(/\\/g, "/"), text = fs.readFileSync(file, "latin1");
        try {
            const started = performance.now();
            server.conn.sendNotification("textDocument/didOpen", { textDocument: { uri, languageId: "perl", version: 1, text } });
            const result = await withTimeout(server.conn.sendRequest("textDocument/semanticTokens/full", { textDocument: { uri } }), 60000);
            const ms = performance.now() - started;
            server.conn.sendNotification("textDocument/didClose", { textDocument: { uri } });
            const tokens = [], data = result?.data || [];
            for (let i = 0, line = 0, start = 0; i < data.length; i += 5) {
                line += data[i]; start = data[i] ? data[i + 1] : start + data[i + 1];
                const mods = server.legend.tokenModifiers.filter((_, bit) => data[i + 4] & (1 << bit));
                tokens.push([line, start, data[i + 2], server.legend.tokenTypes[data[i + 3]], mods.join(",")]);
            }
            fs.writeFileSync(target, JSON.stringify({ ms, tokens }));
        } catch (error) {
            failed++;
            fs.writeFileSync(target, JSON.stringify({ error: String(error) }));
            server.child.kill(); server = await startServer(exe);
        }
        if (++done % 50 === 0) parentPort.postMessage({ progress: 50 });
    }
    server.child.kill();
    return { failed, legend: server.legend };
}

if (!isMainThread) collect(workerData).then(r => parentPort.postMessage({ result: r }));
else {
    const [exe, limit] = process.argv.slice(2), jobs = os.cpus().length / 2;
    fs.mkdirSync("semtok", { recursive: true });
    let files = fs.readdirSync("masks").filter(f => !f.endsWith(".tmp")).map(f => `masks/${f}`);
    if (limit) files = files.slice(0, +limit);
    const started = Date.now(); let progress = 0;
    Promise.all(Array.from({ length: jobs }, (_, job) => new Promise((resolve, reject) => {
        const w = new Worker(__filename, { workerData: { exe, files: files.filter((_, i) => i % jobs === job) } });
        w.on("message", m => {
            if (m.result) return resolve(m.result);
            progress += m.progress;
            const perFile = (Date.now() - started) / progress, left = (files.length - progress) * perFile;
            console.log(`${progress}/${files.length} files, about ${Math.round(left / 60000)} min left, done around ${new Date(Date.now() + left).toLocaleTimeString("de-DE", { hourCycle: "h23" })}`);
        });
        w.on("error", reject);
    }))).then(results => {
        console.log(`failed: ${results.reduce((n, r) => n + r.failed, 0)}, ${Math.round((Date.now() - started) / 1000)} s`);
        console.log("legend:", JSON.stringify(results[0].legend));
    });
}
