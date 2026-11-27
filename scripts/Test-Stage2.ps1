[CmdletBinding()]
param([switch]$BuildAndroid, [switch]$FirebaseLocal)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
function Invoke-Stage2 {
    param([string]$Program, [string[]]$Arguments)
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program falhou: $LASTEXITCODE" }
}
Push-Location $CuidarBemRoot
try {
    Invoke-Stage2 'flutter.bat' @('analyze', '--fatal-infos')
    Invoke-Stage2 'flutter.bat' @('test', '--reporter=expanded')
    Push-Location functions
    try {
        Invoke-Stage2 'npm.cmd' @('run', 'lint')
        Invoke-Stage2 'npm.cmd' @('test')
    } finally { Pop-Location }
    if ($FirebaseLocal) {
        # Identificador reservado local, nao e projeto real nem credencial.
        $env:FUNCTIONS_EMULATOR = 'true'
        try { Invoke-Stage2 'firebase.cmd' @('emulators:exec', '--project', 'demo-cuidarbem', '--only', 'auth,firestore,functions', 'node --test functions/test/emulators.test.js') }
        finally { Remove-Item Env:\FUNCTIONS_EMULATOR -ErrorAction SilentlyContinue }
    }
    if ($BuildAndroid) { Invoke-Stage2 'flutter.bat' @('build', 'apk', '--debug', '--target-platform', 'android-arm64') }
} finally { Pop-Location }
