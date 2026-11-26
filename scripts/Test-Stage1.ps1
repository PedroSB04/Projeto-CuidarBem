[CmdletBinding()]
param([switch]$BuildAndroid, [switch]$Integration, [string]$DeviceId,
    [ValidateSet('android-arm64', 'android-arm')][string]$TargetPlatform = 'android-arm64')
$ErrorActionPreference = 'Stop'
if ($Integration -and [string]::IsNullOrWhiteSpace($DeviceId)) { throw 'Informe -DeviceId de um dispositivo de teste ja iniciado por voce.' }
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
function Invoke-Checked {
    param([string]$Program, [string[]]$Arguments)
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program $($Arguments -join ' ') falhou com $LASTEXITCODE." }
}
Push-Location (Join-Path $CuidarBemRoot 'packages\cuidarbem_domain')
try {
    Invoke-Checked 'dart.bat' @('format', '--output=none', '--set-exit-if-changed', 'lib', 'test')
    Invoke-Checked 'dart.bat' @('analyze', '--fatal-infos')
    Invoke-Checked 'dart.bat' @('test', '--reporter=expanded')
} finally { Pop-Location }
Push-Location (Join-Path $CuidarBemRoot 'probes\platform_probe')
try {
    Invoke-Checked 'dart.bat' @('format', '--output=none', '--set-exit-if-changed', 'lib', 'test', 'integration_test', 'test_driver')
    Invoke-Checked 'flutter.bat' @('analyze', '--fatal-infos')
    Invoke-Checked 'flutter.bat' @('test', '--reporter=expanded')
    if ($BuildAndroid) { Invoke-Checked 'flutter.bat' @('build', 'apk', '--debug', '--target-platform', $TargetPlatform) }
    if ($Integration) { Invoke-Checked 'flutter.bat' @('test', 'integration_test/platform_probe_test.dart', '-d', $DeviceId, '--reporter=expanded') }
} finally { Pop-Location }
