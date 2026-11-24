$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$serial = 'emulator-5560'
$appId = 'local.cuidarbem.cuidarbem_platform_probe'
$apk = Join-Path $CuidarBemRoot 'probes\platform_probe\build\app\outputs\flutter-apk\app-debug.apk'
if (-not (Test-Path -LiteralPath $apk)) { throw 'Compile o APK do diagnostico primeiro.' }
& adb.exe -s $serial install -r $apk
if ($LASTEXITCODE -ne 0) { throw 'Instalacao do APK no emulador falhou.' }
# Permissoes somente no aparelho virtual de teste, nao no Windows nem em aparelho real.
& adb.exe -s $serial shell pm grant $appId android.permission.POST_NOTIFICATIONS
if ($LASTEXITCODE -ne 0) { throw 'Permissao de notificacao nao concedida.' }
& adb.exe -s $serial shell appops set $appId SCHEDULE_EXACT_ALARM allow
if ($LASTEXITCODE -ne 0) { throw 'Acesso de alarme exato nao concedido.' }
& adb.exe -s $serial shell appops set $appId USE_FULL_SCREEN_INTENT ignore
if ($LASTEXITCODE -ne 0) { throw 'Nao foi possivel configurar alternativa sem tela cheia no emulador.' }
& adb.exe -s $serial shell input keyevent KEYCODE_WAKEUP
& adb.exe -s $serial shell wm dismiss-keyguard
Push-Location (Join-Path $CuidarBemRoot 'probes\platform_probe')
try {
    & flutter.bat drive --driver=test_driver/integration_driver.dart --target=integration_test/platform_probe_test.dart --device-id=$serial
    if ($LASTEXITCODE -ne 0) { throw 'Integracao real no emulador falhou.' }
} finally { Pop-Location }
Write-Host 'Resultado observado: probes/platform_probe/build/stage1_integration.json'
Write-Host 'O APK gerado por drive executa testes; recompilar Build-Probe.ps1 antes de distribuir/abrir o diagnostico manual.'
