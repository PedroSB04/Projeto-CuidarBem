# Relatório da etapa 7 — consultas, exames e jejum

Data: 01/12/2026. Etapa autorizada pelo usuário. Mantida arquitetura original, com backend local para a entrega acadêmica; alternativas Spark não implementadas. Etapa 8 não iniciada.

## Funcionalidades implementadas

- Agenda por idoso em `consultas_exames`: criar, editar e cancelar pelo cuidador vinculado; idoso lê seus compromissos. Histórico/cancelamentos preservados, versão otimista e auditoria com estado anterior. Backend exige Auth verificado, vínculo ativo, origem, campos estritos e limite de tentativas.
- Operações idempotentes por usuário/opId, recusando reutilização com payload diferente. Repetição de uma operação já aceita reconhecida mesmo após o horário do compromisso; vínculo continua obrigatório no replay. Sem sobrescrita silenciosa de edição concorrente.
- UTC + horário civil e fuso IANA coerentes. Formulário com calendário, seleção de horário/região, tipo Consulta/Exame, local e especialidade. Jejum exige instruções e início explícitos; nada é inferido de texto livre.
- Avisos de 24h/2h, início do jejum e dois avisos adicionais configuráveis. Noite/manhã são sugestões editáveis; nunca disparar após o exame nem recuperar avisos retroativamente. Cancelamento/edição removem registros nativos antigos quando o aparelho sincroniza.
- Cache criptografado por conta e indicação de atualização/indisponibilidade. Perda de autorização remove cache do acompanhamento. Formulário preserva campos em erro; não há salvamento offline fictício. Fechamento da agenda participa da drenagem antes do logout.
- Notificações genéricas com canal próprio, token opaco e IDs negativos separados das doses/FCM. Registro durável, retry e restauração de avisos futuros ao retomar; rota de notificação entregue preservada até o compromisso vigente. Permissões são manuais e sem precisão há alternativa aproximada.

## Arquivos

- Backend: `functions/src/appointments.js`, exports em `functions/index.js`, leitura autorizada em `firestore.rules`, novos testes e script npm atualizado.
- Flutter: `lib/models/consulta_model.dart`, `lib/application/appointment_plan.dart`, `appointment_cubit.dart`, serviços `appointment_service.dart`/`appointment_alarm_coordinator.dart`, `lib/views/appointment_form.dart` e `lib/views/cuidador/agenda_consultas.dart`.
- Integração: `clinical_service.dart`, `notification_service.dart`, `alarm_coordinator.dart`, `bootstrap_screen.dart`, `links_screen.dart`; testes Flutter e `integration_test/appointment_native_test.dart`.
- Reprodução: `scripts/Test-Stage7.ps1`, `ETAPA7_PLANO.md` e `ETAPA7_USO.md`. Planejamento, decisões e documentação acadêmica alinhados à decisão de manter modo local.

## Testes executados

| Verificação | Resultado |
| --- | --- |
| `flutter analyze --no-pub --fatal-infos` final | **Aprovado**, sem apontamentos |
| `flutter test --no-pub --reporter expanded` final | **Aprovado**, 76 testes |
| Sintaxe Node de entrada, serviços, scripts e testes | **Aprovado** |
| Unitários Node | **Aprovado**, 12 testes |
| Integração/regras/HTTP/Tasks em Firebase isolado | **Aprovado**, 29 cenários |
| Integração nativa Android USB | **Aprovada**, um cenário de agenda em 32 s; linha adicional de teardown do binding não conta como segundo cenário funcional |
| APK normal ARM64 / modo local | **Build, instalação e comando de abertura aprovados**, 141.057.732 bytes |

APK normal: `build/app/outputs/flutter-apk/app-debug.apk`, SHA-256 `43DD62D9057F2BA73D28A8E3825EB78FAC16581ECB7A5740AB640083C641C091`. Fontes de debug embutidas conferidas para a agenda e chamada final de restauração ao retomar; APK não é versionado. Instalação retornou `Success`, comando de abertura da atividade concluído, encaminhamentos USB restaurados. Servidores manuais desligados na sondagem; não declarar o ensaio manual completo como realizado. Regeneráveis removidos preservando o APK; 2,24 GiB livres medidos ao final.

Os cenários novos cobrem CT-09/10 por políticas, validação IANA/DST, jejum explícito, ausência de avisos retroativos/pós-exame, replay, concorrência, cancelamento, revogação, campos forjados, conta de origem, limite, cache offline e falha de resposta. Regressões de doses/estoque/Tasks existentes repetidas. HTTP usou token real do Auth emulado; chamada anônima recusada com 401. Nenhuma credencial inventada para projeto real.

No Samsung SM-G781B/API 33, a prova nativa registrou três avisos genéricos próprios, verificou pendências no SO, reabriu SQLCipher mantendo a rota, observou uma notificação ativa e retirou avisos antigos por versão/cancelamento. Fixture encurtou instantes para segundos; não se esperaram 24h/2h ou noite/manhã reais. Nenhuma permissão foi concedida por shell, nenhuma ligação foi realizada e nenhum cadastro do ambiente manual foi alterado. Teste não comprova clique físico, audibilidade, tela bloqueada, reinício ou Doze. O ajuste posterior de restauração ao retomar tem teste unitário específico; não foi uma nova execução física desse fluxo.

## Problemas encontrados

- Execução inicial de script bloqueada pela política PowerShell; usada sessão filha `-ExecutionPolicy Bypass`, sem alterar política global.
- Apontamentos de chaves de fluxo corrigidos sem suprimir análise; última execução sem apontamentos. Suíte Flutter final repetida após os ajustes.
- Build inicial recusou um JAR transformado do cache Gradle por `AccessDeniedException`, inclusive na repetição fora da restrição. Arquivo era um ZIP válido; regenerar apenas aquele transform não resolveu. Compilação Java com `--no-daemon` em processo novo passou. A compilação/teste Flutter passou com `GRADLE_OPTS=-Dorg.gradle.daemon=false` em processo autorizado. Não foi alterada ACL global, versão de dependência ou SDK em cache para ocultar erro.
- Aviso conhecido de KGP/flutter_tts permanece; não impediu o build aprovado do teste. Não há dependências novas nesta etapa.
- Avisos de metadata do Admin em ambiente local ocorreram; suíte isolada terminou com saída 0. `PERMISSION_DENIED` nos testes negativos é esperado. Scheduler/FCM reais não foram ativados.

## Limites e próximos passos

- Código da agenda implementado; CT-09/10 têm evidências automatizadas/local/nativa parciais, sem declarar homologação integral em todas as condições físicas.
- Ensaio manual completo com cuidador/idoso, precisão/tela bloqueada/background, reinício físico, TalkBack, dois aparelhos, iOS e nuvem permanecem não executados nesta etapa.
- Servidores isolados 9199/8180/5101 encerrados ao final. Portas manuais 9099/8080/5001 não estavam ativas na sondagem final; iniciar ambiente pelo guia antes de testar o app normal. Não iniciar instância vazia sobrescrevendo expectativa de dados anteriores; usar exportação existente conforme instruções, quando houver.
- Próxima etapa funcional: 8, SOS final/acessibilidade, somente após autorização. Guia: `ETAPA7_USO.md`. APK normal e verificação final de instalação serão registrados no fechamento em `PROGRESSO.md`.
