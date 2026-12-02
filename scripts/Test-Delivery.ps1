[CmdletBinding()]
param([switch]$BackendOnly)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if(-not $BackendOnly) {
    Push-Location (Join-Path $CuidarBemRoot 'packages/cuidarbem_domain')
    try {
        & dart.bat pub get
        if($LASTEXITCODE -ne 0) { throw 'Restauracao do dominio falhou.' }
        & dart.bat analyze --fatal-infos
        if($LASTEXITCODE -ne 0) { throw 'Analise do dominio falhou.' }
        & dart.bat test --reporter expanded
        if($LASTEXITCODE -ne 0) { throw 'Testes do dominio falharam.' }
    } finally { Pop-Location }
}
& (Join-Path $PSScriptRoot 'Test-Stage8.ps1') -BackendOnly:$BackendOnly
