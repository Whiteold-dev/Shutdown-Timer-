#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

$installDir = Join-Path $env:LOCALAPPDATA 'ShutdownTimer'
New-Item -ItemType Directory -Path $installDir -Force | Out-Null

Get-ChildItem -Path $PSScriptRoot -File |
    Where-Object { $_.Extension -in '.ps1', '.vbs' } |
    ForEach-Object {
        Copy-Item -Path $_.FullName -Destination (Join-Path $installDir $_.Name) -Force
    }

& (Join-Path $installDir 'crear-accesos-directos.ps1')

Write-Host "Instalado en: $installDir"
Write-Host 'Usa los accesos directos del escritorio para abrir la app.'