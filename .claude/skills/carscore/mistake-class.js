// Decides whether a difference between PPI and a grammar is a mistake, and of which class; used by compare-with-ppi.js and summarize.js.
const textKinds = new Set(["pod", "comment", "data", "heredoc", "regexp", "string", "readline"]);
const ppiText = new Set([..."pcsrStdlhH"]);
// the kinds that are right for each letter of ppi-masks.pl; for any other letter, every kind that isn't text is right
const fits = { p: ["pod"], c: ["comment"], d: ["data", "pod", "comment"], s: ["string", "key"], r: ["regexp"], S: ["regexp"], t: ["regexp", "string"], h: ["heredoc", "string"], H: ["heredoc", "string", "punctuation", "word", "plain"], l: ["readline", "string"],
  n: ["number"], v: ["variable"], g: ["glob", "variable"] };

// Returns codeAsText, textAsCode, wrongText or codeMisc for a mistake, and null where the grammar agrees with PPI.
module.exports = function mistakeClass(ppi, kind) {
  if (fits[ppi] ? fits[ppi].includes(kind) : !textKinds.has(kind)) return null;
  if (ppiText.has(ppi)) return textKinds.has(kind) ? "wrongText" : "textAsCode";
  return textKinds.has(kind) ? "codeAsText" : "codeMisc";
};
