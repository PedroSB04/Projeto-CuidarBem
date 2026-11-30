[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$DeviceId)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if ($DeviceId -notmatch '^[A-Za-z0-9_-]+$' -or $DeviceId -match '^emulator-') { throw 'Usar celular USB autorizado.' }
Push-Location $CuidarBemRoot
try {
    & (Join-Path $PSScriptRoot 'Assert-LocalFirebase.ps1')
    & node.exe functions/test/prepare-stage4-android.js
    if ($LASTEXITCODE -ne 0) { throw 'Fixtures locais falharam.' }
    foreach ($port in @(9099,8080,5001)) {
        & adb.exe -s $DeviceId reverse "tcp:$port" "tcp:$port"
        if ($LASTEXITCODE -ne 0) { throw 'Encaminhamento USB falhou.' }
    }
    & flutter.bat drive --no-pub --driver=test_driver/identity_driver.dart --target=integration_test/clinical_flow_test.dart -d $DeviceId --dart-define=USE_FIREBASE_EMULATORS=true
    if ($LASTEXITCODE -ne 0) { throw 'Integracao Android falhou.' }
} finally {
    foreach ($port in @(9099,8080,5001)) { & adb.exe -s $DeviceId reverse --remove "tcp:$port" }
    Pop-Location
}
