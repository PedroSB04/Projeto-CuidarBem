# Relatório de entrega — preparação e etapa 1

Data: 24/11/2026. Escopo autorizado respeitado: ambiente Windows/Android e primeira etapa. Etapa 2 não iniciada. A frente Android automatizável foi validada; homologações iOS/físicas continuam pendentes. O diagnóstico não é o aplicativo final integrado ao Firebase.

Atualização de 25/11/2026: relatório histórico. Por pedido do usuário, foram removidos emulador, imagem API 36, AVD, scripts específicos de controle da VM, builds e artefatos locais. Código, testes e JSONs de evidência foram preservados. A execução futura usará um dispositivo externo iniciado pelo usuário; não há nova homologação Android após essa remoção. Ver [ambiente atual](AMBIENTE_WINDOWS.md).

## Funcionalidades implementadas
- Políticas reutilizáveis de dose: estados, UTC, prazos, até dois adiamentos, versão de tarefas, confirmação repetida/tardia e proteção de snapshots inconsistentes.
- Validação de formato ASCII/normalização e expiração/consumo/revogação de convites como política pura; resgate seguro no backend será implementado na etapa 3.
- Diagnóstico Flutter real com Cubit, notificações locais, agendamento/cancelamento/adiamento de teste, permissões individuais e alternativa sem precisão/tela cheia quando indisponíveis.
- TTS pt-BR com seleção de voz offline, sinal sonoro original, interrupção de áudio por ciclo de vida e ponte nativa para fuso/telefonia.
- Navegação visível e responsiva, fonte ampliável e semântica. Não há pacientes, medicamentos fictícios ou Firebase configurado para simular funcionalidades concluídas.
- Ponte iOS escrita e scaffolding preservado para compilação futura em Mac. Nenhum teste iOS foi apresentado como aprovado.

## Ambiente efetivamente verificado
| Ferramenta | Versão/condição |
| --- | --- |
| Git | 2.50.1.windows.1 |
| Flutter / Dart | 3.50.1 / 3.14.0 |
| Node / npm | 22.23.5 / 10.9.9 |
| JDK / javac | Temurin 21.0.13.1 |
| Firebase CLI | 15.37.0; auditoria com pendências abaixo |
| Android | Plataformas 35, 36 e 37.0; build-tools 37.0.0; NDK 28.2.13676358; CMake 3.22.1 |
| Gradle / Kotlin do diagnóstico | 9.5.0 / 2.4.20, conforme projeto gerado e build executado |
| Emulador | 37.3.10, imagem API 36 Google APIs x86_64, WHPX já disponível |

SDKs/caches ficam no projeto; PATH e variáveis apenas dos processos/terminal ativado. Nenhuma instalação global, mudança de virtualização, login Firebase, cobrança ou publicação. `flutter doctor -v` aprovou Android; avisos web/desktop são alvos fora do escopo.

## Arquivos criados/modificados
| Grupo | Conteúdo |
| --- | --- |
| Controle | `AGENTS.md`, `.gitignore`, `.gitattributes`, `README.md` |
| Documentação | Plano, decisões, progresso, contrato, ambiente, configurações externas, matriz, este relatório e JSONs de evidência |
| Domínio | `packages/cuidarbem_domain/lib/`, dois arquivos de testes e pubspec/lockfile |
| Diagnóstico | `probes/platform_probe/lib/`, Android/Kotlin, iOS/Swift, assets, testes de estado/widgets/integração e driver |
| Ferramentas | Scripts de instalação local, ativação, análise/testes, build, geração de áudio e provas no emulador |
| Especificação | `prompt.md` preservado byte a byte; SHA-256 original mantido |

## Testes executados e resultados
- `dart analyze --fatal-infos`: aprovado, sem apontamentos.
- `dart test`: **26 aprovados**.
- `flutter analyze --fatal-infos`: aprovado, sem apontamentos, incluindo driver.
- `flutter test`: **13 aprovados**, incluindo tela 320×640 com fontes 1/2/3,2/4× e semântica acionável.
- Build Android x64/debug: **aprovado**.
- Integração real por `flutter drive`: **aprovada**. Notificação observada em background 1.473 ms após horário previsto; pedidos reais de áudio e voz offline aceitos; nenhuma audibilidade ou ligação real declarada.
- Prova pela UI com armazenamento nativo, processo encerrado e tela desligada: **aprovada**, notificação observada 61,6 s após toque de agendamento de um minuto, sem tela cheia.
- Sintaxe PowerShell, XML Android e Info.plist: verificados. Isso não equivale a build Swift.
- `npm audit` do CLI e tentativa de correção sem force: **não aprovado**, 14 alertas moderados persistentes, nenhum alto/crítico no relatório observado. Nenhuma dessas dependências é embarcada no APK.

Evidências: [matriz](MATRIZ_TESTES.md), [integração real](evidencias/etapa1_integracao_android.json), [tela desligada/processo encerrado](evidencias/etapa1_alarme_tela_desligada.json).

Os CT-01 a CT-13 completos permanecem sem aprovação no aplicativo final, ainda não criado nesta etapa. Políticas/diagnóstico validam partes dos requisitos e não substituem testes futuros de autenticação, regras, estoque, offline/sincronização, Tasks, FCM, consultas ou jejum.

## Erros encontrados e soluções
- Metadados Flutter mudaram de endereço: conferido índice oficial e hash do SDK.
- PowerShell 5.1: corrigidos encoding/BOM e parâmetros incompatíveis do logger; caches isolados também em LOCALAPPDATA.
- Git: trust por processo, acesso de escrita autorizado ao índice e preservação explícita do CRLF/espaços originais do prompt.
- Instalação Android: wrapper 23 dividiu identificadores e retornou sucesso incompleto. CLI nativa e validação por arquivo de pacote resolveram plataformas/NDK.
- Notificações exigem API 37: acrescentado SDK estável de compilação, preservando alvo/emulador API 36.
- Material extraído do Flutter: importações/localização ajustadas à biblioteca compatível com o SDK atual.
- Fonte 4×: corrigido overflow da navegação, mantendo a escala; teste de semântica corrigiu liberação do handle sem reduzir as verificações.
- System UI do emulador apresentou ANR sob carga. Após liberar o daemon Gradle local e recuperar o sistema, a abertura visual foi revisada com sucesso.
- `am kill` não encerrou processo com bindings: teste foi inicialmente reprovado, depois usou `run-as` no próprio UID debug para comprovar encerramento sem root nem force-stop durante a espera do alarme.

## Artefato histórico
`artifacts/local/cuidarbem-diagnostico-android-x64.apk` — APK debug x64 gerado na etapa, removido em 25/11/2026 para liberar espaço. O hash abaixo identifica a execução histórica; o arquivo não está mais disponível nesse caminho. Para revisão, recompilar o diagnóstico em um dispositivo externo conforme `AMBIENTE_WINDOWS.md`.

SHA-256: `23F434E2C14939FC5F08209DD19FF7726A13FFDBF84E97D86DB2C724302C5A60`.

O ZIP do Flutter foi removido após extração/verificação, com autorização, recuperando cerca de 1,87 GB. O SDK foi preservado e o instalador reconhece a versão já instalada.

## Pendências e próxima etapa
- iOS/AlarmKit/APNs: Mac, Xcode, iPhone e configurações reais nas etapas pertinentes.
- Audibilidade, chamada real com destinatário consentido, TalkBack/VoiceOver, tela cheia, fabricantes, reinício/parada forçada e teclado com fonte máxima nas telas finais.
- Resolver/reavaliar alertas do Firebase CLI antes de serviços reais ou entradas não confiáveis; não forçar downgrade sugerido pelo npm.
- `flutter_tts` 4.2.5 ainda usa KGP: funciona no build validado com Flutter 3.50.1, mas exige migração do plugin antes de atualizar para um Flutter que remova compatibilidade.
- Credenciais/configurações externas não foram necessárias para esta etapa; orientações futuras em [CONFIGURACOES_EXTERNAS.md](CONFIGURACOES_EXTERNAS.md).
- Próxima etapa: criar estrutura do aplicativo final e ambientes Firebase locais. **Aguardar nova autorização do usuário antes de iniciá-la.**
