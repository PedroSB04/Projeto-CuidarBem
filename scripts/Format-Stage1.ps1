$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
& dart.bat format packages/cuidarbem_domain/lib packages/cuidarbem_domain/test probes/platform_probe/lib probes/platform_probe/test probes/platform_probe/integration_test probes/platform_probe/test_driver
if ($LASTEXITCODE -ne 0) { throw 'Formatacao falhou.' }
