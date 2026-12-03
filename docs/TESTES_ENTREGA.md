# Testes e interpretação de evidências

## Reproduzir

Após [instalar e restaurar dependências](INSTALACAO.md), na raiz:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Test-Delivery.ps1
```

Executa análise/testes de domínio, análise/testes Flutter, sintaxe/unitários Node e integração/regras/HTTP/Tasks isolados. `-BackendOnly` executa apenas a parte Node/Firebase, explicitamente. O runner atual reutiliza `Test-Stage8.ps1`; scripts anteriores permanecem para rastrear evidências específicas, não são o ponto de entrada recomendado.

Os testes HTTP leem a chave **de cliente** `FIREBASE_API_KEY` de `firebase.local.json` ignorado. No projeto Firebase de desenvolvimento do responsável, consulte Configurações do projeto → Geral → Seus aplicativos e copie a chave de API da configuração de cliente para esse campo do arquivo. Estrutura, sem valor executável: `{"FIREBASE_API_KEY":""}`. Não incluir conta de serviço, senha ou chave privada nem inventar valores. O aplicativo em modo demo não precisa desse arquivo. Não confundir dependência do harness HTTP com credencial administrativa do APK. Sem configuração, executar separadamente:

```powershell
flutter analyze --no-pub --fatal-infos
flutter test --no-pub
cd functions
npm run lint
npm test
```

Isso não executa as regras/integração completas. Os servidores isolados ocupam 9199/8180/5101, hub 4410/log 4510; runner recusa portas ocupadas. O ambiente manual 9099/8080/5001 deve permanecer intacto. Projetos de teste são `demo-...`; não há deploy. Logs brutos podem conter metadados e não são entregáveis públicos.

## Camadas e limites

| Camada | Verifica | Não comprova |
| --- | --- | --- |
| Domínio | Prazos, elegibilidade, estados, convites | Execução do SO/rede |
| Flutter unitário/widget | Estado, fila/cache, validação, fonte/semântica e interação | TalkBack real, áudio ou ligação |
| Node unitário | Política e transporte isolados | Configuração em nuvem |
| Firebase local | Autorização/regras, replay, concorrência, HTTP e efeitos | IAM, SLA, Scheduler e FCM reais |
| Integração Android | Plugins e persistência reais no aparelho | Todos os fabricantes/estados de energia |
| Manual | Observação humana do roteiro | Cobertura exaustiva ou impacto comunitário |

CT-01 a CT-13, testes e lacunas: [RASTREABILIDADE.md](RASTREABILIDADE.md). Resultados consolidados em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md); registros antigos recuperáveis pelo Git até c679b0c. Não somar contagens como número de requisitos aprovados.

## Provas Android

Arquivos `integration_test/` e `test_driver/` foram preservados. Exemplo SOS seguro:

```powershell
.\scripts\Build-Stage8Android.ps1 -NativeProof -DeviceId ID
.\scripts\Build-Delivery.ps1 -DeviceId ID
```

O segundo restaura o aplicativo após a fixture instrumentada. Não realizar chamadas automatizadas nem conceder permissões via shell. Provas anteriores de notificações/agenda precisam das permissões concedidas manualmente. Não executar em aparelho com dados reais. TalkBack etapa 8 foi confirmado pelo usuário. Em 02/12, houve relato de sucesso no preparo de nova cópia no mesmo computador e teste básico em emulador; isso não comprova repetição do TalkBack no release, instalação em outro computador limpo, modo avião físico, Doze/reinício ou todos os cenários de AVD.

O matcher de contraste raster ficou bloqueado na etapa 8 e não foi aprovado; cálculo numérico nas cores do botão SOS passou. Guidelines de toque/rótulos e fonte ampliada não substituem auditoria visual completa.
