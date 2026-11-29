[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$DeviceId)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if ($DeviceId -match '^emulator-|:') { throw 'Usar celular USB de teste autorizado.' }
Push-Location $CuidarBemRoot
try {
    & (Join-Path $PSScriptRoot 'Assert-LocalFirebase.ps1')
    foreach ($port in @(9099, 8080, 5001)) {
        & adb.exe -s $DeviceId reverse "tcp:$port" "tcp:$port"
        if ($LASTEXITCODE -ne 0) { throw 'Encaminhamento USB falhou.' }
    }
    & flutter.bat drive --driver=test_driver/identity_driver.dart --target=integration_test/identity_flow_test.dart -d $DeviceId --dart-define=USE_FIREBASE_EMULATORS=true
    if ($LASTEXITCODE -ne 0) { throw 'Integracao Android falhou.' }
} finally {
    foreach ($port in @(9099, 8080, 5001)) { & adb.exe -s $DeviceId reverse --remove "tcp:$port" }
    Pop-Location
}
