// The color settings that the command "Apply Catppuccin Mocha colors" writes to the VS Code user settings: the token rules of the
// Notepad++ish colors in settings.js, for dark themes, with each color replaced by the one Catppuccin Mocha gives the same kind of token.
const notepadish = require("./settings");

// https://github.com/catppuccin/palette
const mocha = {
    rosewater: "#f5e0dc", flamingo: "#f2cdcd", pink: "#f5c2e7", mauve: "#cba6f7", red: "#f38ba8", maroon: "#eba0ac", peach: "#fab387",
    yellow: "#f9e2af", green: "#a6e3a1", teal: "#94e2d5", sky: "#89dceb", sapphire: "#74c7ec", blue: "#89b4fa", lavender: "#b4befe",
    text: "#cdd6f4", subtext1: "#bac2de", subtext0: "#a6adc8", overlay2: "#9399b2", overlay1: "#7f849c", overlay0: "#6c7086",
    surface2: "#585b70", surface1: "#45475a", surface0: "#313244", base: "#1e1e2e", mantle: "#181825", crust: "#11111b",
};

// Follows the Catppuccin VS Code theme where it has a color for the kind of token (keywords mauve, operators teal, strings green and so
// on), and picks one for the kinds it leaves in the text color, like Perl's scalars, arrays and hashes.
const mochaFor = {
    "#0000ff": mocha.mauve,    // keywords
    "#000099": mocha.teal,     // operators and punctuation
    "#8000ff": mocha.yellow,   // built-in types
    "#ff0000": mocha.peach,    // numbers
    "#707070": mocha.green,    // strings
    "#800000": mocha.green,    // JSON strings
    "#727232": mocha.yellow,   // regexes
    "#ee0000": mocha.pink,     // escapes in regexes
    "#525242": mocha.mauve,    // regex anchors
    "#000000": mocha.text,     // names
    "#804000": mocha.yellow,   // preprocessor
    "#008000": mocha.overlay2, // comments and POD
    "#008080": mocha.overlay2, // documentation comments
    "#009900": mocha.mauve,    // POD commands
    "#0080ff": mocha.blue,     // CSS ids
    "#795e26": mocha.blue,     // Perl sub names
    "#267f99": mocha.yellow,   // Perl class names
    "#001080": mocha.maroon,   // Perl signature parameters
    "#c86a44": mocha.maroon,   // variables with a sigil
    "#cc33cc": mocha.pink,     // Perl arrays
    "#6666cc": mocha.lavender, // Perl hashes
};

// Colors kinds of token that the Notepad++ish colors leave to Light Modern as Catppuccin's own Mocha theme does, because Dark Modern's
// colors for them, such as orange regex groups, don't fit the palette.
const leftToLightModern = [
    { "scope": "entity.name.label", "settings": { "foreground": mocha.text } },
    { "scope": "keyword.control.anchor.regexp", "settings": { "foreground": mocha.mauve } },
    {
        "scope": ["punctuation.definition.group.regexp", "constant.character.character-class.regexp", "constant.other.character-class.set.regexp"],
        "settings": { "foreground": mocha.green }
    },
    { "scope": "constant.other.character-class.range.regexp", "settings": { "foreground": mocha.rosewater } },
    { "scope": "punctuation.definition.character-class.regexp", "settings": { "foreground": mocha.yellow } },
    {
        "scope": ["keyword.operator.quantifier.regexp", "keyword.operator.or.regexp", "keyword.operator.negation.regexp"],
        "settings": { "foreground": mocha.teal }
    },
    { "scope": "markup.bold", "settings": { "foreground": mocha.red, "fontStyle": "bold" } },
    { "scope": "markup.italic", "settings": { "foreground": mocha.red, "fontStyle": "italic" } },
];

module.exports = {
    "workbench.colorTheme": "Dark Modern",
    "workbench.colorCustomizations": {
        "[*Dark*]": { "editor.background": mocha.base, "editor.foreground": mocha.text, "editorGutter.background": mocha.mantle },
    },
    "editor.bracketPairColorization.enabled": false,
    "editor.tokenColorCustomizations": {
        "[*Dark*]": {
            "textMateRules": [
                { "scope": ["comment", "punctuation.definition.comment"], "settings": { "foreground": mocha.overlay2 } },
                ...recolored(notepadish["editor.tokenColorCustomizations"]["[*Light*]"].textMateRules),
                ...leftToLightModern,
            ]
        },
    },
    "editor.semanticTokenColorCustomizations": {
        "[*Dark*]": recolored(notepadish["editor.semanticTokenColorCustomizations"]["[*Light*]"]),
    },
};

function recolored(value) {
    if (typeof value === "string") return value.startsWith("#") ? mochaColorFor(value) : value;
    if (Array.isArray(value)) return value.map(recolored);
    if (typeof value !== "object" || value === null) return value;
    return Object.fromEntries(Object.entries(value).map(([key, entry]) => [key, recolored(entry)]));
}

function mochaColorFor(color) {
    const long = color.toLowerCase().replace(/^#(.)(.)(.)$/, "#$1$1$2$2$3$3");
    if (!mochaFor[long]) throw new Error(`colors/mocha.js has no Catppuccin Mocha color for ${color}`);
    return mochaFor[long];
}
