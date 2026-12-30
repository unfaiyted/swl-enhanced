<#
SWL Controller for Windows: installs or updates the mod, or takes it out again.

  Right-click this file > "Run with PowerShell", or in a PowerShell window:
    .\install.ps1                          installs or updates; your settings (swlpad.ini) are kept
    .\install.ps1 -Game "D:\Games\Secret World Legends"
    .\install.ps1 -Native                  the first time: only the addons, for mouse and keyboard. In the game /padmode switches
    .\install.ps1 -Remove                  takes everything out again, your settings too (or run remove.ps1)

Needs only what Windows 10 and 11 have. It writes into the game's folder and a temporary one, nowhere else: no settings of Windows, no download.
#>
param([string]$Game = $env:SWL_DIR, [switch]$Remove, [switch]$Native, [switch]$Quiet)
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

function Find-Game {
    foreach ($place in @(@('HKCU:\Software\Valve\Steam', 'SteamPath'), @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'), @('HKLM:\SOFTWARE\Valve\Steam', 'InstallPath'))) {
        $key = Get-ItemProperty -Path $place[0] -ErrorAction SilentlyContinue
        if (-not $key -or -not $key.PSObject.Properties[$place[1]]) { continue }
        $steam = $key.($place[1])
        $libraries = @($steam)
        $list = Join-Path $steam 'steamapps/libraryfolders.vdf'
        if (Test-Path -LiteralPath $list) {
            foreach ($m in [regex]::Matches([IO.File]::ReadAllText($list), '(?m)^\s*"path"\s+"(.*)"\s*$')) { $libraries += $m.Groups[1].Value.Replace('\\', '\') }
        }
        foreach ($l in $libraries) {
            $dir = [IO.Path]::Combine($l, 'steamapps', 'common', 'Secret World Legends')
            if (Test-Game $dir) { return $dir }
        }
    }
    return $null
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
        catch { Stop-Here "Windows does not let you write in $d.`nEither give your user the right to change that folder (its Properties > Security), or open the Start menu, right-click Windows PowerShell, choose `"Run as administrator`" and start this script there." }
    }
    foreach ($f in $files) {
        if (-not (Test-Path -LiteralPath $f -PathType Leaf)) { continue }
        try { $h = [IO.File]::Open($f, 'Open', 'ReadWrite', 'None'); $h.Close() }
        catch { Stop-Here "This file is in use or protected: $f`nClose the game and start this script again. Nothing was changed." }
    }
}

function Copy-Over([string]$from, [string]$to) {
    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $to))
    [IO.File]::Copy($from, "$to.new", $true)
    if ([IO.File]::Exists($to)) { [IO.File]::Delete($to) }
    [IO.File]::Move("$to.new", $to)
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

function Install-Mod {
    foreach ($f in @('faultrep.dll', 'swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.ini', 'ui/SwlPad/SwlPadBar.swf', '../tools/addgame.cs')) {
        if (-not (Test-Path -LiteralPath (Join-Path $mod $f))) { Stop-Here "$f is missing here. Unpack the whole zip into a folder first. If you did, a virus scanner may have taken it away." }
    }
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
                if ($f.Name -ne 'addon.ini' -or -not (Test-Path -LiteralPath $to)) { $todo += , @($f.FullName, $to) }
            }
        }
        $own = Join-Path $Game 'swlpad.ini'
        if (-not (Test-Path -LiteralPath $own)) {
            $text = [IO.File]::ReadAllText((Join-Path $mod 'swlpad.ini'))
            if (-not $Native -and -not $Quiet -and -not [Console]::IsInputRedirected) {
                $Native = (Read-Host 'Do you play with a controller? With n you get only the addons, and the game keeps its own controls. [Y/n]') -match '^\s*n'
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
    Write-Host 'Done. In Steam turn Steam Input off for the game (Properties > Controller), then start it.'
    if ($restart) { Write-Host 'If the game is running, restart it once.' } else { Write-Host 'If the game is running, type /reloadui in its chat.' }
}

function Remove-Mod {
    $files = @('swlpad_core.dll', 'swlpad_launcher.dll', 'swlpad.ini', 'swlpad.log', 'swlpad_launcher.log' | ForEach-Object { Join-Path $Game $_ })
    if (Test-OtherLoader) { Write-Host 'faultrep.dll in the game''s folder is not ours, leaving it alone' } else { $files += Join-Path $Game 'faultrep.dll' }
    foreach ($f in 'SwlPadBar.swf', 'SwlPadLogin.swf', 'SwlPadSmall.swf', 'Modules.xml', 'Modules.bxml', 'CharPrefs.xml', 'CharPrefs.bxml', 'bar.xml', 'state.xml', 'say.xml', 'chat.xml', 'chatall.xml', 'typed.xml', 'wells.xml', 'addon.xml') { $files += Join-Path $Game "$ui/$f" }
    $addons = @(Get-ChildItem -LiteralPath (Join-Path $mod 'addons') -Directory | ForEach-Object { Join-Path $Game "swlpad/addons/$($_.Name)" })
    foreach ($a in $addons) { foreach ($f in 'addon.dll', 'swlpad_shaders.exe', 'shaders.bin', 'missed.txt', 'variants.bin', 'main.lua', 'addon.ini', 'options.ini', 'cards.ini', 'saved.ini', 'starting', 'watch.log', 'watch.old.log') { $files += Join-Path $a $f } }
    $keys = Join-Path $Game 'Data/Gui/Custom/Hotkeys.xml'
    if ((Test-Path -LiteralPath $keys) -and [IO.File]::ReadAllText($keys).Contains($mark)) { $files += $keys }
    $files += @($files | ForEach-Object { "$_.new" }) # of an installation that was cut short
    Assert-Free $files
    foreach ($f in $files) { if ([IO.File]::Exists($f)) { [IO.File]::Delete($f) } }
    foreach ($d in 'maps', 'maps.new') { $d = Join-Path $Game "$ui/$d"; if ([IO.Directory]::Exists($d)) { [IO.Directory]::Delete($d, $true) } }
    foreach ($d in @($addons) + (Join-Path $Game 'swlpad/addons') + (Join-Path $Game 'swlpad') + (Join-Path $Game $ui)) { Remove-IfEmpty $d }
    Write-Host 'Removed.'
    Write-Host $say
}

$code = 0
try {
    if ($Game) {
        $Game = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Game)
        if (-not (Test-Game $Game)) { Stop-Here "This is not the folder of Secret World Legends, or the game is not downloaded completely: $Game" }
    } else {
        $Game = Find-Game
        if (-not $Game) { Stop-Here "Secret World Legends was not found. Install it in Steam and start it once.`nIf it is somewhere else, open PowerShell in this folder and type: .\install.ps1 -Game `"D:\path\to\Secret World Legends`"" }
    }
    Write-Host "game: $Game"
    if ($Remove) { Remove-Mod } else { Install-Mod }
} catch {
    $code = 1
    Write-Host ''
    if ($_.Exception -is [System.ApplicationException]) { Write-Host $_.Exception.Message -ForegroundColor Yellow }
    else { Write-Host "It did not work: $($_.Exception.Message)" -ForegroundColor Yellow; Write-Host $_.ScriptStackTrace }
}
if (-not $Quiet) { Write-Host ''; [void](Read-Host 'Press Enter to close') }
exit $code
