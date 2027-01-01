# Takes SWL Enhanced out of the game again, your settings (swlpad.ini) too; the logs of the last starts stay for a report, with -All they go as well. Right-click > "Run with PowerShell". The same as .\install.ps1 -Remove (-All)
param([string]$Game = $env:SWL_DIR, [switch]$All, [switch]$Quiet)
& (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'install.ps1') -Remove -Game $Game -All:$All -Quiet:$Quiet
exit $LASTEXITCODE
