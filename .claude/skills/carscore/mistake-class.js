// Decides whether a difference between perl and a grammar is a mistake, and of which class; used by compare-with-masks.js
// and summarize.js. The letters are the ones of perl-masks.pl.
const textKinds = new Set(["pod", "comment", "data", "heredoc", "regexp", "string", "readline"]);
const perlText = new Set([..."pcdsrStChHfl"]);
// The kinds that are right for each letter; for any other letter, every kind that isn't text is right.
// Some allow more than one reading, because perl itself has both: the handle in <$fh> is a variable inside a token of its
// own (L), a word before "=>" is a string without quotes (q), and a comment inside a regex is part of both (C).
const fits = { p: ["pod"], c: ["comment"], d: ["data", "pod", "comment"], s: ["string", "key"], r: ["regexp"], S: ["regexp"], t: ["regexp", "string"], C: ["regexp", "comment"],
  h: ["heredoc", "string"], H: ["heredoc", "string", "punctuation", "word", "plain"], f: ["string", "heredoc", "plain"], l: ["readline", "string"], n: ["number"], v: ["variable"], g: ["glob", "variable"] };
const alsoFits = { L: ["readline", "string"], q: ["string"] };

// Returns codeAsText, textAsCode, wrongText or codeMisc for a mistake, and null where the grammar agrees with perl.
module.exports = function mistakeClass(letter, kind) {
  if (fits[letter] ? fits[letter].includes(kind) : !textKinds.has(kind) || alsoFits[letter]?.includes(kind)) return null;
  if (perlText.has(letter)) return textKinds.has(kind) ? "wrongText" : "textAsCode";
  return textKinds.has(kind) ? "codeAsText" : "codeMisc";
};
