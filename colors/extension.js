// Adds the commands "Apply Notepad++ish colors" and "Apply Catppuccin Mocha colors", which write the settings in settings.js or mocha.js
// to the VS Code user settings.
const { isDeepStrictEqual } = require("util");
const vscode = require("vscode");

const colorSets = [
    { command: "perlSyntaxCaravan.useNotepadishColors", name: "Notepad++ish", file: "./settings" },
    { command: "perlSyntaxCaravan.useMochaColors", name: "Catppuccin Mocha", file: "./mocha" },
];

exports.activate = (context) => {
    for (const colorSet of colorSets) {
        context.subscriptions.push(vscode.commands.registerCommand(colorSet.command, () => applyColors(colorSet)));
    }
};

async function applyColors({ name, file }) {
    const configuration = vscode.workspace.getConfiguration();
    const changes = findChanges(configuration, require(file));
    if (!changes.length) {
        vscode.window.showInformationMessage(`The ${name} colors are already set.`);
        return;
    }

    const replacedNames = changes.filter(({ current }) => current !== undefined).map(({ name }) => name);
    if (replacedNames.length && !(await confirmReplacing(replacedNames))) return;

    for (const { name, wanted } of changes) {
        await configuration.update(name, wanted, vscode.ConfigurationTarget.Global);
    }
    vscode.window.showInformationMessage(`The ${name} colors are set.`);
}

function findChanges(configuration, colorSettings) {
    return Object.entries(colorSettings)
        .map(([name, value]) => {
            const current = configuration.inspect(name).globalValue;
            return { name, current, wanted: withOtherEntriesKept(current, value) };
        })
        .filter(({ current, wanted }) => !isDeepStrictEqual(current, wanted));
}

function withOtherEntriesKept(current, value) {
    if (Array.isArray(value)) return withOtherRulesKept(current, value);
    if (typeof value !== "object" || value === null) return value;
    const merged = { ...current };
    for (const [key, entry] of Object.entries(value)) merged[key] = withOtherEntriesKept(current?.[key], entry);
    return merged;
}

// Replaces the rules that color any of the same scopes as one of ours, so that a scope moved from one of our rules to another can't keep
// its old color, and keeps the others in front of ours.
function withOtherRulesKept(current, rules) {
    if (!Array.isArray(current)) return rules;
    const scopesOf = rule => [rule.scope].flat().flatMap(scope => String(scope).split(",")).map(scope => scope.trim());
    const ours = new Set(rules.flatMap(scopesOf));
    return [...current.filter(rule => !scopesOf(rule).some(scope => ours.has(scope))), ...rules];
}

async function confirmReplacing(names) {
    const detail = `These user settings change, and comments inside them get lost. Your own color rules stay, except for those that color the same scopes as these:\n\n${names.join("\n")}`;
    return await vscode.window.showWarningMessage("Replace your color settings?", { modal: true, detail }, "Replace");
}
