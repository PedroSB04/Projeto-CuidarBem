# Relatório da etapa 8 — SOS e acessibilidade Android

Data: 01/12/2026. Autorizada após confirmação manual do funcionamento da etapa 7. Última etapa funcional; estabilização e entrega acadêmica constituem a etapa 9, ainda não iniciada. Arquitetura original/backend local preservados, sem faturamento, deploy ou publicação.

## Implementação

- Contato SOS principal por idoso em documento protegido. Cuidador vinculado configura seu telefone; backend deriva seu nome, valida perfil/origem/vínculo e campos, aplica limite de tentativas, versão otimista e idempotência. Idoso pode remover; não pode se cadastrar como cuidador. Regras recusam todas as escritas diretas e leituras não autorizadas. Auditoria registra ação/autoria/versão sem histórico de telefone em texto.
- Revogação do vínculo desativa o contato correspondente na mesma transação; revogar outro cuidador não apaga o principal. Replay revalida autorização e payload. Nenhuma operação privilegiada migrou para o cliente.
- Cartão destacado na tela inicial Idoso, contato e opções por tarefa. Android: solicitação direta com permissão manual; alternativa de discador. Números validados no backend, Dart e Kotlin antes de criar intent; rejeição de USSD, links, pausas, extensões e caracteres não permitidos.
- Cache SQLCipher segregado por conta e aviso de possível desatualização. Caminho do SOS não depende de rede; configuração depende do servidor. Mudança de conta, contato, estado do app ou encerramento invalida solicitação pendente. Bloqueio de toques concorrentes/recentes. Erro não vira confirmação fictícia de ligação.
- Sinal local breve, parada explícita, respeito a TalkBack, áudio ocupado e foco. Sem mudança de volume. Instância compartilhada TTS e geração global impedem fala preparada de continuar após interrupção. Nenhuma chamada em teste automatizado.
- Títulos roláveis e Voltar visível em telas estreitas/fonte ampliada; base de fonte e rótulos ajustados, alvos grandes, rótulos contextuais em dose/SOS/rolagem. Scanner usa a estrutura acessível comum. Escala do SO não é artificialmente limitada.

## Arquivos criados e modificados

- Backend: novo `functions/src/emergency.js`; exports em `functions/index.js`, revogação em `functions/src/identity.js`, `firestore.rules` e script de testes npm. Novos testes emergency-policy/emulator/rules/http; fixtures HTTP de identidade/agenda ajustadas para projeto/portas isolados.
- Flutter: `lib/models/emergency_contact.dart`, `lib/application/emergency_cubit.dart`, `lib/services/emergency_repository.dart`, `sos_platform.dart`, `clinical_service.dart`, `tts_service.dart`, `lib/views/idoso/sos_screen.dart` e integração em `links_screen.dart`.
- Acessibilidade: `accessible_scroll_view.dart`, `app_theme.dart`, `ui_components.dart`, telas clínica/conta/operações/tratamento, `idoso/alarme_modal.dart`, `dose_action_buttons.dart` e `cuidador/scanner_vinculo_screen.dart`.
- Android: novo `SosBridge.kt`, integração em `MainActivity.kt` e manifesto com permissão CALL_PHONE, consulta ao discador e telefonia opcional. Sem permissões para ler contatos, SMS ou histórico de chamadas.
- Verificação: novos `test/emergency_test.dart`, `emergency_widgets_test.dart`, `integration_test/sos_native_test.dart`; teste TTS ampliado; scripts `Test-Stage8.ps1` e `Build-Stage8Android.ps1`.
- Controle/documentação: AGENTS, plano, decisões, progresso, README, matriz/rastreabilidade, limitações e entrega; novos `ETAPA8_PLANO.md`, `ETAPA8_USO.md` e este relatório. `prompt.md` preservado.

## Testes efetivamente executados

| Verificação | Resultado |
| --- | --- |
| `flutter analyze --no-pub --fatal-infos` final | **Aprovado**, sem apontamentos |
| `flutter test --no-pub --reporter expanded` final | **Aprovado**, 90 testes |
| `npm run lint` | **Aprovado**, sintaxe Node |
| `npm test` | **Aprovado**, 13 testes |
| `scripts/Test-Stage8.ps1 -BackendOnly` | **Aprovado**, 41 cenários de integração/regras/HTTP/Tasks, além de repetir sintaxe/unitários Node |
| Prova nativa `sos_native_test.dart` | **Aprovada**, três cenários funcionais no Samsung SM-G781B/API 33; teardown não é quarto cenário |
| Build normal ARM64/debug/local | **Aprovado**, APK gerado e instalado; hash do pacote instalado coincide com o artefato local; comando de abertura concluído |
| TalkBack manual após instalação | **Aprovado por relato do usuário**: “Tudo certo” no roteiro de navegação/rótulos, sem acionar telefonia; não é auditoria exaustiva |
| Ligação real, atendimento e audibilidade percebida do sinal | **Não executados** nesta etapa |
| iOS/VoiceOver, nuvem e push real | **Não executados** |

Flutter cobre validação de número, contato guardado sem servidor, permissões recusadas, falha do sinal, toques repetidos, troca de conta/contato/background, acesso encerrado, TTS pendente e widgets nas escalas 1 e 4. Guidelines de tamanho de toque e rótulos foram executadas na escala 1. Contraste do botão SOS foi verificado numericamente nas cores resolvidas reais, razão WCAG >=4,5. Isso não comprova contraste raster de todas as telas.

Backend cobre acesso indevido, origem forjada, ausência de vínculo, escrita direta negada, replay, payload diferente para opId existente, edição concorrente, limite de tentativas e revogação atômica; inclui regressões clínicas/agenda/Tasks. HTTP utiliza token real de Auth emulado, sem credencial administrativa no aplicativo. Serviços isolados encerrados pelo runner, ambiente manual preservado.

Prova nativa: discador disponível; permissão direta ausente; leitor de tela inativo naquele ensaio; sinal aceito pelo mecanismo de áudio; zero solicitações válidas de chamada. Números inválidos foram recusados antes de criar intent. Um número fictício reservado foi enviado apenas à validação, nunca à telefonia. Contato fictício reabriu em base SQLCipher separada sem rede e foi removido ao final. Nenhuma permissão foi concedida por shell. Dados de contas/tratamentos manuais não foram alterados pelos testes.

APK normal: `build/app/outputs/flutter-apk/app-debug.apk`, **176.008.708 bytes**, SHA-256 **`0F4965708B1B4B04EACDC8762936324975DB824E81F732E6BE9656E7DB540FA4`**. Pacote instalado em 01/12/2026 às 19:58, hash conferido no Android. APK debug é regenerável e ignorado; não equivale ao APK de distribuição final, assinatura de produção ou instalação limpa. Encaminhamentos USB 9099/8080/5001 conferidos.

## Problemas encontrados e correções

- Falta inicial de espaço: usuário liberou espaço fora do projeto; medição posterior passou de 47 GiB livres, permitindo compilar. Não foram removidos SDK, dados ou arquivos pessoais.
- Bloqueio do Gradle já observado: script de build usa processo novo com `org.gradle.daemon=false`, restaura variável ao terminar e não altera configuração global. Aviso conhecido KGP/flutter_tts permanece, sem impedir build. Dependências/lockfiles não foram atualizados para contornar problemas.
- Lints de estilo corrigidos; execução final sem apontamentos. Handles semânticos e fechamento assíncrono dos controladores nos testes corrigidos para não deixar recursos pendentes no binding.
- Matcher raster `textContrastGuideline` ficou bloqueado no renderer headless; **não aprovado**. Processos próprios bloqueados foram encerrados por PID verificado. Substituída essa verificação por cálculo WCAG das cores reais do botão, mantendo guidelines de toque/rótulos. Limite da prova documentado, sem declarar validação visual completa.
- Tooltip/semântica foram ajustados para manter controles encontráveis, contexto e ação sem anúncios duplicados; regressões existentes passaram sem enfraquecer os testes.
- Fixture antiga de HTTP usava portas do ambiente manual. Corrigida para projeto demo/portas isolados e loopback; regressões repetidas com sucesso. Não alterados cadastros reais.

## Limitações e fechamento

CT-11/12/13 têm evidências automatizadas e nativas parciais; não estão integralmente homologados. Após instalar o APK normal, o usuário executou o roteiro de TalkBack de `ETAPA8_USO.md` e respondeu “Tudo certo”. Esse relato aprova a navegação/rótulos conferidos, sem detalhar cobertura exaustiva nem validar VoiceOver. Fonte máxima do SO nas telas completas e telefonia real consentida permanecem pendentes. Não há promessa de atendimento, entrega de emergência, sinal audível universal ou chamada sem confirmação em todas as plataformas. Revogação não retira instantaneamente um contato já guardado em aparelho offline.

Guia reproduzível: [ETAPA8_USO.md](ETAPA8_USO.md). Manter pendências físicas explícitas; etapa 9 exige autorização e consolidará instalação limpa, CTs possíveis, APK de entrega e documentação acadêmica. Nenhum push GitHub realizado neste fechamento.

Auditoria final: 345 arquivos versionáveis examinados sem achados dos padrões de segredos/valores reais conhecidos pesquisados; 75 links locais com destinos presentes; parser dos dois scripts PowerShell aprovado; `git diff --check` sem erros. Hash original do prompt preservado: `883934E104551C4BA4D2372722BE1CE36EFFC455FEC854202E8E093EA92EA272`. Configurações locais, SDK/caches e APK ignorados. A varredura não equivale a auditoria de segurança exaustiva. Espaço livre medido ao final: 52,47 GiB.
