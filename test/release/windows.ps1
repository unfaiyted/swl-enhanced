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
    Ok 'removes' (Run 'remove.ps1' $at) 0
    Ok 'an addon of the player stays' (Read-Text 'swlpad/addons/mine/main.lua') 'x'
    Remove-Item -LiteralPath (Join-Path $game 'swlpad') -Recurse
    Ok 'nothing else is left' (Get-State $game) $before

    Ok 'installs for the game''s own controls' (Run 'install.ps1' ($at + '-Native')) 0
    Ok 'as the file says' ([bool]((Read-Text 'swlpad.ini') -match '(?m)^Mode=2')) $true
    Ok 'the keys stay as they are' (Test-Path -LiteralPath $keys) $false
    Ok 'removes that' (Run 'remove.ps1' $at) 0
    Ok 'nothing of it is left' (Get-State $game) $before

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
    Ok 'refuses a folder that is not the game' (Run 'install.ps1' @('-Game', $Made)) 1

    if ($windows) { # as under Program Files with strict rights
        $me = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        & icacls.exe $game /deny "${me}:(WD,AD)" | Out-Null
        Ok 'refuses where it may not write' (Run 'install.ps1' $at) 1
        Ok 'and says what to do' ([bool]($script:out -match 'Run as administrator')) $true
        & icacls.exe $game /remove:d $me | Out-Null
    }
} finally { Remove-Item -LiteralPath $top -Recurse -Force -ErrorAction SilentlyContinue }
if ($script:bad) { Write-Host 'FAILED'; exit 1 }
Write-Host 'PASS Windows installer'
exit 0
