@echo off
rem Takes SWL Enhanced out of the game again, your settings (swlpad.ini) too: double-click this file. The logs of the last starts stay for a report; started with -All it takes them, too.
rem It starts install.ps1 beside it, if Windows lets scripts run here. If not, it only says so and shows the line to paste. No setting of Windows is changed.
setlocal
if not exist "%~dp0install.ps1" goto packed
if not exist "%~dp0mod\" goto packed
set "PSModulePath="
set "SWL_HERE=%~dp0install.ps1"
set "SWL_PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
rem 3: no scripts may run here, or only signed ones, and ours are not; or that holds for files from the internet, and Windows has marked this one as such
"%SWL_PS%" -NoLogo -NoProfile -Command "$p = [string](Get-ExecutionPolicy); if ($p -eq 'Restricted' -or $p -eq 'AllSigned') { exit 3 }; if ($p -eq 'RemoteSigned' -and ((Get-Content -LiteralPath $env:SWL_HERE -Stream Zone.Identifier -ErrorAction SilentlyContinue) -match 'ZoneId=[34]')) { exit 3 }; exit 0"
if errorlevel 4 goto run
if errorlevel 3 goto closed
:run
"%SWL_PS%" -NoLogo -NoProfile -File "%~dp0install.ps1" -Remove %*
if not errorlevel 1 exit /b 0
echo.
echo It did not work. If nothing above says why, Windows probably does not let scripts run here. Then use the line below.
goto line
:closed
echo Windows does not let this script run on this computer. That is the usual setting, and nothing is broken. Nothing was changed.
:line
echo.
echo One line in PowerShell removes it instead:
echo   1. Open PowerShell: Start, type PowerShell, press Enter. No administrator is needed.
echo   2. Copy this line: mark it here with the mouse and press Enter. Paste it there with a right click and press Enter:
echo.
echo @LINE@
echo.
echo It takes out the mod and your settings (swlpad.ini), as this file would have.
pause
exit /b 1
:packed
echo The other files are missing. Right-click the zip, choose "Extract All", and start this again in the folder that opens.
pause
exit /b 1
