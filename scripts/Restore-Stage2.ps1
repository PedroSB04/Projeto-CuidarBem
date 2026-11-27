$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location $CuidarBemRoot
try {
    & flutter.bat pub get
    if ($LASTEXITCODE -ne 0) { throw 'Dependencias Flutter indisponiveis.' }
    Push-Location functions
    try {
        & npm.cmd ci --ignore-scripts --engine-strict
        if ($LASTEXITCODE -ne 0) { throw 'Dependencias Node indisponiveis.' }
    } finally { Pop-Location }
} finally { Pop-Location }
