[CmdletBinding()]
param([switch]$NativeProof,[switch]$Install,[string]$DeviceId)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if(($NativeProof -or $Install) -and (-not $DeviceId -or $DeviceId -notmatch '^[A-Za-z0-9_-]+$' -or $DeviceId -match '^emulator-')) { throw 'Informe o ID do Android USB autorizado.' }
$stage8OldGradle=$env:GRADLE_OPTS
try {
    # Processo novo evita reutilizar daemon restrito de outra sessao; sem alteracao global.
    $env:GRADLE_OPTS="$stage8OldGradle -Dorg.gradle.daemon=false"
    if($NativeProof) {
        & flutter.bat drive --no-pub --driver=test_driver/identity_driver.dart --target=integration_test/sos_native_test.dart -d $DeviceId --dart-define=USE_FIREBASE_EMULATORS=true
        if($LASTEXITCODE -ne 0) { throw 'Prova nativa SOS falhou.' }
    } else {
        & flutter.bat build apk --debug --no-pub --target-platform android-arm64 --dart-define=USE_FIREBASE_EMULATORS=true
        if($LASTEXITCODE -ne 0) { throw 'Build Android falhou.' }
        if($Install) {
            & adb.exe -s $DeviceId install -r build/app/outputs/flutter-apk/app-debug.apk
            if($LASTEXITCODE -ne 0) { throw 'Instalacao Android falhou.' }
        }
    }
} finally {
    if($null -eq $stage8OldGradle) { Remove-Item Env:\GRADLE_OPTS -ErrorAction SilentlyContinue }
    else { $env:GRADLE_OPTS=$stage8OldGradle }
}
