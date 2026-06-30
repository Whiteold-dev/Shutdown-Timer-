$script:ShutdownTimerBase = $PSScriptRoot
$script:ShutdownTimerData = Join-Path $env:LOCALAPPDATA 'ShutdownTimer'
if (-not (Test-Path $script:ShutdownTimerData)) {
    New-Item -ItemType Directory -Path $script:ShutdownTimerData -Force | Out-Null
}
$script:ShutdownTimerState = Join-Path $script:ShutdownTimerData 'state.json'

function Get-ShutdownTimerState {
    if (-not (Test-Path $script:ShutdownTimerState)) {
        return $null
    }
    try {
        return Get-Content $script:ShutdownTimerState -Raw | ConvertFrom-Json
    } catch {
        return $null
    }
}

function Set-ShutdownTimerState {
    param([psobject]$State)
    $State | ConvertTo-Json -Depth 4 | Set-Content $script:ShutdownTimerState -Encoding UTF8
}

function Clear-ShutdownTimerState {
    if (Test-Path $script:ShutdownTimerState) {
        Remove-Item $script:ShutdownTimerState -Force
    }
}

function Stop-ShutdownTimerWatcher {
    param([int]$ExceptProcessId = 0)

    $state = Get-ShutdownTimerState
    if ($state -and $state.WatcherPid -and $state.WatcherPid -ne $ExceptProcessId) {
        Stop-Process -Id $state.WatcherPid -Force -ErrorAction SilentlyContinue
    }
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
        Where-Object {
            $_.CommandLine -like '*ShutdownTimer-Watcher.ps1*' -and
            $_.ProcessId -ne $ExceptProcessId
        } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

function Cancel-ScheduledShutdown {
    shutdown.exe /a 2>$null | Out-Null
    Clear-ShutdownTimerState
    Stop-ShutdownTimerWatcher -ExceptProcessId $PID
}

function Start-HiddenPowerShell {
    param([string]$ArgumentString)

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $psi.Arguments = $ArgumentString
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    return [System.Diagnostics.Process]::Start($psi)
}

function Start-ShutdownTimerWatcher {
    param(
        [int]$TotalSeconds,
        [bool]$ShowOverlay
    )

    $watcherPath = Join-Path $script:ShutdownTimerBase 'ShutdownTimer-Watcher.ps1'
    $endTime = (Get-Date).AddSeconds($TotalSeconds)
    $showArg = if ($ShowOverlay) { '1' } else { '0' }
    $argString = @(
        '-NoProfile',
        '-STA',
        '-ExecutionPolicy Bypass',
        '-WindowStyle Hidden',
        '-File', "`"$watcherPath`"",
        '-TotalSeconds', $TotalSeconds,
        '-ShowOverlay', $showArg,
        '-EndTime', "`"$($endTime.ToString('o'))`""
    ) -join ' '

    $proc = Start-HiddenPowerShell -ArgumentString $argString

    Set-ShutdownTimerState -State ([pscustomobject]@{
        TotalSeconds = $TotalSeconds
        EndTime      = $endTime.ToString('o')
        ShowOverlay  = $ShowOverlay
        WatcherPid   = $proc.Id
        StartedAt    = (Get-Date).ToString('o')
    })

    return $proc.Id
}

function Format-RemainingTime {
    param([TimeSpan]$Remaining)
    if ($Remaining.TotalHours -ge 1) {
        return '{0:D2}:{1:D2}:{2:D2}' -f [int]$Remaining.TotalHours, $Remaining.Minutes, $Remaining.Seconds
    }
    return '{0:D2}:{1:D2}' -f [int]$Remaining.TotalMinutes, $Remaining.Seconds
}

function Get-TimeOptionLabel {
    param([int]$Seconds)
    switch ($Seconds) {
        1800  { return '30 minutos' }
        3600  { return '1 hora' }
        7200  { return '2 horas' }
        10800 { return '3 horas' }
        14400 { return '4 horas' }
        default {
            $hours = [int][math]::Floor($Seconds / 3600)
            $minutes = [int][math]::Floor(($Seconds % 3600) / 60)
            if ($hours -gt 0 -and $minutes -gt 0) {
                return "$hours h $minutes min"
            }
            if ($hours -gt 0) {
                return if ($hours -eq 1) { '1 hora' } else { "$hours horas" }
            }
            return if ($minutes -eq 1) { '1 minuto' } else { "$minutes minutos" }
        }
    }
}

function Get-CustomTimeSeconds {
    param(
        [int]$Hours,
        [int]$Minutes
    )

    if ($Hours -lt 0 -or $Minutes -lt 0 -or $Minutes -gt 59) {
        return $null
    }

    $seconds = ($Hours * 3600) + ($Minutes * 60)
    if ($seconds -lt 60) {
        return $null
    }

    return $seconds
}