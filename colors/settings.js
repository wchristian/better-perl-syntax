// The color settings that the command "Apply Notepad++ish colors" writes to the VS Code user settings.
module.exports = {
    "workbench.colorTheme": "Light Modern",
    "workbench.colorCustomizations": {
        "[*Light*]": { "editorGutter.background": "#eee" }
    },
    "editor.bracketPairColorization.enabled": false,
    "editor.tokenColorCustomizations": {
        "[*Light*]": {
            "textMateRules": [
                // all languages, after Notepad++'s default look
                {
                    "scope": [
                        "keyword", "keyword.control", "keyword.other.using", "keyword.other.directive.using", "keyword.other.operator",
                        "source.cpp keyword.operator.new", "source.cpp keyword.operator.delete",
                        "storage", "storage.type", "storage.modifier", "constant.language", "variable.language", "support.function",
                    ],
                    "settings": { "foreground": "#0000ff", "fontStyle": "bold" }
                },
                {
                    "scope": [
                        "keyword.operator", "meta.brace", "storage.modifier.pointer", "storage.modifier.reference",
                        "punctuation.accessor", "punctuation.bracket", "punctuation.cs", "punctuation.curlybrace", "punctuation.other",
                        "punctuation.parenthesis", "punctuation.section", "punctuation.separator", "punctuation.squarebracket", "punctuation.terminator",
                        "punctuation.definition.arguments", "punctuation.definition.array", "punctuation.definition.begin.bracket",
                        "punctuation.definition.block", "punctuation.definition.class", "punctuation.definition.dict", "punctuation.definition.dictionary",
                        "punctuation.definition.end.bracket", "punctuation.definition.inheritance", "punctuation.definition.list",
                        "punctuation.definition.logical-expression", "punctuation.definition.parameters", "punctuation.definition.typeparameters",
                    ],
                    "settings": { "foreground": "#000099", "fontStyle": "bold" }
                },
                { // built-in types
                    "scope": [
                        "keyword.other.type.php", "keyword.type", "storage.type.built-in", "storage.type.primitive", "storage.type.primitive.java",
                        "storage.type.boolean.go", "storage.type.byte.go", "storage.type.error.go", "storage.type.numeric.go", "storage.type.rune.go",
                        "storage.type.string.go", "storage.type.uintptr.go", "support.type.primitive", "support.type.python",
                    ],
                    "settings": { "foreground": "#8000ff", "fontStyle": "" }
                },
                {
                    "scope": [
                        "constant.numeric", "keyword.other.unit", "storage.type.number", "keyword.operator.minus.exponent", "keyword.operator.plus.exponent",
                        "punctuation.separator.constant.numeric.perl",
                    ],
                    "settings": { "foreground": "#f00", "fontStyle": "" }
                },
                {
                    "scope": ["string", "constant.character.escape", "constant.character.format", "constant.other.key.perl", "constant.other.placeholder", "storage.type.string.python"],
                    "settings": { "foreground": "#707070", "fontStyle": "" }
                },
                {
                    "scope": "string.regexp",
                    "settings": { "foreground": "#727232" }
                },
                { // names
                    "scope": [
                        "string.regexp constant.character.escape", "entity.name.class", "entity.name.function", "entity.name.namespace", "entity.name.scope-resolution",
                        "entity.name.type", "entity.name.variable", "entity.other.attribute", "entity.other.inherited-class",
                        "meta.definition.variable.name", "meta.object-literal.key", "source.powershell variable.other.member",
                        "support.class", "support.type", "support.variable", "variable", "variable.other.constant", "variable.other.enummember",
                    ],
                    "settings": { "foreground": "#000" }
                },
                { // names that their grammars file under storage
                    "scope": [
                        "storage.modifier.import.java", "storage.modifier.package.java", "storage.type.annotation.java", "storage.type.generic.java",
                        "storage.type.java", "storage.type.object.array.java", "storage.type.cs",
                    ],
                    "settings": { "foreground": "#000", "fontStyle": "" }
                },
                { // preprocessor
                    "scope": [
                        "entity.name.function.preprocessor", "keyword.control.directive", "keyword.preprocessor",
                        "punctuation.definition.directive", "punctuation.separator.hash.cs",
                    ],
                    "settings": { "foreground": "#804000", "fontStyle": "" }
                },
                {
                    "scope": [
                        "comment.block.documentation", "comment.block.javadoc", "entity.name.type.instance.jsdoc", "variable.other.jsdoc",
                        "punctuation.definition.bracket.curly.begin.jsdoc", "punctuation.definition.bracket.curly.end.jsdoc",
                    ],
                    "settings": { "foreground": "#008080" }
                },
                {
                    "scope": ["keyword.other.documentation", "punctuation.definition.block.tag.jsdoc", "storage.type.class.doxygen", "storage.type.class.jsdoc"],
                    "settings": { "foreground": "#008080", "fontStyle": "bold" }
                },
                {
                    "scope": "keyword.command.rem.batchfile",
                    "settings": { "foreground": "#008000", "fontStyle": "" }
                },
                // variables with a sigil: the Claude Code chat takes its variable color from variable.other.readwrite,
                // which the languages in the second rule use for plain names
                {
                    "scope": [
                        "variable.other.readwrite", "variable.other.bracket.shell", "variable.other.normal.shell", "variable.other.special.shell",
                        "variable.parameter.positional.shell",
                    ],
                    "settings": { "foreground": "#c86a44" }
                },
                {
                    "scope": [
                        "variable.other.readwrite.alias", "variable.other.readwrite.c", "variable.other.readwrite.cpp", "variable.other.readwrite.cs",
                        "variable.other.readwrite.js", "variable.other.readwrite.ts", "variable.other.readwrite.tsx",
                    ],
                    "settings": { "foreground": "#000" }
                },
                {
                    "scope": "variable.other.php",
                    "settings": { "foreground": "#000099" }
                },
                // markup and data
                {
                    "scope": ["entity.name.selector", "entity.name.tag", "punctuation.definition.tag"],
                    "settings": { "foreground": "#0000ff" }
                },
                {
                    "scope": [
                        "entity.other.attribute-name", "entity.other.attribute-name.class.css", "entity.other.attribute-name.pseudo-element.css",
                        "source.css entity.other.attribute-name.class", "source.css entity.other.attribute-name.pseudo-class",
                    ],
                    "settings": { "foreground": "#f00" }
                },
                {
                    "scope": "entity.other.attribute-name.id.css",
                    "settings": { "foreground": "#0080ff", "fontStyle": "bold" }
                },
                {
                    "scope": [
                        "string.quoted.double.html", "string.quoted.single.html", "string.unquoted.html", "string.quoted.double.xml",
                        "string.quoted.single.xml", "entity.name.section.group-title.ini",
                    ],
                    "settings": { "foreground": "#8000ff", "fontStyle": "bold" }
                },
                {
                    "scope": ["entity.name.tag.yaml", "source.css variable", "support.type.property-name", "support.type.vendored.property-name"],
                    "settings": { "foreground": "#000099", "fontStyle": "bold" }
                },
                {
                    "scope": ["string.quoted.single.yaml", "string.unquoted.block.yaml", "string.unquoted.plain.in.yaml", "string.unquoted.plain.out.yaml"],
                    "settings": { "foreground": "#707070" }
                },
                {
                    "scope": ["constant.other.color.rgb-value", "support.constant.color", "support.constant.property-value"],
                    "settings": { "foreground": "#000", "fontStyle": "bold" }
                },
                {
                    "scope": ["string.quoted.double.json", "constant.character.escape.json", "support.type.property-name.json"],
                    "settings": { "foreground": "#800000", "fontStyle": "" }
                },
                // only Perl
                {
                    "scope": "comment.block.documentation.perl",
                    "settings": { "foreground": "#008000" }
                },
                {
                    "scope": "constant.character.escape.backslash.regexp",
                    "settings": { "foreground": "#ee0000" }
                },
                {
                    "scope": ["entity.name.function.format.perl", "entity.name.function.perl"],
                    "settings": { "foreground": "#795e26" }
                },
                {
                    "scope": ["entity.name.type.class.perl", "entity.name.type.instance.pod.perl"],
                    "settings": { "foreground": "#267f99" }
                },
                {
                    "scope": "keyword.control.anchor.perl",
                    "settings": { "foreground": "#525242" }
                },
                {
                    "scope": "keyword.other.back-reference.regexp",
                    "settings": { "foreground": "#0000ff", "fontStyle": "" }
                },
                {
                    "scope": "storage.type.class.pod.perl",
                    "settings": { "foreground": "#009900", "fontStyle": "bold" }
                },
                {
                    "scope": ["variable.other.pod.perl", "variable.parameter.function.perl"],
                    "settings": { "foreground": "#001080" }
                },
                {
                    "scope": [
                        "variable.language.special.caret.perl", "variable.other.predefined.perl", "variable.other.predefined.program-name.perl",
                        "variable.other.readwrite.list-separator.perl", "variable.other.regexp.last-paren-match.perl", "variable.other.regexp.match.perl",
                        "variable.other.regexp.post-match.perl", "variable.other.regexp.pre-match.perl", "variable.other.subpattern.perl",
                    ],
                    "settings": { "foreground": "#c86a44", "fontStyle": "" }
                },
                {
                    "scope": ["variable.other.readwrite.global.array.perl", "variable.other.readwrite.global.special.perl"],
                    "settings": { "foreground": "#cc33cc" }
                },
                {
                    "scope": "variable.other.readwrite.global.hash.perl",
                    "settings": { "foreground": "#6666cc" }
                },
            ]
        },
    },
    "editor.semanticTokenColorCustomizations": {
        "[*Light*]": {
            "rules": {
                "variable": "#000000", // language servers would otherwise get the sigil color of variable.other.readwrite
            }
        },
    },
};
