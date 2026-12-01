[CmdletBinding()]
param([ValidateRange(15,3600)][int]$IntervalSeconds = 30)
$ErrorActionPreference='Stop'
# Somente localhost/demo; o Scheduler em nuvem não é acionado pelo CLI local.
Write-Output 'Reconciliacao local ativa. Mantenha os servidores locais ligados; Ctrl+C para parar.'
while ($true) {
    try {
        Invoke-RestMethod -Uri 'http://127.0.0.1:5001/demo-cuidarbem/us-central1/localReconcileCare' -Method Post -TimeoutSec 300 | Out-Null
        Write-Output 'Ciclo local concluido.'
    } catch { Write-Output 'Ciclo indisponivel. Confira o terminal dos servidores locais.' }
    Start-Sleep -Seconds $IntervalSeconds
}
