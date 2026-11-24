$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location (Join-Path $CuidarBemRoot 'packages\cuidarbem_domain')
try {
    & dart.bat pub get
    if ($LASTEXITCODE -ne 0) { throw 'dart pub get falhou.' }
} finally { Pop-Location }
Push-Location (Join-Path $CuidarBemRoot 'probes\platform_probe')
try {
    & flutter.bat pub get
    if ($LASTEXITCODE -ne 0) { throw 'flutter pub get falhou.' }
} finally { Pop-Location }
