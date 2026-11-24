[CmdletBinding()]
param(
    [ValidateSet('Node', 'Jdk', 'Flutter', 'AndroidCommandLine', 'FirebaseCli', 'All')]
    [string]$Component = 'All'
)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Split-Path -Parent $PSScriptRoot
$toolsPath = Join-Path $root '.tools'
$downloads = Join-Path $toolsPath 'downloads'
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'toolchain.json') -Raw | ConvertFrom-Json
New-Item -ItemType Directory -Force -Path $downloads | Out-Null

function Get-VerifiedArchive {
    param([string]$Url, [string]$FileName, [string]$Expected, [string]$Algorithm = 'SHA256')
    $file = Join-Path $downloads $FileName
    if (-not (Test-Path -LiteralPath $file)) {
        Write-Host "Baixando $FileName de origem oficial..."
        & curl.exe --fail --location --retry 2 --silent --show-error --output $file --url $Url
        if ($LASTEXITCODE -ne 0) { throw "Download falhou: $FileName (curl $LASTEXITCODE)." }
    }
    $actual = (Get-FileHash -LiteralPath $file -Algorithm $Algorithm).Hash
    if ($actual -ne $Expected) { throw "Hash divergente de $FileName. Arquivo preservado para inspeção; não será extraído." }
    Write-Host "Hash $Algorithm verificado: $FileName"
    return $file
}

function Expand-LocalArchive {
    param([string]$Archive, [string]$Destination)
    $resolvedTarget = [IO.Path]::GetFullPath($Destination)
    $allowedRoot = [IO.Path]::GetFullPath($toolsPath) + [IO.Path]::DirectorySeparatorChar
    if ($resolvedTarget -ne [IO.Path]::GetFullPath($toolsPath) -and -not $resolvedTarget.StartsWith($allowedRoot, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Extração fora de .tools recusada.'
    }
    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    & tar.exe -xf $Archive -C $Destination
    if ($LASTEXITCODE -ne 0) { throw "Extração falhou: $Archive" }
}

if ($Component -in @('Node', 'All')) {
    $version = $config.node.version
    $fileName = "node-v$version-win-x64.zip"
    $base = "https://nodejs.org/dist/v$version"
    $checksums = (Invoke-WebRequest -UseBasicParsing -Uri "$base/SHASUMS256.txt").Content
    $line = $checksums -split "`n" | Where-Object { $_ -match "\s+$([regex]::Escape($fileName))\s*$" } | Select-Object -First 1
    if (-not $line) { throw 'Checksum oficial Node não encontrado.' }
    $expected = ($line.Trim() -split '\s+')[0]
    $zip = Get-VerifiedArchive "$base/$fileName" $fileName $expected
    $binary = Join-Path $toolsPath "node\node-v$version-win-x64\node.exe"
    if (-not (Test-Path -LiteralPath $binary)) { Expand-LocalArchive $zip (Join-Path $toolsPath 'node') }
    & $binary --version
    if ($LASTEXITCODE -ne 0) { throw 'Node não executou.' }
    Set-Content -LiteralPath (Join-Path $downloads 'node-SHASUMS256.txt') -Value $checksums -Encoding ASCII
}

if ($Component -in @('Jdk', 'All')) {
    $zip = Get-VerifiedArchive $config.jdk.url 'temurin-jdk21.zip' $config.jdk.sha256
    $installed = Get-ChildItem -LiteralPath (Join-Path $toolsPath 'jdk') -Filter javac.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $installed) { Expand-LocalArchive $zip (Join-Path $toolsPath 'jdk') }
}

if ($Component -in @('Flutter', 'All')) {
    $flutterVersionFile = Join-Path $toolsPath 'flutter\bin\cache\flutter.version.json'
    if ((Test-Path -LiteralPath (Join-Path $toolsPath 'flutter\bin\flutter.bat')) -and (Test-Path -LiteralPath $flutterVersionFile)) {
        $installedFlutter = Get-Content -LiteralPath $flutterVersionFile -Raw | ConvertFrom-Json
        if ($installedFlutter.frameworkVersion -ne $config.flutter.version) {
            throw 'Versao Flutter instalada diverge de toolchain.json; revisar antes de substituir o SDK.'
        }
        Write-Host "Flutter $($config.flutter.version) ja instalado; nao baixar o arquivo ZIP novamente."
    } else {
        $zip = Get-VerifiedArchive $config.flutter.url "flutter-$($config.flutter.version)-windows.zip" $config.flutter.sha256
        # O zip Flutter já contém a pasta flutter.
        Expand-LocalArchive $zip $toolsPath
    }
}

if ($Component -in @('AndroidCommandLine', 'All')) {
    $zip = Get-VerifiedArchive $config.androidCommandLine.url 'android-commandline.zip' $config.androidCommandLine.sha1 'SHA1'
    $latest = Join-Path $toolsPath 'android-sdk\cmdline-tools\latest'
    if (-not (Test-Path -LiteralPath (Join-Path $latest 'bin\sdkmanager.bat'))) {
        $staging = Join-Path $toolsPath 'android-commandline-staging'
        Expand-LocalArchive $zip $staging
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $latest) | Out-Null
        $source = [IO.Path]::GetFullPath((Join-Path $staging 'cmdline-tools'))
        $target = [IO.Path]::GetFullPath($latest)
        $allowed = [IO.Path]::GetFullPath($toolsPath) + [IO.Path]::DirectorySeparatorChar
        if (-not $source.StartsWith($allowed, [StringComparison]::OrdinalIgnoreCase) -or -not $target.StartsWith($allowed, [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Movimentação fora de .tools recusada.'
        }
        Move-Item -LiteralPath $source -Destination $target
    }
    Write-Host 'Command-line Tools instaladas. SDK de plataforma e licenças são passos separados.'
}

. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')

if ($Component -in @('FirebaseCli', 'All')) {
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) { throw 'Instale Node primeiro.' }
    $cliPath = Join-Path $toolsPath 'firebase-cli'
    New-Item -ItemType Directory -Force -Path $cliPath | Out-Null
    $packageFile = Join-Path $cliPath 'package.json'
    if (-not (Test-Path -LiteralPath $packageFile)) {
        Set-Content -LiteralPath $packageFile -Value '{"name":"cuidarbem-local-firebase-cli","private":true}' -Encoding ASCII
    }
    $metadata = Invoke-RestMethod -Uri "https://registry.npmjs.org/firebase-tools/$($config.firebaseCli.version)"
    Write-Host "Firebase CLI $($metadata.version), requisito Node: $($metadata.engines.node)"
    & npm.cmd install --prefix $cliPath --save-exact "firebase-tools@$($metadata.version)" --ignore-scripts --no-audit --no-fund
    if ($LASTEXITCODE -ne 0) { throw 'Instalação local do Firebase CLI falhou.' }
    & firebase.cmd --version
    if ($LASTEXITCODE -ne 0) { throw 'Firebase CLI não executou.' }
}
Write-Host 'Concluído sem modificar PATH persistente, registro ou ferramentas globais.'
