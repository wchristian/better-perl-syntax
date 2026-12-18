// Tests the commands "Apply Notepad++ish colors" and "Apply Catppuccin Mocha colors" in colors/extension.js, which write color settings
// to the VS Code user settings, against the fake VS Code API in vscode.js. Run with: npm test
const { test, beforeEach, mock } = require("node:test");
const assert = require("node:assert");
const Module = require("node:module");
const path = require("node:path");
const { pathToFileURL } = require("node:url");
const { createMockWorkspaceConfiguration } = require("jest-mock-vscode");

Module.registerHooks({
    resolve: (specifier, context, next) =>
        specifier === "vscode" ? { url: pathToFileURL(path.join(__dirname, "vscode.js")).href, shortCircuit: true } : next(specifier, context),
});
const vscode = require("vscode");
const notepadish = require("../colors/settings");
const mocha = require("../colors/mocha");
require("../colors/extension").activate({ subscriptions: [] });

// Give every setting the commands write a default, as VS Code does, because the fake's inspect() returns nothing at all for a setting
// without any value, where VS Code returns an object.
const defaults = {
    "workbench.colorTheme": "Dark Modern",
    "workbench.colorCustomizations": {},
    "editor.bracketPairColorization.enabled": true,
    "editor.tokenColorCustomizations": {},
    "editor.semanticTokenColorCustomizations": {},
};
const settingNames = Object.keys(defaults);
const ownRule = { scope: "comment.line.mine", settings: { foreground: "#123456" } };

beforeEach(() => {
    vscode.window.showInformationMessage.mock.resetCalls();
    vscode.window.showWarningMessage.mock.resetCalls();
    answerWarningWith("Replace");
});

test("the Notepad++ish colors go into empty user settings unchanged", async () => {
    startWithUserSettings({});
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSettings(), notepadish);
    assert.deepStrictEqual(informationMessages(), ["The Notepad++ish colors are set."]);
    assert.strictEqual(vscode.window.showWarningMessage.mock.callCount(), 0);
});

test("the Mocha colors go into empty user settings unchanged", async () => {
    startWithUserSettings({});
    await runCommand("perlSyntaxCaravan.useMochaColors");
    assert.deepStrictEqual(userSettings(), mocha);
    assert.deepStrictEqual(informationMessages(), ["The Catppuccin Mocha colors are set."]);
});

test("applying colors that are already set changes nothing", async () => {
    startWithUserSettings(notepadish);
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSettings(), notepadish);
    assert.deepStrictEqual(informationMessages(), ["The Notepad++ish colors are already set."]);
    assert.strictEqual(vscode.window.showWarningMessage.mock.callCount(), 0);
});

test("replacing user settings asks first and names them", async () => {
    startWithUserSettings({ "workbench.colorTheme": "Solarized Light" });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    const [message, options, button] = vscode.window.showWarningMessage.mock.calls[0].arguments;
    assert.strictEqual(message, "Replace your color settings?");
    assert.strictEqual(options.modal, true);
    assert.match(options.detail, /\n\nworkbench\.colorTheme$/);
    assert.strictEqual(button, "Replace");
    assert.strictEqual(userSetting("workbench.colorTheme"), "Light Modern");
});

test("declining to replace user settings leaves all of them alone", async () => {
    startWithUserSettings({ "workbench.colorTheme": "Solarized Light" });
    answerWarningWith(undefined);
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSettings(), { ...noUserSettings(), "workbench.colorTheme": "Solarized Light" });
    assert.deepStrictEqual(informationMessages(), []);
});

test("the user's own color rules for other scopes stay, in front of ours", async () => {
    startWithUserSettings({ "editor.tokenColorCustomizations": { "[*Light*]": { textMateRules: [ownRule] } } });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    const ourRules = notepadish["editor.tokenColorCustomizations"]["[*Light*]"].textMateRules;
    assert.deepStrictEqual(userSetting("editor.tokenColorCustomizations")["[*Light*]"].textMateRules, [ownRule, ...ourRules]);
});

test("a user's color rule for one of our scopes is replaced", async () => {
    const rule = { scope: ["comment.line.mine", "keyword"], settings: { foreground: "#123456" } };
    startWithUserSettings({ "editor.tokenColorCustomizations": { "[*Light*]": { textMateRules: [rule] } } });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSetting("editor.tokenColorCustomizations"), notepadish["editor.tokenColorCustomizations"]);
});

test("a user's color rule that lists one of our scopes in a comma-separated string is replaced", async () => {
    const rule = { scope: "comment.line.mine, keyword", settings: { foreground: "#123456" } };
    startWithUserSettings({ "editor.tokenColorCustomizations": { "[*Light*]": { textMateRules: [rule] } } });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSetting("editor.tokenColorCustomizations"), notepadish["editor.tokenColorCustomizations"]);
});

test("the user's other color customizations stay", async () => {
    const own = { "editor.lineHighlightBackground": "#ffffcc", "[*Dark*]": { "editor.background": "#000000" } };
    startWithUserSettings({ "workbench.colorCustomizations": own });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSetting("workbench.colorCustomizations"), { ...own, ...notepadish["workbench.colorCustomizations"] });
});

test("the Notepad++ish colors remove the light gutter that 2.0.0 set for all themes (#76)", async () => {
    startWithUserSettings({ "workbench.colorCustomizations": { "editorGutter.background": "#eee" } });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.deepStrictEqual(userSetting("workbench.colorCustomizations"), notepadish["workbench.colorCustomizations"]);
});

test("the Mocha colors remove the light gutter that 2.0.0 set for all themes (#76)", async () => {
    startWithUserSettings({ "workbench.colorCustomizations": { "editorGutter.background": "#eee" } });
    await runCommand("perlSyntaxCaravan.useMochaColors");
    assert.deepStrictEqual(userSetting("workbench.colorCustomizations"), mocha["workbench.colorCustomizations"]);
});

test("a gutter color of the user's own stays", async () => {
    startWithUserSettings({ "workbench.colorCustomizations": { "editorGutter.background": "#ddd" } });
    await runCommand("perlSyntaxCaravan.useNotepadishColors");
    assert.strictEqual(userSetting("workbench.colorCustomizations")["editorGutter.background"], "#ddd");
});

function answerWarningWith(answer) {
    vscode.window.showWarningMessage.mock.mockImplementation(async () => answer);
}

function startWithUserSettings(settings) {
    const data = { "[*]": { defaultValue: nestedByName(defaults), globalValue: nestedByName(structuredClone(settings)) } };
    vscode.workspace.__mockConfig = createMockWorkspaceConfiguration({ fn: implementation => mock.fn(implementation) }, data);
}

// The fake keeps settings as a tree split at the dots of their names, as VS Code's settings.json allows writing them.
function nestedByName(settings) {
    const tree = {};
    for (const [name, value] of Object.entries(settings)) {
        const keys = name.split(".");
        const last = keys.pop();
        keys.reduce((branch, key) => (branch[key] ??= {}), tree)[last] = value;
    }
    return tree;
}

async function runCommand(id) {
    const registration = vscode.commands.registerCommand.mock.calls.find(call => call.arguments[0] === id);
    await registration.arguments[1]();
}

function userSettings() {
    return Object.fromEntries(settingNames.map(name => [name, userSetting(name)]));
}

function noUserSettings() {
    return Object.fromEntries(settingNames.map(name => [name, undefined]));
}

function userSetting(name) {
    return vscode.workspace.getConfiguration().inspect(name).globalValue;
}

function informationMessages() {
    return vscode.window.showInformationMessage.mock.calls.map(call => call.arguments[0]);
}
