# Our DLLs on real Windows, with a stand-in for the game: does a program that imports faultrep.dll get ours from its own folder, or the one Windows has in SysWOW64? Do the core and Perf start in it, the way they are after an
# installation for mouse and keyboard? And does the switch "consts", which stands in the device of Direct3D, draw the same with Microsoft's own?
# usage: loader.ps1 -Package <unpacked package> -Program <build/test/fakegame.exe> [-Consts <consts.exe>] [-Launcher <fakelauncher.exe> -Part <launcher_standin.dll>]      only on Windows; needs a desktop, so better on GitHub's than on yours
param([Parameter(Mandatory = $true)][string]$Package, [Parameter(Mandatory = $true)][string]$Program, [string]$Consts = '', [string]$Launcher = '', [string]$Part = '')
$ErrorActionPreference = 'Stop'
$top = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-loader-' + [Guid]::NewGuid().ToString('N'))
$script:bad = 0
$script:text = @()
function Say([string]$s) { $script:text += $s; Write-Host $s }
function Ok([string]$what, [bool]$is) { if ($is) { Say "ok   $what" } else { $script:bad = 1; Say "FAIL $what" } }

function Start-Stand([string]$dir, [string]$name, [int]$ms) { # the stand-in under this name, in a folder like the game's; returns its log
    $env:FAKE_MS = "$ms"
    # a 32-bit program shows its 32-bit DLLs only to another one. That one is started first and says when it is ready: a slow Windows once took half a minute to start it, and the stand-in was gone by then. What it saw last stays
    $seen = Join-Path $top 'seen.txt'; $ready = Join-Path $top 'ready.txt'; $number = Join-Path $top 'number.txt'; foreach ($f in $seen, $ready, $number) { [IO.File]::Delete($f) }
    $look = Join-Path $top 'look.ps1'
    [IO.File]::WriteAllText($look, @'
param($ready, $number, $seen)
[IO.File]::WriteAllText($ready, 'x'); for ($i = 0; $i -lt 600 -and -not (Test-Path -LiteralPath $number); $i++) { Start-Sleep -Milliseconds 100 }
Start-Sleep -Milliseconds 200; $id = [int][IO.File]::ReadAllText($number)
for ($i = 0; $i -lt 200; $i++) { $g = Get-Process -Id $id -ErrorAction SilentlyContinue; if (-not $g) { break }
    $n = @($g.Modules | Where-Object { $_.ModuleName -like 'faultrep*' -or $_.ModuleName -like 'swlpad*' } | ForEach-Object { $_.FileName }); if ($n.Count) { [IO.File]::WriteAllLines($seen, [string[]]$n) }
    if ($n -match 'perf|swlpad_launcher_') { break }; Start-Sleep -Milliseconds 300 }
'@)
    $w = Start-Process -FilePath "$env:windir\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" -WindowStyle Hidden -PassThru -ArgumentList "-NoProfile -Command `"& ([scriptblock]::Create([IO.File]::ReadAllText('$look'))) '$ready' '$number' '$seen'`""
    for ($i = 0; $i -lt 1200 -and -not (Test-Path -LiteralPath $ready); $i++) { Start-Sleep -Milliseconds 100 }
    $p = Start-Process -FilePath (Join-Path $dir $name) -WorkingDirectory $dir -PassThru -RedirectStandardOutput (Join-Path $dir 'out.txt') -RedirectStandardError (Join-Path $dir 'err.txt')
    $null = $p.Handle # or the exit code is lost
    [IO.File]::WriteAllText($number, "$($p.Id)")
    if (-not $p.WaitForExit($ms + 30000)) { $p.Kill(); Say 'it had to be stopped' }
    if (-not $w.WaitForExit(30000)) { $w.Kill() }
    $script:loaded = @(if (Test-Path -LiteralPath $seen) { [IO.File]::ReadAllLines($seen) })
    Say "$name ended with $($p.ExitCode), its modules of ours:"
    foreach ($m in $script:loaded) { Say "  $($m.Replace($top, '...'))" }
    $script:pid_ = $p.Id
    $f = Join-Path $dir 'swlpad.log'
    if (Test-Path -LiteralPath $f) { return [IO.File]::ReadAllText($f) }
    return ''
}
function New-Stand([string]$name) {
    $dir = Join-Path $top $name
    [void][IO.Directory]::CreateDirectory((Join-Path $dir 'swlpad\addons'))
    [void][IO.Directory]::CreateDirectory((Join-Path $dir 'Data\Gui\Custom\Flash\SwlPad'))
    foreach ($n in 'SecretWorldLegendsDX11.exe', 'ClientPatcher.exe') { Copy-Item -LiteralPath $Program -Destination (Join-Path $dir $n) }
    foreach ($f in 'faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll') { Copy-Item -LiteralPath (Join-Path $Package "mod/$f") -Destination $dir }
    [IO.File]::WriteAllText((Join-Path $dir 'swlpad.ini'), ([IO.File]::ReadAllText((Join-Path $Package 'mod/swlpad.ini')) -replace '(?m)^Setup=1', 'Setup=0'))
    Copy-Item -LiteralPath (Join-Path $Package 'mod/addons/perf') -Destination (Join-Path $dir 'swlpad\addons') -Recurse
    return $dir
}

try {
    Say "Windows $([Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion)"
    $known = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\KnownDLLs'
    Say "faultrep.dll is on Windows' list of DLLs that always come from its own folder: $(@($known.PSObject.Properties | Where-Object { "$($_.Value)" -eq 'faultrep.dll' }).Count -gt 0)"
    $dir = New-Stand ('Steam (x86) ' + [char]0xFC)
    $log = Start-Stand $dir 'SecretWorldLegendsDX11.exe' 15000
    Ok 'Windows loads our faultrep.dll' ($log -match 'swlpad loaded in')
    Ok 'it knows that this is Windows' ($log -match ' Windows \d+\.\d+')
    Ok 'the core starts' ($log -match 'core: started')
    Ok 'it draws' ($log -match 'Present hooked')
    Ok 'without a controller' ($log -match "the game's own controls: no controller is read")
    Ok 'Perf starts' ($log -match 'addon perf: started')
    Ok 'with its defaults' ($log -match '\[perf\].*\bcores\b')
    Ok 'and does not try what is only for Proton' ($log -notmatch '\bconsts\b')
    Ok 'the DLLs run from the folder of the game' ([bool]($script:loaded -match 'swlpad\\run\\swlpad_perf_'))
    $first = $script:pid_
    Say 'swlpad.log:'
    foreach ($l in ($log -split "\r?\n" | Select-Object -First 90)) { Say "  $($l.Replace($top, '...'))" }

    $null = Start-Stand $dir 'SecretWorldLegendsDX11.exe' 4000
    Ok 'the next start clears away what the last one left' (@(Get-ChildItem -LiteralPath (Join-Path $dir 'swlpad\run') -Filter '*.dll' | Where-Object { $_.Name -match "_$($first)_" }).Count -eq 0)
    [IO.File]::Delete((Join-Path $dir 'swlpad.log'))
    $its = Join-Path $dir 'swlpad_launcher.log'
    Ok 'neither core nor addons start in the launcher' ((Start-Stand $dir 'ClientPatcher.exe' 8000) -eq '')
    Ok 'and the controller stays off there' ([IO.File]::ReadAllText($its) -match 'no controller is read')
    Ok 'its DLL runs from the folder of the game, too' ([bool]($script:loaded -match 'swlpad\\run\\swlpad_launcher_'))
    $ini = Join-Path $dir 'swlpad.ini'
    [IO.File]::WriteAllText($ini, ([IO.File]::ReadAllText($ini) -replace '(?m)^Mode=2', 'Mode=0'))
    $null = Start-Stand $dir 'ClientPatcher.exe' 4000
    Ok 'with a controller it leaves a launcher alone that it does not know' ([IO.File]::ReadAllText($its) -match 'another version')

    # our panel in a stand-in for the launcher, in the middle of the screen as the real one stands, and the computer's own mouse on "Start by itself": does Windows give the click to the window, and is the row above the taskbar?
    if ($Launcher -and $Part) {
        $own = New-Stand 'launcher'
        Copy-Item -LiteralPath $Launcher -Destination (Join-Path $own 'ClientPatcher.exe') -Force
        Copy-Item -LiteralPath $Part -Destination (Join-Path $own 'swlpad_launcher.dll') -Force
        $set = Join-Path $own 'swlpad.ini'
        [IO.File]::WriteAllText($set, ([IO.File]::ReadAllText($set) -replace '(?m)^LauncherNews=0', 'LauncherNews=1')) # or the page with the news is closed first, by a press of ours
        $env:FAKE_MS = '9000'; $env:FAKE_TOP = 'middle'; $env:FAKE_MAP = '1 0 1.025 0'
        $out = Join-Path $own 'out.txt'
        $p = Start-Process -FilePath (Join-Path $own 'ClientPatcher.exe') -WorkingDirectory $own -PassThru -RedirectStandardOutput $out -RedirectStandardError (Join-Path $own 'err.txt')
        $null = $p.Handle
        Start-Sleep -Seconds 4
        [IO.File]::WriteAllText((Join-Path $own 'mouse.new'), 'real 420 655')
        Move-Item -LiteralPath (Join-Path $own 'mouse.new') -Destination (Join-Path $own 'mouse.txt')
        if (-not $p.WaitForExit(40000)) { $p.Kill(); Say 'it had to be stopped' }
        $env:FAKE_TOP = ''; $env:FAKE_MAP = ''
        $said = [IO.File]::ReadAllText($out)
        $notes = [IO.File]::ReadAllText((Join-Path $own 'swlpad_launcher.log'))
        Ok 'our panel is in the launcher' ($said -match 'our panel is there')
        Ok 'its lowest row is on the window and under nothing' ($said -match 'mouse real 420 655, on the window')
        Ok 'a click on "Start by itself" is in the file' ([IO.File]::ReadAllText($set) -match '(?m)^AutoStart=1')
        Ok 'and the launcher hears nothing of it' ($said -notmatch 'told of a press|ADVERT')
        foreach ($l in ($notes -split "\r?\n")) { if ($l) { Say "  $l" } }
    }

    # letters this Windows has no ANSI signs for. Works if the drive keeps short names, which drives other than C: often do not; so this only informs
    $far = New-Stand (-join [char[]](0x0418, 0x0433, 0x0440, 0x044B))
    $log = Start-Stand $far 'SecretWorldLegendsDX11.exe' 6000
    Say "info: in a folder with foreign letters the core starts: $($log -match 'core: started')"

    if ($Consts) {
        $c = Join-Path $top 'consts.txt'
        $p = Start-Process -FilePath (Resolve-Path -LiteralPath $Consts).ProviderPath -PassThru -NoNewWindow -RedirectStandardOutput $c
        $null = $p.Handle
        if (-not $p.WaitForExit(240000)) { $p.Kill() }
        $said = [IO.File]::ReadAllText($c)
        # a question, not a condition: the switch is off on Windows until this has passed and somebody has measured it there
        Say "info: consts with Microsoft's Direct3D: $(if ($said -match '(?m)^PASS') { 'passed' } else { 'NOT passed' })"
        foreach ($l in ($said -split "\r?\n" | Where-Object { $_ -and $_ -notmatch '^ok   (on|off)$' })) { Say "  $l" }
    }
} finally {
    if ($env:GITHUB_STEP_SUMMARY) { [IO.File]::AppendAllText($env:GITHUB_STEP_SUMMARY, "### Our DLLs on Windows`n`n``````text`n$($script:text -join "`n")`n```````n") }
    Remove-Item -LiteralPath $top -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:bad) { Write-Host 'FAIL loader'; exit 1 }
Write-Host 'PASS loader'
exit 0
