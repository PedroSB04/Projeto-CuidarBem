$ErrorActionPreference = 'Stop'
# Confirmar o desafio de autenticacao antes de abrir o app local, sem dados de usuario.
foreach ($name in @('createProfile','issueInvite','redeemInvite','revokeLink')) {
    try {
        Invoke-WebRequest -UseBasicParsing -TimeoutSec 30 -Uri "http://127.0.0.1:5001/demo-cuidarbem/us-central1/$name" -Method Post -ContentType 'application/json' -Body '{"data":{}}' | Out-Null
        throw 'Endpoint aceitou chamada sem autenticacao.'
    } catch {
        if (-not $_.Exception.Response -or [int]$_.Exception.Response.StatusCode -ne 401) {
            throw 'Inicie os servidores Firebase locais no outro terminal e confira os endpoints antes de abrir o aplicativo.'
        }
    }
}
