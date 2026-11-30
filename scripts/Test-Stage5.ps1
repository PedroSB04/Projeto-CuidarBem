[CmdletBinding()]
param([switch]$BuildAndroid)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location $CuidarBemRoot
try {
    & flutter.bat analyze --no-pub --fatal-infos
    if($LASTEXITCODE -ne 0) { throw 'Analise Flutter falhou.' }
    & flutter.bat test --no-pub --reporter expanded
    if($LASTEXITCODE -ne 0) { throw 'Testes Flutter falharam.' }
    Push-Location functions
    try {
        & npm.cmd run lint
        if($LASTEXITCODE -ne 0) { throw 'Sintaxe Node falhou.' }
        & npm.cmd test
        if($LASTEXITCODE -ne 0) { throw 'Unitarios Node falharam.' }
    } finally { Pop-Location }
    $localConfig=@{functions=@(@{source='functions';codebase='stage5-tests';runtime='nodejs22'});firestore=@{rules='firestore.rules';indexes='firestore.indexes.json'};emulators=@{auth=@{host='127.0.0.1';port=9199};firestore=@{host='127.0.0.1';port=8180};functions=@{host='127.0.0.1';port=5101};hub=@{host='127.0.0.1';port=4410};logging=@{host='127.0.0.1';port=4510};ui=@{enabled=$false};singleProjectMode=$true}}
    $localConfig | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath firebase.stage5.local.json -Encoding UTF8
    $env:FUNCTIONS_DISCOVERY_TIMEOUT='60'
    & firebase.cmd emulators:exec --config firebase.stage5.local.json --project demo-cuidarbem-etapa5 --only auth,firestore,functions 'node --test --test-concurrency=1 functions/test/clinical-emulator.test.js functions/test/clinical-rules.test.js functions/test/snooze-http-emulator.test.js'
    if($LASTEXITCODE -ne 0) { throw 'Integracao/regras isoladas falharam.' }
    if($BuildAndroid) {
        & flutter.bat build apk --debug --no-pub --target-platform android-arm64 --dart-define=USE_FIREBASE_EMULATORS=true
        if($LASTEXITCODE -ne 0) { throw 'Compilacao Android falhou.' }
    }
} finally { Pop-Location }
