# What only real Windows can show of "Report a problem": a program that ends in every bad way, what our loader notes about it, what Windows itself notes, and that nothing private is in the report.
# usage: report.ps1 -Package <unpacked package> -Crash <build/test/crashgame.exe>      only on GitHub's Windows: it leaves entries in Windows' own records, and the report goes on the desktop
param([Parameter(Mandatory = $true)][string]$Package, [Parameter(Mandatory = $true)][string]$Crash)
$ErrorActionPreference = 'Stop'
$top = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-report-' + [Guid]::NewGuid().ToString('N')); $script:bad = 0
function Ok([string]$what, [bool]$is) { if ($is) { Write-Host "ok   $what" } else { $script:bad = 1; Write-Host "FAIL $what" } }
function Text([string]$f) { if (Test-Path -LiteralPath $f) { return [IO.File]::ReadAllText($f) } return '' }
function Run([string]$how) { # one start of the stand-in; the note about it, its box, and how it ended
    $p = Start-Process -FilePath (Join-Path $top 'SecretWorldLegendsDX11.exe') -ArgumentList $how -WorkingDirectory $top -PassThru -RedirectStandardOutput (Join-Path $top 'out.txt') -RedirectStandardError (Join-Path $top 'err.txt')
    $null = $p.Handle; if (-not $p.WaitForExit(40000)) { $p.Kill(); $p.WaitForExit(); Write-Host "     $how had to be stopped" }
    $box = [IO.File]::ReadAllBytes((Join-Path $top 'swlpad\logs\0.box'))
    return @{ Note = (Text (Join-Path $top 'swlpad\logs\0.crash.txt')); End = [BitConverter]::ToUInt32($box, 44); Code = $p.ExitCode }
}
try {
    [void][IO.Directory]::CreateDirectory((Join-Path $top 'swlpad')); Copy-Item -LiteralPath $Crash -Destination (Join-Path $top 'SecretWorldLegendsDX11.exe')
    Copy-Item -LiteralPath (Join-Path $Package 'mod/faultrep.dll') -Destination $top; Copy-Item -LiteralPath (Join-Path $Package 'mod/swlpad_update.exe') -Destination (Join-Path $top 'swlpad')
    $r = Run 'fine'; Ok 'a normal end is one' ($r.End -eq 1 -and -not $r.Note)
    foreach ($how in 'null', 'thread', 'loader', 'call', 'begin', 'custom') { $r = Run $how; Ok "${how}: a whole note, marked as a crash" ($r.End -eq 2 -and $r.Note -match 'that is all of it'); if ($how -eq 'null') { Write-Host $r.Note } }
    $r = Run 'heap'; Ok 'heap: a note' ($r.End -eq 2 -and $r.Note -match '(?m)^at ')
    $r = Run 'abort'; Ok 'abort: the program ended itself' ($r.End -eq 3 -and $r.Note -match 'ended itself')
    $r = Run 'stack'; Write-Host "     a stack that has run out: end $($r.End), exit code $($r.Code), note of $($r.Note.Length) letters"
    Ok 'a stack that has run out: it is not taken for a normal end' ($r.End -ne 1); Write-Host $r.Note
    [IO.File]::WriteAllText((Join-Path $top 'swlpad\logs\1.log'), "12:00:00.000 [chat] Somebody: private words`r`n")
    $p = Start-Process -FilePath (Join-Path $top 'swlpad\swlpad_update.exe') -ArgumentList 'report game' -WorkingDirectory $top -PassThru; $null = $p.Handle; if (-not $p.WaitForExit(90000)) { $p.Kill() }
    $made = @((Text (Join-Path $top 'swlpad\reports\made.txt')) -split "\r?\n"); Ok 'the report is made' ($p.ExitCode -eq 0 -and $made[0] -and (Test-Path -LiteralPath $made[0]))
    Ok 'it lies on the desktop' ((Split-Path $made[0]) -eq [Environment]::GetFolderPath('Desktop'))
    $all = (Get-ChildItem -LiteralPath (Join-Path $top 'swlpad\reports\last') -Recurse -File | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n"
    foreach ($w in $env:USERNAME, $env:COMPUTERNAME, $env:USERPROFILE, 'private words') { Ok "not in it: the $(if ($w -eq 'private words') { 'chat' } else { 'name or folder' })" ($all.IndexOf($w, [StringComparison]::OrdinalIgnoreCase) -lt 0) }
    Write-Host (Text (Join-Path $top 'swlpad\reports\last\report.txt')); if ($made[0]) { Remove-Item -LiteralPath $made[0] }
} finally { Remove-Item -LiteralPath $top -Recurse -Force -ErrorAction SilentlyContinue }
exit $script:bad
