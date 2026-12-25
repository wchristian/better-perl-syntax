<#
.SYNOPSIS
Computes the table of disagreements with perl for perl-lsp-rs, tree-sitter-perl, Better Perl Syntax and Caravan.

.DESCRIPTION
Measures, on the files in corpus-list.txt, how often perl-lsp-rs (its grammar alone, with its semantic tokens, and
with those tokens cut as a fix for EffortlessMetrics/perl-lsp#10191 would cut them), tree-sitter-perl, Jeff Hykin's
Better Perl Syntax and Caravan colour something differently from what perl reads there, and how long each took, and
prints the result as a tab-separated table. Each mistake counts once, however many lines with the same text have it
in the same place.

It builds Caravan's grammar from main/main.rb in this checkout, downloads the other extensions from the
Marketplace, and perl-lsp-rs's server and tree-sitter-perl from GitHub's releases, makes the masks from
what a patched perl reads in each file, or PPI where perl can't read it (see make-masks.sh), collects the server's
semantic tokens, runs the comparisons, and times the highlighting, for the TextMate grammars with both tokenizers that
VS Code ships.

The patched perl and its token logs stay in a folder of their own, because they only change with the corpus.
Everything else goes into the work folder, and a rerun in the same folder skips finished semantic tokens, so use a
new folder for each measurement and reuse one only to resume an interrupted run.

.EXAMPLE
pwsh -NoProfile -File compute-table.ps1 -Work C:\temp\carscore
#>
param(
    [Parameter(Mandatory)] [string] $Work,
    # A Caravan grammar to measure instead of a fresh build of the checkout.
    [string] $CaravanGrammar,
    # Versions of the perl-lsp-rs extension and server, such as 0.17.0.
    [string] $ExtensionVersion = "latest",
    [string] $ServerVersion = "latest",
    # Version of Jeff Hykin's Better Perl Syntax extension, such as 1.0.17.
    [string] $JeffVersion = "latest",
    # Release of tree-sitter-perl, such as 2.1.3.
    [string] $TreeSitterVersion = "latest",
    # Folder with the patched perl and its token logs; built and filled when it is missing or outdated.
    [string] $TokenPerl = "D:/cpan/perl-syntax-caravan-work/token-perl",
    # Git checkout of perl5 to build the patched perl from, only needed for that.
    [string] $Perl5Checkout = "D:/cpan/perl5-work/perl5",
    # How often to time each grammar; the table shows the fastest round.
    [int] $TimingRounds = 3
)
$ErrorActionPreference = "Stop"
$PSNativeCommandUseErrorActionPreference = $true

# Set SEM_FAILCRITICALERRORS, SEM_NOGPFAULTERRORBOX and SEM_NOOPENFILEERRORBOX, which node and the perllsp servers
# inherit, so that a crashing server can't open a dialog box on the desktop.
Add-Type -Namespace TableOfMistakes -Name Native -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode);'
[void][TableOfMistakes.Native]::SetErrorMode(0x8003)

New-Item -ItemType Directory -Force $Work, "$Work\grammars", "$Work\dl" | Out-Null
$Work = (Resolve-Path $Work).Path
Set-Location $Work
$started = Get-Date
function Write-Step([string] $text) { "{0:HH:mm:ss} {1}" -f (Get-Date), $text }

# Saves the Perl grammar of a Marketplace extension as grammars\<name>.json and returns the extension's version.
function Get-MarketplaceGrammar([string] $publisher, [string] $extension, [string] $version, [string] $name) {
    $vsix = Join-Path $Work "dl\$extension.vsix"
    curl.exe -sSfL --compressed -o $vsix "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/$publisher/vsextensions/$extension/$version/vspackage"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($vsix)
    try {
        [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("extension/syntaxes/perl.tmLanguage.json"), "$Work\grammars\$name.json", $true)
        $reader = [IO.StreamReader]::new($zip.GetEntry("extension/package.json").Open())
        ($reader.ReadToEnd() | ConvertFrom-Json).version
        $reader.Close()
    }
    finally { $zip.Dispose() }
}

Write-Step "Installing vscode-textmate, vscode-oniguruma and vscode-jsonrpc"
foreach ($file in "package.json", "compare-with-masks.js", "mistake-class.js", "tree-sitter-layers.js", "semantic-tokens.js", "summarize.js", "corpus-list.txt") {
    Copy-Item (Join-Path $PSScriptRoot $file) $Work
}
Copy-Item D:/cpan/perl-syntax-caravan-work/tools/time-engines.js $Work
npm install --no-audit --no-fund --loglevel=error

if (-not $CaravanGrammar) {
    Write-Step "Building Caravan's grammar"
    $checkout = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
    & "C:\Program Files\Git\bin\bash.exe" D:/cpan/perl-syntax-caravan-work/tools/build-grammar.sh ($checkout -replace "\\", "/")
    $CaravanGrammar = Join-Path $checkout "syntaxes\perl.tmLanguage.json"
    $caravanState = git -C $checkout log -1 --format="%h"
    if (git -C $checkout status --porcelain -- main syntaxes) { $caravanState += " with uncommitted changes" }
}
else { $caravanState = $CaravanGrammar }

Write-Step "Fetching the grammars"
Copy-Item $CaravanGrammar grammars\caravan.json
$extensionVersionUsed = Get-MarketplaceGrammar EffortlessMetrics perl-lsp-rs $ExtensionVersion perl-lsp-rs
$jeffVersionUsed = Get-MarketplaceGrammar jeff-hykin better-perl-syntax $JeffVersion jeff
$treeSitterTag = if ($TreeSitterVersion -ne "latest") { "v$TreeSitterVersion" }
    else { gh release view --repo tree-sitter-perl/tree-sitter-perl --json tagName --jq .tagName }
gh release download $treeSitterTag --repo tree-sitter-perl/tree-sitter-perl --pattern tree-sitter-perl.wasm --dir grammars --clobber
foreach ($query in @{ highlights = "tree-sitter-perl.scm"; injections = "tree-sitter-perl.injections.scm" }.GetEnumerator()) {
    gh api "repos/tree-sitter-perl/tree-sitter-perl/contents/queries/$($query.Key).scm?ref=$treeSitterTag" -H "Accept: application/vnd.github.raw" |
        Set-Content "grammars\$($query.Value)"
}

Write-Step "Fetching the perllsp server"
$releaseArgs = @("release", "download") + $(if ($ServerVersion -ne "latest") { "v$ServerVersion" }) +
    @("--repo", "EffortlessMetrics/perl-lsp", "--pattern", "perllsp-*-x86_64-pc-windows-msvc.zip", "--pattern", "SHA256SUMS", "--dir", "dl", "--clobber")
gh @releaseArgs
$serverZip = Get-Item dl\perllsp-*-x86_64-pc-windows-msvc.zip | Sort-Object LastWriteTime | Select-Object -Last 1
$expected = (Select-String -Path dl\SHA256SUMS -SimpleMatch $serverZip.Name).Line -split "\s+" | Select-Object -First 1
if ((Get-FileHash $serverZip).Hash -ne $expected) { throw "The checksum of $($serverZip.Name) doesn't match SHA256SUMS." }
Expand-Archive $serverZip dl -Force
$server = Get-ChildItem dl -Recurse -Filter perllsp.exe | Select-Object -First 1
$serverVersionUsed = $serverZip.Name -replace '^perllsp-(.*)-x86_64-pc-windows-msvc\.zip$', '$1'

Write-Step "Asking perl what it reads in each file, and making the masks"
& C:\Users\Mithaldu\.claude\bin\cyg-claude.ps1 "bash `"`$(cygpath -u '$PSScriptRoot')/make-masks.sh`" `"`$(cygpath -u '$TokenPerl')`" `"`$(cygpath -u '$Perl5Checkout')`""
"Files by what their mask comes from (ok: perl alone):"
Get-Content masks.txt | Group-Object { ($_ -split "`t")[0] } -NoElement | Sort-Object Count -Descending | ForEach-Object { "{0,7:n0} {1}" -f $_.Count, $_.Name }

Write-Step "Collecting the semantic tokens"
node semantic-tokens.js $server.FullName

Write-Step "Comparing with perl"
node compare-with-masks.js grammars\caravan.json > out-caravan.txt
node compare-with-masks.js grammars\jeff.json > out-jeff.txt
node compare-with-masks.js grammars\tree-sitter-perl.wasm > out-tree-sitter-perl.txt
node compare-with-masks.js grammars\perl-lsp-rs.json > out-perl-lsp-rs.txt
$env:SEMTOK = "semtok"
node compare-with-masks.js grammars\perl-lsp-rs.json > out-perl-lsp-rs+sem.txt
$env:CLIP = "1"
node compare-with-masks.js grammars\perl-lsp-rs.json > out-perl-lsp-rs+sem-clipped.txt
Remove-Item Env:\SEMTOK, Env:\CLIP

# Time one grammar after the other, with nothing else running, because parallel runs would slow each other down.
$textMateGrammars = "grammars\perl-lsp-rs.json", "grammars\jeff.json", "grammars\caravan.json"
Write-Step "Timing the JavaScript tokenizer"
node time-engines.js js $TimingRounds @textMateGrammars | Tee-Object time-js.txt
Write-Step "Timing the WebAssembly tokenizer"
node time-engines.js wasm $TimingRounds @textMateGrammars | Tee-Object time-wasm.txt
Write-Step "Timing tree-sitter"
node time-engines.js tree-sitter $TimingRounds grammars\tree-sitter-perl.wasm | Tee-Object time-tree-sitter.txt

"`nCaravan $caravanState, perl-lsp-rs extension $extensionVersionUsed, server $serverVersionUsed, Better Perl Syntax $jeffVersionUsed, tree-sitter-perl $treeSitterTag, Cygwin's perl 5.32.1, {0:n0} s" -f ((Get-Date) - $started).TotalSeconds
foreach ($name in "caravan", "jeff", "perl-lsp-rs") {
    Select-String -Path "out-$name.txt" -Pattern '^#(changed|skipped)\s+(\d+)' | ForEach-Object { "$name`: $($_.Matches[0].Groups[2].Value) files $($_.Matches[0].Groups[1].Value)" }
}
""
node summarize.js --table perl-lsp-rs perl-lsp-rs+sem perl-lsp-rs+sem-clipped tree-sitter-perl jeff caravan
