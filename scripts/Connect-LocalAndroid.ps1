[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$DeviceId)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Enter-DevEnvironment.ps1')
if ($DeviceId -notmatch '^[A-Za-z0-9_-]+$') { throw 'Informe o ID do Android USB ou emulador local listado pelo adb.' }
& adb.exe -s $DeviceId get-state
if ($LASTEXITCODE -ne 0) { throw 'Celular nao autorizado ou indisponivel.' }
& (Join-Path $PSScriptRoot 'Assert-LocalFirebase.ps1')
foreach ($port in @(9099,8080,5001)) {
    & adb.exe -s $DeviceId reverse "tcp:$port" "tcp:$port"
    if ($LASTEXITCODE -ne 0) { throw 'Nao foi possivel encaminhar os servidores por USB.' }
}
Write-Output 'Conexao local preparada. Mantenha o cabo e o servidor ligados. Reconectou o USB? Execute este script novamente.'
