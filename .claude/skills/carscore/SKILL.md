---
name: carscore
description: Measures Caravan's current score against other Perl grammars, as a table of how often perl-lsp-rs (grammar alone, with its semantic tokens, and with perl-lsp#10191 fixed), tree-sitter-perl, Jeff's Better Perl Syntax and Caravan colour Perl differently from PPI on the 10,158-file corpus, and how long each takes with VS Code's JavaScript and WebAssembly tokenizers. Use when asked for that table or Caravan's score, to refresh its numbers after grammar changes or new releases of the others, or before quoting Caravan's lead over these extensions.
---

# Disagreements with PPI

`compute-table.ps1` in this folder measures, character by character, where each grammar's colours disagree with the token PPI sees, over the files in `corpus-list.txt`, and prints a tab-separated table:

```
Mistake Types	perl-lsp-rs grammar alone	+ semantic tokens (as shipped)	+ tokens, perl-lsp#10191 fixed	tree-sitter-perl	Better Perl Syntax	Caravan
Average of the four accuracy percentages	...
Code coloured as string/regex/comment	...
String/regex/POD/heredoc coloured as code	...
Wrong kind of string	...
Numbers/variables coloured as other code	...
Time to highlight the corpus, JavaScript tokenizer	...
Time to highlight the corpus, WebAssembly tokenizer	...
```

Each mistake counts once: the same kind of mistake in the same place of lines with the same text, apart from indentation, is one, however many files have that line. Copied code would otherwise count many times. Tables made before 2026-12-24 counted every repeat; `node summarize.js --table --repeats <names>` in the work folder still does, from the same run (the names are in the last line of `compute-table.ps1`).

Numbers are always in thousands: rounded to one significant digit below 1,000 (`0.8k`, `0.006k`), and rounded up to whole thousands above (`2k` for 1,152). The shares come from the exact numbers. Each is followed by its share of the largest number in its row in whole percent, such as `327k (44%)`, and `<1%` for shares that would round to 0. The first row averages each column's four shares, unrounded, as one score.

The two time rows give the CPU time spent highlighting the whole corpus, one for each of the TextMate tokenizers VS Code ships: the JavaScript one, its default, and the WebAssembly one, which `editor.textMateWebAssembly` turns on and which Microsoft gives to some users as an experiment. Quote both, because they rank the grammars differently. They colour alike, so the mistakes are counted only once.

- The times come from `time-engines.js` in `d:/cpan/perl-syntax-caravan-work/tools`, which gives each worker a physical core of its own. Each number is the fastest of three rounds (`-TimingRounds`), because other load on the machine only ever adds time. Reading files and loading the grammar aren't included. Differences of a few percent can still be noise on a busy machine; `time-js.txt` and `time-wasm.txt` in the work folder have every round.
- tree-sitter has a parser of its own, so its column shows the same time in both rows: parsing and running the highlights and injections queries, also on the code in each `s///e`. It runs as WebAssembly here, so editors that run tree-sitter natively, such as Neovim, are faster than the column suggests.
- The semantic-token columns add the server's answer times, measured once as elapsed time, with one server per physical core. That makes them less steady than the others.

## Running it

Always measure afresh when the skill is called, because the point is Caravan's current state; don't quote earlier tables. Run it from the PowerShell tool, with a new work folder in the session's scratchpad (it fills about 300 MB):

```powershell
pwsh -NoProfile -File d:\cpan\perl-syntax-caravan-work\better-perl-syntax\.claude\skills\carscore\compute-table.ps1 -Work <scratchpad>\carscore
```

It takes 5 to 8 minutes: building the grammar, masks about 30 s, semantic tokens 10 s to a minute, six comparisons of 10 to 30 s each, and about 3 minutes of timing. Tell the user before starting, and run nothing else heavy meanwhile, because it would distort the times. It starts one `perllsp.exe` per physical core, hidden and with dialog boxes for crashes suppressed, so nothing appears on the desktop.

What it measures by default, and the options to change that:

- Caravan: a fresh build of this checkout's `main/main.rb` (with `build-grammar.sh` from `d:/cpan/perl-syntax-caravan-work/tools`), including uncommitted changes, which the output then mentions. The build rewrites `syntaxes/perl.tmLanguage.json` and `syntaxes/perl_scopes.txt` when they were out of date; mention it when it did. `-CaravanGrammar <file>` measures another build instead, for example one saved with `git show <commit>:syntaxes/perl.tmLanguage.json`.
- perl-lsp-rs: the latest Marketplace extension (for the grammar) and the latest GitHub release of its server (for the semantic tokens), with the checksum checked. `-ExtensionVersion` and `-ServerVersion` pin them, such as `0.17.0`.
- Better Perl Syntax: the latest Marketplace release; `-JeffVersion` pins it. Release 1.0.17 has the same grammar as Jeff's `master`.
- tree-sitter-perl: the `tree-sitter-perl.wasm` of the latest GitHub release of tree-sitter-perl/tree-sitter-perl, with the `queries/highlights.scm` and `queries/injections.scm` of the same tag, run through `web-tree-sitter`; `-TreeSitterVersion` pins it. Editors may ship their own Perl queries instead, so this column is tree-sitter-perl with its own query. `captureKinds` in `compare-with-ppi.js` maps the query's captures to the kinds of `kindOf`; where captures nest, the outer string, regex or comment wins, as the outermost scope does for TextMate grammars.
- tree-sitter-perl's injections: `tree-sitter-layers.js` highlights the replacement of an `s///e` (with exactly one `e`) as Perl, because `injections.scm` hands it to the Perl grammar. Code that nothing captures there keeps the colour of the replacement, the one for strings, as in editors. The other injections (comments, POD and heredocs named after a language) are left out, because their text counts as comment, POD or heredoc whatever is highlighted inside. Tables made before 2026-12-24 ran without injections and counted all code in an `s///e` as string: 6,300 distinct mistakes in the "Code coloured as string/regex/comment" row, against 33 with them.
- The whole replacement is parsed, variables included, as in Neovim, where nvim-treesitter's copy of the query sets `injection.include-children`. tree-sitter-perl's own query (2.1.4) lacks that setting, so an editor that uses it unchanged would leave out the replacement's child nodes, and see only `->version` in `s/VERSION/$self->version/e`. Measured that way, the row has 431 mistakes instead of 33.
- PPI: the one installed in Cygwin's local::lib. `-PpiLib <Windows path of a lib folder>` uses another, such as a branch of `d:\cpan\PPI-work\PPI`.

The script prints the versions it used and how many files were skipped because they no longer exist or changed between making the masks and comparing; quote the table with its date and those versions.

## Reading the result

- The comparison treats PPI as right, so some of Caravan's few "code coloured as string/regex/comment" places are PPI misreads. Of the 574 on 2026-12-18 (Caravan 62d7412, PPI 1.291), 446 were a grammar bug: the code in an `s///e` whose pattern spans several lines, coloured as regex (wchristian/better-perl-syntax#88). The others were PPI's: 110 readlines such as `return <$fh>` and `[<F>]`, which PPI splits into `<` and `>` operators, 4 in `unlink <tmp_imp/*>` (PPI#490), and 2 regexes that PPI read as divisions. The remaining 12 were in `:prototype(@)`, which `ppi-masks.pl` counted as a word until then. Check new ones against perl itself (`compare-with-perl.js`, see the `grammar-work-on-windows` memory) before calling them grammar bugs. It only judges where regexes start and end, so readlines and the code in an `s///e` have to be judged from the syntax.
- `ppi-masks.pl` counts two kinds of PPI text tokens as code, by letting PPI parse them alone: the replacement part of an `s///e`, and a prototype with variable names in it, which is a signature in a file where PPI didn't see the feature turned on. It counts the prototype in a `:prototype(...)` attribute as a string, like a prototype token, which PPI makes a quote.
- "+ tokens, perl-lsp#10191 fixed" is a simulation: `CLIP=1` cuts each `function` token to the function's name, as a fix for EffortlessMetrics/perl-lsp#10191 would. Once a release fixes that, the shipped column already shows it, and the simulated one can go.
- To see examples behind a number, run the comparison with a filter in the work folder, for example `node compare-with-ppi.js grammars\caravan.json '^[nvgkowxa] -> (pod|comment|data|heredoc|regexp|string|readline)$' 10`, with `$env:SEMTOK = "semtok"` (and `$env:CLIP = "1"`) for the semantic-token columns. For tree-sitter, pass `grammars\tree-sitter-perl.wasm`. `node summarize.js perl-lsp-rs tree-sitter-perl jeff caravan` without `--table` shows the full breakdown by what PPI saw, with exact numbers.

## The corpus

`corpus-list.txt` holds Cygwin paths: about 8,700 modules from Cygwin's local::lib (`/home/Mithaldu/perl5`), about 1,250 from Cygwin's own perl (`/usr/share/perl5`) and PPI's 174 files in `d:\cpan\PPI-work\PPI`. `ppi-masks.pl` skips files that aren't ASCII, are larger than 400 KB, or that PPI can't round-trip, which is why the counts of 2026-12-17 speak of 10,125 files. The scripts map the paths back to Windows (`toWindows` in `compare-with-ppi.js` and `semantic-tokens.js`), so they only run on XENBOX as they are.
