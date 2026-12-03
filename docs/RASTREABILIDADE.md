# Rastreabilidade de requisitos e testes

Posição: 02/12/2026. CTs seguem a especificação original `prompt.md`, com decisões aprovadas. A suíte final aprovou 26 testes de domínio, 91 Flutter, 13 Node e 41 cenários locais. Evidência parcial não aprova integralmente um CT. Comandos e resultados: [TESTES_ENTREGA.md](TESTES_ENTREGA.md) e [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

| Requisito | Implementação / testes localizáveis | Evidência e limitação |
| --- | --- | --- |
| CT-01 Perfis | `test/session_test.dart`, `functions/test/identity-emulator.test.js`, `integration_test/identity_flow_test.dart` | Fluxo Android local registrado; Auth real em nuvem não homologado |
| CT-02 Vínculos | `identity-emulator.test.js`, `identity-rules.test.js`, políticas de convite no domínio | Uso único, limite, expiração/replay/revogação executados; QR óptico completo pendente |
| CT-03 N:M | `clinical-emulator.test.js`, regras clínicas e fluxo Android | Duas sessões registradas no mesmo aparelho; dois Androids pela internet não testados |
| CT-04 Alarme | `test/alarm_plan_test.dart`, `alarm_coordinator_test.dart`, `integration_test/alarm_native_test.dart` | Agendamento/permissões com evidência parcial; Doze, reinício, bloqueio e fabricantes não integralmente homologados |
| CT-05 Dose/estoque | `clinical-emulator.test.js`, `test/dose_sync_test.dart`, `integration_test/clinical_flow_test.dart` | Transação, concorrência e consumo único executados; não equivalem a todos os estados do SO |
| CT-06 Adiamento | Políticas de dose, testes clínicos/backend e alarmes | Limite de duas ações/prazo/versionamento executados; espera física completa pendente |
| CT-07 Atraso/push | `automation-emulator.test.js`, `task-runtime-emulator.test.js`, regras e resumo | Transporte Tasks local, reconciliação e persistência de alerta executados; FCM/IAM/Scheduler reais não homologados |
| CT-08 Offline | `dose_sync_test.dart`, `clinical_flow_test.dart`, SQLCipher | Persistência/reabertura e transporte indisponível registrados; modo avião físico, reinício completo e multiaparelho pendentes |
| CT-09 Consultas | `test/appointment_test.dart`, widgets, testes appointment do backend e `appointment_native_test.dart` | Planejamento/edição/cancelamento/regras/HTTP e transporte nativo em segundos; sem espera real de 24h/2h |
| CT-10 Exames/jejum | Mesmos testes da agenda | Jejum explícito, sem avisos retroativos/pós-exame; noite/manhã físicas, background e bloqueio pendentes |
| CT-11 Fonte ampliada | `emergency_widgets_test.dart`, `task_flows_test.dart`, navegação e formulário | Escalas 1/4 e guidelines; fonte máxima real de todas as telas/contraste raster completo pendentes |
| CT-12 Leitores de tela | Semântica contextual, widgets e roteiro manual | Usuário confirmou TalkBack no APK anterior ao release; sem auditoria exaustiva ou VoiceOver |
| CT-13 SOS | Testes emergency do Flutter/backend, regras/HTTP e `sos_native_test.dart` | Três provas nativas sem chamadas: validação antes do intent, sinal aceito e cache reaberto. Ligação/atendimento/audibilidade percebida não testados |

Segurança: regras negativas, autorização, origem, vínculo vigente, concorrência e replay fazem parte dos testes executados; não constituem auditoria de produção. APK release: build, assinatura, instalação, abertura da atividade e hash coincidente conferidos. Usuário relatou sucesso ao preparar nova cópia no mesmo computador e testar em emulador em 02/12, sem lista detalhada de fluxos; isso não aprova todos os CTs da tabela. Instalação em outro computador limpo permanece pendente. iOS é evolução futura, sem build homologado.

Nomes sem caminho completo nas linhas de backend referem-se a `functions/test/`; testes do domínio ficam em `packages/cuidarbem_domain/test/`. Arquivo de teste existente não significa que toda execução possível foi realizada. Registros detalhados antigos permanecem no histórico Git até c679b0c; os resultados finais e limites foram consolidados, sem novas alegações de aprovação.
