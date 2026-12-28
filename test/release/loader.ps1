# The biggest unknown on Windows: does a program that imports faultrep.dll get ours from its own folder, or the one Windows has in SysWOW64? And does our core start in it?
# usage: loader.ps1 -Package <unpacked package> -Program <build/test/fakegame.exe>      only on Windows; needs a desktop, so better on GitHub's than on yours
param([Parameter(Mandatory = $true)][string]$Package, [Parameter(Mandatory = $true)][string]$Program)
$ErrorActionPreference = 'Stop'
$dir = Join-Path ([IO.Path]::GetTempPath()) ('swlpad-loader-' + [Guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path $dir)
Copy-Item -LiteralPath $Program -Destination (Join-Path $dir 'fakegame.exe')
foreach ($f in 'faultrep.dll', 'swlpad_core.dll', 'swlpad.ini') { Copy-Item -LiteralPath (Join-Path $Package "mod/$f") -Destination $dir }

$known = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\KnownDLLs'
$listed = @($known.PSObject.Properties | Where-Object { "$($_.Value)" -eq 'faultrep.dll' }).Count -gt 0
$env:FAKE_MS = '8000'
$p = Start-Process -FilePath (Join-Path $dir 'fakegame.exe') -WorkingDirectory $dir -PassThru -RedirectStandardOutput (Join-Path $dir 'out.txt') -RedirectStandardError (Join-Path $dir 'err.txt')
$null = $p.Handle # or the exit code is lost
Start-Sleep -Seconds 4
# a 32-bit program shows its 32-bit DLLs only to another one
$look = "(Get-Process -Id $($p.Id)).Modules | Where-Object { `$_.ModuleName -like 'faultrep*' -or `$_.ModuleName -like 'swlpad*' } | ForEach-Object { `$_.FileName }"
$loaded = @(& "$env:windir\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command $look)
if (-not $p.WaitForExit(30000)) { $p.Kill() }

$log = ''
if (Test-Path -LiteralPath (Join-Path $dir 'swlpad.log')) { $log = [IO.File]::ReadAllText((Join-Path $dir 'swlpad.log')) }
$ours = $log -match 'swlpad loaded in'
$core = $log -match 'core: started'
$text = @(
    "Windows $([Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion)",
    "faultrep.dll is on Windows' list of DLLs that always come from its own folder: $listed",
    "loaded: $(if ($ours) { 'OUR faultrep.dll' } elseif ($loaded -match 'faultrep') { 'the one of WINDOWS' } else { 'unknown' })",
    "our core started: $core",
    'modules in the program:') + @($loaded | ForEach-Object { "  $_" }) + @("exit code: $($p.ExitCode)", '', 'swlpad.log:', $log, 'what the program said:', [IO.File]::ReadAllText((Join-Path $dir 'out.txt')))
$text | ForEach-Object { Write-Host $_ }
if ($env:GITHUB_STEP_SUMMARY) { [IO.File]::AppendAllText($env:GITHUB_STEP_SUMMARY, "### Loader on Windows`n`n``````text`n$($text -join "`n")`n```````n") }
Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
if ($ours -and $core) { Write-Host 'PASS loader'; exit 0 }
Write-Host 'FAIL loader'
exit 1
