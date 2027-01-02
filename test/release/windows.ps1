# The Windows installer of a release against an invented game: install, update, remove, and what it must refuse. Runs in the PowerShell that starts it (5.1 is what counts).
# usage: windows.ps1 -Package <unpacked package> -Made <build/release-test, made by linux.sh>       With PowerShell 7 also on Linux, without the parts that only Windows has.
param([Parameter(Mandatory = $true)][string]$Package, [Parameter(Mandatory = $true)][string]$Made)
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$Package = (Resolve-Path -LiteralPath $Package).ProviderPath
$Made = (Resolve-Path -LiteralPath $Made).ProviderPath
$windows = [IO.Path]::DirectorySeparatorChar -eq '\'
$shell = (Get-Process -Id $PID).Path
$top = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-test-' + [Guid]::NewGuid().ToString('N'))
$script:bad = 0
Write-Host "PowerShell $($PSVersionTable.PSVersion), execution policy $(Get-ExecutionPolicy)"

function Ok([string]$what, $got, $want) {
    if ("$got" -ceq "$want") { Write-Host "ok   $what"; return }
    $script:bad = 1
    Write-Host "FAIL $what"
    Compare-Object @("$got" -split "`n") @("$want" -split "`n") | Select-Object -First 8 | ForEach-Object { Write-Host "     $($_.SideIndicator) $($_.InputObject)" }
    Write-Host ($script:out -join "`n")
}
function Get-State([string]$dir) {
    $dir = (Resolve-Path -LiteralPath $dir).ProviderPath
    $all = @(Get-ChildItem -LiteralPath $dir -Recurse -Force | ForEach-Object { $_.FullName.Substring($dir.Length) + ' ' + $(if ($_.PSIsContainer) { 'folder' } else { (Get-FileHash -LiteralPath $_.FullName).Hash }) })
    return ($all | Sort-Object) -join "`n"
}
function Run([string]$file, [string[]]$more) {
    $ErrorActionPreference = 'Continue'
    $script:out = @(& $shell -NoProfile -File (Join-Path $Package $file) -Quiet @more 2>&1 | ForEach-Object { "$_" })
    return $LASTEXITCODE
}
# A .cmd as a double click starts it, but without anybody at the keyboard
function Run-Cmd([string]$file, [string]$more) {
    $i = New-Object System.Diagnostics.ProcessStartInfo
    $i.FileName = Join-Path $env:windir 'System32\cmd.exe'
    $i.Arguments = "/d /c `"`"$file`" $more`""
    $i.UseShellExecute = $false
    $i.RedirectStandardInput = $true
    $i.RedirectStandardOutput = $true
    $p = [System.Diagnostics.Process]::Start($i)
    $p.StandardInput.Close()
    $script:out = @($p.StandardOutput.ReadToEnd() -split "\r?\n")
    $p.WaitForExit()
    return $p.ExitCode
}
# The installer after a line of PowerShell of its own
function Run-After([string]$first, [string]$more) {
    $ErrorActionPreference = 'Continue'
    $script:out = @(& $shell -NoProfile -Command "$first; & '$((Join-Path $Package 'install.ps1').Replace("'", "''"))' -Quiet $more; exit `$LASTEXITCODE" 2>&1 | ForEach-Object { "$_" })
    return $LASTEXITCODE
}
function Read-Text([string]$name) { return [IO.File]::ReadAllText((Join-Path $game $name)) }

try {
    [void](New-Item -ItemType Directory -Path $top)
    # a name with everything that scripts stumble over
    $library = Join-Path $top ('Steam library [2] ' + [char]0xFC)
    $game = [IO.Path]::Combine($library, 'steamapps', 'common', 'Secret World Legends')
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $game))
    Copy-Item -LiteralPath (Join-Path $Made 'game') -Destination $game -Recurse
    $before = Get-State $game
    $at = @('-Game', $game)
    $ui = Join-Path $game 'Data/Gui/Custom/Flash/SwlPad'
    $core = Join-Path $game 'swlpad_core.dll'
    $keys = Join-Path $game 'Data/Gui/Custom/Hotkeys.xml'

    if ($windows -and $env:GITHUB_ACTIONS) { # writes Steam's entry in the registry, so never on somebody's own computer
        $steam = Join-Path $top 'Steam'
        [void][IO.Directory]::CreateDirectory((Join-Path $steam 'steamapps'))
        $list = "`"libraryfolders`"`n{`n`t`"0`"`n`t{`n`t`t`"path`"`t`t`"" + $steam.Replace('\', '\\') + "`"`n`t}`n`t`"1`"`n`t{`n`t`t`"path`"`t`t`"" + $library.Replace('\', '\\') + "`"`n`t`t`"label`"`t`t`"`"`n`t}`n}`n"
        [IO.File]::WriteAllText((Join-Path $steam 'steamapps/libraryfolders.vdf'), $list)
        [void](New-Item -Path 'HKCU:\Software\Valve\Steam' -Force)
        Set-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -Name SteamPath -Value $steam.Replace('\', '/')
        Ok 'installs, and finds the game through Steam' (Run 'install.ps1' @()) 0
        Remove-Item -Path 'HKCU:\Software\Valve\Steam' -Recurse
    } else { Ok 'installs' (Run 'install.ps1' $at) 0 }
    Write-Host ($script:out -join "`n")
    Ok 'the core is there' (Get-FileHash -LiteralPath $core).Hash (Get-FileHash -LiteralPath (Join-Path $Package 'mod/swlpad_core.dll')).Hash
    Ok 'the keys are what keys.sh makes' (Read-Text 'Data/Gui/Custom/Hotkeys.xml') ([IO.File]::ReadAllText((Join-Path $Made 'Hotkeys.xml')))
    $python = @(Get-Command python3, python -CommandType Application -ErrorAction SilentlyContinue)[0]
    & $python.Source -I (Join-Path $PSScriptRoot 'same.py') (Join-Path $Made 'ui') $ui | Out-Host
    Ok 'fonts, icons and maps are what the Python scripts make' $LASTEXITCODE 0

    [IO.File]::AppendAllText((Join-Path $game 'swlpad.ini'), '; mine')
    [IO.File]::AppendAllText((Join-Path $game 'swlpad/addons/status/addon.ini'), '; mine')
    [IO.File]::WriteAllText($core, 'old')
    $own = Join-Path $game 'swlpad/addons/mine'
    [void][IO.Directory]::CreateDirectory($own)
    [IO.File]::WriteAllText((Join-Path $own 'main.lua'), 'x')
    Ok 'updates' (Run 'install.ps1' $at) 0
    Ok 'settings are kept' ((Read-Text 'swlpad.ini').EndsWith('; mine') -and (Read-Text 'swlpad/addons/status/addon.ini').EndsWith('; mine')) $true
    Ok 'the core is new again' (Get-FileHash -LiteralPath $core).Hash (Get-FileHash -LiteralPath (Join-Path $Package 'mod/swlpad_core.dll')).Hash
    Ok 'only the core was written' (@($script:out | Where-Object { $_ -like 'installed: *' }) -join ',') 'installed: swlpad_core.dll'

    Ok 'the helper is not installed unless asked for' (Test-Path -LiteralPath (Join-Path $game 'swlpad/addons/perf/swlpad_shaders.exe')) $false
    Ok 'with -Helper it is' (Run 'install.ps1' ($at + '-Helper')) 0
    Ok 'and there it is' (Test-Path -LiteralPath (Join-Path $game 'swlpad/addons/perf/swlpad_shaders.exe')) $true

    # a report: what is ours is in it, names and chat are not
    $me = [Environment]::UserName
    [IO.File]::WriteAllText((Join-Path $game 'swlpad.log'), "10:00:00.000 swlpad loaded in C:\Users\Jane Doe\Games\x.exe`r`n10:00:01.000 core: started (built today)`r`n10:00:01.500 [perf] shared by $me and 10.1.2.3`r`n10:00:01.600 [perf] shared by jane.doe@example.org`r`n10:00:02.000 chat: Jane says hello`r`n10:00:03.000 [notes] buy milk`r`n")
    Ok 'writes a report' (Run 'install.ps1' ($at + '-Report')) 0
    $r = [IO.File]::ReadAllText((Join-Path $Package 'swlpad-report.txt'))
    [IO.File]::Delete((Join-Path $Package 'swlpad-report.txt'))
    Ok 'with our lines' ($r.Contains('core: started (built today)') -and $r.Contains('(3 lines of other kinds are left out)') -and $r.Contains('the one of this package')) $true
    Ok 'without names, addresses and chat' ($r -match "Jane|Doe|example|10\.1\.2\.3|milk|shared by $([regex]::Escape($me)) ") $false
    Ok 'every part about us worked' (($r -split '== Crashes')[0] -match 'not known: ') $false

    # what the mod writes while the game runs
    $scripts = Join-Path $game 'Scripts'
    foreach ($d in $scripts, (Join-Path $game 'swlpad/run')) { [void][IO.Directory]::CreateDirectory($d) }
    [IO.File]::WriteAllText((Join-Path $scripts 'pad'), "/setoption SwlPadArgs `"%1`"`n/setoption SwlPadCommand 1`n")
    [IO.File]::WriteAllText((Join-Path $scripts 'perf'), "/option SwlPadArgs `"%1`"`n/option SwlPadCommand 2`n")
    [IO.File]::WriteAllText((Join-Path $scripts 'mine'), '/say hello')
    foreach ($f in 'swlpad/run/swlpad_12_0.dll', 'swlpad/addons/perf/results.csv', 'swlpad/addons/perf/shaders.bin', 'swlpad/addons/perf/addon.ini.bak') { [IO.File]::WriteAllText((Join-Path $game $f), 'x') }

    # the game is running: its loader is in use
    $loader = Join-Path $game 'faultrep.dll'
    [IO.File]::WriteAllText($loader, 'an older one, with swlpad_core.dll in it')
    [IO.File]::WriteAllText($core, 'old')
    $with = Get-State $game
    $hold = [IO.File]::Open($loader, 'Open', 'Read', 'Read')
    Ok 'refuses while a file is in use' (Run 'install.ps1' $at) 1
    Ok 'and says why' ([bool]($script:out -match 'Close the game')) $true
    Ok 'refuses to remove, too' (Run 'remove.ps1' $at) 1
    $hold.Close()
    Ok 'and changes nothing' (Get-State $game) $with

    Ok 'the part for the launcher is there' (Get-FileHash -LiteralPath (Join-Path $game 'swlpad_launcher.dll')).Hash (Get-FileHash -LiteralPath (Join-Path $Package 'mod/swlpad_launcher.dll')).Hash
    [IO.File]::WriteAllText((Join-Path $game 'swlpad_launcher.log'), 'x')
    [void][IO.Directory]::CreateDirectory((Join-Path $game 'swlpad/logs')); [void][IO.Directory]::CreateDirectory((Join-Path $game 'swlpad/reports/last/logs'))
    foreach ($f in 'logs/0.box', 'logs/1.log', 'logs/1.crash.txt', 'reports/made.txt', 'reports/last/report.txt', 'reports/last/logs/0.log', 'reports/swl-report-2026-01-01-120000.zip') { [IO.File]::WriteAllText((Join-Path $game "swlpad/$f"), 'x') }
    Ok 'removes' (Run 'remove.ps1' $at) 0
    Ok 'the copy of a report goes, a report itself and the logs stay' ((@(Get-ChildItem -LiteralPath (Join-Path $game 'swlpad') -Name | Sort-Object) + @(Get-ChildItem -LiteralPath (Join-Path $game 'swlpad/reports') -Name)) -join ' ') 'addons logs reports swl-report-2026-01-01-120000.zip'
    Ok 'the newest log is with the others' (@(Get-ChildItem -LiteralPath (Join-Path $game 'swlpad/logs') -Name | Sort-Object) -join ' ') '0.box 0.log 1.crash.txt 1.log launcher-0.log'
    Ok 'and it says where they are' ([bool]($script:out -match 'still there')) $true
    Ok 'an addon of the player stays' (Read-Text 'swlpad/addons/mine/main.lua') 'x'
    Ok 'and a script of the player' (Read-Text 'Scripts/mine') '/say hello'
    foreach ($d in 'swlpad', 'Scripts') { Remove-Item -LiteralPath (Join-Path $game $d) -Recurse }
    Ok 'nothing else is left' (Get-State $game) $before

    Ok 'installs for the game''s own controls' (Run 'install.ps1' ($at + '-Native')) 0
    Ok 'as the file says' ([bool]((Read-Text 'swlpad.ini') -match '(?m)^Mode=2')) $true
    Ok 'and nobody is asked' ([bool]((Read-Text 'swlpad.ini') -match '(?m)^Setup=0')) $true
    Ok 'the keys are there, too' (Read-Text 'Data/Gui/Custom/Hotkeys.xml') ([IO.File]::ReadAllText((Join-Path $Made 'Hotkeys.xml')))
    Ok 'removes that' (Run 'remove.ps1' $at) 0
    Ok 'nothing of it is left' (Get-State $game) $before
    [IO.File]::WriteAllText((Join-Path $game 'swlpad.ini'), "[Settings]`nMode=0`n")
    Ok 'installs over settings from before the question' (Run 'install.ps1' ($at + '-Native')) 0
    Ok 'which stay to the letter, so nobody is asked' (Read-Text 'swlpad.ini') "[Settings]`nMode=0`n"
    Ok 'removes them' (Run 'remove.ps1' $at) 0

    [IO.File]::WriteAllText($keys, '<Root/>')
    $with = Get-State $game
    Ok 'installs beside a Hotkeys.xml of somebody else' (Run 'install.ps1' $at) 0
    Ok 'removes with -Remove' (Run 'install.ps1' ($at + '-Remove')) 0
    Ok 'which is untouched' (Get-State $game) $with
    [IO.File]::WriteAllText($loader, 'another mod')
    $with = Get-State $game
    Ok 'refuses with a loader of somebody else' (Run 'install.ps1' $at) 1
    Ok 'removing leaves it' (Run 'remove.ps1' $at) 0
    Ok 'and nothing has changed' (Get-State $game) $with
    [IO.File]::Delete($loader)
    $clean = Get-State $game
    # a computer that allows only simple scripts, and one that writes numbers and letters in its own way
    Ok 'refuses where PowerShell is held short' (Run-After '$ExecutionContext.SessionState.LanguageMode = ''ConstrainedLanguage''' "-Game '$game'") 1
    Ok 'and says so' ([bool]("$($script:out)" -match 'only simple scripts')) $true
    Ok 'installs on a Turkish computer' (Run-After '[Threading.Thread]::CurrentThread.CurrentCulture = ''tr-TR''; [Threading.Thread]::CurrentThread.CurrentUICulture = ''tr-TR''' "-Game '$game'") 0
    & $python.Source -I (Join-Path $PSScriptRoot 'same.py') (Join-Path $Made 'ui') $ui | Out-Host
    Ok 'with the same result' $LASTEXITCODE 0
    Ok 'removes that, too' (Run 'remove.ps1' $at) 0

    # Stopped in the middle, as by a closed window or a power cut: an older version is there, and the installer ends without a word before or after its k-th file. Each file has to be the old one or the new one, never missing
    [IO.File]::Delete($keys) # our own this time
    $bare = Get-State $game
    Ok 'installs, for what comes now' (Run 'install.ps1' $at) 0
    $ours = 'swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll', 'swlpad.version', 'swlpad.ini', 'Data/Gui/Custom/Hotkeys.xml', 'Data/Gui/Custom/Flash/SwlPad/SwlPadBar.swf'
    $olds = @{ 'swlpad_core.dll' = 'old core'; 'swlpad_launcher.dll' = 'old launcher'; 'faultrep.dll' = 'old, with swlpad_core.dll in it'; 'swlpad.version' = '0.0.1'; 'Data/Gui/Custom/Hotkeys.xml' = "$([IO.File]::ReadAllText($keys))`n" }
    function Set-Old { foreach ($f in $olds.Keys) { [IO.File]::WriteAllText((Join-Path $game $f), $olds[$f]) } }
    function Get-Sums { $r = @{}; foreach ($f in $ours) { $p = Join-Path $game $f; $r[$f] = $(if ([IO.File]::Exists($p)) { (Get-FileHash -LiteralPath $p).Hash } else { 'missing' }) }; return $r }
    $news = Get-Sums; Set-Old; $olds1 = Get-Sums
    # the installer's own Switch-File, stopped before each step it takes: PowerShell's own breakpoints stand there, and the k-th ends the program
    $script_ = (Resolve-Path -LiteralPath (Join-Path $Package 'install.ps1')).ProviderPath
    $tree = [System.Management.Automation.Language.Parser]::ParseFile($script_, [ref]$null, [ref]$null)
    $switch = @($tree.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Switch-File' }, $true))[0]
    $steps = @($switch.Body.FindAll({ param($n) ($n -is [System.Management.Automation.Language.PipelineAst] -and ($n.Parent -is [System.Management.Automation.Language.StatementBlockAst] -or $n.Parent -is [System.Management.Automation.Language.NamedBlockAst])) -or $n -is [System.Management.Automation.Language.ReturnStatementAst] }, $true))
    $stops = '$global:n = 0; $stop = { $global:n++; if ($global:n -eq STOP) { [Environment]::Exit(9) } }; ' + (@($steps | ForEach-Object { "`$null = Set-PSBreakpoint -Script '$($script_.Replace("'", "''"))' -Line $($_.Extent.StartLineNumber) -Column $($_.Extent.StartColumnNumber) -Action `$stop" }) -join '; ')
    $wrong = @(); $mixed = 0; $whole_ = $false
    for ($k = 1; $k -le 60 -and -not $whole_; $k++) {
        Set-Old
        $code = Run-After $stops.Replace('STOP', "$k") "-Game '$game'"
        if ($code -eq 0) { $whole_ = $true; break } elseif ($code -ne 9) { $wrong += "ended with $code at $k" }
        $now = Get-Sums; foreach ($f in $ours) { if ($now[$f] -ne $news[$f] -and $now[$f] -ne $olds1[$f]) { $wrong += "$f at $k" } elseif ($now[$f] -eq $olds1[$f] -and $olds1[$f] -ne $news[$f]) { $mixed++ } }
    }
    Write-Host "     stopped at $($k - 1) places, $($steps.Count) in the function"
    Ok 'stopped before any step of changing a file: each one is the old or the new one' ($wrong -join ', ') ''
    # PowerShell 5.1 stops at one place for each file that changes, the later ones at every step
    Ok 'and that were all files' ($whole_ -and $k -gt $(if ($PSVersionTable.PSVersion.Major -lt 6) { 5 } else { 8 }) -and $mixed -gt 0) $true
    Set-Old
    Ok 'the next run makes it whole' (Run 'install.ps1' $at) 0
    $now = Get-Sums; Ok 'all is new' (@($ours | Where-Object { $now[$_] -ne $news[$_] }) -join ', ') ''
    # the installer's own way, looked at the whole time
    Set-Old
    $i = New-Object System.Diagnostics.ProcessStartInfo; $i.FileName = $shell; $i.Arguments = "-NoProfile -File `"$(Join-Path $Package 'install.ps1')`" -Quiet -Game `"$game`""; $i.UseShellExecute = $false; $i.RedirectStandardOutput = $true
    $p = [System.Diagnostics.Process]::Start($i); $null = $p.StandardOutput.ReadToEndAsync(); $paths = @($ours | ForEach-Object { Join-Path $game $_ }); $gone = @{}
    while (-not $p.HasExited) { foreach ($f in $paths) { if (-not [IO.File]::Exists($f) -and -not [IO.File]::Exists("$f.new") -and -not [IO.File]::Exists($f)) { $gone[$f] = 1 } } } # Windows itself takes the old one away a moment before the new one has its name: then the new one lies there as .new
    $now = Get-Sums; Ok 'while it works each file is there for every moment, the old one or the new one' "$($p.ExitCode) $($gone.Count) $(@($ours | Where-Object { $now[$_] -ne $news[$_] }).Count)" '0 0 0'
    # a virus scanner still holds something in the folder for temporary files when all is done; and the note that the panel stays out of the launcher goes with a new installation
    Set-Old; $note = Join-Path $game 'swlpad/logs/launcher-0.box'; [void][IO.Directory]::CreateDirectory((Split-Path -Parent $note)); [IO.File]::WriteAllText($note, 'x')
    $hold = '$null = Set-PSBreakpoint -Script ''' + $script_.Replace("'", "''") + ''' -Command Remove-Work -Action { $d = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter swlpad-* | Sort-Object LastWriteTime)[-1].FullName; ' + $(if ($windows) { '$global:held = [IO.File]::Open((Join-Path $d held), ''Create'', ''Write'', ''None'')' } else { '& chmod a-w (Join-Path $d ui)' }) + ' }'
    $was = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter 'swlpad-*' | ForEach-Object { $_.FullName })
    $code = Run-After $hold "-Game '$game'"; $now = Get-Sums
    $left = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter 'swlpad-*' | Where-Object { $was -notcontains $_.FullName })
    Ok 'its folder for temporary files cannot be deleted: installed all the same' "$code $($left.Count) $(@($ours | Where-Object { $now[$_] -ne $news[$_] }).Count) $([bool]("$($script:out)" -match 'Done\.'))" '0 1 0 True'
    foreach ($d in $left) { if (-not $windows) { & chmod -R u+w $d.FullName }; Remove-Item -LiteralPath $d.FullName -Recurse -Force }
    Ok 'and the panel in the launcher gets its chance again' ([IO.File]::Exists($note)) $false
    [IO.Directory]::Delete((Split-Path -Parent $note), $true)
    # stands in for the installer's own function: an alias is found first. How many were moved is counted
    # no double quotes in it: PowerShell 5.1 loses them on the way to another program
    $mine = 'function global:Move-Test([string]$to) { $global:n++; if (STOP) { HOW }; if ([IO.File]::Exists($to)) { [IO.File]::Replace(($to + ''.new''), $to, [NullString]::Value) } else { [IO.File]::Move(($to + ''.new''), $to) } }; $global:n = 0; Set-Alias -Scope Global Switch-File Move-Test'
    # it goes wrong in the middle: all is put back. And if that goes wrong as well, the player's files are not thrown away
    Set-Old
    $code = Run-After ($mine.Replace('STOP', '$global:n -eq 3').Replace('HOW', 'throw ''no''')) "-Game '$game'"
    $now = Get-Sums; Ok 'an error at the third file: everything is as it was' "$code $(@($ours | Where-Object { $now[$_] -ne $olds1[$_] }) -join ', ')" '1 '
    Ok 'and it says so' ([bool]("$($script:out)" -match 'everything was put back as it was')) $true
    $code = Run-After ($mine.Replace('STOP', '$global:n -ge 3').Replace('HOW', 'throw ''no''')) "-Game '$game'"
    $m = [regex]::Match(($script:out -join ''), 'could not be put back.+the folders they belong in: (.+?old files)')
    Ok 'nothing can be put back either: it says where the old files are' "$code $($m.Success)" '1 True'
    $kept = $(if ($m.Success) { $m.Groups[1].Value } else { $top })
    Ok 'the player''s keys are there' ([IO.File]::Exists((Join-Path $kept 'Data/Gui/Custom/Hotkeys.xml')) -and [IO.File]::ReadAllText((Join-Path $kept 'Data/Gui/Custom/Hotkeys.xml')) -ceq $olds['Data/Gui/Custom/Hotkeys.xml']) $true
    if ($m.Success) { [IO.Directory]::Delete((Split-Path -Parent $kept), $true) }
    Ok 'and the next run repairs it' (Run 'install.ps1' $at) 0
    Ok 'removes' (Run 'remove.ps1' $at) 0
    Ok 'nothing of it is left' (Get-State $game) $bare
    [IO.File]::WriteAllText($keys, '<Root/>')

    # a zip that was damaged, or out of which a virus scanner took something
    $whole = $Package
    $Package = Join-Path $top ('My downloads (new) & more ' + [char]0xFC)
    Copy-Item -LiteralPath $whole -Destination $Package -Recurse
    $with = Get-State $game
    $dll = Join-Path $Package 'mod/addons/perf/addon.dll'
    [IO.File]::AppendAllText($dll, 'x')
    Ok 'refuses a damaged package' (Run 'install.ps1' $at) 1
    Ok 'and says that it is' ([bool]("$($script:out)" -match 'is damaged')) $true
    [IO.File]::Delete($dll)
    Ok 'refuses one with a file missing' (Run 'install.ps1' $at) 1
    Ok 'and names the likely reason' ([bool]("$($script:out)" -match 'virus scanner')) $true
    Ok 'and changes nothing at all' (Get-State $game) $with
    [IO.File]::Copy((Join-Path $whole 'mod/addons/perf/addon.dll'), $dll)
    [IO.File]::Delete((Join-Path $Package 'mod/addons/perf/swlpad_shaders.exe'))

    # a scanner takes only the program that updates: out of the package, or when it is put into the game (here something is in its place)
    $update = Join-Path $Package 'mod/swlpad_update.exe'
    $place = Join-Path $game 'swlpad/swlpad_update.exe'
    foreach ($way in 'out of the package', 'in the game') {
        if ($way -eq 'in the game') { [IO.File]::Copy((Join-Path $whole 'mod/swlpad_update.exe'), $update); [void][IO.Directory]::CreateDirectory($place) } else { [IO.File]::Delete($update) }
        Ok "only the program that updates is taken away, ${way}: the rest is installed" (Run 'install.ps1' $at) 0
        Ok 'it says so, and what works all the same' ([bool]("$($script:out)" -match 'swlpad_update\.exe could not be put there.+everything else is installed.+this installer still does')) $true
        Ok 'it is not there' ([IO.File]::Exists($place)) $false
        $lacks = @(foreach ($f in 'swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll', 'swlpad.version') { if ((Get-FileHash -LiteralPath (Join-Path $game $f)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $Package "mod/$f")).Hash) { $f } })
        Ok 'all else is' ($lacks -join ', ') ''
        if ([IO.Directory]::Exists($place)) { [IO.Directory]::Delete($place) }
        Ok 'removes' (Run 'remove.ps1' $at) 0
        Ok 'and all is as before' (Get-State $game) $with
    }

    if ($windows) { # a double click. First on files marked as downloaded, and with the rule for scripts that Windows comes with: nothing may start
        Get-ChildItem -LiteralPath $Package -Recurse -File | ForEach-Object { Set-Content -LiteralPath $_.FullName -Stream 'Zone.Identifier' -Value "[ZoneTransfer]`r`nZoneId=3" }
        $rule = $env:PSExecutionPolicyPreference
        $closed = Get-State $game
        foreach ($r in 'Restricted', 'AllSigned', 'RemoteSigned') {
            $env:PSExecutionPolicyPreference = $r
            foreach ($n in @(@('install', $(if ([IO.File]::ReadAllText((Join-Path $Package 'VERSION')).Contains('-')) { '-Pre' } else { 'iex' })), @('remove', '-Remove'), @('report', '-Report'))) {
                Ok "${r}: WINDOWS-$($n[0]) does not start the script" (Run-Cmd (Join-Path $Package "WINDOWS-$($n[0]).cmd") "-Quiet -Native -Game `"$game`"") 1
                Ok 'says so, and that nothing was changed' ([bool]("$($script:out)" -match 'Windows does not let this script run on this computer.+Nothing was changed')) $true
                $line = @($script:out | Where-Object { $_ -match '^(irm |& \(\[scriptblock\])' })
                Ok 'shows one line to paste, whole' ($line.Count -eq 1 -and $line[0].Contains('https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1') -and $line[0].EndsWith($n[1])) $true
                $wrong = $null
                [void][Management.Automation.Language.Parser]::ParseInput("$line", [ref]$null, [ref]$wrong)
                Ok 'which PowerShell can read' (@($wrong).Count) 0
            }
        }
        Ok 'nothing was changed' (Get-State $game) $closed
        Ok 'no report was written' ([IO.File]::Exists((Join-Path $Package 'swlpad-report.txt'))) $false
        Ok 'the mark of the script is left alone' ([bool](Get-Item -LiteralPath (Join-Path $Package 'install.ps1') -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue)) $true

        # Where scripts from this computer may run, and the script came without the mark, as some programs unpack it
        $text = [IO.File]::ReadAllBytes((Join-Path $Package 'install.ps1'))
        [IO.File]::Delete((Join-Path $Package 'install.ps1'))
        [IO.File]::WriteAllBytes((Join-Path $Package 'install.ps1'), $text)
        $env:PSExecutionPolicyPreference = 'RemoteSigned'
        Ok 'WINDOWS-install installs, also without the helper' (Run-Cmd (Join-Path $Package 'WINDOWS-install.cmd') "-Quiet -Native -Game `"$game`"") 0
        Ok 'says how to reach the settings' ([bool]("$($script:out)" -match '/pad in the chat')) $true
        $marked = @(Get-ChildItem -LiteralPath $game -Recurse -File | Where-Object { Get-Item -LiteralPath $_.FullName -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue })
        Ok 'the mark of downloaded files is left alone, not taken away' ($marked.Count -gt 0) $true
        Ok 'our DLLs say what they are' ([Diagnostics.FileVersionInfo]::GetVersionInfo($core).ProductName) 'SWL Enhanced'
        Ok 'WINDOWS-report writes' (Run-Cmd (Join-Path $Package 'WINDOWS-report.cmd') "-Quiet -Game `"$game`"") 0
        Write-Host ([IO.File]::ReadAllText((Join-Path $Package 'swlpad-report.txt')))
        Ok 'WINDOWS-remove removes' (Run-Cmd (Join-Path $Package 'WINDOWS-remove.cmd') "-Quiet -Game `"$game`"") 0
        Ok 'and all is as before' (Get-State $game) $with
        Ok 'WINDOWS-install fails when that is not the game' (Run-Cmd (Join-Path $Package 'WINDOWS-install.cmd') "-Quiet -Game `"$top`"") 1
        Ok 'and does not say that it was the rule for scripts' ([bool]("$($script:out)" -match 'does not let this script run')) $false
        $env:PSExecutionPolicyPreference = $rule
        $alone = Join-Path $top 'started inside the zip'
        [void](New-Item -ItemType Directory -Path $alone)
        [IO.File]::Copy((Join-Path $Package 'WINDOWS-install.cmd'), (Join-Path $alone 'WINDOWS-install.cmd'))
        Ok 'WINDOWS-install alone, as from inside the zip' (Run-Cmd (Join-Path $alone 'WINDOWS-install.cmd') '') 1
        Ok 'and says what to do' ([bool]("$($script:out)" -match 'Extract All')) $true
    }
    $Package = $whole

    if ($windows -and $env:GITHUB_ACTIONS) { # without Steam: what the game's own launcher notes
        [void](New-Item -Path 'HKCU:\Software\Funcom\the secret world' -Force)
        Set-ItemProperty -Path 'HKCU:\Software\Funcom\the secret world' -Name LastInstalledClient -Value $game
        Ok 'finds the game without Steam' (Run 'install.ps1' @()) 0
        Ok 'and removes it there' (Run 'remove.ps1' @()) 0
        Remove-Item -Path 'HKCU:\Software\Funcom' -Recurse
    }
    Ok 'refuses a folder that is not the game' (Run 'install.ps1' @('-Game', $Made)) 1

    if ($windows) { # as under Program Files with strict rights
        $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        & icacls.exe $game /deny "${me}:(WD,AD)" | Out-Null
        Ok 'refuses where it may not write' (Run 'install.ps1' $at) 1
        Ok 'and says what to do' ([bool]($script:out -match 'Move the game to another place')) $true
        & icacls.exe $game /remove:d $me | Out-Null
    }
} finally { Remove-Item -LiteralPath $top -Recurse -Force -ErrorAction SilentlyContinue }
if ($script:bad) { Write-Host 'FAILED'; exit 1 }
Write-Host 'PASS Windows installer'
exit 0
