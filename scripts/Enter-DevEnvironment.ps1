# Dot-source: . .\scripts\Enter-DevEnvironment.ps1
# Altera somente variáveis do processo atual; não altera registro ou PATH do usuário.
$CuidarBemRoot = Split-Path -Parent $PSScriptRoot
$CuidarBemTools = Join-Path $CuidarBemRoot '.tools'
$env:PUB_CACHE = Join-Path $CuidarBemTools 'pub-cache'
$env:GRADLE_USER_HOME = Join-Path $CuidarBemTools 'gradle'
$env:npm_config_cache = Join-Path $CuidarBemTools 'npm-cache'
$env:npm_config_update_notifier = 'false'
$env:FIREBASE_EMULATORS_PATH = Join-Path $CuidarBemTools 'firebase-emulators'
$env:ANDROID_HOME = Join-Path $CuidarBemTools 'android-sdk'
$env:ANDROID_SDK_ROOT = $env:ANDROID_HOME
$env:ANDROID_USER_HOME = Join-Path $CuidarBemTools 'android-user'
# Nao criar nem redirecionar dispositivos virtuais para este repositorio.
$CuidarBemLegacyAvd = Join-Path $CuidarBemTools 'android-avd'
if ($env:ANDROID_AVD_HOME -eq $CuidarBemLegacyAvd) { Remove-Item Env:\ANDROID_AVD_HOME }
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:DART_SUPPRESS_ANALYTICS = 'true'
$env:CI = 'true'
$env:DEBUG = ''
# SDKs gravam preferencias/telemetria em APPDATA no Windows. Isolar somente
# os processos deste terminal evita alterar configuracoes existentes do usuario.
$env:APPDATA = Join-Path $CuidarBemTools 'appdata'
$env:LOCALAPPDATA = Join-Path $CuidarBemTools 'local-appdata'
$env:XDG_CONFIG_HOME = Join-Path $CuidarBemTools 'config'
$CuidarBemJdk = Get-ChildItem -LiteralPath (Join-Path $CuidarBemTools 'jdk') -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
if ($CuidarBemJdk) { $env:JAVA_HOME = $CuidarBemJdk.FullName }
$CuidarBemNode = Get-ChildItem -LiteralPath (Join-Path $CuidarBemTools 'node') -Directory -ErrorAction SilentlyContinue | Select-Object -First 1
$CuidarBemBins = @(
    (Join-Path $CuidarBemTools 'flutter\bin'),
    (Join-Path $CuidarBemTools 'firebase-cli\node_modules\.bin'),
    (Join-Path $env:ANDROID_HOME 'cmdline-tools\latest\bin'),
    (Join-Path $env:ANDROID_HOME 'platform-tools')
)
if ($CuidarBemNode) { $CuidarBemBins += $CuidarBemNode.FullName }
if ($CuidarBemJdk) { $CuidarBemBins += (Join-Path $env:JAVA_HOME 'bin') }
$env:PATH = (($CuidarBemBins + ($env:PATH -split ';')) | Where-Object { $_ } | Select-Object -Unique) -join ';'
# Exceções Git somente neste processo, restritas ao workspace e ao SDK local.
# Não executar `git config --global safe.directory ...`.
$env:GIT_CONFIG_COUNT = '2'
$env:GIT_CONFIG_KEY_0 = 'safe.directory'
$env:GIT_CONFIG_VALUE_0 = $CuidarBemRoot.Replace('\', '/')
$env:GIT_CONFIG_KEY_1 = 'safe.directory'
$env:GIT_CONFIG_VALUE_1 = (Join-Path $CuidarBemTools 'flutter').Replace('\', '/')
Write-Host 'Ambiente CuidarBem ativado somente neste PowerShell.'
