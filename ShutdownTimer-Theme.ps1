function Initialize-SteamUiHelper {
    if ('SteamUiHelper' -as [type]) { return }

    $helperRoot = Join-Path $env:LOCALAPPDATA 'ShutdownTimer'
    if (-not (Test-Path $helperRoot)) {
        New-Item -ItemType Directory -Path $helperRoot -Force | Out-Null
    }
    $dllPath = Join-Path $helperRoot 'SteamUiHelper.dll'
    $versionPath = Join-Path $helperRoot 'SteamUiHelper.version'
    $helperVersion = '1'

    if ((Test-Path $dllPath) -and (Test-Path $versionPath) -and ((Get-Content $versionPath -Raw).Trim() -eq $helperVersion)) {
        try {
            Add-Type -Path $dllPath -ErrorAction Stop
            return
        } catch {
            Remove-Item $dllPath, $versionPath -Force -ErrorAction SilentlyContinue
        }
    }

    $csDefinition = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Runtime.InteropServices;
using System.Windows.Forms;

public static class SteamUiHelper
{
    public const int WM_NCLBUTTONDOWN = 0xA1;
    public const int HTCAPTION = 0x2;

    [DllImport("user32.dll")]
    public static extern bool ReleaseCapture();

    [DllImport("user32.dll")]
    public static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);

    public static GraphicsPath CreateRoundedPath(Rectangle bounds, int radius)
    {
        int d = radius * 2;
        GraphicsPath path = new GraphicsPath();
        if (radius <= 0)
        {
            path.AddRectangle(bounds);
            return path;
        }
        path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
        path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
        path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
        path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
        path.CloseFigure();
        return path;
    }

    public static void ApplyRoundedForm(Form form, int radius)
    {
        form.FormBorderStyle = FormBorderStyle.None;
        UpdateFormRegion(form, radius);
        form.Resize += delegate { UpdateFormRegion(form, radius); };
    }

    public static void UpdateFormRegion(Form form, int radius)
    {
        using (GraphicsPath path = CreateRoundedPath(new Rectangle(0, 0, form.Width, form.Height), radius))
        {
            form.Region = new Region(path);
        }
    }

    public static void BeginDrag(Form form)
    {
        ReleaseCapture();
        SendMessage(form.Handle, WM_NCLBUTTONDOWN, HTCAPTION, 0);
    }

    public const int SB_VERT = 1;
    public const int SB_HORZ = 0;
    public const int SB_BOTH = 3;
    public const int GWL_STYLE = -16;
    public const int WS_VSCROLL = 0x00200000;
    public const int WS_HSCROLL = 0x00100000;

    [DllImport("user32.dll")]
    public static extern bool ShowScrollBar(IntPtr hWnd, int wBar, bool bShow);

    [DllImport("user32.dll", EntryPoint = "GetWindowLong")]
    private static extern int GetWindowLong32(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll", EntryPoint = "GetWindowLongPtr")]
    private static extern IntPtr GetWindowLongPtr64(IntPtr hWnd, int nIndex);

    [DllImport("user32.dll", EntryPoint = "SetWindowLong")]
    private static extern int SetWindowLong32(IntPtr hWnd, int nIndex, int dwNewLong);

    [DllImport("user32.dll", EntryPoint = "SetWindowLongPtr")]
    private static extern IntPtr SetWindowLongPtr64(IntPtr hWnd, int nIndex, IntPtr dwNewLong);

    private static int GetWindowLong(IntPtr hWnd, int nIndex)
    {
        if (IntPtr.Size == 8)
        {
            return (int)GetWindowLongPtr64(hWnd, nIndex);
        }
        return GetWindowLong32(hWnd, nIndex);
    }

    private static void SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong)
    {
        if (IntPtr.Size == 8)
        {
            SetWindowLongPtr64(hWnd, nIndex, new IntPtr(dwNewLong));
            return;
        }
        SetWindowLong32(hWnd, nIndex, dwNewLong);
    }

    public static void HideNativeScrollBars(Control control)
    {
        EventHandler apply = delegate
        {
            if (!control.IsHandleCreated)
            {
                return;
            }

            ShowScrollBar(control.Handle, SB_BOTH, false);

            int style = GetWindowLong(control.Handle, GWL_STYLE);
            style &= ~WS_VSCROLL;
            style &= ~WS_HSCROLL;
            SetWindowLong(control.Handle, GWL_STYLE, style);
            ShowScrollBar(control.Handle, SB_BOTH, false);
        };

        apply(null, EventArgs.Empty);
        control.HandleCreated += apply;
        control.Resize += apply;
        control.VisibleChanged += apply;
    }
}
"@

    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    Add-Type -ReferencedAssemblies @('System.Drawing', 'System.Windows.Forms') `
        -TypeDefinition $csDefinition -OutputAssembly $dllPath -OutputType Library
    Set-Content -Path $versionPath -Value $helperVersion -Encoding ASCII -NoNewline
}

function Get-SteamTheme {
    Initialize-SteamUiHelper
    return @{
        BgDark       = [System.Drawing.Color]::FromArgb(23, 26, 33)
        BgMain       = [System.Drawing.Color]::FromArgb(27, 40, 56)
        BgPanel      = [System.Drawing.Color]::FromArgb(42, 71, 94)
        BgPanelHover = [System.Drawing.Color]::FromArgb(61, 107, 138)
        BgInput      = [System.Drawing.Color]::FromArgb(32, 50, 66)
        Accent       = [System.Drawing.Color]::FromArgb(102, 192, 244)
        Text         = [System.Drawing.Color]::FromArgb(199, 213, 224)
        TextMuted    = [System.Drawing.Color]::FromArgb(143, 152, 160)
        BtnPrimary   = [System.Drawing.Color]::FromArgb(92, 126, 16)
        BtnPrimaryHover = [System.Drawing.Color]::FromArgb(111, 150, 22)
        BtnSecondary = [System.Drawing.Color]::FromArgb(46, 74, 98)
        BtnSecondaryHover = [System.Drawing.Color]::FromArgb(61, 107, 138)
        Border       = [System.Drawing.Color]::FromArgb(48, 72, 92)
        BorderSoft   = [System.Drawing.Color]::FromArgb(38, 58, 76)
        CornerRadius = 12
        Success      = [System.Drawing.Color]::FromArgb(164, 208, 7)
        Warning      = [System.Drawing.Color]::FromArgb(199, 110, 45)
        WarningBg    = [System.Drawing.Color]::FromArgb(74, 42, 26)
        FontMain     = New-Object System.Drawing.Font('Segoe UI', 10)
        FontTitle    = New-Object System.Drawing.Font('Segoe UI Semibold', 12)
        FontSmall    = New-Object System.Drawing.Font('Segoe UI', 8.5)
        FontTimer    = New-Object System.Drawing.Font('Segoe UI Semibold', 17)
    }
}

function Set-SteamControlColors {
    param(
        $Control,
        $Theme,
        [System.Drawing.Color]$BackColor,
        [System.Drawing.Color]$ForeColor
    )
    $Control.BackColor = $BackColor
    $Control.ForeColor = $ForeColor
    if ($Control -is [System.Windows.Forms.TextBoxBase]) {
        $Control.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    }
}

function New-SteamButton {
    param(
        [string]$Text,
        [System.Drawing.Size]$Size,
        [System.Drawing.Point]$Location,
        $Theme,
        [ValidateSet('Primary', 'Secondary')]
        [string]$Style = 'Secondary'
    )

    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = $Text
    $btn.Size = $Size
    $btn.Location = $Location
    $btn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
    $btn.Font = $Theme.FontMain
    $btn.Cursor = [System.Windows.Forms.Cursors]::Hand

    if ($Style -eq 'Primary') {
        $btn.BackColor = $Theme.BtnPrimary
        $btn.ForeColor = [System.Drawing.Color]::White
        $btn.FlatAppearance.BorderSize = 0
        $btn.Add_MouseEnter({ $btn.BackColor = $Theme.BtnPrimaryHover })
        $btn.Add_MouseLeave({ $btn.BackColor = $Theme.BtnPrimary })
    } else {
        $btn.BackColor = $Theme.BtnSecondary
        $btn.ForeColor = $Theme.Text
        $btn.FlatAppearance.BorderSize = 0
        $btn.Add_MouseEnter({
            $btn.BackColor = $Theme.BtnSecondaryHover
            $btn.ForeColor = $Theme.Accent
        })
        $btn.Add_MouseLeave({
            $btn.BackColor = $Theme.BtnSecondary
            $btn.ForeColor = $Theme.Text
        })
    }

    Enable-SteamRoundedRegion -Control $btn -Radius 8
    return $btn
}

function Enable-SteamRoundedRegion {
    param(
        $Control,
        [int]$Radius = 10
    )

    Initialize-SteamUiHelper

    $update = {
        if ($Control.Width -le 0 -or $Control.Height -le 0) { return }
        $rect = New-Object System.Drawing.Rectangle(0, 0, $Control.Width, $Control.Height)
        $path = [SteamUiHelper]::CreateRoundedPath($rect, $Radius)
        $Control.Region = New-Object System.Drawing.Region($path)
        $path.Dispose()
    }

    if ($Control.IsHandleCreated) { & $update }
    $Control.Add_HandleCreated($update)
    $Control.Add_Resize($update)
}

function Enable-SteamRoundedControl {
    param(
        $Control,
        $Theme,
        [int]$Radius = 10,
        [System.Drawing.Color]$FillColor = $null
    )

    if (-not $FillColor) {
        $FillColor = $Control.BackColor
    }

    $Control.Add_Paint({
        param($sender, $e)
        $e.Graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $rect = New-Object System.Drawing.Rectangle(0, 0, ($sender.Width - 1), ($sender.Height - 1))
        $path = [SteamUiHelper]::CreateRoundedPath($rect, $Radius)
        $brush = New-Object System.Drawing.SolidBrush($sender.BackColor)
        $e.Graphics.FillPath($brush, $path)
        $brush.Dispose()
        $path.Dispose()
    })
}

function New-SteamRoundedPanel {
    param(
        [System.Drawing.Point]$Location,
        [System.Drawing.Size]$Size,
        $Theme,
        [System.Drawing.Color]$BackColor = $null,
        [int]$Radius = 10
    )

    if (-not $BackColor) {
        $BackColor = $Theme.BgInput
    }

    Initialize-SteamUiHelper

    $panel = New-Object System.Windows.Forms.Panel
    $panel.Location = $Location
    $panel.Size = $Size
    $panel.BackColor = $BackColor
    Enable-SteamRoundedRegion -Control $panel -Radius $Radius

    return $panel
}

function Enable-SteamFormChrome {
    param(
        $Form,
        $Theme,
        [int]$Radius = 12,
        [switch]$DraggableHeader,
        $HeaderPanel = $null,
        [switch]$AddCloseButton,
        [switch]$RoundClip
    )

    Initialize-SteamUiHelper

    $Form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::None
    $Form.BackColor = $Theme.BgMain

    if ($RoundClip) {
        [SteamUiHelper]::ApplyRoundedForm($Form, $Radius)
    }

    if ($AddCloseButton) {
        $closeBtn = New-Object System.Windows.Forms.Button
        $closeBtn.Name = 'SteamCloseButton'
        $closeBtn.Text = [char]0x00D7
        $closeBtn.Size = New-Object System.Drawing.Size(40, 32)
        $closeBtn.FlatStyle = [System.Windows.Forms.FlatStyle]::Flat
        $closeBtn.FlatAppearance.BorderSize = 0
        $closeBtn.BackColor = $Theme.BgDark
        $closeBtn.ForeColor = $Theme.TextMuted
        $closeBtn.Font = New-Object System.Drawing.Font('Segoe UI', 14)
        $closeBtn.Cursor = [System.Windows.Forms.Cursors]::Hand
        $closeBtn.TabStop = $false
        $closeBtn.Anchor = [System.Windows.Forms.AnchorStyles]::Top -bor [System.Windows.Forms.AnchorStyles]::Right

        $accentColor = $Theme.Accent
        $mutedColor = $Theme.TextMuted
        $darkColor = $Theme.BgDark
        $hoverColor = $Theme.BtnSecondary

        $closeBtn.Add_MouseEnter({
            param($sender, $eventArgs)
            $sender.ForeColor = $accentColor
            $sender.BackColor = $hoverColor
        })
        $closeBtn.Add_MouseLeave({
            param($sender, $eventArgs)
            $sender.ForeColor = $mutedColor
            $sender.BackColor = $darkColor
        })
        $closeBtn.Add_Click({
            param($sender, $eventArgs)
            $owner = $sender.FindForm()
            if ($owner) { $owner.Close() }
        })

        if ($HeaderPanel) {
            $HeaderPanel.Controls.Add($closeBtn)
        } else {
            $Form.Controls.Add($closeBtn)
        }
    }

    $startDrag = {
        param($sender, $eventArgs)
        if ($eventArgs.Button -ne [System.Windows.Forms.MouseButtons]::Left) { return }
        if ($sender.Name -eq 'SteamCloseButton') { return }
        $owner = $sender.FindForm()
        if ($owner) { [SteamUiHelper]::BeginDrag($owner) }
    }

    $positionClose = {
        param($sender, $eventArgs)
        $owner = if ($sender -is [System.Windows.Forms.Form]) { $sender } else { $sender.FindForm() }
        if (-not $owner) { return }

        foreach ($ctrl in $owner.Controls) {
            if ($ctrl.Dock -ne [System.Windows.Forms.DockStyle]::Top) { continue }
            $ctrl.BringToFront()
            $cb = $ctrl.Controls['SteamCloseButton']
            if ($cb) {
                $cb.Location = New-Object System.Drawing.Point(
                    ($ctrl.ClientSize.Width - $cb.Width - 10), 10
                )
                $cb.BringToFront()
            }
            break
        }

        if (-not $HeaderPanel) {
            $cb = $owner.Controls['SteamCloseButton']
            if ($cb) {
                $cb.Location = New-Object System.Drawing.Point(
                    ($owner.ClientSize.Width - $cb.Width - 10), 8
                )
                $cb.BringToFront()
            }
        }
    }

    if ($DraggableHeader -and $HeaderPanel) {
        $HeaderPanel.Add_MouseDown($startDrag)
        foreach ($child in @($HeaderPanel.Controls)) {
            if ($child.Name -eq 'SteamCloseButton') { continue }
            $child.Add_MouseDown($startDrag)
        }
    }

    $Form.Add_Load($positionClose)
    if ($HeaderPanel) {
        $HeaderPanel.Add_SizeChanged($positionClose)
        $HeaderPanel.Add_ControlAdded({
            param($sender, $eventArgs)
            if ($eventArgs.Control.Name -eq 'SteamCloseButton') { return }
            $eventArgs.Control.Add_MouseDown($startDrag)
        })
    }
}

function Enable-SteamListBox {
    param(
        $ListBox,
        $Theme
    )

    $ListBox.DrawMode = [System.Windows.Forms.DrawMode]::OwnerDrawFixed
    $ListBox.ItemHeight = 28
    $ListBox.BorderStyle = [System.Windows.Forms.BorderStyle]::None
    $ListBox.BackColor = $Theme.BgInput
    $ListBox.ForeColor = $Theme.Text
    $ListBox.Font = $Theme.FontMain
    $ListBox.IntegralHeight = $false
    Initialize-SteamUiHelper
    [SteamUiHelper]::HideNativeScrollBars($ListBox)
    $ListBox.Add_HandleCreated({
        param($sender, $eventArgs)
        [SteamUiHelper]::HideNativeScrollBars($sender)
    })

    $ListBox.Add_DrawItem({
        param($sender, $e)
        if ($e.Index -lt 0) { return }

        $selected = (($e.State -band [System.Windows.Forms.DrawItemState]::Selected) -ne 0)
        $bg = if ($selected) { $Theme.BgPanelHover } else { $Theme.BgInput }
        $fg = if ($selected) { $Theme.Accent } else { $Theme.Text }

        $e.Graphics.FillRectangle((New-Object System.Drawing.SolidBrush($bg)), $e.Bounds)

        if ($selected) {
            $accentRect = New-Object System.Drawing.Rectangle($e.Bounds.X, $e.Bounds.Y, 4, $e.Bounds.Height)
            $e.Graphics.FillRectangle((New-Object System.Drawing.SolidBrush($Theme.Accent)), $accentRect)
        }

        $textRect = New-Object System.Drawing.RectangleF(($e.Bounds.X + 12), ($e.Bounds.Y + 5), ($e.Bounds.Width - 14), $e.Bounds.Height)
        $e.Graphics.DrawString($sender.Items[$e.Index], $sender.Font, (New-Object System.Drawing.SolidBrush($fg)), $textRect)
    })
}

function Enable-SteamNumeric {
    param(
        $Numeric,
        $Theme
    )

    $Numeric.BackColor = $Theme.BgInput
    $Numeric.ForeColor = $Theme.Text
    $Numeric.BorderStyle = [System.Windows.Forms.BorderStyle]::FixedSingle
    $Numeric.Font = $Theme.FontMain
}

function New-SteamTimeField {
    param(
        [string]$Label,
        [System.Drawing.Point]$Location,
        [int]$Min = 0,
        [int]$Max = 59,
        [int]$Value = 0,
        $Theme
    )

    $container = New-Object System.Windows.Forms.Panel
    $container.Location = $Location
    $container.Size = New-Object System.Drawing.Size(150, 70)
    $container.BackColor = [System.Drawing.Color]::Transparent

    $title = New-Object System.Windows.Forms.Label
    $title.Text = $Label.ToUpper()
    $title.ForeColor = $Theme.Accent
    $title.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 9.5)
    $title.AutoSize = $true
    $title.BackColor = $Theme.BgPanel
    $title.Location = New-Object System.Drawing.Point(2, 0)
    $container.Controls.Add($title)

    $field = New-SteamRoundedPanel -Location (New-Object System.Drawing.Point(0, 22)) -Size (New-Object System.Drawing.Size(150, 40)) -Theme $Theme -BackColor $Theme.BgInput -Radius 8
    $container.Controls.Add($field)

    $minusBtn = New-SteamButton -Text '-' -Size (New-Object System.Drawing.Size(34, 30)) -Location (New-Object System.Drawing.Point(6, 5)) -Theme $Theme -Style 'Secondary'
    $field.Controls.Add($minusBtn)

    $valueLabel = New-Object System.Windows.Forms.Label
    $valueLabel.Text = ('{0:D2}' -f $Value)
    $valueLabel.ForeColor = [System.Drawing.Color]::FromArgb(235, 244, 255)
    $valueLabel.Font = New-Object System.Drawing.Font('Segoe UI Semibold', 16)
    $valueLabel.TextAlign = [System.Drawing.ContentAlignment]::MiddleCenter
    $valueLabel.Size = New-Object System.Drawing.Size(58, 30)
    $valueLabel.Location = New-Object System.Drawing.Point(46, 5)
    $valueLabel.BackColor = $Theme.BgInput
    $field.Controls.Add($valueLabel)

    $plusBtn = New-SteamButton -Text '+' -Size (New-Object System.Drawing.Size(34, 30)) -Location (New-Object System.Drawing.Point(110, 5)) -Theme $Theme -Style 'Secondary'
    $field.Controls.Add($plusBtn)

    $box = $field
    $display = $valueLabel
    $minVal = $Min
    $maxVal = $Max
    $startVal = [math]::Max($Min, [math]::Min($Max, $Value))

    $container | Add-Member -NotePropertyName CurrentValue -NotePropertyValue $startVal -Force

    $updateDisplay = {
        param([int]$NewValue)
        $container.CurrentValue = [math]::Max($minVal, [math]::Min($maxVal, $NewValue))
        $display.Text = ('{0:D2}' -f $container.CurrentValue)
    }

    $minusBtn.Add_Click({ & $updateDisplay ($container.CurrentValue - 1) })
    $plusBtn.Add_Click({ & $updateDisplay ($container.CurrentValue + 1) })

    $valueLabel.Add_MouseWheel({
        param($sender, $eventArgs)
        if ($eventArgs.Delta -gt 0) {
            & $updateDisplay ($container.CurrentValue + 1)
        } else {
            & $updateDisplay ($container.CurrentValue - 1)
        }
    })

    $container | Add-Member -MemberType ScriptMethod -Name GetValue -Value { return $this.CurrentValue }
    $container | Add-Member -MemberType ScriptMethod -Name SetValue -Value {
        param([int]$NewValue)
        & $updateDisplay $NewValue
    }
    $container | Add-Member -NotePropertyName TitleLabel -NotePropertyValue $title -Force
    $container | Add-Member -NotePropertyName ValueBox -NotePropertyValue $box -Force
    $container | Add-Member -NotePropertyName ValueDisplay -NotePropertyValue $display -Force
    $container | Add-Member -NotePropertyName FieldTheme -NotePropertyValue @{
        Accent        = $Theme.Accent
        TextMuted     = $Theme.TextMuted
        BgInput       = $Theme.BgInput
        ValueActive   = [System.Drawing.Color]::FromArgb(235, 244, 255)
        DisabledInput = [System.Drawing.Color]::FromArgb(30, 48, 64)
    } -Force

    $container | Add-Member -MemberType ScriptMethod -Name SetPanelColor -Value {
        param(
            [System.Drawing.Color]$Color,
            [bool]$Enabled = $true
        )
        $t = $this.FieldTheme
        $this.BackColor = $Color
        $this.TitleLabel.BackColor = $Color
        if ($Enabled) {
            $this.TitleLabel.ForeColor = $t.Accent
            $this.ValueBox.BackColor = $t.BgInput
            $this.ValueDisplay.BackColor = $t.BgInput
            $this.ValueDisplay.ForeColor = $t.ValueActive
        } else {
            $this.TitleLabel.ForeColor = $t.TextMuted
            $this.ValueBox.BackColor = $t.DisabledInput
            $this.ValueDisplay.BackColor = $t.DisabledInput
            $this.ValueDisplay.ForeColor = $t.TextMuted
        }
    }

    & $updateDisplay $startVal
    return $container
}

function Show-SteamMessage {
    param(
        [string]$Title,
        [string]$Message,
        [ValidateSet('Info', 'Warning', 'Error')]
        [string]$Type = 'Info'
    )

    $theme = Get-SteamTheme

    $dialog = New-Object System.Windows.Forms.Form
    $dialog.Text = ''
    $dialog.Size = New-Object System.Drawing.Size(380, 210)
    $dialog.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $dialog.MaximizeBox = $false
    $dialog.MinimizeBox = $false
    $dialog.BackColor = $theme.BgMain
    $dialog.Font = $theme.FontMain

    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = [System.Windows.Forms.DockStyle]::Top
    $header.Height = 42
    $header.BackColor = $theme.BgDark
    $dialog.Controls.Add($header)

    $headerTitle = New-Object System.Windows.Forms.Label
    $headerTitle.Text = $Title
    $headerTitle.ForeColor = $theme.Accent
    $headerTitle.Font = $theme.FontTitle
    $headerTitle.AutoSize = $false
    $headerTitle.Size = New-Object System.Drawing.Size(280, 22)
    $headerTitle.Location = New-Object System.Drawing.Point(16, 10)
    $header.Controls.Add($headerTitle)

    $body = New-Object System.Windows.Forms.Label
    $body.Text = $Message
    $body.ForeColor = $theme.Text
    $body.Font = $theme.FontMain
    $body.Location = New-Object System.Drawing.Point(20, 58)
    $body.Size = New-Object System.Drawing.Size(330, 80)
    $dialog.Controls.Add($body)

    $okBtn = New-SteamButton -Text 'Aceptar' -Size (New-Object System.Drawing.Size(100, 32)) -Location (New-Object System.Drawing.Point(250, 145)) -Theme $theme -Style 'Primary'
    $okBtn.Add_Click({ $dialog.Close() })
    $dialog.Controls.Add($okBtn)

    if ($Type -eq 'Warning') {
        $headerTitle.ForeColor = $theme.Warning
    } elseif ($Type -eq 'Error') {
        $headerTitle.ForeColor = [System.Drawing.Color]::FromArgb(220, 95, 95)
    }

    Enable-SteamFormChrome -Form $dialog -Theme $theme -Radius $theme.CornerRadius -DraggableHeader -HeaderPanel $header -AddCloseButton
    [void]$dialog.ShowDialog()
}

function Show-SteamConfirm {
    param(
        [string]$Title,
        [string]$Message
    )

    $theme = Get-SteamTheme
    $result = [System.Windows.Forms.DialogResult]::No

    $dialog = New-Object System.Windows.Forms.Form
    $dialog.Text = ''
    $dialog.Size = New-Object System.Drawing.Size(400, 220)
    $dialog.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $dialog.MaximizeBox = $false
    $dialog.MinimizeBox = $false
    $dialog.BackColor = $theme.BgMain
    $dialog.Font = $theme.FontMain

    $header = New-Object System.Windows.Forms.Panel
    $header.Dock = [System.Windows.Forms.DockStyle]::Top
    $header.Height = 42
    $header.BackColor = $theme.BgDark
    $dialog.Controls.Add($header)

    $headerTitle = New-Object System.Windows.Forms.Label
    $headerTitle.Text = $Title
    $headerTitle.ForeColor = $theme.Warning
    $headerTitle.Font = $theme.FontTitle
    $headerTitle.AutoSize = $false
    $headerTitle.Size = New-Object System.Drawing.Size(300, 22)
    $headerTitle.Location = New-Object System.Drawing.Point(16, 10)
    $header.Controls.Add($headerTitle)

    $body = New-Object System.Windows.Forms.Label
    $body.Text = $Message
    $body.ForeColor = $theme.Text
    $body.Font = $theme.FontMain
    $body.Location = New-Object System.Drawing.Point(20, 58)
    $body.Size = New-Object System.Drawing.Size(350, 80)
    $dialog.Controls.Add($body)

    $script:dialogResult = [System.Windows.Forms.DialogResult]::No

    $yesBtn = New-SteamButton -Text 'Si, cancelar' -Size (New-Object System.Drawing.Size(110, 32)) -Location (New-Object System.Drawing.Point(160, 145)) -Theme $theme -Style 'Secondary'
    $yesBtn.Add_Click({
        $script:dialogResult = [System.Windows.Forms.DialogResult]::Yes
        $dialog.Close()
    })
    $dialog.Controls.Add($yesBtn)

    $noBtn = New-SteamButton -Text 'Continuar' -Size (New-Object System.Drawing.Size(100, 32)) -Location (New-Object System.Drawing.Point(280, 145)) -Theme $theme -Style 'Primary'
    $noBtn.Add_Click({
        $script:dialogResult = [System.Windows.Forms.DialogResult]::No
        $dialog.Close()
    })
    $dialog.Controls.Add($noBtn)

    Enable-SteamFormChrome -Form $dialog -Theme $theme -Radius $theme.CornerRadius -DraggableHeader -HeaderPanel $header -AddCloseButton
    [void]$dialog.ShowDialog()
    if ($script:dialogResult -eq [System.Windows.Forms.DialogResult]::Yes) {
        return $true
    }
    return $false
}