// Highlights Perl with a tree-sitter grammar, including the Perl code that its injections query finds inside of other tokens, such as the
// replacement of an s///e. Used by compare-with-masks.js, and by time-engines.js in the work folder's tools.
// Reads the queries from the files next to the grammar: <name>.scm for the highlights and <name>.injections.scm for the injections.
const fs = require("fs");

// Returns a generator function that highlights a text in layers: first the text itself, then each piece of Perl code inside of it.
// A layer holds the captures of the highlights query, in "injected" the nodes whose code gets a layer of its own, and its depth, 0 for the text.
// The nodes are only valid until the caller asks for the next layer.
module.exports = async function loadTreeSitterLayers(grammarFile) {
    const { Parser, Language, Query } = require("web-tree-sitter");
    await Parser.init();
    const language = await Language.load(grammarFile), parser = new Parser();
    parser.setLanguage(language);
    // Read Neovim's #lua-match? as #match?, which web-tree-sitter knows; the query only uses it with patterns that mean the same in both.
    const loadQuery = extension => new Query(language, fs.readFileSync(grammarFile.replace(/\.wasm$/, extension), "utf8").replace(/#lua-match\?/g, "#match?"));
    const highlights = loadQuery(".scm"), injections = loadQuery(".injections.scm");

    return function* layersOf(text, depth = 0, includedRanges = undefined) {
        const tree = parser.parse(text, null, { includedRanges });
        const injected = injections.matches(tree.rootNode).filter(match => match.setProperties?.["injection.language"] === "perl")
            .flatMap(match => match.captures.filter(capture => capture.name === "injection.content").map(capture => capture.node));
        yield { captures: highlights.captures(tree.rootNode), injected, depth };
        // Parse the whole node, as nvim-treesitter does by setting injection.include-children in its copy of the query. Without that setting,
        // which tree-sitter-perl's own query lacks, editors leave out the node's children, so that the parser sees code without its variables.
        for (const node of injected) yield* layersOf(text, depth + 1, [node]);
        tree.delete();
    };
};
