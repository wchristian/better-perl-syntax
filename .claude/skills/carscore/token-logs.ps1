# Runs the perl from build-token-perl.sh with -c over a list of Perl files, one process per logical CPU, and keeps for
# each file its token log as <out folder>\<name>.log and what perl printed as <name>.status, where <name> is the MD5 of
# the file's path. perl-masks.pl turns them into masks. A rerun skips files older than their log, unless perl is newer.
# Compiling a file runs its BEGIN blocks and loads its modules, so only use it on code you'd run anyway.
# It sets SEM_FAILCRITICALERRORS, SEM_NOGPFAULTERRORBOX and SEM_NOOPENFILEERRORBOX first, which the perl processes
# inherit, so that a DLL that fails to load or a crash can't open a dialog box on the desktop.
# Usage, from cyg-claude.ps1, so that perl gets Cygwin's environment:
#   pwsh -NoProfile -File token-logs.ps1 <perl.exe> <list of files, one Cygwin path per line> <out folder> [-StandIns]
# With -StandIns, StandIns.pm gives the files empty stand-ins for the modules they lack. When perl then asks whether subs
# should be predeclared, it runs again with these subs, up to 5 times.
param([string] $Perl, [string] $List, [string] $Out, [switch] $StandIns)
Add-Type -Namespace TokenLogs -Name Native -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetErrorMode(uint mode);'
[void][TokenLogs.Native]::SetErrorMode(0x8003)
function ConvertTo-CygwinPath($path) { (Resolve-Path $path).Path -replace "\\", "/" -replace "^(\w):", { "/cygdrive/" + $_.Groups[1].Value.ToLower() } }
function ConvertTo-WindowsPath($path) { $path -replace "^/cygdrive/(\w)/", '$1:/' -replace "^/usr/lib/", "C:/Cygwin/lib/" -replace "^/(usr|home)/", 'C:/Cygwin/$1/' }

$Perl = (Resolve-Path $Perl).Path
New-Item -ItemType Directory -Force $Out, (Join-Path $Out "_cwd") | Out-Null
$Out = (Resolve-Path $Out).Path
$cygwinOut = ConvertTo-CygwinPath $Out
$standInArguments = @(if ($StandIns) { "-I$(ConvertTo-CygwinPath $PSScriptRoot)", "-MStandIns" })
$built = (@(Get-ChildItem (Split-Path $Perl) -Filter *.dll) + @(if ($StandIns) { Get-Item "$PSScriptRoot\StandIns.pm" }) |
    Sort-Object LastWriteTime | Select-Object -Last 1).LastWriteTime
$todo = @(Get-Content $List | Where-Object { $_ } | ForEach-Object {
    $name = [Convert]::ToHexString([Security.Cryptography.MD5]::HashData([Text.Encoding]::UTF8.GetBytes($_))).ToLower()
    $source = Get-Item -LiteralPath (ConvertTo-WindowsPath $_) -ErrorAction Ignore
    $status = Get-Item -LiteralPath "$Out\$name.status" -ErrorAction Ignore
    if ($source -and -not ($status -and $status.LastWriteTime -gt $source.LastWriteTime -and $status.LastWriteTime -gt $built)) { [pscustomobject]@{ File = $_; Name = $name } }
})
$finished = [Collections.Concurrent.ConcurrentQueue[int]]::new()
$started = Get-Date
"{0:n0} files to compile" -f $todo.Count
$todo | ForEach-Object -ThrottleLimit ([Environment]::ProcessorCount) -Parallel {
    $name = $_.Name
    $info = [Diagnostics.ProcessStartInfo]::new($using:Perl)
    # PPI's tests load modules from its own folders.
    $ppi = $_.File -match "^(/cygdrive/.*/PPI)/"
    foreach ($argument in $using:standInArguments + @(if ($ppi) { "-Ilib", "-It/lib" }) + "-c" + $_.File) { $info.ArgumentList.Add($argument) }
    $info.WorkingDirectory = if ($ppi) { $Matches[1] -replace "^/cygdrive/(\w)/", '$1:/' } else { "$using:Out\_cwd" }
    $info.Environment["PERL_TOKEN_LOG"] = "$using:cygwinOut/$name.log"
    $info.RedirectStandardOutput = $info.RedirectStandardError = $info.RedirectStandardInput = $true
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $subs = @()
    foreach ($try in 1..6) {
        Remove-Item -LiteralPath "$using:Out\$name.log" -ErrorAction Ignore
        $info.Environment["STAND_IN_SUBS"] = $subs -join " "
        $process = [Diagnostics.Process]::Start($info)
        $process.StandardInput.Close()
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $status = if ($process.WaitForExit(60000)) { "exit $($process.ExitCode)" } else { $process.Kill($true); "timeout" }
        $missing = @([regex]::Matches($stderr.Result, "Do you need to predeclare ([\w:]+)\?") | ForEach-Object { $_.Groups[1].Value } |
            Where-Object { $_ -notin $subs } | Select-Object -Unique)
        if (-not $using:StandIns -or -not $missing) { break }
        $subs += $missing
    }
    Set-Content -LiteralPath "$using:Out\$name.status" -Value "$status`n$($stderr.Result)"
    $queue = $using:finished
    $queue.Enqueue(1)
    $done = $queue.Count
    if ($done % 500 -eq 0) {
        $left = ((Get-Date) - $using:started).TotalSeconds / $done * ($using:todo.Count - $done)
        "{0:n0} of {1:n0} files, about {2:n0} min left, done around {3:HH:mm}" -f $done, $using:todo.Count, [Math]::Ceiling($left / 60), (Get-Date).AddSeconds($left)
    }
}
"{0:n0} s" -f ((Get-Date) - $started).TotalSeconds
