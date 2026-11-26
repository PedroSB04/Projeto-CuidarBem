[CmdletBinding()]
param([ValidateSet('android-arm64', 'android-arm')][string]$TargetPlatform = 'android-arm64')
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location (Join-Path $CuidarBemRoot 'probes\platform_probe')
try {
    & flutter.bat build apk --debug --target-platform $TargetPlatform
    if ($LASTEXITCODE -ne 0) { throw 'Build Android do diagnostico falhou.' }
} finally { Pop-Location }
