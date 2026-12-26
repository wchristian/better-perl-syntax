# Changelog

## 2.0.13

- Several heredocs on one line, as in `show(<<one, <<two)`, are no longer colored as code from the middle on when the text of one has the label of another alone on a line, and variables are only colored in the texts that interpolate them
- Methods named like a quote operator or keyword, like `m` or `y`, no longer start a regex or string when their `->` is at the end of the line before
- Sentences in the replacement of an `s///` over several lines are now colored as text instead of code, from a line on that starts with three words

## 2.0.12

- A ` #` in a one-line regex in brackets, like `m{a #b}`, is no longer colored as a comment when the regex has no `/x`
- `@$`, `$#$` and `%$` are now colored as variables
- Several heredocs with the same label on one line are now all colored as heredocs with any label, like `<<"the end"` or `<<eot`, not just with uppercase ones
- A regex or string after a comment, as in `m # comment` with the brackets on the next line, is now colored as one for `m`, `qr`, `q`, `qq`, `qw` and `qx`, too
- The old package separator after a lowercase name, as in `getcwd'PARENT`, no longer starts a string
- Letters and digits as delimiters, as in `m xabcx`, are now recognized
- The block of a sub named like a quote operator, like `sub y`, is no longer colored as a transliteration or string when its `{` is on the next line

## 2.0.11

- The picture lines of a `format =` without a name are now colored as text instead of code
- Names in braces, as in `@{name}`, `%{Foo::Bar::map}` or `${name[0]}`, are now colored as variables
- Subs in a package that are named like a builtin or operator, as in `Foo::print(...)` or `Type::Tiny::cmp(...)`, are now colored as function calls
- The `&` and `*` in `Foo::bar &baz` and `new Foo *STDOUT` are now colored as a sub call and a glob instead of operators
- `<DATA>` after a filehandle, as in `print $out <DATA>`, is now colored as a read instead of two comparisons
- Hashes named after punctuation, like `%/` and `%,`, and the glob `*:` are no longer colored as operators
- Names with a space or line break after their sigil, as in `$ name` or `\& name`, now have the same color as without it
- V-strings with a single number, like `v65`, are now colored as versions

## 2.0.10

- Regexes with several lines after `!`, `.`, `?`, `:`, `[`, `;`, `=>`, `map`, `eq` and other operators, as in `grep !/`, are now colored as regexes instead of divisions and code
- Regexes with several lines and rare delimiters, as in ``qr`...` ``, `qr'...'` or `qr^...^`, are now colored as regexes instead of code, and so are `m`, `s` and `tr` with such delimiters after `=~`
- A comment between a quote operator and its delimiter, as in `s # comment` with the brackets on the next line, no longer makes the code after it look like a regex
- The old package separator in calls, as in `&main'name`, no longer starts a string
- Sub prototypes after more than 20 spaces, like the aligned `()` in `Win32.pm`, are now colored like the others

## 2.0.9

- Several heredocs with the same label on one line, as in `(<<EOM, <<EOM)`, are now all colored as heredocs, for up to four with uppercase labels
- `<$fh>` and `<STDIN>` after `defined`, `length`, `uc` and other builtins are now colored as reads instead of two comparisons, and so is `<<>>`
- The old package separator, as in `$main'name`, `->SUPER'method` or `sub Old'style`, no longer starts a string
- Subs named like a quote operator, as in `main::q('a')`, no longer start a string
- `qw` lists in `use` lines no longer end at the first `)` when their words have parentheses, as in `use Future::AsyncAwait qw( :experimental(cancel) );`
- Sub names with a package, like `sub Some::Package::name`, are now colored as sub names instead of attributes
- The prototype in `sub : prototype($$)` is now colored like a string, as it already was without the space after the colon
- The code of an `s///e` whose pattern spans several lines is now colored as code
- Formats: the lines with the values are now colored as code, and numeric fields like `@##.##` no longer look like comments
- The text between two `=cut` lines without other POD is now colored as POD, because Perl skips it
- The `&` of a sub call after a filehandle or a block, as in `print $fh &header();`, no longer looks like a bitwise "and"
- `*${^LAST_FH}` is now colored as the glob of a variable, without an operator in it
- The `-` of a negative number now has the number's color after more than 20 spaces, too

## 2.0.8

- Highlighting is about 20% faster again, and about 40% faster with VS Code's WebAssembly tokenizer (`editor.textMateWebAssembly`), which 2.0.7 had made about 5% slower; the colors are the same as before

## 2.0.7

- Highlighting is about 30% faster, with the same colors as before

## 2.0.6

- The `-` of negative numbers, as in `$list[-1]` or `return -1`, now has the number's color instead of the minus operator's
- Sub prototypes like `($$;$)` and `()` are now colored like strings, because their sigils aren't variables
- `print while <$fh>` and other reads after `while`, `if` and similar words are now colored as reads instead of two comparisons
- `s`, `tr`, `q`, `qq` and `qw` at the end of a line now work with their delimiter on the next line

## 2.0.5

- The README calls the extension Caravan throughout, so that it can't be mixed up with Better Perl Syntax

## 2.0.4

- "Apply Catppuccin Mocha colors" now also gives the parts inside regexes, labels and POD's `B<>` and `I<>` the colors Catppuccin uses, instead of Dark Modern's

## 2.0.3

- The README says how Caravan gets along with Perl Navigator, Perl::LanguageServer and perl-lsp-rs

## 2.0.2

- Running "Apply Notepad++ish colors" or "Apply Catppuccin Mocha colors" again now removes the light gutter for dark themes that 2.0.0 set

## 2.0.1

- `*isn't` no longer starts a string that runs to the next quote
- `<<` inside `q(...)` and similar quotes no longer starts a heredoc on the next line
- "Apply Notepad++ish colors" no longer gives dark themes a light gutter

## 2.0.0

The first release of Perl Syntax Caravan, which continues [Better Perl Syntax](https://marketplace.visualstudio.com/items?itemName=jeff-hykin.better-perl-syntax) 1.0.17 by Jeff Hykin.

- Newer Perl syntax: `try`/`catch`/`finally`, `defer`, `class`, `field`, `method`, `ADJUST`, `isa`, `async`/`await`, and the builtins that were missing
- Moose keywords: `has`, `extends`, `with`
- Scopes of their own for arrays and hashes
- Builtins take priority over function calls, `!` and `x` are operators, and `sub` inside a word isn't a keyword
- Fixes for many wrong or missing colors, among them words before `=>` and in `$hash{key}`, `use` lines, statement modifiers, heredocs, regexes in all their forms, division against regex, prototypes, typeglobs, `&` calls, special and punctuation variables, postfix dereferences, versions, POD formatting codes, the text after `__DATA__` and `__END__`, and `<$fh>` reads
- Long lines with many slashes no longer slow the editor down
- The commands "Apply Notepad++ish colors" and "Apply Catppuccin Mocha colors"
