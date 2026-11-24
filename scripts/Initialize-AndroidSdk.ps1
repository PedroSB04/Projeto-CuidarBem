[CmdletBinding()]
param([switch]$AcceptLicenses, [switch]$IncludeEmulator)
$ErrorActionPreference = 'Stop'
if (-not $AcceptLicenses) {
    throw 'Leia https://developer.android.com/studio/terms e use -AcceptLicenses somente apos autorizar o aceite dos componentes selecionados.'
}
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if (-not (Get-Command sdkmanager.bat -ErrorAction SilentlyContinue)) { throw 'Command-line Tools ausentes.' }
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'toolchain.json') -Raw | ConvertFrom-Json
$packages = @('platform-tools', "platforms;android-$($config.android.platform)", "build-tools;$($config.android.buildTools)")
$packages += "platforms;android-$($config.android.compilePlatform)"
$packages += "ndk;$($config.android.ndk)"
if ($IncludeEmulator) { $packages += @('emulator', $config.android.systemImage) }
$logs = Join-Path $CuidarBemRoot 'artifacts\local'
New-Item -ItemType Directory -Force -Path $logs | Out-Null
$log = Join-Path $logs 'android-sdk-install.txt'
Write-Host "Instalando apenas no SDK local: $($packages -join ', ')"
Write-Host "Log: $log"
# Aceite expresso do usuario na conversa de 24/11/2026. Apenas os pacotes acima.
$ErrorActionPreference = 'Continue'
try {
    $androidCli = Join-Path $env:ANDROID_HOME 'cmdline-tools\latest\bin\android.exe'
    if (Test-Path -LiteralPath $androidCli) {
        # CLI 23+: o wrapper batch legado pode dividir caminhos com ponto e virgula.
        $canonicalPackages = $packages | ForEach-Object { $_.Replace(';', '/') }
        (1..30 | ForEach-Object { 'y' }) | & $androidCli --no-metrics "--sdk=$env:ANDROID_HOME" sdk install @canonicalPackages > $log 2>&1
    } else {
        (1..30 | ForEach-Object { 'y' }) | & sdkmanager.bat "--sdk_root=$env:ANDROID_HOME" --install @packages > $log 2>&1
    }
    $code = $LASTEXITCODE
} finally { $ErrorActionPreference = 'Stop' }
Get-Content -LiteralPath $log -Tail 12
if ($code -ne 0) { throw "sdkmanager terminou com codigo $code. Consulte o log." }
foreach ($package in $packages) {
    $relativePath = $package.Replace(';', [IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path -LiteralPath (Join-Path $env:ANDROID_HOME "$relativePath\package.xml"))) {
        throw "Pacote $package nao foi materializado. Exit 0 do instalador nao comprova instalacao. Consulte o log."
    }
}
Write-Host 'Componentes selecionados instalados. Nenhum driver ou recurso global alterado.'
