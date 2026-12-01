[CmdletBinding()]
param([switch]$BuildAndroid,[switch]$BackendOnly)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
Push-Location $CuidarBemRoot
try {
    if(-not $BackendOnly) {
        & flutter.bat analyze --no-pub --fatal-infos
        if ($LASTEXITCODE -ne 0) { throw 'Analise Flutter falhou.' }
        & flutter.bat test --no-pub --reporter expanded
        if ($LASTEXITCODE -ne 0) { throw 'Testes Flutter falharam.' }
    }
    Push-Location functions
    try {
        & npm.cmd run lint
        if ($LASTEXITCODE -ne 0) { throw 'Sintaxe Node falhou.' }
        & npm.cmd test
        if ($LASTEXITCODE -ne 0) { throw 'Unitarios Node falharam.' }
    } finally { Pop-Location }
    foreach($port in @(9199,8180,5101,4410,4510)) {
        if(Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue) { throw "Porta isolada $port em uso; nao encerrar servicos existentes." }
    }
    $localConfig=@{functions=@(@{source='functions';codebase='stage7-tests';runtime='nodejs22'});firestore=@{rules='firestore.rules';indexes='firestore.indexes.json'};emulators=@{auth=@{host='127.0.0.1';port=9199};firestore=@{host='127.0.0.1';port=8180};functions=@{host='127.0.0.1';port=5101};hub=@{host='127.0.0.1';port=4410};logging=@{host='127.0.0.1';port=4510};ui=@{enabled=$false};singleProjectMode=$false}}
    $localConfig | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath firebase.stage7.local.json -Encoding UTF8
    $env:FUNCTIONS_DISCOVERY_TIMEOUT='60'
    $env:GCLOUD_PROJECT='demo-cuidarbem-etapa7'
    & firebase.cmd emulators:exec --config firebase.stage7.local.json --project demo-cuidarbem-etapa7 --only auth,firestore,functions 'node --test --test-concurrency=1 functions/test/clinical-emulator.test.js functions/test/clinical-rules.test.js functions/test/automation-emulator.test.js functions/test/automation-rules.test.js functions/test/task-runtime-emulator.test.js functions/test/appointment-emulator.test.js functions/test/appointment-rules.test.js functions/test/appointment-http.test.js'
    if ($LASTEXITCODE -ne 0) { throw 'Integracao/regras locais falharam.' }
    if($BuildAndroid) {
        & flutter.bat build apk --debug --no-pub --target-platform android-arm64 --dart-define=USE_FIREBASE_EMULATORS=true
        if($LASTEXITCODE -ne 0) { throw 'Build Android falhou.' }
    }
} finally { Pop-Location }
