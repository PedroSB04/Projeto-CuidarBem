[CmdletBinding()]
param([switch]$BuildAndroid)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location $CuidarBemRoot
try {
    & flutter.bat analyze --no-pub --fatal-infos
    if ($LASTEXITCODE -ne 0) { throw 'Analise Flutter falhou.' }
    & flutter.bat test --no-pub --reporter expanded
    if ($LASTEXITCODE -ne 0) { throw 'Testes Flutter falharam.' }
    Push-Location packages/cuidarbem_domain
    try {
        & dart.bat test --reporter expanded
        if ($LASTEXITCODE -ne 0) { throw 'Politicas de dominio falharam.' }
    } finally { Pop-Location }
    Push-Location functions
    try {
        & npm.cmd run lint
        if ($LASTEXITCODE -ne 0) { throw 'Sintaxe Node falhou.' }
        & npm.cmd test
        if ($LASTEXITCODE -ne 0) { throw 'Unitarios Node falharam.' }
    } finally { Pop-Location }
    $env:FUNCTIONS_DISCOVERY_TIMEOUT = '60'
    & firebase.cmd emulators:exec --project demo-cuidarbem --only auth,firestore,functions 'node --test --test-concurrency=1 functions/test/emulators.test.js functions/test/identity-emulator.test.js functions/test/identity-rules.test.js functions/test/clinical-emulator.test.js functions/test/clinical-rules.test.js'
    if ($LASTEXITCODE -ne 0) { throw 'Integracao/regras falharam.' }
    if ($BuildAndroid) {
        & flutter.bat build apk --debug --no-pub --target-platform android-arm64 --dart-define=USE_FIREBASE_EMULATORS=true
        if ($LASTEXITCODE -ne 0) { throw 'Build Android falhou.' }
    }
} finally { Pop-Location }
