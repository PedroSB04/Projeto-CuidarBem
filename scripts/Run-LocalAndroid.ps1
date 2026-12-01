[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$DeviceId, [switch]$DisconnectOnExit)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
& (Join-Path $PSScriptRoot 'Connect-LocalAndroid.ps1') -DeviceId $DeviceId
$ports = @(9099, 8080, 5001)
try {
    Push-Location $CuidarBemRoot
    try {
        & flutter.bat run -d $DeviceId --dart-define=USE_FIREBASE_EMULATORS=true
        if ($LASTEXITCODE -ne 0) { throw 'Execucao Android falhou.' }
    } finally { Pop-Location }
} finally {
    if ($DisconnectOnExit) {
        foreach ($port in $ports) { & adb.exe -s $DeviceId reverse --remove "tcp:$port" }
    }
}
