[CmdletBinding()]
param([Parameter(Mandatory=$true)][ValidateNotNullOrEmpty()][string]$DeviceId)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
# O usuario disponibiliza um dispositivo de teste externo. Nao instalar/criar
# emuladores, mudar permissoes via shell nem alterar aparelho pessoal aqui.
& adb.exe -s $DeviceId get-state
if ($LASTEXITCODE -ne 0) { throw 'Dispositivo de teste indisponivel.' }
Push-Location (Join-Path $CuidarBemRoot 'probes\platform_probe')
try {
    & flutter.bat drive --driver=test_driver/integration_driver.dart --target=integration_test/platform_probe_test.dart "--device-id=$DeviceId"
    if ($LASTEXITCODE -ne 0) { throw 'Integracao Android falhou. Verifique as permissoes pelo proprio aplicativo.' }
} finally { Pop-Location }
Write-Host 'Resultado: probes/platform_probe/build/stage1_integration.json'
