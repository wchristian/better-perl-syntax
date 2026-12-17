# Perl Syntax Caravan

> ## Made by Jeff Hykin, continued by Mithaldu
>
> Perl Syntax Caravan is **[Better Perl Syntax](https://marketplace.visualstudio.com/items?itemName=jeff-hykin.better-perl-syntax) by [Jeff Hykin](https://github.com/jeff-hykin)**, with more fixes on top. Jeff wrote the grammar, the Ruby library it is built with (together with Matthew Fosdick), the build, the tests and the original extension, and without that work this one wouldn't exist. All the fixes here are offered back to him in [a pull request](https://github.com/jeff-hykin/better-perl-syntax/pull/47).
>
> **If this extension makes your Perl look better, please thank Jeff: [sponsor him on GitHub](https://github.com/sponsors/jeff-hykin)**, and have a look at [his other extensions](https://marketplace.visualstudio.com/publishers/jeff-hykin).

**Install only one of the two.** This extension and Better Perl Syntax both provide the grammar for Perl, and VS Code only uses one of them, so disable or uninstall Better Perl Syntax before you install this one. Jeff's [Better Syntax Megapack](https://marketplace.visualstudio.com/items?itemName=jeff-hykin.better-syntax) includes Better Perl Syntax, so if you have the megapack, disable Better Perl Syntax there.

## What Does This Do?

This enables your theme to color your Perl code better. Themes color code by "TextMate scopes", and this extension adds and improves the scopes in Perl code, which should improve the way your code looks.

NOTE: The default VS Code theme does not color much. Use a theme like one of the following to benefit from the changes, or the colors described in "Notepad++ish and Catppuccin Mocha Colors" below:
- [Material Theme](https://marketplace.visualstudio.com/items?itemName=Equinusocio.vsc-material-theme)
- [Noctis](https://marketplace.visualstudio.com/items?itemName=liviuschera.noctis)
- [XD Theme](https://marketplace.visualstudio.com/items?itemName=jeff-hykin.xd-theme)
- [One Monokai Theme](https://marketplace.visualstudio.com/items?itemName=azemoh.one-monokai)
- [Winteriscoming](https://marketplace.visualstudio.com/items?itemName=johnpapa.winteriscoming)
- [Popping and Locking](https://marketplace.visualstudio.com/items?itemName=hedinne.popping-and-locking-vscode)
- [Syntax Highlight Theme](https://marketplace.visualstudio.com/items?itemName=peaceshi.syntax-highlight)

## How Do I Use It?

Install the extension, and the changes apply to all Perl files.

Before                     | After
:-------------------------:|:-------------------------:
![The same Perl code colored by VS Code's own Perl grammar](documentation/images/screenshot-before.png) | ![The same Perl code colored by this extension](documentation/images/screenshot-after.png)

Each picture shows VS Code's Light Modern theme on the left and Dark Modern on the right. Before: VS Code's own Perl grammar. After: this extension, with its Notepad++ish colors on the left and Catppuccin Mocha colors on the right.

## What Is Different From VS Code's Own Perl Colors?

Jeff's grammar adds:
- Numbers
- Operators
- Function calls
- Word operators
- Caret special variables
- Function brackets
- General punctuation

## What Is Different From Better Perl Syntax?

- Newer Perl syntax: `try`/`catch`/`finally`, `defer`, `class`, `field`, `method`, `ADJUST`, `isa`, `async`/`await`, and the builtins that were missing
- Moose keywords: `has`, `extends`, `with`
- Scopes of their own for arrays and hashes, so themes can color them apart from scalars
- Builtins take priority over function calls, `!` and `x` are operators, and `sub` inside a word isn't a keyword
- Fixes for many wrong or missing colors, among them: words before `=>` and in `$hash{key}`, `use` lines, statement modifiers, heredocs (also two on one line), regexes in all their forms (`m`, `qr`, `s`, `tr`, across lines, with comments), division against regex, prototypes, typeglobs, `&` calls, special and punctuation variables, `$#array`, postfix dereferences, versions, POD formatting codes, the text after `__DATA__` and `__END__`, `q` strings with escaped delimiters, octal numbers like `0o755`, and `<$fh>` reads
- Long lines with many slashes no longer slow the editor down
- Optional Notepad++ish and Catppuccin Mocha colors, see below

Some Perl can only be parsed by running it, such as a `/` after a word that may be a function or a constant. The readings this grammar picks for such code are in [language_examples/undecidable.pl](https://github.com/wchristian/better-perl-syntax/blob/master/language_examples/undecidable.pl).

## Notepad++ish and Catppuccin Mocha Colors

The command "Perl Syntax Caravan: Apply Notepad++ish colors", in the command palette and in the extension's context menu, writes colors modelled on Notepad++'s default look into your user settings. It switches to the Light Modern theme, turns off bracket pair colorization, and adds token colors for Perl and many other languages. Before it replaces settings you already have, it asks. Your own token color rules stay, except those for the same scopes.

The command "Perl Syntax Caravan: Apply Catppuccin Mocha colors" does the same for dark themes: it switches to the Dark Modern theme with [Catppuccin Mocha](https://catppuccin.com/palette/)'s background, and colors the same kinds of tokens as the Notepad++ish colors with the Mocha colors that Catppuccin gives them. Both sets can be in your settings at once, so switching between a light and a dark theme switches between them.

## Other Perl Extensions

Perl Navigator and Perl::LanguageServer work alongside Caravan without changing its highlighting. Perl Navigator brings its own Perl grammar, but when both are installed, VS Code uses Caravan's.

perl-lsp-rs highlights code through its language server too, and until [EffortlessMetrics/perl-lsp#10191](https://github.com/EffortlessMetrics/perl-lsp/issues/10191) is fixed, it highlights whole function calls, arguments included, like the function name. To see Caravan's highlighting there, set `"perl-lsp.enableSemanticTokens": false`.

## Problems and Wishes

Please report wrong colors in [this extension's issues](https://github.com/wchristian/better-perl-syntax/issues), with a short piece of code that shows them.

## Contributing

See [documentation/CONTRIBUTING.md](documentation/CONTRIBUTING.md), which explains how the codebase works and how to get it running on your system.

## License

MIT, see [LICENSE](LICENSE). Copyright (c) 2019 Jeff Hykin, and (c) 2026 Christian Walde (Mithaldu) for the changes since.
