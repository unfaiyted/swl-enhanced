# The one line for PowerShell, against a server on this computer that stands in for GitHub: new, again, update, back, remove, and everything that can go wrong. Runs in the PowerShell that starts it (5.1 is what counts).
# usage: online.ps1 -Zip <swl-enhanced-x.zip> -Made <build/release-test, made by linux.sh>       With PowerShell 7 also on Linux
param([Parameter(Mandatory = $true)][string]$Zip, [Parameter(Mandatory = $true)][string]$Made)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$Zip = (Resolve-Path -LiteralPath $Zip).ProviderPath
$Made = (Resolve-Path -LiteralPath $Made).ProviderPath
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$windows = [IO.Path]::DirectorySeparatorChar -eq '\'
$shell = (Get-Process -Id $PID).Path
$python = @(Get-Command python3, python -CommandType Application -ErrorAction SilentlyContinue)[0].Source
$top = Join-Path $(if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } else { [IO.Path]::GetTempPath() }) ( # GitHub's folder for temporary files has a short name (RUNNER~1), which programs report as the long one
    'swl-test-' + [Guid]::NewGuid().ToString('N'))
$script:bad = 0
$script:out = @()
Write-Host "PowerShell $($PSVersionTable.PSVersion), execution policy $(Get-ExecutionPolicy)"

function Ok([string]$what, $got, $want) {
    if ("$got" -ceq "$want") { Write-Host "ok   $what"; return }
    $script:bad = 1
    Write-Host "FAIL $what"
    Compare-Object @("$got" -split "`n") @("$want" -split "`n") | Select-Object -First 8 | ForEach-Object { Write-Host "     $($_.SideIndicator) $($_.InputObject)" }
    Write-Host ($script:out -join "`n")
}
function Said([string]$words) { return [bool](($script:out -join "`n") -match $words) }
function Get-State([string]$dir) {
    $all = @(Get-ChildItem -LiteralPath $dir -Recurse -Force | ForEach-Object { $_.FullName.Substring($dir.Length) + ' ' + $(if ($_.PSIsContainer) { 'folder' } else { (Get-FileHash -LiteralPath $_.FullName).Hash }) })
    return ($all | Sort-Object) -join "`n"
}
# A line as somebody types it, in a window of its own, with nobody at the keyboard. No double quotes in it: Windows PowerShell loses them on the way to another program
function Enter-Line([string]$line) {
    $ErrorActionPreference = 'Continue'
    $script:out = @('' | & $shell -NoProfile -Command "Set-Location -LiteralPath '$work'; $line; exit `$LASTEXITCODE" 2>&1 | ForEach-Object { "$_" })
    return $LASTEXITCODE
}
function With([string]$more) { return "& ([scriptblock]::Create((irm $url/install.ps1))) $more" }
function Publish([string]$version, [string]$word) { & $python -I (Join-Path $PSScriptRoot 'again.py') $Zip $version $at $word; if ($LASTEXITCODE) { throw 'again.py' } }
function Read-Game([string]$name) { return [IO.File]::ReadAllText((Join-Path $game $name)) }
function Get-Left { return @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter 'swlpad-*').Count }

$server = $null
$player = $null
try {
    $at = Join-Path $top 'at'
    $work = Join-Path $top 'here'
    foreach ($d in $at, $work) { [void][IO.Directory]::CreateDirectory($d) }
    $game = [IO.Path]::Combine($top, 'Steam library [2] & ' + [char]0xFC, 'Secret World Legends')
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $game))
    Copy-Item -LiteralPath (Join-Path $Made 'game') -Destination $game -Recurse
    [IO.File]::Copy((Join-Path $root 'install.ps1'), (Join-Path $at 'install.ps1'))
    $log = Join-Path $top 'log.txt'
    $server = Start-Process -FilePath $python -ArgumentList '-I', "`"$(Join-Path $PSScriptRoot 'server.py')`"", "`"$at`"", "`"$log`"" -PassThru -NoNewWindow
    for ($i = 0; $i -lt 100 -and -not (Test-Path -LiteralPath $log); $i++) { Start-Sleep -Milliseconds 100 }
    Start-Sleep -Milliseconds 300
    $url = "http://127.0.0.1:$(@(Get-Content -LiteralPath $log)[0])"
    $env:SWL_SOURCE = $url
    $env:SWL_DIR = $game
    $line = "irm $url/install.ps1 | iex"
    $before = Get-State $game
    $left = Get-Left

    # the order of versions, the same list as for the launcher's part
    $tree = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'install.ps1'), [ref]$null, [ref]$null)
    foreach ($f in $tree.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and @('Compare-Version', 'Test-Version') -contains $n.Name }, $true)) { . ([scriptblock]::Create($f.Extent.Text)) }
    $v = @(Get-Content -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) 'versions.txt'))
    $wrong = @(for ($i = 0; $i -lt $v.Count; $i++) { if (-not (Test-Version $v[$i])) { $v[$i] }; for ($j = 0; $j -lt $v.Count; $j++) { if ([Math]::Sign((Compare-Version $v[$i] $v[$j])) -ne [Math]::Sign($i - $j)) { "$($v[$i]) against $($v[$j])" } } })
    Ok 'versions are ordered as in the launcher' ($wrong -join ', ') ''

    Ok 'nothing published: ends' (Enter-Line $line) 1
    Ok 'and says so' (Said 'There is no finished version yet') $true
    Ok 'also with -Pre' (Enter-Line (With '-Pre')) 1
    Publish '0.0.1-pre.1' 'one'
    Ok 'only a test version: the short line does not take it' (Enter-Line $line) 1
    Ok 'and shows the line that does' (Said 'install\.ps1\)\)\) -Pre') $true
    Ok 'nothing was changed' (Get-State $game) $before

    Ok 'with -Pre it is installed' (Enter-Line (With '-Pre')) 0
    Write-Host ($script:out -join "`n")
    Ok 'the version stands beside the DLLs' (Read-Game 'swlpad.version').Trim() '0.0.1-pre.1'
    Ok 'test versions are remembered' ([regex]::Matches((Read-Game 'swlpad.ini'), '(?m)^TestVersions=1').Count) 1
    Ok 'the question in the game is still open' ([bool]((Read-Game 'swlpad.ini') -match '(?m)^Setup=1')) $true
    $with = Get-State $game
    Ok 'the same line again' (Enter-Line $line) 0
    Ok 'says that it is the newest' (Said 'Nothing to do') $true
    Ok 'and touches nothing' (Get-State $game) $with

    # settings and what the mod has collected
    [IO.File]::WriteAllText((Join-Path $game 'swlpad.ini'), (Read-Game 'swlpad.ini').Replace('Setup=1', 'Setup=0') + "; mine`n")
    foreach ($f in 'swlpad/addons/status/addon.ini', 'swlpad/addons/perf/shaders.bin', 'swlpad/addons/perf/saved.ini') { [IO.File]::AppendAllText((Join-Path $game $f), "; mine`n") }
    $kept = @('swlpad.ini', 'swlpad/addons/status/addon.ini', 'swlpad/addons/perf/shaders.bin', 'swlpad/addons/perf/saved.ini')
    $sums = @($kept | ForEach-Object { (Get-FileHash -LiteralPath (Join-Path $game $_)).Hash }) -join ' '
    Publish '0.0.1-pre.2' 'two'
    Ok 'a newer test version: the short line takes it' (Enter-Line $line) 0
    Ok 'it is there' "$((Read-Game 'swlpad.version').Trim()) $((Read-Game 'swlpad_core.dll').EndsWith('two'))" '0.0.1-pre.2 True'
    Ok 'settings, configurations and shaders are as before' (@($kept | ForEach-Object { (Get-FileHash -LiteralPath (Join-Path $game $_)).Hash }) -join ' ') $sums
    Publish '0.0.1' 'done'
    Ok 'the finished one is newer than its test versions' (Enter-Line $line) 0
    Ok 'and there' (Read-Game 'swlpad.version').Trim() '0.0.1'
    Publish '0.0.2-pre.1' 'next'
    Ok '-Stable: no more test versions' (Enter-Line (With '-Stable')) 0
    Ok 'is remembered, too' "$((Read-Game 'swlpad.version').Trim()) $((Read-Game 'swlpad.ini') -match '(?m)^TestVersions=0')" '0.0.1 True'
    Ok 'nothing for the short line now' (Enter-Line $line) 0
    Ok 'still that' (Read-Game 'swlpad.version').Trim() '0.0.1'
    Ok 'back to a version by its number' (Enter-Line (With '-Version 0.0.1-pre.1')) 0
    Ok 'is there, with its files' "$((Read-Game 'swlpad.version').Trim()) $((Read-Game 'swlpad_core.dll').EndsWith('one'))" '0.0.1-pre.1 True'
    Ok 'a number that does not exist' (Enter-Line (With '-Version 7.0.0')) 1
    Ok 'and one that is none' (Enter-Line (With "-Version '../x'")) 1

    # a file is gone, as after a virus scanner: the same version is put there again
    Ok 'forward to 0.0.1' (Enter-Line $line) 0
    [IO.File]::Delete((Join-Path $game 'swlpad_launcher.dll'))
    Ok 'a part is missing: installed again' (Enter-Line $line) 0
    Ok 'and there again' (Test-Path -LiteralPath (Join-Path $game 'swlpad_launcher.dll')) $true

    # copying fails half way: a folder is where the new core has to go for a moment. Another file, already copied by then, comes back too
    Publish '0.0.3' 'three'
    $block = Join-Path $game 'swlpad_core.dll.new'
    [void][IO.Directory]::CreateDirectory($block)
    [IO.File]::WriteAllText((Join-Path $game 'swlpad/addons/status/options.ini'), 'an older one')
    $with = Get-State $game
    Ok 'copying fails half way: ends' (Enter-Line $line) 1
    Ok 'after it had begun, and says that all was put back' "$(Said 'installed: options.ini') $(Said 'everything was put back as it was')" 'True True'
    Ok 'which is so' (Get-State $game) $with
    [IO.Directory]::Delete($block)

    # what can go wrong
    $with = Get-State $game
    $sum = Join-Path $at '0.0.3/SHA256SUMS'
    $right = [IO.File]::ReadAllText($sum)
    [IO.File]::WriteAllText($sum, ('0' * 64) + $right.Substring(64))
    Ok 'a wrong checksum: refused' (Enter-Line $line) 1
    Ok 'and says so' (Said 'its checksum is wrong') $true
    [IO.File]::WriteAllText($sum, $right)
    [IO.File]::WriteAllText((Join-Path $at 'busy'), '')
    Ok 'GitHub refuses: ends' (Enter-Line $line) 1
    [IO.File]::Delete((Join-Path $at 'busy'))
    $env:SWL_SOURCE = 'http://127.0.0.1:9'
    Ok 'no network: ends' (Enter-Line $line) 1
    Ok 'and says so' (Said 'could not be reached') $true
    $env:SWL_SOURCE = $url
    $program = Join-Path $game 'ClientPatcher.exe'
    if ($windows) { # cmd.exe under that name, waiting for something to be typed
        [IO.File]::Copy((Join-Path $env:windir 'System32\cmd.exe'), $program)
        $i = New-Object System.Diagnostics.ProcessStartInfo
        $i.FileName = $program
        $i.Arguments = '/d /q /k'
        $i.UseShellExecute = $false
        $i.RedirectStandardInput = $true
        $i.RedirectStandardOutput = $true
        $player = [System.Diagnostics.Process]::Start($i)
    }
    else { [IO.File]::Copy('/bin/sleep', $program); & chmod +x $program; $player = Start-Process -FilePath $program -ArgumentList '600' -PassThru }
    Start-Sleep -Milliseconds 500
    Ok 'the launcher is running: ends' (Enter-Line $line) 1
    Ok 'says what to do' (Said 'Close the game, its launcher') $true
    Ok 'removing, too' (Enter-Line (With '-Remove')) 1
    Ok 'and the launcher still runs' $player.HasExited $false
    $player.Kill()
    $player.WaitForExit()
    $player = $null
    Start-Sleep -Milliseconds 300
    [IO.File]::Delete($program)
    Ok 'in all that nothing was changed' (Get-State $game) $with
    Ok 'where only simple scripts are allowed: ends' (Enter-Line ('$x = irm ' + $url + '/install.ps1; $ExecutionContext.SessionState.LanguageMode = ''ConstrainedLanguage''; iex $x')) 1
    Ok 'and says so' (Said 'only simple scripts') $true

    # the window it was typed into
    Ok 'the window stays as it was' (Enter-Line ($line + '; Write-Output (''still here, '' + $ErrorActionPreference + '', '' + $nothing.at.all)')) 0
    Ok 'open, and without our strictness' (Said 'still here, Continue, $') $true
    Ok 'took the new one meanwhile' (Read-Game 'swlpad.version').Trim() '0.0.3'
    Ok 'a report, into the folder one is in' (Enter-Line (With '-Report -Quiet')) 0
    [IO.File]::WriteAllText((Join-Path $game 'swlpad.log'), "== run 270101-194136-07, game, version 0.1.0-pre.12, 2027-01-01 13:41:36, UTC-06:00, Windows 10.0.22631, up 47.2 days`r`n12:00:00.000 swlpad loaded in X`r`n12:00:00.100 [perf] mark Kiesweg seven`r`n12:00:00.200 config: ignoring Kiesweg`r`n12:00:00.300 addon looks: title=Kiesweg`r`n12:00:00.400 swlpad loaded in D:\Kiesweg 7\other place\swlpad.ini`r`n12:00:00.500 [perf] mark 12`r`n== run Kiesweg`r`n12:00:01.000 [chat] Somebody: private words`r`n12:00:02.000 login: for name=Somebody`r`n")
    [IO.File]::WriteAllText((Join-Path $game 'swlpad_launcher.log'), "12:00:00.000 ready`r`n12:00:00.100 the launcher's window is there`r`n")
    [void][IO.Directory]::CreateDirectory((Join-Path $game 'swlpad/logs')); [void][IO.Directory]::CreateDirectory((Join-Path $game 'Data/Gui/Custom/Kiesweg')); [IO.File]::WriteAllText((Join-Path $game 'Data/Gui/Custom/Kiesweg/Kiesweg.swf'), 'x')
    [IO.File]::WriteAllText((Join-Path $game 'swlpad/logs/launcher-1.log'), "== run 270101-194136-07, launcher, version 0.1.0-pre.12, 2027-01-01 13:41:36, UTC-06:00, Windows 10.0.22631, up 47.2 days`r`n12:00:00.000 the launcher is as expected`r`n")
    [IO.File]::WriteAllText((Join-Path $game 'Patcher.log'), "[2027-01-01 13:41:36 #1] [ID:0] [Patcher] : FileTree initialized, private words`r`n[2027-01-01 13:41:36 #1] [ID:0] [Patcher] fine`r`n[x] [Patcher/Auth] private words`r`n")
    $theirs = [IO.File]::ReadAllBytes((Join-Path $game 'ClientLog.txt'))
    [IO.File]::WriteAllText((Join-Path $game 'ClientLog.txt'), "[2027-01-01 19:41:36Z #1] [ID:0] WARNING: Scaleform.SwlPad - started, potion icon true`r`n[2027-01-01 19:41:36Z #1] [ID:0] WARNING: Scaleform.SwlPad - data 7 name=Somebody`r`n[2027-01-01 19:41:36Z #1] [ID:0] WARNING: Scaleform.SwlPad - typed private words`r`n")
    $desk = [Environment]::GetFolderPath('Desktop'); if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { $desk = $work }
    $had = @(Get-ChildItem -LiteralPath $desk -Filter 'swl-report-*.zip' | ForEach-Object { $_.FullName })
    Ok 'all logs as one zip' (Enter-Line (With '-Logs -Quiet')) 0
    $zips = @(Get-ChildItem -LiteralPath $desk -Filter 'swl-report-*.zip' | Where-Object { $had -notcontains $_.FullName })
    Ok 'it lies on the desktop' $zips.Count 1
    if ($zips.Count) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $open = Join-Path $top 'logs'; [IO.Compression.ZipFile]::ExtractToDirectory($zips[0].FullName, $open)
        $in = @(Get-ChildItem -LiteralPath $open)[0].FullName; $all = (Get-ChildItem -LiteralPath $in -File -Recurse | Where-Object { $_.Extension -ne '.box' } | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) -join "`n"
        Ok 'with the report, our logs, the settings and the files' (@('report.txt', 'logs/0.log', 'logs/launcher-0.log', 'launcher.txt', 'client.txt', 'settings/swlpad.ini' | Where-Object { -not (Test-Path -LiteralPath (Join-Path $in $_)) }) -join ' ') ''
        Ok 'what is about the program is in it' ($all -match 'swlpad loaded in X' -and $all -match 'launcher: the list of the game''s files is there' -and $all -notmatch 'fine') 'True'
        Ok 'what our windows say in the log of the game is in it, too' ($all -match 'ui: started, potion icon true') 'True'
        Ok 'nor what a player has written, nor folders' ($all -match 'Kiesweg') 'False'
        Ok 'but that there was something, and a number' ($all -match '\[perf\] mark <text>' -and $all -match '\[perf\] mark 12' -and $all -match 'loaded in <folder>/swlpad\.ini') 'True'
        Ok 'the first line of our log' ($all -match '(?m)^\W?== run 270101-194136-07, game, .+up 47\.2 days') 'True'
        Ok 'the start of the launcher before' ([IO.File]::ReadAllText((Join-Path $in 'logs/launcher-1.log')) -match 'launcher, version .+\s+12:00:00\.000 the launcher is as expected') 'True'
        Ok 'chat, names and accounts are not' ($all -match 'private words|Somebody') 'False'
        if ($windows) { Ok 'the screen is in it' ($all -match 'scaling: ') 'True' }
        Remove-Item -LiteralPath $zips[0].FullName
    }
    foreach ($n in 'swlpad.log', 'swlpad_launcher.log', 'Patcher.log') { Remove-Item -LiteralPath (Join-Path $game $n) }
    [IO.File]::WriteAllBytes((Join-Path $game 'ClientLog.txt'), $theirs)
    foreach ($d in 'swlpad/logs', 'Data/Gui/Custom/Kiesweg') { Remove-Item -LiteralPath (Join-Path $game $d) -Recurse }
    Ok 'with the version' ([IO.File]::ReadAllText((Join-Path $work 'swlpad-report.txt')).Contains('installed: 0.0.3')) $true

    # looked at first, then run as a file
    [IO.File]::Copy((Join-Path $root 'install.ps1'), (Join-Path $work 'install.ps1'))
    if ($windows) { $env:PSExecutionPolicyPreference = 'RemoteSigned' }
    Ok 'saved and run as a file' (Enter-Line '.\install.ps1 -Quiet') 0
    Ok 'it does the same' (Said 'Nothing to do') $true
    if ($windows) {
        $env:PSExecutionPolicyPreference = 'Restricted'
        Ok 'where Windows runs no script files, that is so' (Enter-Line 'try { .\install.ps1 -Quiet } catch { }; $global:LASTEXITCODE = 5') 5
        Ok 'and nothing of it ran' (Said 'installed: version') $false
        Ok 'the line is no file, and works' (Enter-Line (With '-Version 0.0.2-pre.1')) 0
        Ok 'to the end' (Read-Game 'swlpad.version').Trim() '0.0.2-pre.1'
        [Environment]::SetEnvironmentVariable('PSExecutionPolicyPreference', $null)
    }

    # one window for all of it: PowerShell keeps what it has compiled until the window is closed
    Ok 'installed, removed and installed in one window' (Enter-Line ((With '-Version 0.0.2-pre.1') + '; ' + (With '-Remove') + '; Write-Output (''then '' + (Test-Path -LiteralPath $env:SWL_DIR/swlpad_core.dll)); ' + (With '-Version 0.0.1') + '; ' + $line)) 0
    Ok 'each of them did what it says' "$(Said 'Version 0\.0\.2-pre\.1 is installed') $(Said 'then False') $(Said 'Version 0\.0\.1 is installed') $(Said 'Version 0\.0\.3 is installed') $((Read-Game 'swlpad.version').Trim())" 'True True True True 0.0.3'

    $env:SWL_SOURCE = 'http://127.0.0.1:9'
    [IO.File]::WriteAllText((Join-Path $game 'swlpad.log'), ('a' * 400000))
    Ok 'removes by one line, without a network' (Enter-Line (With '-Remove')) 0
    Ok 'the log of the last start stays, cut' ((Get-Item -LiteralPath (Join-Path $game 'swlpad/logs/0.log')).Length) (260KB + 7)
    Ok 'and it says so' (Said 'still there') $true
    Ok 'removes the logs, too' (Enter-Line (With '-Remove -All')) 0
    Ok 'and all is as before' (Get-State $game) $before
    Ok 'no folder of ours is left behind' (Get-Left) $left
    $asked = @(Get-Content -LiteralPath $log | Select-Object -Skip 1 | Where-Object { $_ -match '^/(releases|files)' } | ForEach-Object { ($_ -split ' \| ', 2)[1] } | Select-Object -Unique)
    Ok 'nothing but the name of the mod was sent' ($asked -join '; ') 'swl-enhanced | '
} finally {
    foreach ($p in $player, $server) { if ($p -and -not $p.HasExited) { $p.Kill(); $p.WaitForExit() } }
    Remove-Item -LiteralPath $top -Recurse -Force -ErrorAction SilentlyContinue
}
if ($script:bad) { Write-Host 'FAILED'; exit 1 }
Write-Host 'PASS one line'
exit 0
