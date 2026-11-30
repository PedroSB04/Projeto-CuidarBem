# Relatório da etapa 4

Etapa autorizada em 29/11/2026. Escopo: tratamentos, ocorrências de doses, estoque e operações offline. Etapa 5 não iniciada. O aplicativo permanece em desenvolvimento, sem implantação de backend em produção.

## Funcionalidades implementadas

- Cadastro/edição/arquivamento de tratamentos pelo cuidador vinculado, com versão esperada para evitar sobrescritas concorrentes.
- Materialização determinística de sete dias, recorrência por dias/horários, início/fim, fuso IANA, instantes UTC e tratamento de transições DST. Edições preservam snapshots históricos e cancelam somente ocorrências futuras pendentes/adiadas.
- Consulta de medicamentos e doses; registro próprio ou assistido, motivo obrigatório quando aplicável, distinção entre tomada e dose ignorada. Eventos Firestore atualizam os acompanhamentos entre cuidadores.
- Confirmação e baixa de estoque na mesma transação; marcador por operação e uma única movimentação por dose, inclusive com opIds distintos e sessões concorrentes.
- Quantidades físicas inteiras em milésimos, separadas da descrição da dosagem; reposições/ajustes auditados, alerta persistente de estoque baixo, divergência explícita sem bloquear informação de tomada. Confirmação tardia resolve o alerta atual, preservando seu registro.
- Cache e fila SQLCipher segregados por conta, chave aleatória protegida pelo armazenamento seguro do SO; sem persistência Firestore em disco ou alternativa em texto claro.
- Persistência antes do envio, opId estável, tentativas posteriores e estados pendente/processado/rejeitado/rejeição reconhecida. Fila consultável após revogação; logout manual protege ações não resolvidas. Expiração da sessão preserva os dados segregados.
- Sincronização ao retomar, periodicamente com o app aberto e por botão. Recusa de acesso remove o cache clínico afetado. Páginas e navegação por botões, fonte base 20 e alvos de 56.

## Arquivos

| Área | Arquivos principais |
| --- | --- |
| Backend | `functions/src/clinical.js`, `treatment-policy.js`, `identity.js`, `functions/index.js` |
| Autorização/consulta | `firestore.rules`, `firestore.indexes.json` |
| Aplicação/dados locais | `lib/application/clinical_cubit.dart`, `dose_sync.dart`, `lib/models/clinical_models.dart`, `lib/services/clinical_store.dart`, `clinical_service.dart`, `auth_service.dart` |
| Telas | `lib/views/clinical_screen.dart`, `treatment_form.dart`, `operations_screen.dart`, `links_screen.dart`, `bootstrap_screen.dart` |
| Plataformas | Manifest Android, entitlements e xcconfigs iOS |
| Testes | `test/dose_sync_test.dart`, `treatment_form_test.dart`, `integration_test/clinical_flow_test.dart`, testes clínicos/recorrência e fixtures em `functions/test/` |
| Execução/documentação | `scripts/Test-Stage4.ps1`, `Test-Stage4Android.ps1`, `AGENTS.md`, `.gitignore`, lockfiles, plano/decisões/progresso e `ETAPA4_USO.md` |

`prompt.md` foi preservado; SHA-256 esperado: `883934E104551C4BA4D2372722BE1CE36EFFC455FEC854202E8E093EA92EA272`.

## Validação executada

| Verificação | Resultado e alcance |
| --- | --- |
| `flutter analyze --no-pub --fatal-infos` | **Aprovado**, sem apontamentos na validação final local |
| `flutter test --no-pub --reporter expanded` | **Aprovado**, 26 testes; inclui fila, troca de conta, rejeições, timeout, quantidades, formulário e fonte ampliada |
| `dart test` em `packages/cuidarbem_domain` | **Aprovado**, 26 políticas/regressões |
| Sintaxe Node e `npm test` | **Aprovado**, 6 testes; inclui validação, recorrência UTC e DST |
| Auth/Functions/Firestore locais | **Aprovado**, 15 cenários; incluem regras, concorrência, idempotência, histórico, saldo insuficiente, revogação, campos de vínculo adulterados e limite de requisições |
| Dependências backend | Instalação de Luxon 3.7.2 com auditoria npm: **aprovada**, zero vulnerabilidades reportadas naquele comando |
| Integração Android USB | **Aprovada**, inclusive toque no botão de tomada com transporte indisponível, persistência/reabertura/criptografia e dois cuidadores; cenário final completo em 21 segundos, saída 0 |
| APK manual final | **Aprovado**, build debug ARM64 do `lib/main.dart` em modo Firebase local e instalação USB com `Success`; 139.070.335 bytes |
| Integridade/arquivos privados | Hash do prompt conferido; varredura do conteúdo versionável sem valores reais conhecidos de configuração ou padrões de segredo; configurações reais e artefatos continuam ignorados |
| Scripts PowerShell | **Aprovado**, sintaxe de ambos os scripts analisada pelo parser; execução funcional local registrada acima |

Hardware usado: Samsung SM-G781B, Android 13/API 33, via USB. Contas de teste somente no projeto demo local. Não houve ligações, concessão automática de permissões nem instalação de imagem/AVD Android.

APK preservado em `build/app/outputs/flutter-apk/app-debug.apk`, ignorado pelo Git. SHA-256: `5CA495A2B59F24359C352DCF1A11C7757FCE4BA4AE149F7D3B18B07571F747A4`. A instalação substituiu o APK de integração. A execução manual depende de iniciar os servidores locais conforme o guia; não foi homologada operação em nuvem.

## Cenários da especificação

| Cenário | Cobertura nesta etapa |
| --- | --- |
| CT-03 | Atualização por eventos reais do Firestore para duas sessões de cuidadores no mesmo Android; autorização N:M mantida. Não equivale a dois aparelhos físicos independentes |
| CT-05 | Confirmação/estoque/idempotência executados. Silenciar alarme depende da etapa 5 |
| CT-08 | Transporte de Functions direcionado a endpoint loopback fechado e rede do SDK Firestore desabilitada; fila criptografada, fechamento/reabertura e envio posterior reais. Não foi alterado o modo avião/Wi-Fi do aparelho. Alarme offline depende da etapa 5 |
| CT-01/02 | Regressões locais de identidade/vínculos executadas; prova de interface USB da etapa 3 não repetida nesta etapa |
| CT-04/06/07/09/10/11/12/13 completos | **Não executados nesta etapa**: pertencem às etapas seguintes; testes de formulário/fonte não substituem TalkBack, SOS ou alarmes |

## Problemas encontrados e correções

- A análise estática inicial apontou estilo de controle de fluxo e uma assinatura de `RepositoryProvider.dispose` incompatível. Corrigidos; análise e suíte final passaram.
- O primeiro teste Android falhou porque a sessão de teste conservava a referência de uma base fechada durante a prova de reabertura. A sessão foi criada após reabrir a base; o cenário foi repetido e aprovado. O ciclo de vida do acompanhamento também passou a aguardar operações em curso antes de fechar a sessão.
- A tentativa de abrir a base com chave incorreta gera erro nativo SQLCipher esperado pelo teste negativo; isso não representa falha da suíte aprovada.
- SDKs demo podem registrar avisos de App Check/Firebase Installations. Nenhuma entrega FCM, autenticação App Check em nuvem ou funcionamento de serviços publicados foi homologado.

## Limites, pendências e próxima etapa

Não executados: build iOS; Keychain/SQLCipher no iPhone; migração/reinstalação/perda de chave; interrupção completa do processo/SO durante gravação; modo avião físico; teste com dois celulares; TalkBack/VoiceOver; serviços em nuvem. A prova de reabertura fecha e reabre a base, sem representar reinício completo do processo Android.

O cache offline previamente entregue continua acessível à conta de origem enquanto desconectada; revogação não permite apagá-lo remotamente nessa condição. A fila precisa do app em execução para reenviar. A janela é renovada sob demanda; Scheduler/Tasks/reconciliação autônoma e distribuição de alertas FCM são etapa 6. Alarmes/TTS/adiamento são etapa 5.

As configurações externas e os comandos de uso estão em [ETAPA4_USO.md](ETAPA4_USO.md). Não foram inventadas credenciais, habilitado faturamento, feito deploy ou publicada versão. Validações executadas e alterações registradas em commit local, sem push nesta etapa. Aguardar autorização para a etapa 5.
