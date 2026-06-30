. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Common.ps1')
. (Join-Path (Split-Path -Parent $PSCommandPath) 'ShutdownTimer-Theme.ps1')

$theme = Get-SteamTheme
$script:CustomOptionIndex = 5
$timeOptions = @(
    @{ Label = '30 minutos'; Seconds = 1800 }
    @{ Label = '1 hora';     Seconds = 3600 }
    @{ Label = '2 horas';    Seconds = 7200 }
    @{ Label = '3 horas';    Seconds = 10800 }
    @{ Label = '4 horas';    Seconds = 14400 }
    @{ Label = 'Personalizado'; Seconds = -1 }
)

$form = New-Object System.Windows.Forms.Form
$form.Text = ''
$form.Size = New-Object System.Drawing.Size(420, 460)
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.BackColor = $theme.BgMain
$form.Font = $theme.FontMain
$form.ForeColor = $theme.Text

$header = New-Object System.Windows.Forms.Panel
$header.Dock = [System.Windows.Forms.DockStyle]::Top
$header.Height = 52
$header.BackColor = $theme.BgDark
$form.Controls.Add($header)

$headerTitle = New-Object System.Windows.Forms.Label
$headerTitle.Text = 'PROGRAMAR APAGADO'
$headerTitle.ForeColor = $theme.Accent
$headerTitle.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 13)
$headerTitle.AutoSize = $false
$headerTitle.Size = New-Object System.Drawing.Size(300, 22)
$headerTitle.Location = New-Object System.Drawing.Point(18, 12)
$header.Controls.Add($headerTitle)

$headerSub = New-Object System.Windows.Forms.Label
$headerSub.Text = 'Temporizador del sistema'
$headerSub.ForeColor = $theme.TextMuted
$headerSub.Font = $theme.FontSmall
$headerSub.AutoSize = $false
$headerSub.Size = New-Object System.Drawing.Size(300, 18)
$headerSub.Location = New-Object System.Drawing.Point(20, 32)
$header.Controls.Add($headerSub)

$footer = New-Object System.Windows.Forms.Panel
$footer.Dock = [System.Windows.Forms.DockStyle]::Bottom
$footer.Height = 58
$footer.BackColor = $theme.BgDark
$form.Controls.Add($footer)

$content = New-Object System.Windows.Forms.Panel
$content.Dock = [System.Windows.Forms.DockStyle]::Fill
$content.BackColor = $theme.BgMain
$form.Controls.Add($content)
$form.Controls.SetChildIndex($content, 1)

$sectionTitle = New-Object System.Windows.Forms.Label
$sectionTitle.Text = 'TIEMPO DE ESPERA'
$sectionTitle.ForeColor = $theme.TextMuted
$sectionTitle.Font = $theme.FontSmall
$sectionTitle.AutoSize = $true
$sectionTitle.Location = New-Object System.Drawing.Point(20, 16)
$content.Controls.Add($sectionTitle)

$listPanel = New-SteamRoundedPanel -Location (New-Object System.Drawing.Point(20, 38)) -Size (New-Object System.Drawing.Size(364, 176)) -Theme $theme -BackColor $theme.BgInput -Radius 10
$content.Controls.Add($listPanel)

$list = New-Object System.Windows.Forms.ListBox
$list.Location = New-Object System.Drawing.Point(8, 8)
$list.Size = New-Object System.Drawing.Size(348, 168)
foreach ($opt in $timeOptions) {
    [void]$list.Items.Add($opt.Label)
}
$list.SelectedIndex = 2
Enable-SteamListBox -ListBox $list -Theme $theme
$listPanel.Controls.Add($list)

$customPanel = New-SteamRoundedPanel -Location (New-Object System.Drawing.Point(20, 224)) -Size (New-Object System.Drawing.Size(364, 96)) -Theme $theme -BackColor $theme.BgPanel -Radius 10
$customPanel.Visible = $false
$content.Controls.Add($customPanel)

$hoursField = New-SteamTimeField -Label 'Horas' -Location (New-Object System.Drawing.Point(14, 10)) -Min 0 -Max 48 -Value 0 -Theme $theme
$customPanel.Controls.Add($hoursField)
$hoursField.SetPanelColor($theme.BgPanel, $true)

$minutesField = New-SteamTimeField -Label 'Minutos' -Location (New-Object System.Drawing.Point(184, 10)) -Min 0 -Max 59 -Value 45 -Theme $theme
$customPanel.Controls.Add($minutesField)
$minutesField.SetPanelColor($theme.BgPanel, $true)

$customHint = New-Object System.Windows.Forms.Label
$customHint.Text = 'Minimo 1 minuto'
$customHint.ForeColor = $theme.TextMuted
$customHint.Font = $theme.FontSmall
$customHint.AutoSize = $true
$customHint.BackColor = $theme.BgPanel
$customHint.Location = New-Object System.Drawing.Point(14, 82)
$customPanel.Controls.Add($customHint)

$overlayCheck = New-Object System.Windows.Forms.CheckBox
$overlayCheck.Text = 'Mostrar cuenta regresiva grande en pantalla'
$overlayCheck.AutoSize = $true
$overlayCheck.Location = New-Object System.Drawing.Point(20, 330)
$overlayCheck.Checked = $true
$overlayCheck.ForeColor = $theme.Text
$overlayCheck.BackColor = $theme.BgMain
$overlayCheck.Font = $theme.FontMain
$content.Controls.Add($overlayCheck)

$info = New-Object System.Windows.Forms.Label
$info.Text = 'A los 2 minutos del apagado aparecera un aviso para cancelarlo.'
$info.Location = New-Object System.Drawing.Point(20, 360)
$info.Size = New-Object System.Drawing.Size(364, 36)
$info.ForeColor = $theme.TextMuted
$info.Font = $theme.FontSmall
$content.Controls.Add($info)

$status = New-Object System.Windows.Forms.Label
$status.Text = ''
$status.Location = New-Object System.Drawing.Point(20, 394)
$status.Size = New-Object System.Drawing.Size(364, 20)
$status.ForeColor = $theme.Success
$status.Font = $theme.FontSmall
$content.Controls.Add($status)

$cancelNowBtn = New-SteamButton -Text 'Cancelar apagado ahora' -Size (New-Object System.Drawing.Size(364, 36)) -Location (New-Object System.Drawing.Point(20, 224)) -Theme $theme -Style 'Secondary'
$cancelNowBtn.Visible = $false
$cancelNowBtn.Add_Click({
    Cancel-ScheduledShutdown
    $status.Text = 'Apagado cancelado.'
    $cancelNowBtn.Visible = $false
    Show-SteamMessage -Title 'Cancelado' -Message 'Apagado cancelado correctamente.' -Type 'Info'
})
$content.Controls.Add($cancelNowBtn)

$updateActiveState = {
    $state = Get-ShutdownTimerState
    if ($state) {
        $endActive = [datetime]::Parse($state.EndTime)
        $remainingActive = $endActive - (Get-Date)
        if ($remainingActive.TotalSeconds -gt 0) {
            $status.Text = "ACTIVO - quedan $(Format-RemainingTime -Remaining $remainingActive)"
            $cancelNowBtn.Visible = $true
            if ($list.SelectedIndex -ne $script:CustomOptionIndex) {
                $cancelNowBtn.Location = New-Object System.Drawing.Point(20, 224)
            }
            return
        }
    }
    $cancelNowBtn.Visible = $false
    if (-not $status.Text -or -not $status.Text.StartsWith('Apagado cancelado')) {
        if ($status.Text -ne 'Apagado cancelado.') {
            $status.Text = ''
        }
    }
}

$updateCustomSection = {
    $isCustom = ($list.SelectedIndex -eq $script:CustomOptionIndex)
    $customPanel.Visible = $isCustom

    if ($isCustom) {
        $customPanel.BackColor = $theme.BgPanel
        $customHint.BackColor = $theme.BgPanel
        $hoursField.SetPanelColor($theme.BgPanel, $true)
        $minutesField.SetPanelColor($theme.BgPanel, $true)
        $overlayCheck.Location = New-Object System.Drawing.Point(20, 330)
        $info.Location = New-Object System.Drawing.Point(20, 360)
        $status.Location = New-Object System.Drawing.Point(20, 394)
        if ($cancelNowBtn.Visible) {
            $cancelNowBtn.Location = New-Object System.Drawing.Point(20, 418)
        }
        $form.Size = New-Object System.Drawing.Size(420, $(if ($cancelNowBtn.Visible) { 570 } else { 530 }))
    } else {
        $overlayCheck.Location = New-Object System.Drawing.Point(20, 224)
        $info.Location = New-Object System.Drawing.Point(20, 254)
        $status.Location = New-Object System.Drawing.Point(20, 288)
        if ($cancelNowBtn.Visible) {
            $cancelNowBtn.Location = New-Object System.Drawing.Point(20, 224)
            $overlayCheck.Location = New-Object System.Drawing.Point(20, 268)
            $info.Location = New-Object System.Drawing.Point(20, 298)
            $status.Location = New-Object System.Drawing.Point(20, 332)
        }
        $form.Size = New-Object System.Drawing.Size(420, $(if ($cancelNowBtn.Visible) { 500 } else { 460 }))
    }
    & $updateActiveState
}

$list.Add_SelectedIndexChanged($updateCustomSection)

$activeTimer = New-Object System.Windows.Forms.Timer
$activeTimer.Interval = 1000
$activeTimer.Add_Tick({
    & $updateActiveState
    & $updateCustomSection
})
$form.Add_Load({
    $activeTimer.Start()
    & $updateCustomSection
})

$startBtn = New-SteamButton -Text 'Programar' -Size (New-Object System.Drawing.Size(120, 34)) -Location (New-Object System.Drawing.Point(276, 12)) -Theme $theme -Style 'Primary'
$startBtn.Add_Click({
    if ($list.SelectedIndex -eq $script:CustomOptionIndex) {
        $seconds = Get-CustomTimeSeconds -Hours $hoursField.GetValue() -Minutes $minutesField.GetValue()
        if (-not $seconds) {
            Show-SteamMessage -Title 'Tiempo invalido' -Message 'Introduce un tiempo valido (minimo 1 minuto).' -Type 'Warning'
            return
        }
        $label = Get-TimeOptionLabel -Seconds $seconds
    } else {
        $selected = $timeOptions[$list.SelectedIndex]
        $seconds = $selected.Seconds
        $label = $selected.Label
    }

    $showOverlay = $overlayCheck.Checked
    $endTime = (Get-Date).AddSeconds($seconds)

    Cancel-ScheduledShutdown
    shutdown.exe /s /t $seconds /c "Apagado programado: $label" | Out-Null

    if ($LASTEXITCODE -ne 0) {
        Show-SteamMessage -Title 'Error' -Message 'No se pudo programar el apagado.' -Type 'Error'
        return
    }

    Start-ShutdownTimerWatcher -TotalSeconds $seconds -ShowOverlay $showOverlay | Out-Null

    $overlayText = if ($showOverlay) { "`n`nCuenta regresiva visible en pantalla." } else { '' }
    Show-SteamMessage -Title 'Apagado programado' -Message "Tiempo: $label`nHora estimada: $($endTime.ToString('HH:mm')).$overlayText`n`nA los 2 minutos podras cancelarlo." -Type 'Info'

    & $updateActiveState
})
$footer.Controls.Add($startBtn)

$cancelBtn = New-SteamButton -Text 'Cancelar' -Size (New-Object System.Drawing.Size(110, 34)) -Location (New-Object System.Drawing.Point(156, 12)) -Theme $theme -Style 'Secondary'
$cancelBtn.Add_Click({
    Cancel-ScheduledShutdown
    $status.Text = 'Apagado cancelado.'
    $cancelNowBtn.Visible = $false
    Show-SteamMessage -Title 'Cancelado' -Message 'Apagado cancelado correctamente.' -Type 'Info'
})
$footer.Controls.Add($cancelBtn)

Enable-SteamFormChrome -Form $form -Theme $theme -Radius $theme.CornerRadius -DraggableHeader -HeaderPanel $header -AddCloseButton
$form.KeyPreview = $true
$form.Add_KeyDown({
    param($sender, $eventArgs)
    if ($eventArgs.KeyCode -eq [System.Windows.Forms.Keys]::Escape) {
        $sender.Close()
    }
})

[void]$form.ShowDialog()
exit 0