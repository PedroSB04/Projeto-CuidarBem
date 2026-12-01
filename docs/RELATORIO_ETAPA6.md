# Etapa 6 — implementação e validação local

Autorizada em 30/11/2026. Implementação local concluída, com homologação externa pendente. Sem deploy, ativação de faturamento ou publicação. Etapa 7 não iniciada.

## Entregas

- Intenções de agendamento persistidas junto às mutações clínicas, IDs determinísticos por dose/versão e handler privado de Tasks. Revalidação de prazo/versão/estado impede marcar terminal/cancelada como atrasada. Prazo original +30 / adiamento +15 preservado.
- Atraso cria alerta e evento na mesma transação. Estoque usa episódios versionados; reposição e nova baixa não se confundem com repetição do evento anterior. Tomada/ignorado encerram o alerta atual, mantendo histórico.
- Outbox por instalação, lease, tentativas, backoff e reconciliação de efeitos externos. Perfis, vínculo, fonte ativa, token/instalação/geração e validade são revalidados. Tratamento arquivado não envia aviso de compra. Confirmação perdida após envio pode produzir duplicidade em retry; não existe promessa de entrega exatamente uma vez.
- Renovação de janela sem cliente por método interno, Scheduler a cada cinco minutos, cursor/lease e lotes. Outboxes falhadas e doses vencidas sem task são recuperáveis. Dados clínicos/outboxes não são apagados automaticamente sem política de retenção aprovada.
- SDK FCM real, opt-in, canal genérico de acompanhamento, atualização de tokens, associação privada e remoção no logout. Origem da conta verificada; registro antigo não substitui nova sessão. Payload sem nomes, medicamentos/dosagem ou tokens em logs. Modo demo não registra FCM e não envia para serviços externos.
- Painel Cuidador nos vínculos ativos, com atrasos, estoque e adesão real das últimas 168 horas. Doses futuras/canceladas excluídas; nulo sem denominador; recebimento no prazo/tardio e horário desconhecido separados. Falhas não viram números zerados.
- Regras/índices, scripts locais, guia de uso e instruções de configuração externa. Arquivos reais de Firebase, tokens, SDKs, APKs e exports permanecem ignorados.

## Resultados executados

| Verificação | Resultado |
| --- | --- |
| `flutter analyze --no-pub --fatal-infos` | **Aprovado**, sem apontamentos no código final |
| `flutter test --no-pub` | **Aprovado**, 65 testes, incluindo painel, período/denominador, fonte 1/4, erros e limite exato do prazo |
| Sintaxe Node | **Aprovada**, verificação dos arquivos de entrada, src, scripts e testes |
| Unitários Node | **Aprovados**, 10 cenários, incluindo política e separação segura do transporte local/produção |
| Integração/regras/Tasks locais | **Aprovados**, 23 cenários; Firestore real em emulador, concorrência, terminal/versão antiga, revogação, troca de conta, remoção/rotação de token, retries/lease e renovação |
| Transporte local Tasks | **Aprovado** o caminho gatilho Firestore → fila Tasks emulada → handler → dose atrasada e alerta. Fixture vencida, sem esperar 30 minutos reais |
| Endpoint de reconciliação local | **Aprovado**, POST no ambiente isolado, HTTP 200 e `{ok:true}` |
| Scripts / configuração | **Aprovados**, parser PowerShell em Test-Stage6/Watch-LocalCare; JSON de índices e sintaxe plist |
| Build / instalação Android | **Aprovados**, debug ARM64 local, instalação `Success`, comando de abertura concluído |

Transporte FCM dos testes de outbox é uma dependência injetada para observar falhas/retries. Isso não comprova recebimento de push real. O cenário de perda da confirmação do envio executou duas tentativas e verificou recuperação do lease, sem falsear garantia de envio único.

APK: `build/app/outputs/flutter-apk/app-debug.apk`, 141.016.840 bytes, SHA-256 `4FE54BED88138714FF1A23A55593909DA95BAC8DE6F7FDB9B54B123536A42CA8`. Instalado no Samsung SM-G781B Android 13/API 33, com dados preservados. APK ignorado pelo Git.

## Falhas encontradas e correções

- Primeiras duas tentativas do transporte local falharam por timeout da descoberta de metadata da service account. Alterar somente a detecção não bastou: o runtime emulado também se identifica como serverless. Adaptador local passou a usar a API HTTP real do Tasks em loopback/projeto demo. Repetição final completa passou, sem metadata externa, credencial inventada ou alteração de SDKs em cache. Produção mantém Admin SDK/IAM.
- A implementação instalada do emulador não aguarda `scheduleTime`. Handler verifica o prazo e recusa execução antecipada; reconciliação local explícita recupera vencidas. Prova de pontualidade real continua em nuvem.
- A análise apontou deprecações das APIs de registration token. A inspeção mostrou que 17.0.1 também as depreca; versão final é 17.1.0 com Core 5.2.0. Admin 13.7 usa campo token, enquanto a API nova registra FID. Foram mantidas as três chamadas legadas ainda suportadas, com exceções pontuais documentadas, sem desligar validações de segurança. Migração FID deve ser coordenada nos dois lados.
- Corrigidos erros intermediários de sintaxe de teste e estilo; análise e suíte final repetidas. Aviso já conhecido KGP/flutter_tts permanece no build, que passou.

## Não executado / dependências externas

- FCM real no Android, APNs/FCM no iPhone, rotação/remoção ponta a ponta no SDK real, entrega com app encerrado, permissão revogada e mensagens já em trânsito.
- Cloud Tasks/IAM, Scheduler real, índices em projeto implantado e monitoramento/backlog em nuvem. Emulador não prova esses serviços. Capacidade/lotes precisam de ensaio de carga antes de uso amplo.
- Build/assinatura/iOS, Xcode, entitlement Push e chave APNs; configurações dependentes do titular.
- Ensaio completo das novas telas/painel com o usuário no celular e TalkBack/VoiceOver. Instalação/abertura não equivalem a esse ensaio.
- Testes físicos antigos de alarme/SOS e matriz CT-01 a CT-13 completa não foram repetidos nem promovidos a aprovação. CT-07 tem evidência do processamento/transporte local; push real permanece pendente.

## Ambiente e próximos passos

Serviços isolados dos testes encerrados pelo runner; ambiente manual 9099/8080/5001 preservado. Nenhum emulador Android recriado. Após validar, removidos somente intermediários regeneráveis/cópia duplicada do APK e encerrado worker Gradle; artefato final preservado, 8,98 GiB livres na medição.

Hash original de `prompt.md` conferido. Revisões de arquivos sensíveis e do Git registradas em `PROGRESSO.md`. Sem push nesta etapa.

Uso: [ETAPA6_USO.md](ETAPA6_USO.md). Configuração de homologação/pendências do titular: [ETAPA6_CONFIGURACAO_NUVEM.md](ETAPA6_CONFIGURACAO_NUVEM.md). A versão atual ainda depende do computador/USB; independência exige implantação autorizada. Próxima etapa funcional: consultas/exames/jejum, após nova autorização, mantendo as pendências externas explícitas.
