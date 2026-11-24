[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
$reportDir = Join-Path $CuidarBemRoot 'artifacts\local'
New-Item -ItemType Directory -Force -Path $reportDir | Out-Null
$report = Join-Path $reportDir 'environment.txt'
$script:CuidarBemDiagnosticFailures = @()
"CuidarBem — diagnostico local; sem acesso a projetos de nuvem." | Set-Content -LiteralPath $report -Encoding UTF8

function Invoke-Diagnostic {
    param([string]$Program, [string[]]$Arguments)
    $command = Get-Command $Program -ErrorAction SilentlyContinue
    if (-not $command) {
        Write-Output "AUSENTE: $Program"
        Add-Content -LiteralPath $report -Value "AUSENTE: $Program" -Encoding UTF8
        $script:CuidarBemDiagnosticFailures += "Ausente: $Program"
        return
    }
    $heading = "COMANDO: $Program $($Arguments -join ' ')"
    Write-Output $heading
    Add-Content -LiteralPath $report -Value $heading -Encoding UTF8
    # Em PS 5, stderr de programas Java pode ser tratado como erro pelo shell.
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        & $Program @Arguments 2>&1 | ForEach-Object {
            $line = $_.ToString()
            Write-Output $line
            Add-Content -LiteralPath $report -Value $line -Encoding UTF8
        }
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previous }
    Write-Output "EXIT: $code"
    Add-Content -LiteralPath $report -Value "EXIT: $code" -Encoding UTF8
    if ($code -ne 0) { $script:CuidarBemDiagnosticFailures += "$Program terminou com $code" }
}

Invoke-Diagnostic 'git' @('--version')
Invoke-Diagnostic 'node' @('--version')
Invoke-Diagnostic 'npm.cmd' @('--version')
Invoke-Diagnostic 'java' @('-version')
Invoke-Diagnostic 'javac' @('-version')
Invoke-Diagnostic 'firebase.cmd' @('--version')
Invoke-Diagnostic 'sdkmanager.bat' @('--version')
Invoke-Diagnostic 'flutter.bat' @('--version')
Invoke-Diagnostic 'dart.bat' @('--version')
Invoke-Diagnostic 'flutter.bat' @('doctor', '-v')
Invoke-Diagnostic 'flutter.bat' @('devices')
$toolchain = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'toolchain.json') -Raw | ConvertFrom-Json
$requiredAndroidFiles = @(
    "platforms\android-$($toolchain.android.platform)\android.jar",
    "build-tools\$($toolchain.android.buildTools)\aapt2.exe",
    'platform-tools\adb.exe'
)
foreach ($file in $requiredAndroidFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $env:ANDROID_HOME $file))) {
        $script:CuidarBemDiagnosticFailures += "Componente Android ausente: $file"
    }
}
Write-Host "Relatorio local: $report"
if ($script:CuidarBemDiagnosticFailures.Count) {
    $script:CuidarBemDiagnosticFailures | ForEach-Object { Write-Output "PENDENTE: $_" }
    exit 1
}
Write-Host 'Executaveis e componentes Android requeridos encontrados. Dispositivos e builds exigem validacao separada.'
