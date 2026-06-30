. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Common.ps1')
. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Theme.ps1')

$hadShutdown = $false
$state = Get-ShutdownTimerState
if ($state) { $hadShutdown = $true }

shutdown.exe /a 2>$null | Out-Null
if ($LASTEXITCODE -eq 0) { $hadShutdown = $true }

Cancel-ScheduledShutdown

if ($hadShutdown) {
    Show-SteamMessage -Title 'Cancelar apagado' -Message 'Apagado cancelado correctamente.' -Type 'Info'
} else {
    Show-SteamMessage -Title 'Cancelar apagado' -Message 'No hay ningun apagado programado.' -Type 'Warning'
}