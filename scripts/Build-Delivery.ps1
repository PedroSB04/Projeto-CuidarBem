[CmdletBinding()]
param([string]$DeviceId)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$deliveryPreviousGradle=$env:GRADLE_OPTS
Push-Location $CuidarBemRoot
try {
    $env:GRADLE_OPTS="$deliveryPreviousGradle -Dorg.gradle.daemon=false"
    # Gerar metadados de plugins para release: --no-pub pode reutilizar registrador debug.
    & flutter.bat build apk --release --target-platform android-arm64,android-x64 --dart-define=USE_FIREBASE_EMULATORS=true
    if($LASTEXITCODE -ne 0) { throw 'Compilacao de entrega falhou.' }
    $deliveryApk=Join-Path $CuidarBemRoot 'build/app/outputs/flutter-apk/app-release.apk'
    Get-FileHash -LiteralPath $deliveryApk -Algorithm SHA256
    if($DeviceId) {
        & (Join-Path $PSScriptRoot 'Connect-LocalAndroid.ps1') -DeviceId $DeviceId
        & adb.exe -s $DeviceId install -r $deliveryApk
        if($LASTEXITCODE -ne 0) { throw 'Instalacao falhou. Nao desinstale automaticamente: preserve os dados e confira a assinatura.' }
    }
} finally {
    Pop-Location
    if($null -eq $deliveryPreviousGradle) { Remove-Item Env:\GRADLE_OPTS -ErrorAction SilentlyContinue }
    else { $env:GRADLE_OPTS=$deliveryPreviousGradle }
}
