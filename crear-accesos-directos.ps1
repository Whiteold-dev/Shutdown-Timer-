$desktop = [Environment]::GetFolderPath('Desktop')
$base = $PSScriptRoot
$shell = New-Object -ComObject WScript.Shell
$wscript = "$env:SystemRoot\System32\wscript.exe"

function New-DesktopShortcut {
    param(
        [string]$Name,
        [string]$VbsPath,
        [string]$IconPath = "$env:SystemRoot\System32\imageres.dll,109"
    )
    $lnk = Join-Path $desktop "$Name.lnk"
    $sc = $shell.CreateShortcut($lnk)
    $sc.TargetPath = $wscript
    $sc.Arguments = "`"$VbsPath`""
    $sc.WorkingDirectory = $base
    $sc.IconLocation = $IconPath
    $sc.Description = $Name
    $sc.WindowStyle = 7
    $sc.Save()
}

New-DesktopShortcut -Name 'Programar apagado' -VbsPath (Join-Path $base 'Launch-GUI.vbs') -IconPath "$env:SystemRoot\System32\imageres.dll,109"
New-DesktopShortcut -Name 'Cancelar apagado' -VbsPath (Join-Path $base 'Launch-Cancel.vbs') -IconPath "$env:SystemRoot\System32\imageres.dll,110"

Write-Host 'Accesos directos creados en el escritorio.'