<#
SWL Controller for Windows: installs or updates the mod, takes it out again, or writes a report for when something does not work.

  Double-click WINDOWS-install.cmd, or right-click this file > "Run with PowerShell", or in a PowerShell window:
    .\install.ps1                          installs or updates; your settings (swlpad.ini) are kept
    .\install.ps1 -Game "D:\Games\Secret World Legends"
    .\install.ps1 -Native                  the first time: only the addons, for mouse and keyboard. In the game /padmode switches
    .\install.ps1 -Helper                  also the small program that makes shaders beforehand, for the switch "ready" of Perf, which is off at first
    .\install.ps1 -Remove                  takes everything out again, your settings too (or WINDOWS-remove.cmd)
    .\install.ps1 -Report                  writes swlpad-report.txt beside this file, to send to us (or WINDOWS-report.cmd)

Needs only what Windows 10 and 11 have. It writes into the game's folder and a temporary one, nowhere else: no settings of Windows, no download.
#>
param([string]$Game = $env:SWL_DIR, [switch]$Remove, [switch]$Native, [switch]$Helper, [switch]$Report, [switch]$Quiet)
if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') {
    Write-Host 'Windows allows only simple scripts on this computer: Smart App Control is on, or whoever looks after the computer has set it so.'
    Write-Host 'The installer cannot work then, and the game would not be allowed to load the mod either. Nothing was changed.'
    if (-not $Quiet) { $null = Read-Host 'Press Enter to close' }
    exit 1
}
Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$mod = Join-Path $here 'mod'
$ui = 'Data/Gui/Custom/Flash/SwlPad'
$mark = 'made by swl-controller'
$say = 'If the ability bar or the chat of the game is still hidden, type in its chat: /setoption ability_bar_visibility true and /setoption chat_group_windows_force_off false'

function Stop-Here([string]$why) { throw (New-Object System.ApplicationException $why) }

function Test-Game([string]$dir) {
    if (-not $dir) { return $false }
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
    $ask = -not $Quiet -and -not [Console]::IsInputRedirected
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
    Stop-Here "Secret World Legends was not found. Install it and start it once.`nIf it is somewhere else, open PowerShell in this folder and type: .\install.ps1 -Game `"D:\path\to\Secret World Legends`""
}

# 1: Smart App Control is on, 2: Windows is still trying out whether to switch it on, 0: off or not there
function Get-AppControl {
    if (-not $env:windir) { return 0 }
    $v = Get-Entry 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' 'VerifiedAndReputablePolicyState'
    if ($v) { return [int]$v }
    return 0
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
            if ($name -like '*.exe') { continue } # not needed, see -Helper
            Stop-Here "$name is missing here. Unpack the whole zip into a folder first. If you did, a virus scanner has probably taken it away: look into its list, README.txt says more."
        }
        if ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne $sum) { Stop-Here "$name is damaged. Download the zip again and unpack it into a new folder." }
    }
}

function Test-Same([string]$a, [string]$b) {
    if (-not (Test-Path -LiteralPath $b)) { return $false }
    if ((Get-Item -LiteralPath $a -Force).Length -ne (Get-Item -LiteralPath $b -Force).Length) { return $false }
    return (Get-FileHash -LiteralPath $a -Algorithm SHA256).Hash -eq (Get-FileHash -LiteralPath $b -Algorithm SHA256).Hash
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
    if ([IO.File]::Exists($to)) { [IO.File]::Delete($to) }
    [IO.File]::Move("$to.new", $to)
    if ($env:windir) { Unblock-File -LiteralPath $to -ErrorAction SilentlyContinue } # a copy of a downloaded file is marked as downloaded, too
}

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

# The question of a first installation. It goes away once the game asks this itself: take out this function and the "if" around its only call. -Native stays.
function Read-Native {
    Write-Host ''
    Write-Host 'How do you play?'
    Write-Host '  1  Mouse and keyboard. The game keeps its own screen and controls, and you get the addons: above all Perf, which makes it run faster.'
    Write-Host '  2  Controller. You also get the cross hotbar and the menus made for it.'
    do { $how = (Read-Host 'Type 1 or 2 and press Enter (you can change it in the game later)').Trim() } until ($how -eq '1' -or $how -eq '2')
    return $how -eq '1'
}

function Install-Mod {
    foreach ($f in @('faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.ini', 'ui/SwlPad/SwlPadBar.swf', '../tools/addgame.cs')) {
        if (-not (Test-Path -LiteralPath (Join-Path $mod $f))) { Stop-Here "$f is missing here. Unpack the whole zip into a folder first. If you did, a virus scanner may have taken it away." }
    }
    Assert-Package
    $control = Get-AppControl
    if ($control -eq 1) { Stop-Here "Smart App Control is on in this Windows. It blocks every program that is not signed or widely known, and this mod is neither, so the game would not start with it. The mod cannot be used on this computer as it is. Nothing was changed." }
    if (Test-OtherLoader) { Stop-Here "In the game's folder is a faultrep.dll that is not ours. It belongs to another mod, and only one can be there. Nothing was changed." }
    $work = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-' + [Guid]::NewGuid().ToString('N'))
    try {
        Write-Host 'adding the fonts, icons and maps of your game (a few seconds) ...'
        $made = Join-Path $work 'ui'
        [void][IO.Directory]::CreateDirectory($made)
        foreach ($f in Get-ChildItem -LiteralPath (Join-Path $mod 'ui/SwlPad') -File) { [IO.File]::Copy($f.FullName, (Join-Path $made $f.Name)) }
        $program = Join-Path $here 'tools/addgame.cs'
        try { Add-Type -Path $program -IgnoreWarnings }
        catch { Stop-Here "Windows did not let PowerShell compile tools\addgame.cs, which some company or school computers forbid.`n$($_.Exception.Message)" }
        [SwlPadGame]::AddAll($Game, $made, (Get-FileHash -LiteralPath $program -Algorithm SHA256).Hash)
        foreach ($l in [SwlPadGame]::Said) { Write-Host "  $l" }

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
            if (-not $Native -and -not $Quiet -and -not [Console]::IsInputRedirected) {
                $Native = Read-Native
            }
            if ($Native) { $text = $text -replace '(?m)^Mode=0', 'Mode=2' }
            $first = Join-Path $work 'swlpad.ini'
            [IO.File]::WriteAllText($first, $text, (New-Object System.Text.UTF8Encoding $false))
            $todo += , @($first, $own)
        } else {
            if ($Native) { Write-Host "your settings are kept: type /padmode in the game's chat to switch" }
            $Native = [IO.File]::ReadAllText($own) -match '(?m)^Mode=2'
        }
        foreach ($f in @('swlpad_core.dll', 'swlpad_launcher.dll', 'faultrep.dll')) { $todo += , @((Join-Path $mod $f), (Join-Path $Game $f)) }
        $todo = @($todo | Where-Object { -not (Test-Same $_[0] $_[1]) })
        $keys = Join-Path $Game 'Data/Gui/Custom/Hotkeys.xml'
        $text = if ($Native) { $null } else { Get-Keys $keys } # with the game's own controls its keys stay as they are, too
        $check = @($todo | ForEach-Object { $_[1] })
        if ($text) { $check += $keys }
        Assert-Free $check

        $maps = Join-Path $Game "$ui/maps"
        $new = Join-Path $made 'maps'
        if (-not (Test-Same (Join-Path $new 'stamp') (Join-Path $maps 'stamp'))) {
            [void][IO.Directory]::CreateDirectory("$maps.new")
            foreach ($f in [IO.Directory]::GetFiles($new)) { [IO.File]::Copy($f, (Join-Path "$maps.new" ([IO.Path]::GetFileName($f))), $true) }
            if ([IO.Directory]::Exists($maps)) { [IO.Directory]::Delete($maps, $true) }
            [IO.Directory]::Move("$maps.new", $maps)
            Write-Host 'installed: maps'
        }
        $restart = $false
        foreach ($t in $todo) {
            Copy-Over $t[0] $t[1]
            $name = Split-Path -Leaf $t[1]
            Write-Host "installed: $name"
            if (@('faultrep.dll', 'Modules.xml', 'CharPrefs.xml') -contains $name) { $restart = $true }
        }
        if ($text) {
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $keys))
            [IO.File]::WriteAllText($keys, $text, (New-Object System.Text.UTF8Encoding $false))
            Write-Host 'keys: / opens the chat, F6 / F7 previous / next enemy'
            $restart = $true
        }
    } finally { if ([IO.Directory]::Exists($work)) { [IO.Directory]::Delete($work, $true) } }

    if ($env:windir) { # Steam runs Microsoft's installer for these when the game starts for the first time
        $sys = Join-Path $env:windir 'SysWOW64'
        if (-not (Test-Path -LiteralPath $sys)) { $sys = Join-Path $env:windir 'System32' }
        $miss = @(@('d3dcompiler_43.dll', 'd3dx9_43.dll', 'd3dx11_43.dll') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $sys $_)) -and -not (Test-Path -LiteralPath (Join-Path $Game $_)) })
        if ($miss.Count) { Write-Host "Note: the game needs parts of DirectX that are not here ($($miss -join ', ')). Start the game once from Steam, or run dxwebsetup.exe in its folder; it is Microsoft's own installer." }
    }
    Write-Host ''
    if ($control -eq 2) { Write-Host 'Note: Windows is still finding out whether to switch Smart App Control on. If it does, it will block this mod: run WINDOWS-remove.cmd if the game does not start any more one day.' }
    if ($Native) {
        Write-Host 'Done. Start the game as always. It looks as before; that is right.'
        Write-Host 'To see that the mod works, and for its settings: in the game press Enter, type /pad and press Enter again. /perf tells how fast the game runs.'
        Write-Host 'The launcher must be set to DirectX 11, which is usual: with DirectX 9, Perf can do nothing.'
    } else { Write-Host 'Done. In Steam turn Steam Input off for the game (Properties > Controller), then start it.' }
    if ($restart) { Write-Host 'If the game is running, restart it once.' } else { Write-Host 'If the game is running, type /reloadui in its chat.' }
}

function Remove-Mod {
    $files = @('swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.ini', 'swlpad.log', 'swlpad_launcher.log' | ForEach-Object { Join-Path $Game $_ })
    if (Test-OtherLoader) { Write-Host 'faultrep.dll in the game''s folder is not ours, leaving it alone' } else { $files += Join-Path $Game 'faultrep.dll' }
    foreach ($f in 'SwlPadBar.swf', 'SwlPadLogin.swf', 'SwlPadSmall.swf', 'Modules.xml', 'Modules.bxml', 'CharPrefs.xml', 'CharPrefs.bxml', 'bar.xml', 'state.xml', 'say.xml', 'chat.xml', 'chatall.xml', 'typed.xml', 'wells.xml', 'addon.xml') { $files += Join-Path $Game "$ui/$f" }
    $names = @('follow', 'notes', 'perf', 'rumble', 'status', 'watch') # the folders of our addons hold only what we and they have written; those of others stay
    if (Test-Path -LiteralPath (Join-Path $mod 'addons')) { $names = @($names + @(Get-ChildItem -LiteralPath (Join-Path $mod 'addons') -Directory | ForEach-Object { $_.Name }) | Select-Object -Unique) }
    $addons = @($names | ForEach-Object { Join-Path $Game "swlpad/addons/$_" })
    $run = Join-Path $Game 'swlpad/run' # the copies that ran, see src/copies.h
    foreach ($a in $addons + $run) { if ([IO.Directory]::Exists($a)) { $files += [IO.Directory]::GetFiles($a) } }
    $scripts = Join-Path $Game 'Scripts' # /pad and the others: small files the mod writes for the game's chat
    if ([IO.Directory]::Exists($scripts)) { $files += @([IO.Directory]::GetFiles($scripts) | Where-Object { [IO.File]::ReadAllText($_).StartsWith('/setoption SwlPadArgs ') }) }
    $keys = Join-Path $Game 'Data/Gui/Custom/Hotkeys.xml'
    if ((Test-Path -LiteralPath $keys) -and [IO.File]::ReadAllText($keys).Contains($mark)) { $files += $keys }
    $files += @($files | ForEach-Object { "$_.new" }) # of an installation that was cut short
    Assert-Free $files
    foreach ($f in $files) { if ([IO.File]::Exists($f)) { [IO.File]::Delete($f) } }
    foreach ($d in 'maps', 'maps.new') { $d = Join-Path $Game "$ui/$d"; if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true) } }
    foreach ($d in @($addons) + $run + $scripts + (Join-Path $Game 'swlpad/addons') + (Join-Path $Game 'swlpad') + (Join-Path $Game $ui)) { Remove-IfEmpty $d }
    Write-Host 'Removed.'
    Write-Host $say
}

# ---------- a report for us, without names ----------
function Hide-Names([string]$s, [bool]$log = $false) {
    $s = [regex]::Replace($s, '(?i)([\\/](?:users|home|documents and settings)[\\/])[^\\/"\r\n]+', '$1(you)')
    foreach ($n in @($env:USERNAME, $env:COMPUTERNAME, $env:USERDOMAIN, $env:USER, $(if ($env:USERPROFILE) { Split-Path -Leaf $env:USERPROFILE }))) {
        if ($n -and $n.Length -gt 1) { $s = [regex]::Replace($s, '(?i)(?<![\p{L}\p{N}])' + [regex]::Escape($n) + '(?![\p{L}\p{N}])', '(name)') }
    }
    $s = [regex]::Replace($s, '[\w.+-]+@[\w-]+(\.[\w-]+)+', '(mail)')
    if ($log) { $s = [regex]::Replace($s, '(?<![\d.])\d{1,3}(\.\d{1,3}){3}(?![\d.])', '(address)') }
    return $s
}

# Of the log only kinds of lines that we know to be about the program. Whatever else is in it, such as chat, is counted and left out
function Select-Log([string[]]$lines) {
    $good = '^\d\d:\d\d:\d\d\.\d{3} (swlpad loaded|Windows \d|Wine \d|this is the game''s DirectX 9|import |DXGI factory|Present hooked|overlay: |client reported a crash|core: |config loaded|game focus: |pointer: |using |no XInput|addons: \d|addon [a-z0-9]+: |chat command /[a-z0-9]+ is not|menu: cannot read|menu: could not save|menu: swlpad\.ini not|bar\.xml not|addon\.xml not|new UI: |typing: ready|own controls|the game''s own controls|\[perf\] )'
    $left = @()
    $out = 0
    foreach ($l in $lines) { if ($l -match $good -and $l -notmatch 'is neither a switch') { $left += Hide-Names $l $true } else { $out++ } }
    if ($left.Count -gt 700) { $left = @($left[0..199]) + "... $($left.Count - 700) lines ..." + @($left[($left.Count - 500)..($left.Count - 1)]) }
    return $left + "($out lines of other kinds are left out)"
}

function Write-Report {
    $script:text = New-Object System.Collections.Generic.List[string]
    function Add([string]$s) { $script:text.Add((Hide-Names $s)) }
    function Part([string]$title, [scriptblock]$what) { $script:text.Add(''); $script:text.Add("== $title"); try { & $what } catch { Add "not known: $($_.Exception.Message)" } }
    Add 'SWL Controller, report. Made on this computer, sent nowhere. Names of people, computers and folders of users are taken out; read it before you pass it on.'
    $version = Join-Path $here 'VERSION'
    if (Test-Path -LiteralPath $version) { Add "package $([IO.File]::ReadAllText($version).Trim())" }
    Add ([DateTime]::Now.ToString('yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture))
    Part 'Computer' {
        Add "PowerShell $($PSVersionTable.PSVersion), language $([Globalization.CultureInfo]::CurrentUICulture.Name), 64 bit: $([Environment]::Is64BitOperatingSystem)"
        if (-not $env:windir) { return }
        $o = Get-CimInstance Win32_OperatingSystem
        Add "$($o.Caption) $($o.Version), $([Math]::Round($o.TotalVisibleMemorySize / 1MB, 1)) GB of memory, $([Math]::Round($o.FreePhysicalMemory / 1MB, 1)) free"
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
        $all = @(@('mod/faultrep.dll', 'faultrep.dll'), @('mod/swlpad_core.dll', 'swlpad_core.dll'), @('mod/swlpad_launcher.dll', 'swlpad_launcher.dll'), @('', "$ui/SwlPadBar.swf"), @('', "$ui/SwlPadSmall.swf"), @('', "$ui/Modules.xml"), @('', "$ui/bar.xml"), @('', "$ui/state.xml"))
        foreach ($n in 'addon.dll', 'options.ini', 'cards.ini', 'swlpad_shaders.exe') { $all += , @("mod/addons/perf/$n", "swlpad/addons/perf/$n") }
        foreach ($a in $all) {
            $there = Join-Path $Game $a[1]
            if (-not (Test-Path -LiteralPath $there)) { Add "$($a[1]): not there"; continue }
            $same = ''
            if ($a[0] -and (Test-Path -LiteralPath (Join-Path $here $a[0]))) { $same = if (Test-Same (Join-Path $here $a[0]) $there) { ', the one of this package' } else { ', ANOTHER one than in this package' } }
            Add "$($a[1]): $((Get-Item -LiteralPath $there -Force).Length) bytes$same"
        }
        Add "faultrep.dll is of another mod: $(Test-OtherLoader)"
        Add "Perf was still starting when the game ended: $(Test-Path -LiteralPath (Join-Path $Game 'swlpad/addons/perf/starting'))"
    }
    Part 'Settings' {
        $f = Join-Path $Game 'swlpad.ini'
        if (Test-Path -LiteralPath $f) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), '(?m)^(Mode|Source|status|perf|follow|notes|rumble|watch|SmoothUI)=\w+')) { Add $m.Value } } else { Add 'no swlpad.ini' }
        $f = Join-Path $Game 'swlpad/addons/perf/addon.ini'
        if (Test-Path -LiteralPath $f) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), '(?m)^\w+=\d+')) { Add "Perf: $($m.Value)" } }
    }
    Part 'Log of the last start (swlpad.log)' {
        $f = Join-Path $Game 'swlpad.log'
        if (-not (Test-Path -LiteralPath $f)) { Add 'There is none: the game has not loaded the mod.'; return }
        $s = New-Object IO.StreamReader (New-Object IO.FileStream $f, 'Open', 'Read', 'ReadWrite, Delete')
        try { $l = $s.ReadToEnd() } finally { $s.Close() }
        foreach ($x in @(Select-Log ($l -split "\r?\n" | Where-Object { $_ }))) { Add $x }
    }
    if ($env:windir) {
        Part 'Crashes that Windows noted (last 14 days)' {
            $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; Id = 1000; StartTime = (Get-Date).AddDays(-14) } -ErrorAction SilentlyContinue | Where-Object { $_.Properties.Count -gt 7 -and "$($_.Properties[0].Value)" -like 'SecretWorldLegends*' } | Select-Object -First 10)
            foreach ($e in $ev) { Add "$($e.TimeCreated.ToString('yyyy-MM-dd HH:mm')) $($e.Properties[0].Value) in $(Split-Path -Leaf "$($e.Properties[3].Value)"), code $($e.Properties[6].Value), at $($e.Properties[7].Value)" }
            Add "$($ev.Count) found"
        }
        Part 'What Windows or its virus scanner has blocked' {
            $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-CodeIntegrity/Operational'; StartTime = (Get-Date).AddDays(-14) } -ErrorAction SilentlyContinue | Where-Object { $_.Message -match 'swlpad|faultrep' } | Select-Object -First 5)
            foreach ($e in $ev) { Add "code integrity, event $($e.Id), $($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'))" }
            $det = @()
            if (Get-Command Get-MpThreatDetection -ErrorAction SilentlyContinue) { $det = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Where-Object { "$($_.Resources)" -match 'swlpad|faultrep|swl-controller' }) }
            foreach ($d in $det) { Add "Defender, threat number $($d.ThreatID), $($d.InitialDetectionTime.ToString('yyyy-MM-dd HH:mm'))" }
            Add "$($ev.Count + $det.Count) found"
        }
    }
    $to = Join-Path $here 'swlpad-report.txt'
    [IO.File]::WriteAllLines($to, $script:text, (New-Object System.Text.UTF8Encoding $true))
    Write-Host "Written: $to"
    Write-Host 'Read it through, then send it. Nothing was sent by itself.'
    if ($env:windir -and -not $Quiet) { Start-Process notepad.exe -ArgumentList "`"$to`"" }
}

$code = 0
try {
    if ($Game) {
        $Game = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Game)
        if (-not (Test-Game $Game)) { Stop-Here "This is not the folder of Secret World Legends, or the game is not downloaded completely: $Game" }
    } else { $Game = Select-Game }
    Write-Host "game: $Game"
    if ($Report) { Write-Report } elseif ($Remove) { Remove-Mod } else { Install-Mod }
} catch {
    $code = 1
    Write-Host ''
    if ($_.Exception -is [System.ApplicationException]) { Write-Host $_.Exception.Message -ForegroundColor Yellow }
    else { Write-Host "It did not work: $($_.Exception.Message)" -ForegroundColor Yellow; Write-Host $_.ScriptStackTrace }
}
if (-not $Quiet) { Write-Host ''; [void](Read-Host 'Press Enter to close') }
exit $code
