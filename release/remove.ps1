# Takes SWL Controller out of the game again, your settings (swlpad.ini) too. Right-click > "Run with PowerShell". The same as .\install.ps1 -Remove
param([string]$Game = $env:SWL_DIR, [switch]$Quiet)
& (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'install.ps1') -Remove -Game $Game -Quiet:$Quiet
exit $LASTEXITCODE
