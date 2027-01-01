# Takes SWL Enhanced out of the game again, your settings (swlpad.ini) too. The same as .\install.ps1 -Remove in a PowerShell window
param([string]$Game = $env:SWL_DIR, [switch]$Quiet)
& (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'install.ps1') -Remove -Game $Game -Quiet:$Quiet
exit $LASTEXITCODE
