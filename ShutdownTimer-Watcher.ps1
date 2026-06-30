param(
    [int]$TotalSeconds,
    [string]$ShowOverlay = '0',
    [string]$EndTime
)

. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Common.ps1')
. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Theme.ps1')

$theme = Get-SteamTheme
$showCountdown = $ShowOverlay -eq '1'
$end = [datetime]::Parse($EndTime)
$warningSeconds = 120
$script:warningShown = $false

function Show-FinalWarning {
    if (Show-SteamConfirm -Title 'Apagado inminente' -Message "El PC se apagara en 2 minutos.`n`n¿Quieres cancelar el apagado?") {
        Cancel-ScheduledShutdown
        Show-SteamMessage -Title 'Cancelado' -Message 'Apagado cancelado.' -Type 'Info'
        return $true
    }
    return $false
}

function Test-ShutdownStillActive {
    return [bool](Get-ShutdownTimerState)
}

$form = New-Object System.Windows.Forms.Form
$form.Text = ''
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::Manual
$form.BackColor = $theme.BgMain
$form.Opacity = 0.96
$form.TopMost = $true
$form.ShowInTaskbar = $false
Initialize-SteamUiHelper
[SteamUiHelper]::ApplyRoundedForm($form, 10)

if ($showCountdown) {
    $form.Size = New-Object System.Drawing.Size(280, 86)
} else {
    $form.Size = New-Object System.Drawing.Size(220, 48)
}

$screen = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point(
    ($screen.Right - $form.Width - 18),
    ($screen.Top + 18)
)

$accentBar = New-Object System.Windows.Forms.Panel
$accentBar.Size = New-Object System.Drawing.Size(4, $form.Height)
$accentBar.Location = New-Object System.Drawing.Point(0, 0)
$accentBar.BackColor = $theme.Accent
$form.Controls.Add($accentBar)

$title = New-Object System.Windows.Forms.Label
$title.ForeColor = $theme.TextMuted
$title.Font = $theme.FontSmall
$title.AutoSize = $true
$form.Controls.Add($title)

$label = New-Object System.Windows.Forms.Label
$label.ForeColor = $theme.Accent
$label.AutoSize = $true
$form.Controls.Add($label)

if ($showCountdown) {
    $title.Text = 'APAGADO EN'
    $title.Location = New-Object System.Drawing.Point(14, 12)
    $label.Font = $theme.FontTimer
    $label.Location = New-Object System.Drawing.Point(12, 30)
    $label.Text = '00:00'
    $cancelBtn = New-SteamButton -Text 'Cancelar' -Size (New-Object System.Drawing.Size(100, 28)) -Location (New-Object System.Drawing.Point(168, 48)) -Theme $theme -Style 'Secondary'
} else {
    $title.Text = 'APAGADO PROGRAMADO'
    $title.Location = New-Object System.Drawing.Point(14, 8)
    $title.Visible = $false
    $label.Font = $theme.FontMain
    $label.Location = New-Object System.Drawing.Point(14, 12)
    $label.Text = 'Pulsa cancelar'
    $cancelBtn = New-SteamButton -Text 'Cancelar' -Size (New-Object System.Drawing.Size(100, 30)) -Location (New-Object System.Drawing.Point(110, 9)) -Theme $theme -Style 'Secondary'
}
$form.Controls.Add($cancelBtn)

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000

$ui = @{
    Form          = $form
    Timer         = $timer
    Title         = $title
    Label         = $label
    AccentBar     = $accentBar
    EndTime       = $end
    ShowCountdown = $showCountdown
    Theme         = $theme
}
$form.Tag = $ui
$timer.Tag = $ui

$cancelBtn.Add_Click({
    param($sender, $eventArgs)
    Cancel-ScheduledShutdown
    $ownerForm = $sender.FindForm()
    if ($ownerForm -and $ownerForm.Tag.Timer) {
        $ownerForm.Tag.Timer.Stop()
    }
    if ($ownerForm) {
        $ownerForm.Close()
    }
    Show-SteamMessage -Title 'Cancelado' -Message 'Apagado cancelado correctamente.' -Type 'Info'
})

$timer.Add_Tick({
    param($sender, $eventArgs)
    $ui = $sender.Tag
    if (-not $ui) { return }

    if (-not (Test-ShutdownStillActive)) {
        $sender.Stop()
        $ui.Form.Close()
        return
    }

    $remaining = $ui.EndTime - (Get-Date)
    if ($remaining.TotalSeconds -le 0) {
        $sender.Stop()
        Clear-ShutdownTimerState
        $ui.Form.Close()
        return
    }

    if ($ui.ShowCountdown) {
        $ui.Label.Text = Format-RemainingTime -Remaining $remaining
    } else {
        $ui.Label.Text = "Quedan $(Format-RemainingTime -Remaining $remaining)"
    }

    if (-not $script:warningShown -and $remaining.TotalSeconds -le $warningSeconds) {
        $script:warningShown = $true
        $ui.Form.BackColor = $ui.Theme.WarningBg
        $ui.AccentBar.BackColor = $ui.Theme.Warning
        if ($ui.ShowCountdown) {
            $ui.Title.Text = 'APAGADO EN 2 MIN'
            $ui.Title.ForeColor = $ui.Theme.Warning
            $ui.Label.ForeColor = [System.Drawing.Color]::FromArgb(255, 190, 120)
        } else {
            $ui.Label.ForeColor = $ui.Theme.Warning
        }
        if (Show-FinalWarning) {
            $sender.Stop()
            $ui.Form.Close()
        }
    }
})
$timer.Start()

[System.Windows.Forms.Application]::Run($form)
exit 0