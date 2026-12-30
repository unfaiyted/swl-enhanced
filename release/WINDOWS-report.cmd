@echo off
rem Writes swlpad-report.txt for us, when something does not work: double-click this file. It sends nothing.
rem It starts install.ps1 beside it, for this one time without the question whether scripts may run. No setting of Windows is changed.
setlocal
if not exist "%~dp0install.ps1" goto packed
if not exist "%~dp0mod\" goto packed
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" -Report %*
if not errorlevel 1 exit /b 0
echo.
echo It did not work. If nothing above says why, PowerShell is not allowed to run scripts on this computer.
pause
exit /b 1
:packed
echo The other files are missing. Right-click the zip, choose "Extract All", and start this again in the folder that opens.
pause
exit /b 1
