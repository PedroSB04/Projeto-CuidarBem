[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$DeviceId)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if ($DeviceId -match '^emulator-|:') { throw 'Informe o ID do celular conectado por USB.' }
& adb.exe -s $DeviceId get-state
if ($LASTEXITCODE -ne 0) { throw 'Celular nao autorizado ou indisponivel.' }
& (Join-Path $PSScriptRoot 'Assert-LocalFirebase.ps1')
$ports = @(9099, 8080, 5001)
try {
    foreach ($port in $ports) {
        & adb.exe -s $DeviceId reverse "tcp:$port" "tcp:$port"
        if ($LASTEXITCODE -ne 0) { throw 'Nao foi possivel encaminhar os servidores por USB.' }
    }
    Push-Location $CuidarBemRoot
    try {
        & flutter.bat run -d $DeviceId --dart-define=USE_FIREBASE_EMULATORS=true
        if ($LASTEXITCODE -ne 0) { throw 'Execucao Android falhou.' }
    } finally { Pop-Location }
} finally {
    foreach ($port in $ports) { & adb.exe -s $DeviceId reverse --remove "tcp:$port" }
}
