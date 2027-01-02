<#
SWL Enhanced for Windows: installs or updates the mod, takes it out again, or writes a report for when something does not work.

This one file is used in two ways. Started by itself, it gets the newest version from GitHub first. In an unpacked download it installs what lies beside it and downloads nothing.

  In a PowerShell window, no administrator needed:
    irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1 | iex
  The same line again updates; your settings are kept. With something to choose the line is
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1))) -Pre
      -Pre               test versions too, from now on, also when you update with the short line. -Stable ends that
      -Version 0.1.0     this version, also an older one
      -Remove            takes everything out again, your settings too. Downloads nothing. The logs of the last starts stay, for a report; with -All behind it they go, too
      -Report            writes swlpad-report.txt into the folder you are in, to send to us
      -Logs              when nothing works any more: that report and the logs of the last starts as one zip on the desktop, to send to us
      -Native            the first time: the game's own controls, without the question in the game. /padmode switches
      -Helper            also the small program that makes shaders beforehand, for the switch "ready" of Perf, which is off at first
      -Game "D:\Games\Secret World Legends"

  In an unpacked download, if Windows lets scripts run: double-click WINDOWS-install.cmd, or .\install.ps1 with the same words behind it.

It needs only what Windows 10 and 11 have. It writes into the game's folder and a temporary one, nowhere else, and changes no settings of Windows.
What it downloads is one file of a release and its checksum, both from GitHub; nothing about you, the computer or the game is sent.
#>
param([string]$Game = $env:SWL_DIR, [switch]$Remove, [switch]$Native, [switch]$Helper, [switch]$Report, [switch]$Logs, [switch]$All, [switch]$Quiet, [switch]$Pre, [switch]$Stable, [string]$Version, [string]$Source = $env:SWL_SOURCE)
& { # nothing in here stays in the window it was typed into
$self = $PSCommandPath # empty when the text itself was run, as the one line does
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Host 'Windows allows only simple scripts on this computer: Smart App Control is on, or whoever looks after the computer has set it so.'
    Write-Host 'The installer cannot work then, and the game would not be allowed to load the mod either. Nothing was changed.'
    if ($self -and -not $Quiet) { $null = Read-Host 'Press Enter to close' }
    $global:LASTEXITCODE = 1
    return
}
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$here = $(if ($self) { Split-Path -Parent $self } else { '' })
$mod = $(if ($here) { Join-Path $here 'mod' } else { '' })
$online = -not $here -or $Version -or -not ((Test-Path -LiteralPath $mod) -or (Test-Path -LiteralPath (Join-Path $here 'VERSION')))
$address = 'https://raw.githubusercontent.com/unfaiyted/swl-enhanced/main/install.ps1'
if (-not $Source) { $Source = 'https://api.github.com/repos/unfaiyted/swl-enhanced' }
$ui = 'Data/Gui/Custom/Flash/SwlPad'
$mark = 'made by swl-controller'
$keepLogs = -not $All # the one place that says whether the logs outlive taking the mod out; install.sh has the same
$say = 'If the ability bar or the chat of the game is still hidden, type in its chat: /setoption ability_bar_visibility true and /setoption chat_group_windows_force_off false'

$lost = $(if ($online) { 'A virus scanner has probably taken it away: Windows Security > Protection history says so if it was Defender. This installer does not go around that. Nothing was changed.' }
    else { 'Unpack the whole zip into a folder first. If you did, a virus scanner has probably taken it away: look into its list, README.txt says more.' })

function Stop-Here([string]$why) { throw (New-Object System.ApplicationException $why) }

# May somebody be asked?
function Test-Ask { return -not $Quiet -and -not [Console]::IsInputRedirected }
function Get-Line([string]$more) { return "& ([scriptblock]::Create((irm $address))) $more" }

# Get-FileHash and Expand-Archive are scripts in Windows PowerShell and do not run where Windows allows none, which is usual. So neither is used here
function Get-Sum([string]$file) {
    $in = [IO.File]::OpenRead($file)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash($in)).Replace('-', '') } finally { $in.Close(); $sha.Dispose() }
}

function Test-Game([string]$dir) {
    if (-not $dir) { return $false }
    if ($Logs) { return (Test-Path -LiteralPath (Join-Path $dir 'ClientPatcher.exe')) -or (Test-Path -LiteralPath (Join-Path $dir 'SecretWorldLegendsDX11.exe')) } # also of a game that is not whole
    $exe = (Test-Path -LiteralPath (Join-Path $dir 'SecretWorldLegendsDX11.exe')) -or (Test-Path -LiteralPath (Join-Path $dir 'SecretWorldLegends.exe'))
    return $exe -and (Test-Path -LiteralPath (Join-Path $dir 'Data/Gui/Default/Flash/gfxfontlib.swf')) -and (Test-Path -LiteralPath (Join-Path $dir 'RDB/le.idx'))
}

# A value in the registry, or nothing
function Get-Entry([string]$key, [string]$name) {
    $k = Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue
    if ($k -and $k.PSObject.Properties[$name]) { return [string]$k.$name }
    return $null
}

# Every installation of the game: in all libraries of Steam, and what Funcom's own installer or launcher has noted
function Find-Games {
    $dirs = @()
    foreach ($place in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'), @('HKLM:\SOFTWARE\Valve\Steam', 'InstallPath'))) {
        $steam = Get-Entry $place[0] $place[1]
        if (-not $steam) { continue }
        $libraries = @($steam)
        $list = Join-Path $steam 'steamapps/libraryfolders.vdf'
        if (Test-Path -LiteralPath $list) { # "path" "D:\\Games", or in older ones "1" "D:\\Games"
            foreach ($m in [regex]::Matches([IO.File]::ReadAllText($list), '(?m)^\s*"(?:path|\d+)"\s+"([^"\r\n]*[\\/:][^"\r\n]*)"\s*$')) { $libraries += $m.Groups[1].Value.Replace('\\', '\') }
        }
        foreach ($l in $libraries) { $dirs += [IO.Path]::Combine($l, 'steamapps', 'common', 'Secret World Legends') }
    }
    if ($env:windir) {
        foreach ($root in 'HKLM:\SOFTWARE\WOW6432Node', 'HKLM:\SOFTWARE', 'HKCU:\Software') {
            foreach ($k in @(Get-ChildItem -Path "$root\Funcom" -ErrorAction SilentlyContinue)) { $dirs += Get-Entry $k.PSPath 'LastInstalledClient' }
            foreach ($k in @(Get-ChildItem -Path "$root\Microsoft\Windows\CurrentVersion\Uninstall" -ErrorAction SilentlyContinue)) {
                if ((Get-Entry $k.PSPath 'DisplayName') -like '*Secret World Legends*') { $dirs += Get-Entry $k.PSPath 'InstallLocation' }
            }
        }
        foreach ($p in @(${env:ProgramFiles(x86)}, $env:ProgramFiles, "$env:SystemDrive\", "$env:PUBLIC\Games")) { if ($p) { $dirs += [IO.Path]::Combine($p, 'Funcom', 'Secret World Legends') } }
    }
    $found = @()
    foreach ($d in $dirs) {
        if (-not $d) { continue }
        try { $d = [IO.Path]::GetFullPath($d.Trim('"')).TrimEnd('\', '/') } catch { continue }
        if ($found -notcontains $d -and (Test-Game $d)) { $found += $d }
    }
    return $found
}

function Select-Game {
    $found = @(Find-Games)
    if ($found.Count -eq 1) { return $found[0] }
    $ask = Test-Ask
    if ($found.Count -gt 1) {
        if (-not $ask) { return $found[0] }
        Write-Host 'The game is there more than once:'
        for ($i = 0; $i -lt $found.Count; $i++) { Write-Host "  $($i + 1)  $($found[$i])" }
        while ($true) { $n = 0; if ([int]::TryParse((Read-Host 'Which one do you play? Type its number'), [ref]$n) -and $n -ge 1 -and $n -le $found.Count) { return $found[$n - 1] } }
    }
    if ($ask) {
        Write-Host 'Secret World Legends was not found by itself.'
        Write-Host 'In Steam: right-click the game > Manage > Browse local files. The folder that opens is the one.'
        while ($true) {
            $d = (Read-Host 'Drag that folder into this window, or type its path, and press Enter (only Enter: stop)').Trim().TrimStart('&').Trim().Trim('"', "'")
            if (-not $d) { break }
            if (Test-Game $d) { return $d }
            Write-Host 'That is not it, or the game is not downloaded completely.'
        }
    }
    Stop-Here ("Secret World Legends was not found. Install it and start it once.`nIf it is somewhere else, say where: " + $(if ($online) { Get-Line '-Game "D:\path\to\Secret World Legends"' } else { 'open PowerShell in this folder and type: .\install.ps1 -Game "D:\path\to\Secret World Legends"' }))
}

# 1: Smart App Control is on, 2: Windows is still trying out whether to switch it on, 0: off or not there
function Get-AppControl {
    if (-not $env:windir) { return 0 }
    $v = Get-Entry 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' 'VerifiedAndReputablePolicyState'
    if ($v) { return [int]$v }
    return 0
}

function Assert-Allowed {
    if ((Get-AppControl) -eq 1) { Stop-Here "Smart App Control is on in this Windows. It blocks every program that is not signed or widely known, and this mod is neither, so the game would not start with it. The mod cannot be used on this computer as it is. Nothing was changed." }
}

# Did a virus scanner stop something? Windows has two numbers for that
function Test-Scanner($e) {
    while ($e) { if (@(-2147024671, -2147024670) -contains $e.HResult) { return $true }; $e = $e.InnerException }
    return $false
}

# The game, its launcher or our program that updates, by the names of the programs. Elsewhere than in Windows only one from this folder counts
function Test-Running {
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $name = $p.ProcessName -replace '\.exe$', ''
        if (@('SecretWorldLegendsDX11', 'SecretWorldLegends', 'ClientPatcher', 'swlpad_update') -notcontains $name) { continue }
        $path = $null
        try { $path = $p.Path } catch { }
        if ($path -and $path.StartsWith([IO.Path]::GetFullPath($Game), [StringComparison]::OrdinalIgnoreCase)) { return $true }
        if ($env:windir -and (-not $path -or $name -ne 'ClientPatcher')) { return $true } # other games of Funcom have a ClientPatcher, too
    }
    return $false
}
function Wait-Game {
    if (-not (Test-Running)) { return }
    if (-not (Test-Ask)) { Stop-Here 'The game, its launcher or the window that updates the mod is open. Close the game, its launcher and that window, and start this again. Nothing was changed.' }
    Write-Host 'The game, its launcher or the window that updates the mod is open. Close them when it suits you, then this goes on by itself. (Ctrl+C: stop here, nothing is changed.)' -ForegroundColor Yellow
    while (Test-Running) { Start-Sleep -Seconds 2 }
    Start-Sleep -Seconds 1
}

# Is everything here as it was packed? The sums are in the zip itself, so this finds damage and what a virus scanner took away, no more
function Assert-Package {
    $list = Join-Path $here 'SHA256SUMS'
    if (-not (Test-Path -LiteralPath $list)) { return }
    foreach ($line in [IO.File]::ReadAllLines($list)) {
        if ($line -notmatch '^([0-9a-f]{64})  ((mod|tools)/.+)$') { continue }
        $sum = $Matches[1]
        $name = $Matches[2]
        $f = Join-Path $here $name
        if (-not (Test-Path -LiteralPath $f)) {
            if ($name -like '*.exe') { continue } # the mod works without them
            Stop-Here ("$name is missing here. " + $lost)
        }
        if ((Get-Sum $f) -ne $sum) { Stop-Here "$name is damaged. Download the zip again and unpack it into a new folder." }
    }
}

function Test-Same([string]$a, [string]$b) {
    if (-not (Test-Path -LiteralPath $b)) { return $false }
    if ((Get-Item -LiteralPath $a -Force).Length -ne (Get-Item -LiteralPath $b -Force).Length) { return $false }
    return (Get-Sum $a) -eq (Get-Sum $b)
}

# Before anything is changed: may we write here, and is one of the files in use?
function Assert-Free([string[]]$files) {
    foreach ($d in @($Game, (Join-Path $Game 'Data/Gui'))) {
        $try = Join-Path $d 'swlpad-may-i-write.tmp'
        try { [IO.File]::WriteAllText($try, ''); [IO.File]::Delete($try) }
        catch { Stop-Here "Windows does not let you write in $d.`nThe mod keeps its settings there while you play, so starting this as administrator would not be enough. Move the game to another place: in Steam, right-click the game > Properties > Installed Files > Move install folder. Or give your user the right to change the folder: right-click it > Properties > Security. Nothing was changed." }
    }
    foreach ($f in $files) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        try { $h = [IO.File]::Open($f, 'Open', 'ReadWrite', 'None'); $h.Close() }
        catch { Stop-Here "This file is in use or protected: $f`nClose the game and its launcher and start this again. Nothing was changed." }
    }
}

function Copy-Over([string]$from, [string]$to) {
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to))
    [IO.File]::Copy($from, "$to.new", $true)
    Switch-File $to
}

# What lies beside it as .new takes its place in one step: whenever this is stopped, by a closed window or a power cut, the old file is there or the new one, never none (Windows itself may need a moment between the two: then the new one still lies there as .new, and the next run puts it in its place). A virus scanner may hold a new file for a moment, so it is tried for two seconds
function Switch-File([string]$to) {
    for ($i = 0; ; $i++) {
        try {
            if ([IO.File]::Exists($to)) { [IO.File]::Replace("$to.new", $to, [NullString]::Value) } else { [IO.File]::Move("$to.new", $to) }
            return
        } catch { if ($i -ge 10 -or -not [IO.File]::Exists("$to.new")) { throw } }
        Start-Sleep -Milliseconds 200
    }
}

# A folder for temporary files. If a virus scanner still holds something in it, it stays: no reason to say that the installation did not work
function Remove-Work([string]$dir) { try { if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir, $true) } } catch { } }

function Remove-IfEmpty([string]$dir) {
    if ([IO.Directory]::Exists($dir) -and @([IO.Directory]::GetFileSystemEntries($dir)).Count -eq 0) { [IO.Directory]::Delete($dir) }
}

# The loader has the name of a DLL that other mods may use too.
function Test-OtherLoader {
    $f = Join-Path $Game 'faultrep.dll'
    if (-not (Test-Path -LiteralPath $f)) { return $false }
    return -not [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($f)).Contains('swlpad_core.dll')
}

# Our additions to the game's keys, in a custom copy of its hotkey file; the same as keys.sh. Returns the text, or nothing if there is nothing to do.
function Get-Keys([string]$own) {
    if ((Test-Path -LiteralPath $own) -and -not [IO.File]::ReadAllText($own).Contains($mark)) { Write-Host 'a custom Hotkeys.xml of someone else is there, leaving it alone'; return $null }
    $s = [IO.File]::ReadAllText((Join-Path $Game 'Data/Gui/Default/Hotkeys.xml')).Replace("`r`n", "`n").Replace("`r", "`n")
    $group = '<HotKeyGroup label="Hotkeys_Targeting">'
    $chat = '<HotKey id="Chat_Activate" key1="ENTER"'
    foreach ($x in @($group, $chat)) { if ([regex]::Matches($s, [regex]::Escape($x)).Count -ne 1) { Write-Host 'the hotkey file looks different, keys left as they are'; return $null } }
    $label = 'label="&lt;localized token=Hotkeys_Combat_Targetlock /&gt;"'
    $s = $s.Replace($group, "$group`n    <HotKey id=`"Target_HostilePrevious`" key1=`"F6`" $label/>`n    <HotKey id=`"Target_HostileNext`" key1=`"F7`" $label/>").Replace($chat, "$chat key2=`"SLASH`"") + "<!-- $mark -->`n"
    $x = New-Object System.Xml.XmlDocument
    $x.LoadXml($s)
    if ((Test-Path -LiteralPath $own) -and [IO.File]::ReadAllText($own) -ceq $s) { return $null }
    return $s
}

function Install-Mod {
    foreach ($f in @('faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.version', 'swlpad.ini', 'ui/SwlPad/SwlPadBar.swf', '../tools/addgame.cs')) {
        if (-not (Test-Path -LiteralPath (Join-Path $mod $f))) { Stop-Here ("$f is missing here. " + $lost) }
    }
    Assert-Package
    Assert-Allowed
    $control = Get-AppControl
    if (Test-OtherLoader) { Stop-Here "In the game's folder is a faultrep.dll that is not ours. It belongs to another mod, and only one can be there. Nothing was changed." }
    $work = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-' + [Guid]::NewGuid().ToString('N'))
    $keepOld = $false
    try {
        Write-Host 'adding the fonts, icons and maps of your game (a few seconds) ...'
        $made = Join-Path $work 'ui'
        [void][IO.Directory]::CreateDirectory($made)
        foreach ($f in Get-ChildItem -LiteralPath (Join-Path $mod 'ui/SwlPad') -File) { [IO.File]::Copy($f.FullName, (Join-Path $made $f.Name)) }
        $program = Join-Path $here 'tools/addgame.cs'
        $kind = 'SwlPadGame' + [Guid]::NewGuid().ToString('N') # a name of its own: a window of PowerShell keeps what it has once compiled, and refuses another one of that name
        try { Add-Type -TypeDefinition ([IO.File]::ReadAllText($program).Replace('SwlPadGame', $kind)) -IgnoreWarnings }
        catch { Stop-Here "Windows did not let PowerShell compile tools\addgame.cs, which some company or school computers forbid.`n$($_.Exception.Message)" }
        $kind = [type]$kind
        $kind::AddAll($Game, $made, (Get-Sum $program))
        foreach ($l in $kind::Said) { Write-Host "  $l" }

        # What has to be written: from, to. Settings that are there stay as they are.
        $todo = @()
        foreach ($f in Get-ChildItem -LiteralPath $made -File) { $todo += , @($f.FullName, (Join-Path $Game "$ui/$($f.Name)")) }
        foreach ($a in Get-ChildItem -LiteralPath (Join-Path $mod 'addons') -Directory) {
            foreach ($f in Get-ChildItem -LiteralPath $a.FullName -File) {
                $to = Join-Path $Game "swlpad/addons/$($a.Name)/$($f.Name)"
                if ($f.Extension -eq '.exe' -and -not $Helper -and -not (Test-Path -LiteralPath $to)) { continue } # only a switch that is off needs it, and it works without, only slower
                if ($f.Name -ne 'addon.ini' -or -not (Test-Path -LiteralPath $to)) { $todo += , @($f.FullName, $to) }
            }
        }
        $own = Join-Path $Game 'swlpad.ini'
        if (-not (Test-Path -LiteralPath $own)) {
            $text = [IO.File]::ReadAllText((Join-Path $mod 'swlpad.ini'))
            if ($Native) { $text = $text -replace '(?m)^Setup=1', 'Setup=0' } # else as it is, and the game asks: docs/native.md
            $first = Join-Path $work 'swlpad.ini'
            [IO.File]::WriteAllText($first, $text, (New-Object System.Text.UTF8Encoding $false))
            $todo += , @($first, $own)
        } else {
            if ($Native) { Write-Host "your settings are kept: type /padmode in the game's chat to switch" }
            $Native = [IO.File]::ReadAllText($own) -match '(?m)^Mode=2'
        }
        foreach ($f in @('swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll', 'swlpad.version')) { $todo += , @((Join-Path $mod $f), (Join-Path $Game $f)) } # the version last: an installation that was cut short is not the new one yet
        $todo = @($todo | Where-Object { -not (Test-Same $_[0] $_[1]) })
        $keys = Join-Path $Game 'Data/Gui/Custom/Hotkeys.xml'
        $text = Get-Keys $keys # also with the game's own controls: they take no key away, and a later change to the controller then needs no restart
        $check = @($todo | ForEach-Object { $_[1] })
        if ($text) { $check += $keys }
        Wait-Game
        Assert-Free $check

        # From here on something changes. What is replaced is kept until all is there, and comes back if anything fails
        $undo = @()
        $old = Join-Path $work 'old files'
        $maps = Join-Path $Game "$ui/maps"
        $new = Join-Path $made 'maps'
        $movedMaps = $false
        $why = $null
        $whole = $false
        try {
            if (-not (Test-Same (Join-Path $new 'stamp') (Join-Path $maps 'stamp'))) {
                foreach ($d in "$maps.new", "$maps.old") { if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true) } }
                [void][IO.Directory]::CreateDirectory("$maps.new")
                foreach ($f in [IO.Directory]::GetFiles($new)) { [IO.File]::Copy($f, (Join-Path "$maps.new" ([IO.Path]::GetFileName($f))), $true) }
                if ([IO.Directory]::Exists($maps)) { [IO.Directory]::Move($maps, "$maps.old") }
                $movedMaps = $true
                [IO.Directory]::Move("$maps.new", $maps)
                Write-Host 'installed: maps'
            }
            if ($text) {
                $first = Join-Path $work 'Hotkeys.xml'
                [IO.File]::WriteAllText($first, $text, (New-Object System.Text.UTF8Encoding $false))
                $todo = @(, @($first, $keys)) + $todo
            }
            foreach ($t in $todo) {
                $kept = ''
                if ([IO.File]::Exists($t[1])) { $kept = Join-Path $old $t[1].Substring($Game.TrimEnd('\', '/').Length).TrimStart('\', '/'); [void][IO.Directory]::CreateDirectory((Split-Path -Parent $kept)); [IO.File]::Copy($t[1], $kept, $true) }
                $undo += , @($kept, $t[1])
                Copy-Over $t[0] $t[1]
                if ($t[1] -ne $keys) { Write-Host "installed: $(Split-Path -Leaf $t[1])" }
            }
            foreach ($t in $todo) { if (-not (Test-Same $t[0] $t[1])) { Stop-Here "$(Split-Path -Leaf $t[1]) is gone again, or was changed. A virus scanner has probably taken it away: Windows Security > Protection history says so if it was Defender. This installer does not go around that." } }
            $whole = $true
        } catch { $why = $_ } finally { if (-not $whole) { # also after Ctrl+C, which no catch sees
            $failed = 0
            for ($i = $undo.Count - 1; $i -ge 0; $i--) {
                $to = $undo[$i][1]
                try {
                    if ($undo[$i][0]) { if (-not (Test-Same $undo[$i][0] $to)) { Copy-Over $undo[$i][0] $to } } elseif ([IO.File]::Exists($to)) { [IO.File]::Delete($to) }
                    if ([IO.File]::Exists("$to.new")) { [IO.File]::Delete("$to.new") }
                } catch { $failed++ }
            }
            try {
                if ($movedMaps) {
                    if ([IO.Directory]::Exists($maps)) { [IO.Directory]::Delete($maps, $true) }
                    if ([IO.Directory]::Exists("$maps.old")) { [IO.Directory]::Move("$maps.old", $maps) }
                }
                if ([IO.Directory]::Exists("$maps.new")) { [IO.Directory]::Delete("$maps.new", $true) }
            } catch { $failed++ }
            $keepOld = $failed -gt 0
            Write-Host $(if ($failed) { "$failed files could not be put back as they were. Run the installer again before you play. The old files are kept, in the folders they belong in: $old" } else { 'It did not work, and everything was put back as it was.' }) -ForegroundColor Yellow
        } }
        if ($why) { throw $why }
        $rest = Join-Path $Game 'swlpad/updating' # of an update that was stopped half way: all of it is new now
        if ([IO.Directory]::Exists($rest)) { [IO.Directory]::Delete($rest, $true) }
        if ([IO.Directory]::Exists("$maps.old")) { try { [IO.Directory]::Delete("$maps.old", $true) } catch { } }
        if ($text) { Write-Host 'keys: / opens the chat, F6 / F7 previous / next enemy' }
        # "Update now" in the launcher starts this. The mod works without it, so nothing is undone if it cannot be there. Versions up to 0.1.0-pre.3 have none
        $from = Join-Path $mod 'swlpad_update.exe'
        $to = Join-Path $Game 'swlpad/swlpad_update.exe'
        $sums = Join-Path $here 'SHA256SUMS'
        if ((Test-Path -LiteralPath $from) -or ((Test-Path -LiteralPath $sums) -and [IO.File]::ReadAllText($sums).Contains('mod/swlpad_update.exe'))) {
            $there = $false
            try {
                if (-not (Test-Same $from $to)) { Copy-Over $from $to; Write-Host 'installed: swlpad_update.exe' }
                $there = Test-Same $from $to
            } catch { }
            if (-not $there) { Write-Host 'Note: swlpad_update.exe could not be put there; a virus scanner may have taken it away. That is all right: everything else is installed. "Update now" in the launcher will not work, this installer still does.' -ForegroundColor Yellow }
        }
        # the launcher's note that our panel stays out (src/guard.h) is about files from before: who installs again wants to try again
        try { [IO.File]::Delete((Join-Path $Game 'swlpad/logs/launcher-0.box')) } catch { }
    } finally { if (-not $keepOld) { Remove-Work $work } }

    if ($env:windir) { # Steam runs Microsoft's installer for these when the game starts for the first time
        $sys = Join-Path $env:windir 'SysWOW64'
        if (-not (Test-Path -LiteralPath $sys)) { $sys = Join-Path $env:windir 'System32' }
        $miss = @(@('d3dcompiler_43.dll', 'd3dx9_43.dll', 'd3dx11_43.dll') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $sys $_)) -and -not (Test-Path -LiteralPath (Join-Path $Game $_)) })
        if ($miss.Count) { Write-Host "Note: the game needs parts of DirectX that are not here ($($miss -join ', ')). Start the game once from Steam, or run dxwebsetup.exe in its folder; it is Microsoft's own installer." }
    }
    Write-Host ''
    if ($control -eq 2) { Write-Host 'Note: Windows is still finding out whether to switch Smart App Control on. If it does, it will block this mod: take the mod out again if the game does not start any more one day.' }
    if ([IO.File]::ReadAllText($own) -match '(?m)^Setup=1') {
        Write-Host 'Done. Start the game. Once you are in the world it asks how you want to play.'
        Write-Host 'If you choose the controller, turn Steam Input off for the game in Steam (Properties > Controller).'
        Write-Host 'The launcher must be set to DirectX 11, which is usual: with DirectX 9, Perf can do nothing.'
    } elseif ($Native) {
        Write-Host 'Done. Start the game as always. It looks as before, but for a small button under the bar at the top: hold Alt and click it for the settings. Typing /pad in the chat does the same.'
        Write-Host 'The launcher must be set to DirectX 11, which is usual: with DirectX 9, Perf can do nothing.'
    } else { Write-Host 'Done. In Steam turn Steam Input off for the game (Properties > Controller), then start it.' }
}

# What the last starts have left, for a report when the mod is out already: swlpad/logs, 3 MB at most. The newest logs move in there under the number the loader would give them
function Save-Logs {
    $logs = Join-Path $Game 'swlpad/logs'
    foreach ($m in @(@('swlpad.log', '0.log'), @('swlpad_launcher.log', 'launcher-0.log'), @('swlpad/update.log', 'update.log'))) {
        $from = Join-Path $Game $m[0]
        if (-not [IO.File]::Exists($from)) { continue }
        [void][IO.Directory]::CreateDirectory($logs)
        $b = [IO.File]::ReadAllBytes($from)
        if ($b.Length -gt 300KB) { # its beginning and its end, as the loader does it (src/session.h)
            $cut = New-Object byte[] (260KB + 7)
            [Array]::Copy($b, 0, $cut, 0, 60KB)
            [Array]::Copy([Text.Encoding]::ASCII.GetBytes("`r`n...`r`n"), 0, $cut, 60KB, 7)
            [Array]::Copy($b, $b.Length - 200KB, $cut, 60KB + 7, 200KB)
            $b = $cut
        }
        [IO.File]::WriteAllBytes((Join-Path $logs $m[1]), $b)
        [IO.File]::Delete($from)
    }
    if (-not [IO.Directory]::Exists($logs)) { return }
    $sum = 0
    foreach ($f in @(Get-ChildItem -LiteralPath $logs -File | Sort-Object LastWriteTime -Descending)) { $sum += $f.Length; if ($sum -gt 3MB) { $f.Delete() } }
    Remove-IfEmpty $logs
}

function Remove-Mod {
    $files = @('swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.version', 'swlpad.ini', 'swlpad.ini.bak', 'swlpad.ini.bak.new', 'swlpad.ini.new', 'swlpad.ini.damaged', 'swlpad.ini.older', 'swlpad/update.txt', 'swlpad/started.txt', 'swlpad/extras.bin', 'swlpad/extras.bin.new', 'swlpad/extras.txt', 'swlpad/update.log', 'swlpad/swlpad_update.exe', 'swlpad/swlpad_update.old', 'swlpad.log', 'swlpad_launcher.log', 'swlpad/reports/made.txt', 'swlpad/reports/said.txt', 'swlpad/reports/try.tmp' | ForEach-Object { Join-Path $Game $_ })
    if (Test-OtherLoader) { Write-Host 'faultrep.dll in the game''s folder is not ours, leaving it alone' } else { $files += Join-Path $Game 'faultrep.dll' }
    foreach ($f in 'SwlPadBar.swf', 'SwlPadLogin.swf', 'SwlPadSmall.swf', 'SwlPadDesk.swf', 'SwlPadMove.swf', 'Modules.xml', 'Modules.bxml', 'CharPrefs.xml', 'CharPrefs.bxml', 'bar.xml', 'state.xml', 'say.xml', 'chat.xml', 'chatall.xml', 'typed.xml', 'wells.xml', 'marks.xml', 'addon.xml') { $files += Join-Path $Game "$ui/$f" }
    $names = @('follow', 'looks', 'notes', 'perf', 'remind', 'rumble', 'sprint', 'status', 'watch') # the folders of our addons hold only what we and they have written; those of others stay
    if ($mod -and (Test-Path -LiteralPath (Join-Path $mod 'addons'))) { $names = @($names + @(Get-ChildItem -LiteralPath (Join-Path $mod 'addons') -Directory | ForEach-Object { $_.Name }) | Select-Object -Unique) }
    $addons = @($names | ForEach-Object { Join-Path $Game "swlpad/addons/$_" })
    $run = Join-Path $Game 'swlpad/run' # the copies that ran, see src/copies.h
    foreach ($a in $addons + $run) { if ([IO.Directory]::Exists($a)) { $files += [IO.Directory]::GetFiles($a) } }
    $scripts = Join-Path $Game 'Scripts' # /pad and the others: small files the mod writes for the game's chat
    if ([IO.Directory]::Exists($scripts)) { $files += @([IO.Directory]::GetFiles($scripts) | Where-Object { [IO.File]::ReadAllText($_) -cmatch '\A/(set)?option SwlPadArgs ' }) }
    $keys = Join-Path $Game 'Data/Gui/Custom/Hotkeys.xml'
    if ((Test-Path -LiteralPath $keys) -and [IO.File]::ReadAllText($keys).Contains($mark)) { $files += $keys }
    $files += @($files | ForEach-Object { "$_.new" }) # of an installation that was cut short
    Wait-Game
    Assert-Free $files
    if ($keepLogs) { Save-Logs }
    foreach ($f in $files) { if ([IO.File]::Exists($f)) { [IO.File]::Delete($f) } }
    foreach ($d in @("$ui/maps", "$ui/maps.new", "$ui/maps.old", 'swlpad/updating', 'swlpad/reports/last') + @('swlpad/logs' | Where-Object { -not $keepLogs })) { $d = Join-Path $Game $d; if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true) } }
    foreach ($d in @($addons) + $run + $scripts + (Join-Path $Game 'swlpad/reports') + (Join-Path $Game 'swlpad/addons') + (Join-Path $Game 'swlpad') + (Join-Path $Game $ui)) { Remove-IfEmpty $d }
    Write-Host 'Removed.'
    $logs = Join-Path $Game 'swlpad/logs'
    if ([IO.Directory]::Exists($logs)) { Write-Host "The mod's notes of the last starts are still there, in case something did not work: $logs`nThey are never sent. Delete that folder if you do not want them, or use -Remove -All." }
    Write-Host $say
}

# ---------- versions, and the newest from GitHub ----------
# 1.2.3 and 1.2.3-pre.4. More than 0: a is newer. The launcher's part counts in the same way (src/updates.h), test/versions.txt tries both
function Compare-Version([string]$a, [string]$b) {
    $n = @(@($a, $b) | ForEach-Object { , @($_ -split '-', 2) })
    $x = [version]$n[0][0]
    $y = [version]$n[1][0]
    if ($x -ne $y) { return $x.CompareTo($y) }
    if ($n[0].Count -ne $n[1].Count) { return $n[1].Count - $n[0].Count } # the finished one is newer than its test versions
    if ($n[0].Count -eq 1) { return 0 }
    $x = $n[0][1].Split('.')
    $y = $n[1][1].Split('.')
    for ($i = 0; $i -lt $x.Count -and $i -lt $y.Count; $i++) {
        $p = $x[$i] -match '^\d+$'
        $q = $y[$i] -match '^\d+$'
        if ($p -and $q) { $c = ([long]$x[$i]).CompareTo([long]$y[$i]) } elseif ($p -ne $q) { $c = $(if ($p) { -1 } else { 1 }) } else { $c = [string]::CompareOrdinal($x[$i], $y[$i]) }
        if ($c) { return $c }
    }
    return $x.Count - $y.Count
}
function Test-Version([string]$v) { return $v -cmatch '^\d{1,5}\.\d{1,5}\.\d{1,5}(-[0-9A-Za-z]{1,12}(\.[0-9A-Za-z]{1,12}){0,3})?$' }

# What is in the game: its version, '?' if it does not say, nothing if there is none or a part of it is gone
function Get-Installed {
    foreach ($f in 'swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll', "$ui/SwlPadBar.swf") { if (-not (Test-Path -LiteralPath (Join-Path $Game $f))) { return '' } }
    $f = Join-Path $Game 'swlpad.version'
    if (-not (Test-Path -LiteralPath $f)) { return '?' }
    $v = [IO.File]::ReadAllText($f).Trim()
    if (Test-Version $v) { return $v }
    return '?'
}

# Whether test versions count is kept in swlpad.ini, where the launcher's part and the menu have it, too. Only that line is touched, whatever letters are in the others
function Test-Channel {
    if ($Pre) { return $true }
    $f = Join-Path $Game 'swlpad.ini'
    return -not $Stable -and (Test-Path -LiteralPath $f) -and [IO.File]::ReadAllText($f) -match '(?m)^TestVersions=1'
}
function Set-Channel {
    $f = Join-Path $Game 'swlpad.ini'
    if (-not ($Pre -or $Stable) -or -not (Test-Path -LiteralPath $f)) { return }
    $plain = [Text.Encoding]::GetEncoding(28591)
    $s = [IO.File]::ReadAllText($f, $plain)
    $line = "TestVersions=$([int][bool]$Pre)"
    if ($s -match '(?m)^TestVersions=') { $t = $s -replace '(?m)^TestVersions=\w*', $line }
    else {
        $m = [regex]::Match($s, '(?m)^\[Settings\][^\r\n]*(\r?\n)')
        if ($m.Success) { $t = $s.Insert($m.Index + $m.Length, $line + $m.Groups[1].Value) } else { $t = $s + "`n[Settings]`n$line`n" }
    }
    if ($t -cne $s) { [IO.File]::WriteAllText("$f.new", $t, $plain); Switch-File $f }
    Write-Host $(if ($Pre) { 'Test versions count from now on. -Stable ends that.' } else { 'Only finished versions count from now on.' })
}

function Read-Web([string]$url, [string]$to) {
    $ProgressPreference = 'SilentlyContinue' # drawing the bar takes Windows PowerShell longer than the download
    $ask = @{ Uri = $url; UseBasicParsing = $true; UserAgent = 'swl-enhanced'; TimeoutSec = 60 }
    if ($to) { $ask.OutFile = $to }
    try { $r = Invoke-WebRequest @ask } catch {
        $e = $_.Exception
        if (Test-Scanner $e) { throw }
        $status = $(if ($e.PSObject.Properties['Response'] -and $e.Response) { [int]$e.Response.StatusCode } else { 0 })
        if ($status -eq 404) { return $null }
        if (@(403, 429) -contains $status) { Stop-Here 'GitHub answers no more questions from this connection for now. Try again in an hour. Nothing was changed.' }
        Stop-Here "GitHub could not be reached: $($e.Message)`
Is the computer online? Nothing was changed."
    }
    if ($to) { return $true }
    return $r.Content
}

# The release to take: the one asked for, the newest finished one, or with test versions the newest of all
function Get-Release([bool]$tests) {
    if ($Version) {
        $v = $Version.TrimStart('v')
        if (-not (Test-Version $v)) { Stop-Here "$Version is not the number of a version, which looks like 0.1.0 or 0.1.0-pre.1" }
        $text = Read-Web "$Source/releases/tags/v$v"
        if (-not $text) { Stop-Here "There is no version $v. All there are: https://github.com/unfaiyted/swl-enhanced/releases" }
    } elseif ($tests) { $text = Read-Web "$Source/releases?per_page=30" }
    else {
        $text = Read-Web "$Source/releases/latest"
        if (-not $text) { Stop-Here "There is no finished version yet, only test versions or none at all. To take the newest test version:`
  $(Get-Line '-Pre')`
Nothing was changed." }
    }
    $best = $null
    if ($text) {
        $all = ConvertFrom-Json $text
        foreach ($r in @($all)) {
            if ($r.draft -or -not (Test-Version $r.tag_name.TrimStart('v'))) { continue }
            if (-not $best -or (Compare-Version $r.tag_name.TrimStart('v') $best.tag_name.TrimStart('v')) -gt 0) { $best = $r }
        }
    }
    if (-not $best) { Stop-Here 'There is no version to download yet. Nothing was changed.' }
    return $best
}

function Install-Newest {
    Assert-Allowed
    $have = Get-Installed
    $release = Get-Release (Test-Channel)
    $new = $release.tag_name.TrimStart('v')
    if ($have -and $have -ne '?') {
        Write-Host "installed: version $have"
        $c = Compare-Version $new $have
        if (-not $Version -and -not $Helper -and $c -le 0) {
            if ($c) { Write-Host "Version $new is the newest $(if (Test-Channel) { 'there is' } else { 'finished one' }), and yours is newer. It stays. To go back all the same: $(Get-Line "-Version $new")" }
            else { Write-Host 'That is the newest one. Nothing to do.' }
            return
        }
    }
    Wait-Game # before the download, so that nobody waits for that first
    $zip = "swl-enhanced-$new.zip"
    $from = @{}
    foreach ($a in @($release.assets)) { $from[$a.name] = $a.browser_download_url }
    if (-not $from.ContainsKey($zip) -or -not $from.ContainsKey('SHA256SUMS')) { Stop-Here "Version $new has nothing to download yet. Try again in a few minutes. Nothing was changed." }
    $down = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-' + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($down)
    try {
        Write-Host "getting version $new ..."
        $file = Join-Path $down $zip
        $sums = Join-Path $down 'SHA256SUMS'
        foreach ($g in @(@($from[$zip], $file), @($from['SHA256SUMS'], $sums))) { if (-not (Read-Web $g[0] $g[1])) { Stop-Here "Version $new cannot be downloaded just now. Nothing was changed." } }
        $want = ''
        foreach ($l in [IO.File]::ReadAllLines($sums)) { if ($l -match '^([0-9a-fA-F]{64}) [ *](.+)$' -and $Matches[2] -eq $zip) { $want = $Matches[1] } }
        if (-not (Test-Path -LiteralPath $file)) { Stop-Here "$zip is gone again. $lost" }
        if (-not $want -or (Get-Sum $file) -ne $want) { Stop-Here 'What came is not what was published: its checksum is wrong. It may have been damaged on the way. Try again; if it stays like that, tell us. Nothing was changed.' }
        $out = Join-Path $down 'unpacked'
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($file, $out)
        $here = Join-Path $out "swl-enhanced-$new" # for all that is called from here on
        $mod = Join-Path $here 'mod'
        Install-Mod
    } finally { Remove-Work $down }
    Write-Host "Version $new is installed. The same line again looks for a newer one."
}

# ---------- a report for us, without names ----------
# Folders can carry names: the game's own is <game>, of every other place only the file stays. The same rule as in src/sieve.h
function Hide-Folders([string]$s) {
    foreach ($g in @($Game, $Game.Replace('\', '/'), $Game.Replace('\', '\\')) | Where-Object { $_.Length -gt 3 } | Select-Object -Unique) { $s = [regex]::Replace($s, [regex]::Escape($g.TrimEnd('\', '/')) + '(?=$|[\\/"''\s,;:)])', '<game>', 'IgnoreCase') }
    $m = [regex]::Match($s, '(?i)(?<![a-z0-9_])(?:[a-z]:[\\/]|\\\\)|(?<=^|[ "''=(])/[^/ "]+/')
    if (-not $m.Success) { return $s }
    $last = $s.Substring($s.LastIndexOfAny([char[]]'\/') + 1)
    $word = [regex]::Match($last, '^[^ "''),;]*').Value
    if ($word -notmatch '\.\w+$') { $q = $last.IndexOf('"'); $last = $(if ($q -ge 0) { $last.Substring($q) } else { '' }) } # a folder as well, and nobody knows where its name ends
    return $s.Substring(0, $m.Index) + '<folder>/' + $last
}
# The names of accounts and characters, as the game has folders called like that. Read only to take them out
$script:hide = $null
function Get-People {
    $at = $(if ($env:LOCALAPPDATA) { Join-Path $env:LOCALAPPDATA 'Funcom/SWL/Prefs' } else { '' })
    if (-not $at -or -not (Test-Path -LiteralPath $at)) { return }
    $one = @(Get-ChildItem -LiteralPath $at -Directory -ErrorAction SilentlyContinue)
    @($one) + @($one | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Directory -ErrorAction SilentlyContinue }) | ForEach-Object { $_.Name } | Select-Object -First 400
}
# The first line of each log of ours, exactly as src/run.h writes it
$headLine = '== run \d{6}-\d{6}-\d\d, (?:launcher|game|update|report), version (?:\d+\.\d+\.\d+(?:-pre\.\d+)?|own build), \d{4}-\d\d-\d\d \d\d:\d\d:\d\d, UTC[+-]\d\d:\d\d, (?:Wine as )?Windows [\d.]+, up \d+\.\d days$'
# Behind these places of a line of ours stands what a person can have written: a mark, a name, a line of a settings file. Only a number stays there
$open = @( # made by tools/forms.py lists
    'addon .{0,80}?: options\.ini, cannot read ',
    'config: too many layers, skipping ',
    'addon .{0,80}?: .{0,80}? could not be set to ',
    '\[.{0,80}?\] not a usable command name: ',
    'config: unknown section ',
    'config: unknown setting ',
    'config: unknown button ',
    'config: unknown source ',
    'stopped by an error: ',
    'config: unknown key ',
    '\[.{0,80}?\] chat command /',
    '\[.{0,80}?\] no room for ',
    'config: ignoring ',
    'dev, no picture: ',
    'Perf: marked as ',
    'the UI refuses: ',
    '\[follow\] start ',
    'dev, refused: ',
    'the recording ',
    'addon .{0,80}?: .{0,80}?=',
    'menu: .{0,80}?\..{0,80}?=',
    'chat: tab ',
    'game ui: ',
    'refused: ',
    'unknown: ',
    'config: ',
    'notice: ',
    'NOTE: ',
    'dev: ',
    'mark '
)
$openUi = @(
    'map: no quest for a marker: ',
    'sprint: the game says: ',
    'loot: '
)
$say = @(
    'A report is being made already\.',
    'A report is open already, in a window of',
    'An update was stopped half way before, a',
    'An update was stopped half way before\. W',
    'Asking GitHub for the newest version \.\.\.',
    'Checked\. Adding the fonts, icons and map',
    'DXGI factory hooked',
    'DirectX files: [-+0-9a-fx. ]{1,20} of [-+0-9a-fx. ]{1,20} are Wine''s own, so m',
    'DirectX files: all [-+0-9a-fx. ]{1,20} are Microsoft''s',
    'Downloading version ',
    'DualSense disconnected',
    'DualSense opened directly \(',
    'Escape: closes ours \([-+0-9a-fx. ]{1,20}',
    'Everything is ready\.',
    'Installing version ',
    'Making a report\. It is a file on your co',
    'NOT everything could be put back',
    'Present hooked',
    'Present leads back to us, and there is n',
    'Present leads back to us: another progra',
    'SendInput failed, error [-+0-9a-fx. ]{1,20}',
    'Start is free again, and the rest is fet',
    'Start is pressed',
    'The copy of it, swlpad\.ini\.bak, counts',
    'The name of the game''s folder is too lon',
    'The program that updates \(swlpad\\swlpad_',
    'The program that updates did not run, or',
    'The report could not be made: swlpad/swl',
    'The report could not be made\. In the lau',
    'The report takes very long\. When it is r',
    'The virus scanner of this computer has s',
    'Version ',
    'What was read before goes on',
    'Windows [-+0-9a-fx. ]{1,20}\.[-+0-9a-fx. ]{1,20}\.[-+0-9a-fx. ]{1,20}',
    'Windows did not start the program that u',
    'Wine ',
    '\[(?:follow|looks|perf|rumble|scenes|stage|status)\] ',
    '\[(?:notes|remind|sprint|watch)\] (?:chat command /|no room for |not a usable )',
    'a button of the controller was pressed: ',
    'a click on ',
    'a click talks and opens doors, and does ',
    'a controller is there\. Only its buttons ',
    'a controller plays',
    'a fault of the test: this thread says no',
    'a report: its window opens',
    'a report: swlpad_update\.exe did not star',
    'addon (?:follow|looks|notes|perf|remind|rumble|scenes|sprint|stage|status|watch): ',
    'addons: [-+0-9a-fx. ]{1,20} found',
    'addons: a file hangs, so they are stoppe',
    'after [-+0-9a-fx. ]{1,20} s: [-+0-9a-fx. ]{1,20} pictures, the last [-+0-9a-fx. ]{1,20} ms ago, n',
    'an update is running',
    'an update was not finished',
    'another game has the files of this folde',
    'another game runs from this folder: this',
    'another launcher, nothing is done here: ',
    'another version of the launcher \([-+0-9a-fx. ]{1,20}\): noth',
    'another window',
    'as the game has it',
    'as the game has them',
    'asked for ',
    'asked or said: ',
    'at most 8 Lua addons at a time',
    'autorun: ',
    'bar: page [-+0-9a-fx. ]{1,20}',
    'before the world: login screens',
    'buttons: the game''s commands are given d',
    'buttons: the game''s commands go by their',
    'chat command /',
    'chat: Enter for a line of ours',
    'chat: a link of the game''s went into our',
    'chat: a name in brackets is not a link h',
    'chat: answers the game puts into a tab d',
    'chat: line [-+0-9a-fx. ]{1,20} was not taken, so it goes th',
    'chat: line [-+0-9a-fx. ]{1,20} went straight to the game, o',
    'chat: listening',
    'chat: no Enter for a line of ours',
    'chat: no thread for its files, so our ch',
    'chat: our window covers [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} to [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} of 10000',
    'chat: tab ''',
    'chat: the direct way could not be switch',
    'chat: the direct way is off',
    'chat: the direct way is ready, the UI tr',
    'chat: the direct way was not found in th',
    'chat: the game had a link for its hidden',
    'chat: the game''s chat handler was not fo',
    'chat: the game''s own links could not be ',
    'chat: the game''s own links were not foun',
    'chat: the game''s window can be seen agai',
    'chat: the game''s window cannot be kept u',
    'chat: the game''s window could not be mad',
    'chat: the game''s window is kept unseen, ',
    'chat: the game''s window stays open, so i',
    'classic: ',
    'clean-up of the UI''s memory: [-+0-9a-fx. ]{1,20} objects lo',
    'clicks: ',
    'client reported a crash',
    'clothes and figures, pressed: ',
    'clothes and figures: ',
    'code SWL-[-+0-9a-fx. ]{1,20}: ',
    'code [-+0-9a-fx. ]{1,20}, after [-+0-9a-fx. ]{1,20} s',
    'config loaded: [-+0-9a-fx. ]{1,20} layers',
    'config: ',
    'controller [-+0-9a-fx. ]{1,20} connected',
    'controller [-+0-9a-fx. ]{1,20} disconnected',
    'controller [-+0-9a-fx. ]{1,20} is there, too, and not used',
    'controller mode',
    'controller: ',
    'core: ',
    'could not be moved up by [-+0-9a-fx. ]{1,20}',
    'creation: pointer at [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} of [-+0-9a-fx. ]{1,20}x[-+0-9a-fx. ]{1,20}, moved [-+0-9a-fx. ]{1,20} \(our',
    'dev: a picture',
    'dev: a sequence begins',
    'dev: before\.txt is damaged and is left o',
    'dev: everything is as it was before the ',
    'dev: reloading the UI',
    'dev: the sequence is over, ',
    'dodge: ',
    'dressing room: asked for [-+0-9a-fx. ]{1,20} m away, [-+0-9a-fx. ]{1,20} m up,',
    'dressing room: our camera',
    'dressing room: the camera could not be l',
    'dressing room: this client is not as exp',
    'each button as it was chosen',
    'exit game: asked the window to close',
    'exit game: no window found',
    'extra hotbars, the game''s bar and its ke',
    'files ahead: ',
    'for a window of ours',
    'game focus: [-+0-9a-fx. ]{1,20}',
    'given up, the launcher does not follow',
    'gone: asked for the inventory of a chara',
    'gone: could not be switched on \([-+0-9a-fx. ]{1,20}\)',
    'gone: ready',
    'gone: this client is not as expected, no',
    'held off for this time',
    'hotbar: a key for slot .[-+0-9a-fx. ]{1,20}',
    'hotbar: keys let go, ',
    'hotbar: no click sent, the mouse is not ',
    'import ',
    'in the game its own controls',
    'in the game the controller',
    'in the world',
    'is not possible now',
    'is possible',
    'it crashed',
    'it did not work \([-+0-9a-fx. ]{1,20}\), the old version stay',
    'it ended itself after an error',
    'it is installed',
    'it is made in the background',
    'it is there and checked',
    'it stood or was slow',
    'its Flash is another kind',
    'its Flash is not there',
    'its Flash was not looked for',
    'its own window',
    'its window opens',
    'keep: ',
    'let go',
    'let in again',
    'level: place, turn, vanity, water, shake',
    'listens to the controller only',
    'listens to the mouse as well',
    'login way 1, our own clip: has the contr',
    'login way 1, our own clip: ready for the',
    'login way 1, our own clip: ready, waitin',
    'login way 1, our own clip: refused, no a',
    'login way 1, our own clip: refused, only',
    'login way 1, our own clip: refused, the ',
    'login way 1, our own clip: switched off',
    'login way 1, our own clip: the client ha',
    'login way 2, d-pad to the game''s buttons',
    'login: the client''s state is [-+0-9a-fx. ]{1,20}',
    'look: [-+0-9a-fx. ]{1,20} frames with the stick held still',
    'look: only you tilt the camera',
    'look: the game may tilt the camera',
    'look: the game shakes the picture \(',
    'look: the place where the camera is turn',
    'look: the pointer had moved up or down w',
    'look: the right stick rests at [-+0-9a-fx. ]{1,20},[-+0-9a-fx. ]{1,20} and tur',
    'look: the right stick tilted the view by',
    'look: the tilt could not be kept \([-+0-9a-fx. ]{1,20}\)',
    'look: the tilt was moved without you by ',
    'look: this client is not as expected, so',
    'loot: a bag opened the game''s way',
    'loot: a bag opened, aiming goes on',
    'loot: could not be switched on \([-+0-9a-fx. ]{1,20}\)',
    'loot: off',
    'loot: ready',
    'loot: this client is not as expected, so',
    'marks: [-+0-9a-fx. ]{1,20} on the client''s map that its int',
    'marks: the client has no map of place [-+0-9a-fx. ]{1,20} n',
    'marks: the client''s list of map markers ',
    'marks: this client is not as expected, s',
    'menu closed',
    'menu opened \([-+0-9a-fx. ]{1,20}',
    'menu: ',
    'message box: ',
    'mouse: ',
    'move: attack, facing the middle of the s',
    'move: byte check at \+[-+0-9a-fx. ]{1,20} failed',
    'move: could not be switched on \([-+0-9a-fx. ]{1,20}\)',
    'move: dodge, the character still had [-+0-9a-fx. ]{1,20} to',
    'move: free camera off',
    'move: free camera on',
    'move: stick [-+0-9a-fx. ]{1,20}, character [-+0-9a-fx. ]{1,20} off, walked [-+0-9a-fx. ]{1,20} m ',
    'move: this client is not as expected, so',
    'moved up by [-+0-9a-fx. ]{1,20}, so that the taskbar does n',
    'network error [-+0-9a-fx. ]{1,20}',
    'never ask',
    'new UI: not now, ',
    'new UI: reloading',
    'new enough',
    'news at the start: ',
    'no XInput available',
    'no answer about newer versions \([-+0-9a-fx. ]{1,20}\)',
    'no controller',
    'no panel: the mouse cannot be kept off t',
    'no stand-in',
    'none that we know',
    'not now',
    'not understood, so the usual key counts:',
    'nothing has looked at the buttons in the',
    'notice: ',
    'off, as the game has it',
    'on, from the next time',
    'one that was under way has come after al',
    'opened ',
    'our arrow \(the game''s cursor is not read',
    'our button: ',
    'our check, fine: ',
    'our hotbars for mouse and keyboard',
    'our part is not loaded: Windows refuses ',
    'our part is not loaded: its copy in swlp',
    'our part is not loaded: swlpad_launcher\.',
    'our part is too slow here, place [-+0-9a-fx. ]{1,20}: it le',
    'our part needed [-+0-9a-fx. ]{1,20}\.[-+0-9a-fx. ]{1,20} ms at most for a pictu',
    'our part stays out, as Launcher=0 in swl',
    'our part stays out, as at the start befo',
    'overlay: [-+0-9a-fx. ]{1,20}x[-+0-9a-fx. ]{1,20} ctx1=[-+0-9a-fx. ]{1,20} rtv=[-+0-9a-fx. ]{1,20}',
    'parked: could not be switched on \([-+0-9a-fx. ]{1,20}\)',
    'parked: ready',
    'parked: the game slept for a file while ',
    'parked: this client is not as expected, ',
    'place: Circle could not give it up',
    'place: a circle is up, from ',
    'place: given up with Circle',
    'place: it is still up',
    'place: set down',
    'place: the circle is gone, after [-+0-9a-fx. ]{1,20} ms',
    'place: this client is not as expected, s',
    'pointer mode: ',
    'pointer: ',
    'pressed where ',
    'programs inside of this one: ',
    'put back as it was',
    'quit, ',
    'quit: [-+0-9a-fx. ]{1,20} downloads are still open: ',
    'quit: this client is not as expected, so',
    'quit: two later places of the client are',
    'report: ',
    'rumble: the controller takes no orders \(',
    'rumble: to try it',
    'settings: not saved after [-+0-9a-fx. ]{1,20} tries: ',
    'settings: not saved: ',
    'settings: saved with try [-+0-9a-fx. ]{1,20}, after [-+0-9a-fx. ]{1,20} ms',
    'settings: swlpad\.ini can be read again',
    'settings: swlpad\.ini is much shorter tha',
    'settings: swlpad\.ini is too long, only i',
    'settings: swlpad\.ini: ',
    'so our part is left out this time, and t',
    'so our part stays out until there is ano',
    'somewhere else',
    'stage: off',
    'stage: on',
    'start by itself: ',
    'started by hand',
    'started by the launcher, after a click',
    'started by the launcher, by itself',
    'still waiting after 10 s: ',
    'stopped by an error: ',
    'swlpad in the launcher \(built ',
    'swlpad loaded in ',
    'swlpad\.ini cannot be replaced \([-+0-9a-fx. ]{1,20}\), so it ',
    'swlpad\.ini could not be changed',
    'swlpad\.ini was not changed: ',
    'swlpad_update\.exe did not start',
    'test: the disk answers again',
    'the UI''s memory is cleaned up while you ',
    'the UI''s memory: a clean-up was asked fo',
    'the UI''s memory: the place of the full c',
    'the UI''s memory: this client is not as e',
    'the buttons in the Flash cannot be read',
    'the client stood still for [-+0-9a-fx. ]{1,20} ms, [-+0-9a-fx. ]{1,20} s after',
    'the controller has said nothing yet, in ',
    'the controller is let go, everything is ',
    'the game before this one is still closin',
    'the game takes the graphics driver for ',
    'the game''s cursor',
    'the game''s own controls are set: no cont',
    'the game''s own controls: no controller i',
    'the game''s question about old graphics d',
    'the keys of the game are known',
    'the last game did not close properly: as',
    'the last start of the launcher with our ',
    'the launcher could not be started \([-+0-9a-fx. ]{1,20}\)',
    'the launcher did not stay open',
    'the launcher has drawn nothing',
    'the launcher is as expected',
    'the launcher is open again',
    'the launcher stands in our part, place [-+0-9a-fx. ]{1,20}:',
    'the launcher''s own numbers for it: at [-+0-9a-fx. ]{1,20}, ',
    'the launcher''s window is there',
    'the line could not be copied',
    'the line is copied',
    'the line is offered',
    'the main thread has used [-+0-9a-fx. ]{1,20} of the [-+0-9a-fx. ]{1,20} KB of ',
    'the other button',
    'the other game has ended or does not ans',
    'the panel in the launcher: ',
    'the press was dropped',
    'the program that updates could not be st',
    'the question about the last game: ',
    'the reticle is on another, yours kept',
    'the reticle left your target, still kept',
    'the small window is closed: the controll',
    'the taskbar',
    'the window is at [-+0-9a-fx. ]{1,20}, [-+0-9a-fx. ]{1,20}; the screen is free ',
    'there is an advertisement in the field b',
    'there is no note to change',
    'they are fetched',
    'this game is at its end, and the next on',
    'this is the game''s DirectX 9 program: no',
    'this launcher is not as expected \(',
    'this one needs the button',
    'three seconds',
    'typing: ',
    'update automatically: ',
    'update: all is there and checked, the la',
    'update: its window has ended \([-+0-9a-fx. ]{1,20}\), nothing',
    'update: its window is open',
    'update: the program could not be started',
    'using ',
    'version ',
    'was not left out',
    'wells: [-+0-9a-fx. ]{1,20} found in this place, travelling ',
    'wells: handed to the game, which asks be',
    'wells: that one is not in the client''s l',
    'wells: the client''s list and its way to ',
    'wells: the game does not allow travellin',
    'wells: the game''s thread cannot be reach',
    'wells: the game''s thread did not answer',
    'wells: the map was told so',
    'wells: this client is not as expected, s',
    'would open ',
    'your target is gone or was changed by th',
    'zoom: from [-+0-9a-fx. ]{1,20} to [-+0-9a-fx. ]{1,20}, the camera is at [-+0-9a-fx. ]{1,20}',
    'zoom: limit [-+0-9a-fx. ]{1,20} instead of [-+0-9a-fx. ]{1,20}',
    'zoom: the camera''s limit was not found, '
)
$sayUi = @(
    'The game does not take a search right no',
    'This one has to be bought first\. R3: use',
    'You do not have enough: ',
    'a scene, something was open: made anew a',
    'abilities: ',
    'agents: nothing came of ',
    'agents: the game opened its window, ours',
    'away: you walked away \(',
    'bank: contents there, look ',
    'bank: the game shows us no contents',
    'buttons: ',
    'buy: asked for one ',
    'buy: no answer yet',
    'cabal: ',
    'camera: the game does not move it any mo',
    'chat: a line was not sent, ',
    'chat: a line without words was not sent',
    'chat: command ',
    'chat: lines are sent ',
    'chat: lines go ',
    'chat: no word about a line, so it is not',
    'chat: no word about an Enter, so its lin',
    'chat: sent ',
    'chat: the game brought its window back, ',
    'chat: the typing bar does not answer, so',
    'chat: works without the game''s window',
    'claim: takes ',
    'controller: not now, ',
    'craft: ',
    'daily: ours instead of the game''s ',
    'dodge: recharges for ',
    'dressing room: ',
    'finds: ',
    'follow: asked the game',
    'follow: no, ',
    'found: ',
    'gains: ',
    'gear: AddItem to ',
    'gear: rank ',
    'gear: the upgrade window did not open',
    'group: a trade began',
    'group: scenario ',
    'group: signing up for ',
    'group: the game did not keep the roles',
    'group: the game opened its group finder,',
    'group: the game''s group finder is not th',
    'group: trade cancelled here',
    'group: trade ended, ',
    'group: trade, ',
    'hint: opens ',
    'hotbars: not wanted any more',
    'hotbars: started, fonts: ',
    'hotbars: the game does not say its keys ',
    'leaving: ',
    'login screens: goes on, ',
    'login screens: sees ',
    'login screens: started, fonts: ',
    'login screens: the files ',
    'login screens: the game was aiming in ch',
    'login screens: waits for shaders, ',
    'loot: left behind',
    'loot: something similar came, but not th',
    'loot: the game''s window is not as expect',
    'map: camera looks ',
    'map: no quest for a marker: ',
    'map: the game''s own sign for you is miss',
    'maps\.xml not readable: the map has no pi',
    'message: opens ',
    'minimap: the wheel cannot zoom it, ',
    'mode: the game''s own controls, ',
    'mode: the small UI is not known yet, the',
    'moved: a text of the game, letters ',
    'moved: subtitles are found by ',
    'notes: ',
    'notice: opens ',
    'opened: ',
    'person: aiming again',
    'person: closed, ',
    'person: no aiming, so it takes the pad',
    'person: no screen for the menu',
    'pets: the game offers no place to keep ',
    'pointing at the group: as it was',
    'pointing at the group: on',
    'popup: ',
    'quests: ',
    'quick items: ',
    'shop: the game''s window was not found, l',
    'sizes for a small screen: ',
    'slots: buying for the ',
    'slots: the game offers for the ',
    'small: asks about sizes for a small scre',
    'small: command ',
    'small: started, fonts: ',
    'small: the large UI takes over',
    'small: the question about sizes waits, ',
    'sprint: a fight begins ',
    'sprint: asked the game, after ',
    'sprint: ended at once ',
    'sprint: ended by you, so it rests until ',
    'sprint: ended, not by you: it starts aga',
    'sprint: no answer, quick try ',
    'sprint: not now: ',
    'sprint: on, answered in ',
    'sprint: on, not by us',
    'sprint: refused ',
    'sprint: the fight has ended it',
    'sprint: the fight is over',
    'sprint: the game says: ',
    'started, potion icon ',
    'talk: the game''s window was not found, l',
    'talk: you walked away \(',
    'target: ',
    'teleport: no usable price for ',
    'teleport: picture ',
    'trade: a search is not possible, categor',
    'trade: selling is not as expected',
    'trade: taking out answered ',
    'trade: the game named no categories',
    'watch: MARK ',
    'watch: loaded ',
    'watch: our screen ',
    'watch: unloaded ',
    'world: '
)
$net = @(
    @('HandleRead Error: The network connection was aborted by the local system', 'the connection was ended from this side', $false),
    @('HandleRead Error: ', 'the connection broke', $false),
    @('HandleWrite Error: ', 'the connection broke while sending', $false),
    @('Connecting to TerritoryManager at ', 'asks for the server of a zone', $false),
    @('DisconnectTerritoryManager() called', 'leaves the server of a zone', $false),
    @('Connecting to the Universe Manager at ', 'asks for the server of the login', $false),
    @('Lost connection to the territory manager', 'the connection to the server of the zone is lost', $false),
    @('Lost connection to the Territory Manager', 'the connection to the server of the zone is lost', $false),
    @('Lost connection to server', 'the connection to the server is lost', $false),
    @('Failed to connect to game server', 'the server cannot be reached', $false),
    @('Failed to connect to ', 'a server cannot be reached', $false),
    @('Login timed out', 'the login took too long', $false),
    @('Playfield loading timed out', 'the server was too slow with a zone', $false)
)
$patcher = @(
    @('Patch server nslookup (exitcode: ', 'looked up the server for updates, result', $true),
    @('Patch server nslookup: error', 'could not look up the server for updates', $false),
    @('failed with cURL error ', 'a download failed, number', $true),
    @('Fatal Error: Could not connect to patch server', 'the server for updates cannot be reached', $false),
    @('Fatal Error: Failed to download ', 'a file that is needed could not be downloaded', $false),
    @('Failed to download RDBHashes', 'the list of the game''s files could not be downloaded', $false),
    @('FileTree initialized', 'the list of the game''s files is there', $false)
)
$addons = 'follow|looks|notes|perf|remind|rumble|scenes|sprint|stage|status|watch'
$files = '(?:[0-9]{1,10}\.box|[0-9]{1,10}\.crash\.txt|[0-9]{1,10}\.log|about\.txt|about\.version|addon\.dll|addon\.ini|addon\.xml|anew\.bin|bar\.xml|before\.txt|card\.txt|cards\.ini|charprefs\.bxml|charprefs\.xml|chat\.xml|chatall\.xml|clientlog\.txt|clientpatcher\.exe|crash\.txt|d3d11\.dll|d3dcompiler_43\.dll|d3dcompiler_47\.dll|d3dx11_43\.dll|d3dx9_43\.dll|directx|do\.txt|done\.txt|downloads\.csv|dxgi\.dll|events\.csv|extras\.bin|extras\.txt|faultrep\.dll|files_[0-9]{1,10}\.bin|follow\.lua|frames\.bin|frames\.csv|frames\.old\.csv|fullclient\.txt|gameoverlayrenderer\.dll|gfxfontlib\.swf|hang\.txt|heaps\.csv|heaps\.old\.csv|hitches\.csv|hotkeys\.xml|kernel32\.dll|launcher-[0-9]{1,10}\.box|launcher-[0-9]{1,10}\.log|launcher\.lua|looks\.lua|made\.txt|main\.lua|mainmenuwindow\.swf|maps\.xml|marks\.bin|marks\.xml|memory\.csv|memory\.old\.csv|missed\.txt|modules\.bxml|modules\.xml|names\.bin|notes\.lua|ntdll\.dll|nvapi\.dll|ole32\.dll|options\.ini|parts\.csv|perf\.csv|perf\.lua|perf\.old\.csv|plan|powrprof\.dll|remind\.lua|report\.txt|results\.csv|results\.txt|rumble\.lua|said\.txt|saved\.ini|say\.xml|scenes\.lua|scripts\.bin|seconds\.csv|secretworldlegends\.exe|secretworldlegendsdx11\.exe|shaders\.bin|spikes\.csv|spikes\.old\.csv|sprint\.lua|stage\.lua|started\.txt|starting|state\.xml|status\.lua|steps\.csv|swlpad\.ini|swlpad\.log|swlpad\.version|swlpad_[0-9]{1,10}_[0-9]{1,10}\.dll|swlpad_core\.dll|swlpad_follow_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_launcher\.dll|swlpad_launcher\.log|swlpad_launcher_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_launcher_[0-9]{1,10}_[0-9a-f]{1,16}_0\.dll|swlpad_looks_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_notes_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_perf_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_remind_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_rumble_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_scenes_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_shaders\.exe|swlpad_sprint_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_stage_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_status_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpad_update\.exe|swlpad_watch_[0-9]{1,10}_[0-9a-f]{1,16}_[0-9]{1,10}\.dll|swlpadbar\.swf|swlpaddesk\.swf|swlpadlogin\.swf|swlpadmove\.swf|swlpadsmall\.swf|test01\.swf|typed\.xml|update-[0-9]{1,10}\.log|update\.log|update\.txt|user32\.dll|variants\.bin|watch\.log|watch\.lua|watch\.old\.log|ways\.csv|wells\.xml|wevtapi\.dll|winhttp\.dll|xinput1_3\.dll|xinput1_4\.dll|xinput9_1_0\.dll)(?:\.new|\.old|\.bak|\.bak\.new|\.damaged|\.older)?'
$settings = 'AbilityBar|About|Addon|Addons|After|Agents|Ahead|Alone|Anew|AnewAll|AnewBack|Areas|Arrive|AskReport|Asked|AutoLoot|AutoReload|AutoRun|AutoStart|AutoUpdate|Back|Backdrop|Bar|BarPages|Big|BigStyle|Block|Blocks|Blows|BlowsStrength|Bones|Box|Buffs|ButtonHints|ButtonPictures|Buttons|Calls|CameraFollow|Cast|CastTarget|Casts|Chat|Checks|Clock|Cold|Colours|Commands|Compass|Cone|Consts|Copies|CopiesEarly|Cores|Cursor|Day|DeckGraphics|DirectChat|DirectCommands|Distance|Distances|Dodge|DodgeTwice|Downloads|DpadDown|DpadLeft|DpadRight|DpadUp|Drop|EachBlock|EachPairs|Effects|Empty|Energy|EvenCamera|Every|Fade|Falls|Fetch|FetchExtras|FetchInGame|FindsStrength|First|Flag|Flat|Follow|Foresee|Fps|FreeCamera|FreeMouse|FrontEnd|Gather|GivenUp|Glow|Group|Groups|Grow|HUD|HandIn|Hash|Health|Height|Held|HideGame|Hits|HitsStrength|HoldBack|HoldLT|HoldRT|HoldStart|HoldTime|HoldTouch|HotbarTrial|Idle|IgnoreMouseButtons|Instance|InvertX|InvertY|JobStacks|KeepBlocks|KeepPics|KeepScene|KeepTarget|KeepTilt|KeepUi|Key|L|LB|LT|LateSweep|Latent|Launcher|LauncherNews|Least|LetGo|Limit|LimitFps|Lists|LoadCount|LoadSign|LoadWait|LockWait|Log|LogWait|LoginClip|Longer|Longest|LookCrowd|LookCurve|LookDeadzone|LookDetail|LookFar|LookGrass|LookLampFar|LookLamps|LookPeople|LookRange|LookSmall|LookSpeedX|LookSpeedY|LookStraight|LookSunGlow|LookTide|LookWater|Loot|Low|LowAt|Lumps|Map|MapBack|Marks|Math|Max|Measured|Menu|MenuSize|MenuStrength|Minutes|Missions|Mode|Money|Most|MouseButton|MoveDeadzone|Moved|Name|News|NoFreeze|Notice|Notices|Odds|OnceOnly|OneSweep|Opacity|Open|Options|Others|OurAgents|OurBank|OurCabal|OurClaims|OurCraft|OurDaily|OurGroups|OurInspect|OurLoot|OurLore|OurPerson|OurPopups|OurPrompts|OurShop|OurTalk|OurTrade|OurWardrobe|OurWorld|Outside|Overlay|PETS|PadWelcome|Pairs|Party|Passes|Physics|PickUp|Ping|Pointer|PointerMode|PointerSpeed|Points|Query|Quests|R|RB|RT|Reads|Ready|Recommended|Record|ReplyKeys|RestFps|RestHidden|Resting|Rewards|Scale|Scratch|Session|Settings|Setup|Shade|ShaderRoom|Shakes|ShakesStrength|Shipped|Show|ShowMouse|SideBySide|Size|SkipDriverQuestion|Slow|SmallCache|SmallScreen|SmoothUI|Sort|SoundRoom|Sounds|Source|Sparks|Splash|Spot|Spread|Stacks|Start|Starts|State|Steps|Store|StoreMb|Strength|Style|TabTarget|TalkClear|TapLength|Target|TargetNpcs|TargetPlayers|TestVersions|TexKeep|TexKeepMb|TexLod|Text|TextSize|Texts|Time|Tips|Title|Told|Top|TopMenu|Touch|Tree|TriggerThreshold|Trim|TryBlows|TryFinds|TryHits|TryMenu|TryShakes|Twice|Unpack|Updates|Use|Views|Walk|Watch|WeaponEnergy|WeaponGauges|WheelRepeat|Width|Windows|XP|Xp|Zone|Zoom|ZoomOut|ZoomStick|auto|perf|status' # until here
$openAt = New-Object regex ('^((?:\d\d:\d\d:\d\d\.\d{3} )?(?:\[[a-z0-9]+\] )?(?:' + ($open -join '|') + '))(.+)$')
$openUiAt = New-Object regex ('^(' + ($openUi -join '|') + ')')
function Hide-Words([string]$s) {
    $m = $openAt.Match($s)
    if ($m.Success -and $m.Groups[2].Value -notmatch '^-?\d{1,9}(\.\d{1,9})?\s*$') { return $m.Groups[1].Value + '<text>' }
    return $s
}

function Hide-Names([string]$s, [bool]$log = $false) {
    $s = Hide-Folders $s
    $s = [regex]::Replace($s, '(?i)([\\/](?:users|home|documents and settings)[\\/])[^\\/"\r\n]+', '$1(you)')
    if ($null -eq $script:hide) { # all of them at once: with hundreds of names one after the other this would take minutes
        $n = @(@($env:USERNAME, $env:COMPUTERNAME, $env:USERDOMAIN, $env:USER, $(if ($env:USERPROFILE) { Split-Path -Leaf $env:USERPROFILE })) + @(Get-People) | Where-Object { $_ -and $_.Length -gt 1 } | ForEach-Object { $_; $k = $_ -replace '[ .]', ''; if ($k.Length -ge 4) { $k.Substring(0, [Math]::Min(6, $k.Length)) + '~' } } | Select-Object -Unique | Sort-Object Length -Descending) # also as old programs see a folder: ANNAWE~1
        $long = @($n | Where-Object { $_.Length -ge 4 } | ForEach-Object { [regex]::Escape($_) }); $short = @($n | Where-Object { $_.Length -lt 4 } | ForEach-Object { [regex]::Escape($_) })
        $script:hide = New-Object regex ('(?:' + $(if ($long.Count) { $long -join '|' } else { '(?!)' }) + ')|(?<![\p{L}\p{N}_])(?:' + $(if ($short.Count) { $short -join '|' } else { '(?!)' }) + ')(?![\p{L}\p{N}_])'), 'IgnoreCase'
        $script:mine = New-Object 'System.Collections.Generic.HashSet[string]'; foreach ($w in [regex]::Matches((($say + $sayUi + $open + $openUi) -join ' ') + ' ' + $files, '[A-Za-z]{2,}')) { [void]$script:mine.Add($w.Value.ToLowerInvariant()) }
    }
    if ($script:hide.IsMatch($s)) { # four letters and more also inside of another word, except in a whole one of ours ("loading" with a Load around): as src/sieve.h
        $o = New-Object System.Text.StringBuilder; $at = 0
        foreach ($m in $script:hide.Matches($s)) {
            $a = $m.Index; $b = $a + $m.Length; while ($a -gt 0 -and $s[$a - 1] -match '[A-Za-z]') { $a-- }; while ($b -lt $s.Length -and $s[$b] -match '[A-Za-z]') { $b++ }
            if ($b - $a -gt $m.Length -and $script:mine.Contains($s.Substring($a, $b - $a).ToLowerInvariant())) { continue }
            [void]$o.Append($s.Substring($at, $m.Index - $at)).Append('(name)'); $at = $m.Index + $m.Length
        }
        $s = $o.ToString() + $s.Substring($at)
    }
    $s = [regex]::Replace($s, '[\w.+-]+@[\w-]+(\.[\w-]+)+', '(mail)')
    if ($log) { $s = [regex]::Replace($s, '(?<![\d.])\d{1,3}(\.\d{1,3}){3}(?![\d.])', '(address)') }
    return $s
}

# Of the logs only lines that our own sources write, by how they begin ($say above), and what addons of ours say. Whatever else is in them, such as chat, is counted and left out
$ours = New-Object regex ('^(?:' + $headLine + '|\d\d:\d\d:\d\d\.\d{3} (?:' + ($say -join '|') + '))')
$oursUpdate = New-Object regex ('^(?:' + $headLine + '|' + ($say -join '|') + ')')
$uiLine = New-Object regex ('^\[[^\]]{1,40}\] \[ID:\d+\] WARNING: Scaleform\.SwlPad - ((?:' + ($sayUi -join '|') + ').*)$')
# our own note of a crash (src/crashnote.h)
$note = New-Object regex '^(?:The game (?:crashed|ended itself after an error)|when \d{4}-\d\d-\d\d \d\d:\d\d:\d\d|after \d+ s, last picture at \d+ s, zone \d+|code [0-9a-f]+(?: (?:reading|writing|running) [0-9a-f]+)?|thread [0-9a-f]+(?: at (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+)?|at (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+|eax(?: (?:e[a-z]{2}|flags)? ?[0-9a-f]+)+|  from (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+(?: (?:[A-Za-z0-9_.-]{1,40}\+|\?(?:[0-9a-f]+\+)?)[0-9a-f]+)*|modules|other threads|  no more time|that is all of it|  [A-Za-z0-9_.-]{1,40} [0-9a-f]+ [0-9a-f]+ [0-9a-f]+(?: version [\d,]+)?)\s*$'
$private = New-Object regex '(?i)name\s*=|user|account|passw|session|token|cookie|ticket|command ?line|argument|chat|whisper|@'
function Select-Lines([string[]]$lines, [regex]$good, [int]$most) {
    $left = @(foreach ($l in $lines) { if ($good.IsMatch($l) -and -not ($private.IsMatch($l) -and $l -notmatch '^\S+ (chat: our window|chat: Enter|addon |swlpad loaded)')) { [regex]::Replace((Hide-Names (Hide-Words $l) $true), '(?<![\w.])(\d{7,}|[0-9a-fA-F]{16,})(?![\w.])', '(number)') } })
    $all = $left.Count
    if ($all -gt $most) { $head = [int]($most / 4); $left = @($left[0..($head - 1)]) + "... $($all - $most) lines ..." + @($left[($all - $most + $head)..($all - 1)]) }
    return $left + "($(@($lines).Count - $all) lines of other kinds are left out)"
}
# Lines of the game and its launcher: of what they say about their servers only a sentence of ours stays (src/phrases.h), of our own interface its lines. No names, no addresses
function Select-Theirs([string[]]$lines, $table, [string]$who, [string]$level) {
    $head = New-Object regex ('^\[\d{4}-\d\d-\d\d (\d\d:\d\d:\d\d)(Z?)[^\]]{0,20}\] \[ID:\d+\] ' + $level)
    foreach ($l in $lines) {
        $m = $head.Match($l)
        if ($m.Success) { $rest = $l.Substring($m.Length); foreach ($p in $table) { if ($rest.StartsWith($p[0], [StringComparison]::Ordinal)) { $n = ''; if ($p[2]) { $k = [regex]::Match($rest.Substring($p[0].Length), '^\d{1,9}'); $n = ' ' + $(if ($k.Success) { $k.Value } else { 'not known' }) }; "$($m.Groups[1].Value)$($m.Groups[2].Value) ${who}: $($p[1])$n"; break } } }
        if ($who -eq 'net') { $u = $uiLine.Match($l); if ($u.Success -and -not $private.IsMatch($u.Groups[1].Value)) { $w = $openUiAt.Match($u.Groups[1].Value); 'ui: ' + $(if ($w.Success) { $w.Groups[1].Value + '<text>' } else { Hide-Names $u.Groups[1].Value $true }) } }
    }
}

function Write-Report([string]$into) {
    $text = New-Object System.Collections.Generic.List[string]
    function Add([string]$s) { $text.Add((Hide-Names $s)) }
    function Part([string]$title, [scriptblock]$what) { $text.Add(''); $text.Add("== $title"); try { & $what } catch { Add "not known: $($_.Exception.Message)" } }
    Add 'SWL Enhanced, report. Made on this computer, sent nowhere. Names of people, computers and folders of users are taken out; read it before you pass it on.'
    $packed = $(if ($here) { Join-Path $here 'VERSION' } else { '' })
    if ($packed -and (Test-Path -LiteralPath $packed)) { Add "package $([IO.File]::ReadAllText($packed).Trim())" }
    $have = Get-Installed
    Add "installed: $(if (-not $have) { 'not, or not completely' } elseif ($have -eq '?') { 'a version that does not say its number' } else { $have })"
    Add ([DateTime]::Now.ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture))
    Part 'This computer' {
        Add "PowerShell $($PSVersionTable.PSVersion), language $([Globalization.CultureInfo]::CurrentUICulture.Name), 64 bit: $([Environment]::Is64BitOperatingSystem)"
        if (-not $env:windir) { return }
        $o = Get-CimInstance Win32_OperatingSystem
        Add "system: $($o.Caption) $($o.Version), $([Math]::Round($o.TotalVisibleMemorySize / 1MB, 1)) GB of memory, $([Math]::Round($o.FreePhysicalMemory / 1MB, 1)) free"
        foreach ($c in @(Get-CimInstance Win32_Processor)) { Add "processor: $($c.Name.Trim()), $($c.NumberOfCores) cores, $($c.NumberOfLogicalProcessors) threads" }
        foreach ($c in @(Get-CimInstance Win32_VideoController)) { Add "graphics: $($c.Name), driver $($c.DriverVersion), $($c.CurrentHorizontalResolution) x $($c.CurrentVerticalResolution) at $($c.CurrentRefreshRate)" }
        Add "Smart App Control (0 off, 1 on, 2 being tried): $(Get-AppControl)"
        foreach ($c in @(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue)) { Add "virus scanner: $($c.displayName)" }
    }
    Part 'Files' {
        foreach ($f in 'SecretWorldLegendsDX11.exe', 'SecretWorldLegends.exe', 'ClientPatcher.exe') { Add "$f there: $(Test-Path -LiteralPath (Join-Path $Game $f))" }
        Add "the game is from Steam: $($Game -match '[\\/]steamapps[\\/]common[\\/]')"
        $try = Join-Path $Game 'swlpad-may-i-write.tmp'
        try { [IO.File]::WriteAllText($try, ''); [IO.File]::Delete($try); Add 'its folder can be written: yes' } catch { Add 'its folder can be written: NO' }
        $all = @(@('mod/faultrep.dll', 'faultrep.dll'), @('mod/swlpad_core.dll', 'swlpad_core.dll'), @('mod/swlpad_launcher.dll', 'swlpad_launcher.dll'), @('', "$ui/SwlPadBar.swf"), @('', "$ui/SwlPadSmall.swf"), @('', "$ui/SwlPadDesk.swf"), @('', "$ui/SwlPadMove.swf"), @('', "$ui/Modules.xml"), @('', "$ui/bar.xml"), @('', "$ui/state.xml"))
        foreach ($n in 'addon.dll', 'options.ini', 'cards.ini', 'swlpad_shaders.exe') { $all += , @("mod/addons/perf/$n", "swlpad/addons/perf/$n") }
        foreach ($a in $all) {
            $there = Join-Path $Game $a[1]
            if (-not (Test-Path -LiteralPath $there)) { Add "$($a[1]): not there"; continue }
            $same = ''
            if ($a[0] -and $here -and (Test-Path -LiteralPath (Join-Path $here $a[0]))) { $same = if (Test-Same (Join-Path $here $a[0]) $there) { ', the one of this package' } else { ', ANOTHER one than in this package' } }
            Add "$($a[1]): $((Get-Item -LiteralPath $there -Force).Length) bytes$same"
        }
        if ($into) {
            foreach ($f in 'SecretWorldLegendsDX11.exe', 'ClientPatcher.exe', 'faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad/swlpad_update.exe') { $p = Join-Path $Game $f; if (Test-Path -LiteralPath $p) { Add "sum of ${f}: $((Get-Sum $p).Substring(0, 16).ToLower())" } }
            $known = '^(?:(?:swlpad/(?:(?:addons/(?:' + $addons + ')|logs|updating|run)/)?|Data/Gui/Custom/Flash/SwlPad/)' + $files + '|Data/Gui/Custom/Hotkeys\.xml)$'
            $others = @{}
            foreach ($d in 'swlpad', 'Data/Gui/Custom') { # other changes of the game's windows, too. By name only what our sources write ($files), of every other file the kind, also in a folder of ours: names of files can be those of people
                $p = Join-Path $Game $d
                if (Test-Path -LiteralPath $p) { foreach ($x in @(Get-ChildItem -LiteralPath $p -Recurse -Force | Where-Object { -not $_.PSIsContainer -and $_.FullName -notmatch '[\\/](maps|Sources|reports)[\\/]' } | Select-Object -First 1000)) {
                    $q = $x.FullName.Substring($Game.TrimEnd('\', '/').Length).TrimStart('\', '/').Replace('\', '/')
                    if ($q -match $known) { Add "${q}: $($x.Length) bytes, of $($x.LastWriteTimeUtc.ToString('yyyy-MM-dd'))" } else { $e = $(if ($x.Extension -match '^\.[A-Za-z]{1,4}$') { '*' + $x.Extension.ToLower() } else { 'other files' }); $others["$d, not ours: $e"]++ }
                } }
            }
            foreach ($k in @($others.Keys | Sort-Object)) { Add "$k, $($others[$k])" }
            $dll = @(Get-ChildItem -LiteralPath $Game -File | Where-Object { $_.Name -match '^(dxgi|d3d11|d3d9|dinput8|version|winmm|opengl32|reshade)\.(dll|ini|asi)$' })
            $text.Add(''); $text.Add("== Other DLLs in the game's folder"); if ($dll.Count) { foreach ($x in $dll) { Add "$($x.Name), $($x.Length) bytes" } } else { Add 'none' }; $text.Add(''); $text.Add('== More about the files')
        }
        Add "faultrep.dll is of another mod: $(Test-OtherLoader)"
        Add "Perf was still starting when the game ended: $(Test-Path -LiteralPath (Join-Path $Game 'swlpad/addons/perf/starting'))"
    }
    Part 'Settings' {
        $f = Join-Path $Game 'swlpad.ini'
        if (Test-Path -LiteralPath $f) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), '(?m)^(Mode|Updates|AutoUpdate|TestVersions|Source|status|perf|follow|notes|rumble|watch|SmoothUI)=\w+')) { Add $m.Value } } else { Add 'no swlpad.ini' }
        $f = Join-Path $Game 'swlpad/addons/perf/addon.ini'
        if (Test-Path -LiteralPath $f) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), ('(?m)^(?:' + $settings + ')\d{0,3}=\d{1,9}(?=\s*$)'))) { Add "Perf: $($m.Value)" } }
    }
    if (-not $into) {
        Part 'Log of the last start (swlpad.log)' {
            $f = Join-Path $Game 'swlpad.log'
            if (-not (Test-Path -LiteralPath $f)) { Add 'There is none: the game has not loaded the mod.'; return }
            foreach ($x in @(Select-Lines (Read-Shared $f) $ours 700)) { Add $x }
        }
    }
    if ($env:windir) {
        if ($into) { Part 'Screen' {
            $v = Get-Entry 'HKCU:\Control Panel\Desktop\WindowMetrics' 'AppliedDPI'
            Add $(if ($v) { "scaling: $([Math]::Round([int]$v / 0.96)) %" } else { 'scaling: not known' })
            foreach ($k in 'HKCU:', 'HKLM:') { # "compatibility" set by hand for the game or its launcher
                $e = Get-ItemProperty -LiteralPath "$k\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers" -ErrorAction SilentlyContinue
                if ($e) { foreach ($q in $e.PSObject.Properties) { if ($q.Name -match '[\\/](ClientPatcher|SecretWorldLegends\w*)\.exe$') { Add "compatibility of $(Split-Path -Leaf $q.Name): $($q.Value)" } } }
            }
            Add "the computer is on for $([int]((Get-Date) - (Get-CimInstance Win32_OperatingSystem).LastBootUpTime).TotalMinutes) minutes"
            Add-Type -AssemblyName System.Windows.Forms
            foreach ($x in [Windows.Forms.Screen]::AllScreens) { Add "place: $($x.Bounds.Width)x$($x.Bounds.Height) at $($x.Bounds.X), $($x.Bounds.Y), free $($x.WorkingArea.Width)x$($x.WorkingArea.Height)$(if ($x.Primary) { ', the main one' })" }
        } }
        Part 'What Windows noted about the game in the last 14 days' {
            $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000, 1002; StartTime = (Get-Date).AddDays(-14) } -ErrorAction SilentlyContinue | Where-Object { $_.Properties.Count -gt 7 -and "$($_.Properties[0].Value)" -match '^(SecretWorldLegends|ClientPatcher|swlpad)' } | Select-Object -First 20)
            foreach ($e in $ev) { $w = "$($e.TimeCreated.ToString('yyyy-MM-dd HH:mm:ss'))"; if ($e.Id -eq 1002) { Add "$w did not answer any more and was closed: $($e.Properties[0].Value)" } else { Add "$w crash: $($e.Properties[0].Value) in $(Split-Path -Leaf "$($e.Properties[3].Value)"), code $($e.Properties[6].Value), at $($e.Properties[7].Value)" } }
            if (-not $ev.Count) { Add 'nothing about the game' }
        }
        Part 'What Windows or Defender has stopped of ours in the last 14 days' {
            $stopped = 'swlpad|swl-controller|swl-enhanced|' + [regex]::Escape((Split-Path -Leaf $Game.TrimEnd('\', '/'))) + '\\faultrep' # Windows has a faultrep.dll of its own
            $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; StartTime = (Get-Date).AddDays(-14) } -ErrorAction SilentlyContinue | Where-Object { $_.Message -match $stopped } | Select-Object -First 5)
            foreach ($e in $ev) { Add "$($e.TimeCreated.ToString('yyyy-MM-dd HH:mm')) Windows did not allow a file of ours, event $($e.Id)" }
            $det = @()
            if (Get-Command Get-MpThreatDetection -ErrorAction SilentlyContinue) { $det = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { "$($_.Resources)" -match $stopped }) }
            foreach ($d in $det) { Add "$($d.InitialDetectionTime.ToString('yyyy-MM-dd HH:mm')) Defender took a file of ours, threat number $($d.ThreatID)" }
            if (-not ($ev.Count + $det.Count)) { Add 'nothing' }
        }
    }
    if ($into) { [IO.File]::WriteAllLines((Join-Path $into 'report.txt'), $text, (New-Object System.Text.UTF8Encoding $true)); return }
    $to = Join-Path $(if ($online) { (Get-Location -PSProvider FileSystem).ProviderPath } else { $here }) 'swlpad-report.txt'
    [IO.File]::WriteAllLines($to, $text, (New-Object System.Text.UTF8Encoding $true))
    Write-Host "Written: $to"
    Write-Host 'Read it through, then send it. Nothing was sent by itself.'
    if ($env:windir -and -not $Quiet) { Start-Process notepad.exe -ArgumentList "`"$to`"" }
}

# Everything that can help when neither the launcher nor the game can be used: one zip on the desktop, the same that "Report a problem" makes, by the same program. Only if that one is missing, is stopped by a virus scanner, is of an older version or does not come to an end, this script collects by itself: the same names, a little less in them.
# Never in it: passwords, accounts, chat, names of characters, command lines, pictures of memory (MiniDump.dmp)
function Read-Shared([string]$f) { # also while the game or the launcher writes it. Line by line, and of a giant one the first MB and the last six: some logs of the game have hundreds of MB
    if (-not (Test-Path -LiteralPath $f)) { return @() }
    $l = New-Object System.Collections.Generic.List[string]
    $in = New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite, Delete'
    try {
        $s = New-Object IO.StreamReader $in
        $clock = [Diagnostics.Stopwatch]::StartNew(); $read = 0; $jump = $in.Length -gt 7MB
        while ($null -ne ($x = $s.ReadLine())) {
            $read += $x.Length + 2
            if ($x -and $x.Length -lt 2000) { $l.Add($x) }
            if ($jump -and $read -gt 1MB) { $jump = $false; [void]$in.Seek(-6MB, 'End'); $s.DiscardBufferedData(); [void]$s.ReadLine() }
            if ($clock.Elapsed.TotalSeconds -gt 20) { break }
        }
    } finally { $in.Close() }
    return $l.ToArray()
}
function Start-Collector { # our own program. What it made, or why not
    $exe = Join-Path $Game 'swlpad/swlpad_update.exe'
    if (-not (Test-Path -LiteralPath $exe)) { return @('', 'it is not there') }
    try {
        if (-not [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($exe)).Contains('problem report, format 2')) { return @('', 'it is of an older version') }
        if (-not $env:windir) { return @('', 'it cannot run here') }
        $since = [DateTime]::UtcNow.AddSeconds(-2)
        $p = Start-Process -FilePath $exe -ArgumentList 'report collect' -WorkingDirectory $Game -PassThru
        if (-not $p.WaitForExit(60000)) { try { $p.Kill() } catch { }; return @('', 'it did not come to an end within 60 seconds') }
        foreach ($d in (Join-Path $Game 'swlpad/reports'), (Join-Path ([IO.Path]::GetTempPath()) 'swl-enhanced-reports')) {
            $f = Join-Path $d 'made.txt'
            if (-not (Test-Path -LiteralPath $f) -or (Get-Item -LiteralPath $f).LastWriteTimeUtc -lt $since) { continue }
            $zip = @([IO.File]::ReadAllLines($f))[0]
            if ($zip -and (Test-Path -LiteralPath $zip)) { return @($zip, '') }
        }
        return @('', 'it made nothing')
    } catch { return @('', "it was not allowed to run: $($_.Exception.Message)") }
}
function Write-Logs {
    Write-Host 'Collecting, this takes up to a minute ...'
    $made = @(Start-Collector)
    $to = $made[0]
    if (-not $to) { $to = Write-Collected $made[1] }
    Write-Host ''
    Write-Host "Done: $to" -ForegroundColor Green
    Write-Host 'Nothing was sent. Send this file to whoever helps you. Passwords, accounts and chat are not in it.'
    if ($env:windir -and -not $Quiet) { Start-Process explorer.exe -ArgumentList "/select,`"$to`"" }
}
function Write-Collected([string]$why) { # without that program
    $dir = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-logs-' + [Guid]::NewGuid().ToString('N'))
    $utf = New-Object System.Text.UTF8Encoding $false
    $missed = New-Object System.Collections.Generic.List[string]
    function Save([string]$name, [scriptblock]$what) { try { $l = @(& $what | ForEach-Object { "$_" }); if ($l.Count) { [IO.File]::WriteAllLines((Join-Path $dir $name), [string[]]$l, $utf) } else { $missed.Add("${name}: nothing there") } } catch { $missed.Add((Hide-Names "${name}: $($_.Exception.Message)")) } }
    foreach ($d in 'logs', 'crash', 'settings', 'boxes') { [void][IO.Directory]::CreateDirectory((Join-Path $dir $d)) }
    try {
        try { Write-Report $dir } catch { [IO.File]::WriteAllText((Join-Path $dir 'report.txt'), (Hide-Names "SWL Enhanced, report. It could not be made: $($_.Exception.Message)"), $utf) }
        $old = Join-Path $Game 'swlpad/logs'
        function Newest([string[]]$of) { foreach ($f in $of) { $p = Join-Path $Game $f; if (Test-Path -LiteralPath $p) { return $p } }; return (Join-Path $Game $of[0]) }
        for ($i = 0; $i -le 5; $i++) {
            $n = $i
            $log = $(if ($n) { Join-Path $old "$n.log" } else { Newest 'swlpad.log', 'swlpad/logs/0.log' })
            $panel = $(if ($n) { Join-Path $old "launcher-$n.log" } else { Newest 'swlpad_launcher.log', 'swlpad/logs/launcher-0.log' })
            Save "logs/$n.log" { $l = @(Read-Shared $log); if ($l.Count) { Select-Lines $l $ours $(if ($n) { 800 } else { 1500 }) } }
            Save "logs/launcher-$n.log" { $l = @(Read-Shared $panel); if ($l.Count) { Select-Lines $l $ours $(if ($n) { 400 } else { 800 }) } }
            Save "crash/$n.txt" { Read-Shared (Join-Path $old "$n.crash.txt") | Where-Object { $note.IsMatch($_) } | Select-Object -First 2000 | ForEach-Object { Hide-Names $_ $true } }
            foreach ($b in "$n.box", "launcher-$n.box") { $p = Join-Path $old $b; if (Test-Path -LiteralPath $p) { try { $v = New-Object byte[] 1248; $in = New-Object IO.FileStream $p, 'Open', 'Read', 'ReadWrite, Delete'; try { $k = $in.Read($v, 0, 1248) } finally { $in.Close() }; if ([Text.Encoding]::ASCII.GetString($v, 0, 7) -ceq 'SWLBOX1') { [Array]::Resize([ref]$v, $k); [IO.File]::WriteAllBytes((Join-Path $dir "boxes/$b"), $v) } } catch { $missed.Add("boxes/${b}: in use") } } }
        }
        Save 'logs/update.log' { $l = @(Read-Shared (Newest 'swlpad/update.log', 'swlpad/logs/update.log')); if ($l.Count) { Select-Lines $l $oursUpdate 300 } }
        foreach ($i in 1..3) { $n = $i; Save "logs/update-$n.log" { $l = @(Read-Shared (Join-Path $Game "swlpad/logs/update-$n.log")); if ($l.Count) { Select-Lines $l $oursUpdate 300 } } }
        Save 'launcher.txt' { Select-Theirs (Read-Shared (Join-Path $Game 'Patcher.log')) $patcher 'launcher' '\[\w{1,30}\] (?:: )?' }
        $all = @(Get-ChildItem -LiteralPath $Game -Filter 'ClientLog.txt' -ErrorAction SilentlyContinue) + @(Get-ChildItem -LiteralPath (Join-Path $Game 'OldLogs') -Filter 'ClientLog*.txt' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
        for ($i = 0; $i -lt [Math]::Min(5, $all.Count); $i++) { # the game's own log outlives taking the mod out, and our windows write into it: the last game, and those before it
            $n = $i
            Save $(if ($n) { "client-$n.txt" } else { 'client.txt' }) { Select-Theirs (Read-Shared $all[$n].FullName) $net 'net' '(?:ERROR|IMPORTANT|WARNING|FATAL|INFO): [\w.]{1,40} - ' }
        }
        Save 'settings/swlpad.ini' { Read-Shared (Join-Path $Game 'swlpad.ini') | Where-Object { $_ -match ('^(\[(?:' + $settings + ')\d{0,3}\]|(?:' + $settings + ')\d{0,3}=-?[\d.]{1,9})\s*$') } }
        [IO.File]::AppendAllText((Join-Path $dir 'report.txt'), ("`r`n== What is not in here`r`nCollected by install.ps1, as the program that makes reports did not: " + (Hide-Names $why) + "`r`n" + ($missed -join "`r`n") + "`r`n"), $utf)
        $desk = [Environment]::GetFolderPath('Desktop')
        if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { $desk = (Get-Location -PSProvider FileSystem).ProviderPath }
        $name = "swl-report-$([DateTime]::Now.ToString('yyyy-MM-dd-HHmmss', [Globalization.CultureInfo]::InvariantCulture))"
        $to = Join-Path $desk "$name.zip"
        Add-Type -AssemblyName System.IO.Compression
        $zip = New-Object IO.Compression.ZipArchive ([IO.File]::Create($to)), ([IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($f in [IO.Directory]::GetFiles($dir, '*', 'AllDirectories')) {
                $b = [IO.File]::ReadAllBytes($f)
                $o = $zip.CreateEntry($name + '/' + $f.Substring($dir.Length + 1).Replace('\', '/')).Open()
                try { $o.Write($b, 0, $b.Length) } finally { $o.Close() }
            }
        } finally { $zip.Dispose() }
    } finally { [IO.Directory]::Delete($dir, $true) }
    return $to
}

$code = 0
try {
    if ($Game) {
        $Game = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Game)
        if (-not (Test-Game $Game)) { Stop-Here "This is not the folder of Secret World Legends, or the game is not downloaded completely: $Game" }
    } else { $Game = Select-Game }
    Write-Host "game: $Game"
    if ($Logs) { Write-Logs } elseif ($Report) { Write-Report } elseif ($Remove) { Remove-Mod } elseif ($online) { Install-Newest } else { Install-Mod }
    if (-not $Report -and -not $Logs -and -not $Remove) { Set-Channel }
} catch {
    $code = 1
    Write-Host ''
    if ($_.Exception -is [System.ApplicationException]) { Write-Host $_.Exception.Message -ForegroundColor Yellow }
    elseif (Test-Scanner $_.Exception) { Write-Host 'The virus scanner of this computer has stopped a file of this mod. This installer does not go around that. What it found is in Windows Security > Protection history; tell us its words. If the game does not start now, take the mod out again with -Remove.' -ForegroundColor Yellow }
    else { Write-Host "It did not work: $($_.Exception.Message)" -ForegroundColor Yellow; Write-Host $_.ScriptStackTrace }
}
if ($self -and -not $Quiet) { Write-Host ''; [void](Read-Host 'Press Enter to close') } # a window that a double click has opened
$global:LASTEXITCODE = $code
}
if ($PSCommandPath) { exit $LASTEXITCODE }
