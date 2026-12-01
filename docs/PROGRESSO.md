# Progresso do CuidarBem

## 01/12/2026 — implementação da etapa 7
- Usuário confirmou manter o plano original/backend local após avaliar Spark e autorizou etapa 7. Não implementar alternativas A/B, não habilitar faturamento/deploy/publicação. iOS futuro; instruções de emulador Android externo previstas para entrega, sem reinstalar AVD aqui. Etapa 8 não iniciada.
- Implementada agenda real em `consultas_exames`, apenas gerenciada por cuidador vinculado. Backend valida identidade/e-mail/origem/vínculo, campos, região/instantes e versão; operações por opId com replay seguro e auditoria de estado anterior. Cancelamento preserva o documento/histórico. Regras permitem leituras próprias/vinculadas e continuam negando mutações diretas.
- Flutter: calendário/horário/região, consulta/exame, local/especialidade, início e instruções de jejum explícitos, avisos de preparo configuráveis. Listagem de próximos/histórico, edição/cancelamento, validação e preservação de campos em falha. Cache por conta SQLCipher distingue dados guardados de atualização confirmada; recusa de acesso remove cache do acompanhamento. Formulários não simulam salvamento offline.
- Lembretes locais 24h/2h, início de jejum e noite/manhã configuráveis, somente futuros e anteriores ao exame. Canal privado/genérico, tokens opacos duráveis, IDs separados, edição/cancelamento removem avisos antigos após sincronização. Rota de aviso entregue preservada até o compromisso; retorno ao app restaura avisos futuros eventualmente retirados pelo SO. Fechamento da agenda é aguardado antes do logout. Limites e dependência de sincronização documentados.
- **Aprovados:** análise Flutter final sem apontamentos; 76 testes Flutter; sintaxe Node; 12 unitários Node; 29 cenários de integração/regras/HTTP/Tasks locais isolados. Callables da agenda usadas com token real do Auth emulado; chamada anônima HTTP 401; replay, edição concorrente, revogação e regras negativas executados. Regressões clínicas/automação anteriores repetidas. Parser do script PowerShell aprovado.
- **Aprovado no Samsung Android 13/API 33:** um cenário nativo de agenda em 32 s. Três avisos próprios registrados, corpo genérico conferido, rota persistida após reabrir SQLCipher, notificação ativa observada e notificações antigas retiradas por versão/cancelamento. Fixture de segundos não equivale a esperar 24h/2h/noite/manhã. Nenhuma chamada, concessão de permissão por shell ou alteração dos cadastros manuais. Ajuste posterior de restauração ao retomar coberto por novo teste unitário; sem nova execução física desse fluxo.
- **Problemas e soluções:** política PowerShell contornada apenas em processo filho com Bypass. Apontamentos de estilo corrigidos sem desligar análise. Cache Gradle recusou um JAR válido; regenerar só aquele transform não resolveu. Compilação Java em processo novo sem daemon passou, assim como compilação/teste Flutter com propriedade de processo `org.gradle.daemon=false` em execução autorizada. Nenhuma ACL global, dependência ou SDK foi alterado para ocultar falha. Aviso KGP/flutter_tts permanece com builds aprovados.
- **APK normal aprovado:** ARM64/debug/local, 141.057.732 bytes, SHA-256 `43DD62D9057F2BA73D28A8E3825EB78FAC16581ECB7A5740AB640083C641C091`. Artefato em `build/app/outputs/flutter-apk/app-debug.apk`, ignorado; fonte embutida conferida contendo agenda e restauração final. Instalação `adb install -r` retornou `Success` e comando de abertura da atividade concluiu. Isso não substitui ensaio manual da interface com servidor ativo. Encaminhamentos USB 9099/8080/5001 preparados novamente, sem iniciar servidores vazios.
- **Não executados/pendentes:** ensaio manual completo da agenda por cuidador/idoso, clique físico da notificação, audibilidade, tela bloqueada/Doze/reinício, TalkBack final, dois aparelhos independentes, iOS e nuvem. CT-09/10 têm evidências automatizadas e transporte nativo parcial, não homologação universal. Todos os demais CTs completos preservam suas limitações anteriores.
- Serviços isolados 9199/8180/5101 encerrados pelo runner. Servidores manuais 9099/8080/5001 estavam desligados na sondagem; nenhuma instância foi reiniciada vazia, nenhum cadastro foi apagado. Seguir guia para iniciar/importar dados existentes antes de testar o APK normal. FCM/Scheduler reais continuam pendentes.
- Documentos: `ETAPA7_PLANO.md`, `ETAPA7_USO.md`, `RELATORIO_ETAPA7.md`; README, decisões, limitações e rastreabilidade atualizados. Revisão de 326 arquivos versionáveis sem achados de valores reais conhecidos/padrões pesquisados; diff sem erros e hash original do prompt preservado. Artefatos/credenciais ignorados. Sem push; commit local após fechamento.
- Espaço livre caiu durante a compilação; encerrado daemon Gradle local ocioso e removidos apenas caches/intermediários regeneráveis com caminhos e links verificados, preservando SDKs, dados e APK. Medição final após limpeza: 2,24 GiB livres; próximas compilações precisam de espaço adicional. Sem mudanças globais no Windows, no arquivo de paginação ou em virtualização. Hash do APK conferido novamente após a limpeza.

## 30/11/2026 — adequação acadêmica e avaliação Spark
- Usuário definiu contexto CSI991/UFOP, trabalho em dupla, prazo 04/12/2026, APK Android prioritário e iOS futuro; sem lojas/faturamento. Nova prioridade: Auth/Firestore Spark reais e comunicação entre Androids pela internet. Nenhuma funcionalidade Android removida.
- Atualizados AGENTS, plano, decisões, README e aviso no guia antigo de nuvem. Criados ENTREGA_ACADEMICA, ALTERNATIVAS_SPARK, RASTREABILIDADE_ACADEMICA, IMPLANTACAO_ACADEMICA e LIMITACOES. Entregáveis são iniciais: não equivalem a instalação ensaiada, vídeo gravado ou implantação realizada.
- Inspecionados bootstrap, Functions/serviços e regras: escritas clínicas/perfis/vínculos dependem das callables; Auth/Firestore Spark isolados não tornam o app atual funcional. Regras permanecem restritivas. Documentação oficial de planos, Functions, transações e regras consultada.
- Proposta concreta aguardando decisão: Auth/Firestore na nuvem + processador confiável no PC, pedidos/resultados privados no Firestore e reuso dos serviços transacionais. Sem porta pública/emulador exposto; PC precisa ficar ativo. Alternativas e limites comparados; nenhuma credencial administrativa no APK. Não foi implementada a troca de transporte nem aprovada redução do requisito de internet.
- **Aprovados nesta revisão documental:** conferência de 24 links locais nos dez arquivos revisados/criados antes deste registro, sem destinos ausentes; `git diff --check` sem erros; hash original de `prompt.md` preservado. A análise anterior leu integralmente as três páginas do PDF com leitor pequeno instalado apenas em `.tools/pdf-reader` ignorado, sem dependência de produto ou configuração global. Naquela análise, tentativa restrita falhou por rede/importação; leitura efetiva foi concluída com permissão, sem alteração do PDF.
- **Não executados nesta revisão:** Flutter analyze/test, build Android, testes Node/regras, instalação limpa, configuração/deploy Auth/Firestore Spark, sincronização entre aparelhos, FCM real e iOS. Resultados anteriores apenas referenciados, não promovidos a novas aprovações. Código executável, regras, dependências e dados existentes preservados.
- Pendências externas: decisão sobre arquitetura Spark/PC ativo; titular confirmar projeto/configurações/permissões e forma segura de credencial do processador; segundo Android para ensaio de internet; autores fornecerem documentos já submetidos, identificação acadêmica e evidências comunitárias reais. Próximo passo: decidir o transporte e validar adaptação antes de declará-la funcional; próxima etapa funcional continua consultas/exames/jejum, depois SOS/acessibilidade e estabilização/entrega.
- Commit documental preparado após as verificações, sem push, faturamento ou alteração em nuvem. Documentação final e instalação reproduzida serão consolidadas com a versão estabilizada.

## 24/11/2026 — início autorizado

Escopo: etapa 0 e etapa 1. Etapa 2 não autorizada. Sem deploy, publicação, faturamento ou alterações globais.

### Concluído
- Leitura integral do `prompt.md` e análise aprovada da conversa.
- Inventário inicial de executáveis e diretórios usuais.
- Criação de `AGENTS.md`, plano, decisões, progresso e `.gitignore` antes da implementação.

### Ambiente inicialmente encontrado
- Windows AMD64, versão reportada por .NET: 10.0.26300.0; PowerShell 5.1.
- Git 2.50.1.windows.1 disponível; identidade de commit já configurada pelo usuário.
- Java disponível: JRE 1.8.0_461, sem javac no PATH; insuficiente para o toolchain proposto.
- Flutter, Dart, Node.js, npm, Firebase CLI, adb e sdkmanager ausentes no PATH e nos caminhos usuais consultados.
- Diretório contém apenas `prompt.md`; nenhum repositório Git anterior.
- SHA-256 original do prompt: `883934E104551C4BA4D2372722BE1CE36EFFC455FEC854202E8E093EA92EA272`.

### Erros encontrados
- Consulta WMI do Windows negada pelo ambiente; versão obtida via .NET, sem alterar permissões do sistema.
- Primeira consulta de rede no sandbox falhou; solicitada execução com rede autorizada.
- URLs antigas dos metadados Flutter com `/flutter/` retornaram 404; resolvido usando o índice atual em `/flutter_infra_release/releases/releases_windows.json`.
- Espaço livre reportado pelo PSDrive dentro do sandbox não é confiável; verificar por DriveInfo fora dessa restrição antes de downloads grandes.

### Preparação validada (etapa 0)
- Flutter 3.50.1 e Dart 3.14.0 instalados em `.tools/flutter`, SHA-256 oficial conferido.
- Node.js 22.23.5 / npm 10.9.9, Temurin JDK/javac 21.0.13.1 e Firebase CLI 15.37.0 executaram com saída 0.
- Android Command-line Tools 23.0, plataforma Android 36, build-tools 36.0.0, platform-tools e Emulator 37.3.10 instalados localmente.
- Imagem `system-images;android-36;google_apis;x86_64` instalada; licença aceita com autorização expressa do usuário nesta conversa.
- `flutter doctor -v` executado com **Android toolchain aprovado**, licenças aceitas e rede disponível. Avisos restantes: Chrome e componentes C++ do alvo desktop Windows, fora do escopo Android.
- `emulator -accel-check`: saída 0, WHPX instalado e utilizável. Nenhuma alteração de virtualização feita.
- Scripts PowerShell analisados pelo parser; `.gitignore` verificado para SDKs e segredos; hash do prompt preservado.
- Scripts de instalação/ativação/diagnóstico em `scripts/`; manual em `docs/AMBIENTE_WINDOWS.md`.

### Correções durante a preparação
- Índice Flutter atual: `https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json` (os caminhos antigos com `/flutter/` retornam 404).
- Diferença de proprietário entre usuário e sandbox: exceções Git restritas ao processo e ao workspace/SDK, sem alteração global.
- Scripts com caracteres Unicode gravados com BOM para compatibilidade com PowerShell 5.1; corrigido uso de `Tee-Object -LiteralPath -Append`, combinação não suportada nessa versão.
- Preferências de ferramentas isoladas em APPDATA/XDG_CONFIG_HOME apenas dos processos do terminal do projeto, evitando configuração Firebase do perfil pessoal.
- Primeira execução de doctor no sandbox falhou no pub.dev; repetida com rede autorizada e aprovada para Android.
- Wrapper sdkmanager 23 separou identificadores de pacotes e retornou 0 apesar de instalação incompleta. Instalador corrigido para usar a CLI nativa com caminhos `/`, métricas desabilitadas e verificação de `package.xml` de cada componente.
- Deprecações transitivas foram emitidas pelo npm ao instalar Firebase CLI; isso não representa auditoria de segurança aprovada.
- `npm audit --omit=dev` executado no Firebase CLI: 14 achados moderados, nenhum alto/crítico. São dependências da ferramenta local, não do aplicativo (ainda inexistente); não aplicar downgrade forçado sugerido pelo audit. Revisar correções compatíveis antes de uso com serviços reais.
- Emulador `emulator-5560`: `getprop sys.boot_completed` retornou `1`, inicialização concluída.
- Atributos Git ajustados para preservar os bytes do prompt; seus espaços Markdown originais não serão corrigidos para satisfazer `diff --check`.

### Etapa 1 — implementado
- Contrato funcional em `CONTRATO_FUNCIONAL.md`, mantendo as decisões aprovadas e delimitando o que ainda exige backend.
- Pacote reutilizável `packages/cuidarbem_domain`: snapshots UTC, estados, prazos de atraso, limite de adiamentos, tarefas obsoletas, repetição de confirmação e formato/expiração de convites.
- Diagnóstico Flutter isolado `probes/platform_probe`: plugins reais de notificações, TTS e áudio; ponte nativa de fuso/permissões/telefonia, permissões individuais, agendamento/cancelamento e navegação acessível.
- Fonte de sinal sonoro original e script reproduzível; nenhum paciente, credencial ou projeto Firebase simulado no diagnóstico.
- Emulador API 36 iniciado em modo headless; boot confirmado por `sys.boot_completed = 1`. Sem áudio do host e sem alteração de virtualização.
- Código Swift preservado e ponte escrita para futura verificação em Mac; build iOS não executado.

### Testes executados
- `dart analyze --fatal-infos`: aprovado, nenhum apontamento no domínio.
- `dart test --reporter=expanded`: **26 aprovados** na última execução.
- `flutter analyze --fatal-infos`: aprovado, nenhum apontamento, incluindo o driver de integração na verificação final.
- `flutter test --reporter=expanded`: **13 aprovados** (8 de estado e 5 de widgets).
- Widgets: três páginas em tela lógica 320×640 com escalas lineares 1, 2, 3,2 e 4; alvos >=56 e rótulo/ações semânticas.
- Primeiro teste com escala 4 encontrou overflow de 68 pixels. Navegação passou a usar largura total com fonte ampliada; nova execução aprovada sem limitar a escala.
- Teste de semântica inicialmente falhou por handle de teste não liberado a tempo. Corrigido com `try/finally`, mantendo as verificações de rótulo, toque e foco.
- Corrigida ambiguidade de localizações após extração do Material no Flutter atual. Aplicados apontamentos de estilo sem desabilitar lints.
- Analyzer tentou gravar cache em LOCALAPPDATA pessoal: isolado em `.tools/local-appdata`, com nova análise aprovada.
- `flutter build apk --debug --target-platform android-x64`: **aprovado**, APK gerado. A primeira tentativa falhou na conexão Gradle do sandbox e a seguinte no instalador automático de NDK. Resolvido com NDK 28.2.13676358 instalado explicitamente pela CLI oficial, sem remover a exigência.
- Durante o build, as dependências instalaram também plataforma Android 35 e CMake 3.22.1 no SDK local, com a licença já autorizada.
- `flutter drive --driver=test_driver/integration_driver.dart --target=integration_test/platform_probe_test.dart --device-id=emulator-5560`: **aprovado**, um cenário real com múltiplas verificações (o contador do runner inclui teardown).
- Integração observou agendamento/cancelamento nativos, bloqueio de número inválido sem chamada, pedidos de áudio/voz offline aceitos e notificação após background. Notificação observada 1.473 ms após o instante previsto. Voz/som **não têm audibilidade verificada**.
- `Test-ProbeLockedAlarm.ps1`: **aprovado**, agendamento em armazenamento nativo, processo encerrado e tela desligada antes da entrega. Notificação observada 61,6 s após o toque que agenda um minuto. Tela cheia desautorizada para testar a alternativa; som não verificado.
- A primeira tentativa dessa prova foi corretamente reprovada porque `am kill` manteve o processo ativo. O teste passou a confirmar o encerramento usando `run-as` no próprio UID do diagnóstico, sem root e sem force-stop entre agendamento e entrega.
- Evidências JSON preservadas em `docs/evidencias/`. APK manual preservado em `artifacts/local/cuidarbem-diagnostico-android-x64.apk`, separado do APK que executa a integração.
- Abertura visual revisada em emulador. Inicialmente houve ANR do System UI sob carga do host; liberado o daemon Gradle do projeto e aguardada a recuperação. A interface abriu corretamente. Não confundir o incidente do sistema com teste aprovado sem revisão.
- XML Android (8 arquivos), Info.plist e sintaxe dos scripts PowerShell verificados. Swift/iOS não compilado.
- CT-01 a CT-13 completos: **não executados** no aplicativo final. Políticas e diagnóstico são cobertura parcial, não aprovação dos cenários integrais.

### Compatibilidade e segurança
- Dependências fixadas/resolvidas: flutter_bloc 9.1.1, flutter_local_notifications 23.0.4, timezone 0.11.2, flutter_tts 4.2.5, audioplayers 6.8.1 e material_ui 1.1.0; lockfiles versionáveis.
- Inspeção do código Gradle do plugin revelou compileSdk 37. Instalados SDK estável 37.0 e build-tools 37.0.0; NDK 28.2.13676358 corresponde à exigência do Flutter fixado.
- `npm audit` do Firebase CLI 15.37.0: **14 alertas moderados**, nenhum alto/crítico no relatório observado. Referem-se à ferramenta local, não ao APK.
- `npm audit fix --ignore-scripts` executado sem force: continuou com 14 alertas (exit 1). Downgrade incompatível para CLI 13.11.2 sugerido pelo npm não foi aplicado. **Auditoria não aprovada**; reavaliar antes de serviços reais ou entradas não confiáveis.
- Nenhum login Firebase, projeto real, deploy, cobrança, publicação ou configuração global realizado.
- Commit da etapa 0: `2bccd88`.
- Aviso de compatibilidade futura: flutter_tts 4.2.5 ainda usa KGP. O build com Flutter 3.50.1 passou; antes de atualizar Flutter, exigir migração do plugin para Built-in Kotlin. Não foi alterado o cache do pacote nem ocultado o aviso.
- ZIP já extraído do Flutter removido com autorização, recuperando 1.869.410.092 bytes; SDK instalado preservado. Instalador agora evita baixar novamente o SDK correto já instalado.
- SHA-256 do APK manual x64: `23F434E2C14939FC5F08209DD19FF7726A13FFDBF84E97D86DB2C724302C5A60`.

### Encerramento desta entrega
- Etapa 0 e frente Android automatizável da etapa 1 validadas. Relatório em `RELATORIO_ETAPA1.md` e matriz em `MATRIZ_TESTES.md`.
- Abertura manual do APK conferida também pela árvore de acessibilidade: estado pronto e botão de agendamento presentes. Captura local em `artifacts/local/cuidarbem_stage1.png`.
- Liberados o daemon Gradle do projeto e o emulador iniciado nesta tarefa ao terminar as provas. SDK, AVD e dados preservados. O console retornou erro para `adb emu kill`; na verificação posterior, o PID do emulador já estava encerrado. Nenhum processo de outro projeto foi encerrado.
- Conferidos o hash original do prompt, sintaxe PowerShell, JSONs de evidência e arquivos ignorados antes do commit.

### Próxima etapa e pendências
- Aguardar autorização explícita antes da etapa 2: estrutura do aplicativo final e ambientes Firebase locais. Nenhuma funcionalidade Firebase foi substituída definitivamente pelo diagnóstico.
- Provas externas pendentes: iOS/AlarmKit, telefonia real, audibilidade, TalkBack/VoiceOver, fabricantes, reinício/parada forçada e cenários completos do aplicativo.
- Auditoria do CLI e requisitos de serviços externos permanecem como documentados. Nenhuma credencial externa é necessária para rever o diagnóstico local.

## 25/11/2026 — remoção do emulador local solicitada pelo usuário

### Correção do registro anterior
- A afirmação anterior de encerramento completo do emulador foi incorreta: a checagem considerou o launcher, enquanto o subprocesso QEMU continuou ativo. Foram identificados e encerrados somente os processos cujos executáveis pertenciam a `.tools/android-sdk/emulator`: QEMU headless (PID 24624), crashpad (24548) e netsimd (19656).
- O disco ficou sem espaço durante a preparação. O consumo veio das ferramentas, VM e builds instalados/gerados para este projeto; não foi atribuído a arquivos pessoais. A ausência de orçamento prévio de disco contribuiu para o problema.

### Concluído
- Removidos `.tools/android-avd`, `.tools/android-sdk/system-images` e `.tools/android-sdk/emulator`, incluindo discos virtuais e binários. Confirmada a ausência dos três caminhos e de processos originados no diretório do emulador.
- Removidos `probes/platform_probe/build` e `artifacts/local`: APKs, capturas, logs e resultados temporários das provas. Evidências históricas textuais em `docs/evidencias` preservadas.
- Removidos `Start-AndroidEmulator.ps1` e `Test-ProbeLockedAlarm.ps1`. Instalador Android não oferece mais imagem/emulador; toolchain não define imagem de sistema. Ativação não acrescenta executável de emulador ao PATH nem redireciona AVD para o projeto.
- Scripts de integração exigem o ID de um dispositivo externo já iniciado; não criam VM nem concedem permissões por shell. Instruções atualizadas para Android Studio/Device Manager externo.
- Código Flutter/Dart/Kotlin/Swift, testes, lockfiles, documentação funcional e ferramentas de compilação preservados. Nenhuma funcionalidade do aplicativo foi removida; etapa 2 continua não iniciada.
- Configuração local do VS Code exclui `.tools` da importação Java e limita descoberta Gradle ao Android do diagnóstico, com detecção automática de tarefas desligada. Recarregar a janela é necessário; resultado visual na IDE não foi verificado automaticamente.
- Última medição após a limpeza: **13.560.025.088 bytes livres no C:** (cerca de 13,6 GB decimais, 12,6 GiB). É espaço livre observado, não uma medição exata de todos os bytes removidos. Antes da remoção completa, após limpeza parcial, havia somente 134.819.840 bytes livres.

### Validações desta alteração
- **Aprovado:** parser PowerShell 5.1 nos 10 scripts restantes; JSON de `toolchain.json` e `.vscode/settings.json`.
- **Aprovado:** tentativa de integração sem `DeviceId` rejeitada antes de compilar/iniciar dispositivo; ativação remove o redirecionamento AVD legado; imagem ausente na configuração.
- **Aprovado:** caminhos removidos inexistentes, nenhum processo do emulador local, `git diff --check` e SHA-256 original de `prompt.md` preservado.
- **Problemas corrigidos:** arquivos da VM estavam bloqueados pelo QEMU residual; encerramento restrito aos processos locais permitiu removê-los. Limpeza do build encontrou limite de caminho do PowerShell 5.1; repetida com prefixo Windows de caminhos longos, após conferir o destino absoluto dentro do projeto.
- **Não executados nesta alteração:** `flutter analyze`, `flutter test`, build Android e integração no novo dispositivo externo. Código do aplicativo não foi alterado; os resultados de 24/11 são históricos. Não foram recriados builds nem iniciado/downloadado outro emulador durante esta limpeza.
- A execução inicial do script de validação foi bloqueada pela política de scripts do terminal; repetida com `ExecutionPolicy Bypass` somente em processo temporário, sem alteração global.

### Pendências e próximo passo
- Usuário instala/inicia um emulador externo, se desejar, conforme `AMBIENTE_WINDOWS.md`. Mesmo externo, ele ocupa espaço; escolher armazenamento com capacidade antes de baixar. Alternativa: aparelho Android de teste autorizado.
- Flutter, SDK Android de compilação, JDK, Node e caches de dependências continuam locais e ocupam disco. Nenhum emulador Android será recriado automaticamente. Novas compilações também exigem espaço.
- Recarregar a janela do VS Code para aplicar exclusões. Nenhuma mudança global no sistema, deploy, cobrança ou credencial criada.
- Aguardar autorização para a etapa 2; homologações físicas/iOS e CT-01 a CT-13 completos continuam pendentes como antes.

## 26/11/2026 — testes em celular Android por USB
- Usuário escolheu aparelho físico por USB em lugar de emulador externo. Não foi instalado/iniciado nenhum emulador, imagem, Android Studio ou driver.
- Scripts `Build-Probe.ps1` e `Test-Stage1.ps1`: retirado alvo fixo x64, acrescentado `TargetPlatform` com ARM64 padrão e ARM32 opcional. Para USB, `flutter run -d ID` detecta arquitetura do aparelho. A integração já recebe ID explícito e preserva permissões manuais.
- Removido da orientação atual o roteiro de instalação de emulador externo; documentados depuração USB, confirmação RSA, driver oficial quando necessário, diagnóstico de conexão, execução manual/integração e roteiro de homologação no aparelho.
- Preservados domínio, diagnóstico de plataforma e testes: serão usados no aparelho físico. Ferramentas de compilação e suporte iOS continuam necessários. Não há VM restante a remover; nenhuma pasta de código foi apagada.
- **Aprovado:** sintaxe dos 10 scripts PowerShell; parâmetros de build e rejeição de arquitetura inválida em ambos os scripts, sem iniciar build; `git diff --check`. A inspeção inicial de parâmetros foi bloqueada pela política de scripts e repetida em processo temporário com Bypass, sem mudança global.
- **Executado:** `adb devices -l`, saída 0, lista vazia. Nenhum celular foi detectado; não houve instalação nem alteração de permissões no aparelho.
- **Não executados:** build ARM, `flutter analyze`, `flutter test` e integração/homologação física nesta alteração de scripts/documentação. Nenhum resultado anterior de emulador foi convertido em aprovação física. Código funcional Flutter não foi modificado.
- Confirmado no SDK fixado: minSdkVersion 24 (Android 7.0). Compatibilidade efetiva, audibilidade, TalkBack e entrega de alarmes dependem de testes após conectar/autorizar o aparelho.
- `prompt.md` preservado, SHA-256 `883934E104551C4BA4D2372722BE1CE36EFFC455FEC854202E8E093EA92EA272`. Etapa 2 continua aguardando autorização.
- Próximo passo: usuário conecta cabo de dados, habilita Depuração USB e aceita RSA. Repetir descoberta; então compilar/executar no dispositivo explicitamente selecionado e registrar resultados reais. Não testar chamadas para números de emergência.

## 26/11/2026 — etapa 2 autorizada e base validada localmente
- Usuário relatou sucesso na primeira etapa pelo celular e autorizou etapa 2. Não presumidos resultados de som, tela bloqueada, reinício, SOS ou acessibilidade física.
- Criado aplicativo principal Flutter na raiz com Cubit, domínio reutilizado e bootstrap Firebase real condicionado à configuração externa. Criados Android/iOS, backend modular Node 22 e servidores Firebase locais, regras inicialmente fechadas, lockfiles, testes e scripts de restauração/validação.
- **Aprovados:** análise Flutter; 7 testes Flutter; 3 unitários Node; 2 testes reais de regras/Function nos serviços locais; auditoria do backend com zero vulnerabilidades reportadas; instalação engine-strict; formatação, sintaxe PowerShell, JSON via Node e diff Git.
- **Aprovado:** build debug ARM64, APK em `build/app/outputs/flutter-apk/app-debug.apk`, SHA-256 `23350F8C8192C3FC39D0EC77F81AB751062CCDF49DC13A481FEBA80CD0BA9C40`.
- Corrigidos incompatibilidades transitivas com Node 22 e alertas gRPC/UUID; instalação/auditoria/testes do backend repetidos depois das últimas mudanças. Os problemas iniciais não foram registrados como aprovação. Detalhes e limites em [RELATORIO_ETAPA2.md](RELATORIO_ETAPA2.md).
- SDK de compilação Android 34 instalado pelos plugins, dentro das licenças previamente aceitas. Emulador Android não recriado. Servidores Firebase foram encerrados pelo runner após os testes.
- Para recuperar espaço, removidos build antigo do diagnóstico e arquivos ZIP já extraídos, sem alterar código ou SDKs. Última medição: 5.550.510.080 bytes livres no C:; conferir antes de novos builds grandes.
- `prompt.md` preservado byte a byte, hash original conferido. Configuração Firebase real, dados pessoais, chaves administrativas, login Firebase, deploy, cobrança e publicação ausentes.
- **Não executados:** novo aplicativo no celular, conexão com projeto Firebase real, build iOS e cenários CT-01 a CT-13 completos. Auth local foi iniciado, sem testes de cadastro/login (etapa 3).
- A base da etapa 2 passou nas verificações locais disponíveis. Configuração e homologação externas permanecem pendentes, sem representar integração final concluída. Etapa 3 aguarda autorização.

## 29/11/2026 — configuração Firebase de desenvolvimento recebida
- Usuário salvou `android/app/google-services.json` após cadastrar o aplicativo no console. Conferido cliente único correspondente ao applicationId Android de desenvolvimento.
- Gerado `firebase.local.json` na raiz usando somente os quatro valores reais exigidos pelo bootstrap, extraídos do arquivo recebido. Nenhum valor foi exibido em logs ou copiado para a documentação.
- **Aprovado:** JSON gerado relido e comparado campo a campo com a origem; campos obrigatórios presentes; ambos os arquivos ignorados e não rastreados pelo Git; hash original do prompt preservado.
- **Não executados nesta alteração:** nova compilação, inicialização no celular com essa configuração, autenticação e operações Firestore/Functions do projeto real. Validação local do arquivo não comprova conectividade ou autorização na nuvem.
- Próximo passo: na raiz, com ambiente ativado e celular autorizado, executar `flutter run -d ID_DO_CELULAR --dart-define-from-file=firebase.local.json`, substituindo o ID pelo listado em `flutter devices`. Esperado: estado de inicialização concluída se o SDK aceitar a configuração. Não representa testes de login ou funcionalidades de saúde.
- Sem deploy, cobrança, publicação ou alteração de regras na nuvem. Etapa 3 continua aguardando autorização.

## 29/11/2026 — etapa 3 autorizada e implementada
- Usuário confirmou inicialização Firebase no celular e autorizou etapa 3. Etapa 4 não iniciada.
- Implementados cadastro/login, verificação/reenvio e recuperação de senha, perfil imutável via servidor, roteamento, convite digitável/QR, N:M, revogação e auditoria. SDKs reais, regras restritivas e backend transacional, sem dados clínicos fictícios.
- Modo local usa instâncias demo oficiais, separado de opções reais, com endpoints loopback/USB. Corrigida dependência da instância padrão Firestore sem modificar SDKs. App Check obrigatório nas callables fora do runtime local.
- **Aprovados:** análise sem apontamentos; 19 testes Flutter; sintaxe Node e 3 unitários; 8 cenários locais de integração/regras/Auth; auditoria do backend com zero vulnerabilidades; formatação e sintaxe PowerShell.
- **Aprovado no celular:** cadastro, e-mail verificado, dois perfis, convite/resgate digitado, revogação, recuperação/troca de senha, novo login e logout. Contas fictícias, clientes reais e serviços locais, sem chamadas/câmera/permissões automáticas. Samsung SM-G781B, Android 13/API 33.
- **APK manual compilado e instalado**, SHA-256 `957C68A7799EC0B4D5672D1DC5AA4BDAD7EDDCE0E9AFD38EFF65A9E017B39C32`. Tentativa adicional de checar primeiro plano não concluiu a precondição e foi abortada, sem ler outras telas.
- Falhas intermediárias de lint, YAML, fechamento de testes, handle de semântica, REST sem chave, cold start e bootstrap demo foram corrigidas e repetidas; não foram contabilizadas como aprovações. [Relatório e limites](RELATORIO_ETAPA3.md).
- **Pendentes:** QR óptico/permissão de câmera recusada, leitores de tela, fonte/teclado reais máximos, iOS e provedores/serviços em nuvem. CT-01/02 digitado passaram localmente; cenários clínicos não foram promovidos a aprovação.
- Limpos intermediários, preservados código/SDKs/APK. Gradle local encerrado; zero listeners Firebase e nenhum encaminhamento USB remanescente. Nenhuma imagem/AVD Android recriada. Última medição: cerca de 12,5 GB livres.
- Configurações privadas ignoradas; hash original do prompt preservado. Sem deploy, cobrança, publicação ou mudança global. [Guia de dois terminais](ETAPA3_USO.md). Etapa 4 aguarda autorização.

## 29/11/2026 — preparação do primeiro push GitHub
- Usuário solicitou revisão das exclusões e push ao repositório criado, público na imagem: PedroSB04/Projeto-CuidarBem. Não foi alterada visibilidade nem iniciada etapa 4.
- Revisados arquivos rastreados e histórico alcançável: 223 blobs nos 7 commits iniciais, sem arquivos privados/gerados indevidos ou padrões/valores conhecidos de segredos detectados. Nenhum arquivo rastreado já ignorado. Limites da revisão em [REVISAO_GITHUB.md](REVISAO_GITHUB.md).
- `.gitignore` deduplicado e ampliado para configurações locais, certificados, pacotes de aplicativo, dumps/exportações e bancos locais. Verificadas exclusões dos arquivos Firebase reais, SDKs, builds e logs. Não houve alteração no código do aplicativo; análise Flutter não foi repetida nesta revisão de Git.
- Destino consultado com `git ls-remote`: acessível e vazio. Preparar branch main/origin e enviar somente após validação, sem credenciais na URL. Resultado do envio será informado após execução efetiva.
- Revisão registrada no commit `bed3f37`; branch renomeada para `main` e `origin` configurado para a URL HTTPS fornecida. Nova varredura após o commit: 226 blobs e 8 commits, sem achados nas verificações aplicadas.
- Primeira tentativa `git push -u origin main`: **reprovada por autenticação**, resposta GitHub de usuário/token inválido; nenhum envio aprovado. Autenticação deve ser renovada pelo titular via Git Credential Manager, sem colocar senha/token na URL, histórico ou chat. Não alterar visibilidade automaticamente.
- Titular concluiu autorização oficial do Git Credential Manager no navegador. Login retornou saída 0. Nova execução `git push -u origin main`: **aprovada**, criada main remota apontando para `e48ff15` e configurado acompanhamento origin/main. Nenhum token entrou em arquivos ou comandos de Git.
- Enviados código, testes, documentação e lockfiles; configurações Firebase reais, assinaturas, SDKs, builds, APKs e logs continuam excluídos. Repositório não teve visibilidade alterada. O registro final desta sincronização será enviado e conferido comparando HEAD local e remoto.

## 29/11/2026 — etapa 4 autorizada e implementada
- Autorização explícita do usuário para tratamentos, doses, estoque e operações offline. Etapa 5 não iniciada. Plano, diretrizes e decisões atualizados.
- Implementados tratamentos versionados, materialização de sete dias com IANA/UTC/DST, histórico preservado, arquivamento, tomada/ignorado e autoria/motivo. Estoque em milésimos com transação por dose, opId estável, auditoria, divergência sem impedir tomada e episódios de estoque baixo.
- Regras liberam somente leituras clínicas próprias ou de cuidador com par/vínculo ativo consistente; todas as mutações clínicas são do backend. Callables repetem autorização e limitam requisições. Operações/limites/manutenção permanecem privados.
- Cache/fila SQLCipher por conta, chave no armazenamento seguro do SO, sem alternativa em texto claro. Sincronização com o app aberto/ao retomar/manual; distinção entre pendente e confirmado; rejeição visível; limpeza de cache após recusa de acesso; proteção de pendências no logout. Telas integradas ao Firestore real.
- **Aprovados:** análise Flutter sem apontamentos; 26 testes Flutter; 26 testes de políticas de domínio; 6 unitários Node; sintaxe Node; 15 cenários de integração/regras/Auth nos servidores Firebase locais. Instalação da dependência Luxon reportou zero vulnerabilidades npm.
- **Aprovado no Android USB:** um cenário integrado com toque de tomada durante indisponibilidade real do transporte, gravação SQLCipher, fechamento/reabertura da base, chave incorreta recusada, isolamento por conta, logout bloqueado com pendência, restauração do transporte, idempotência e atualização de duas sessões de cuidadores. Execução final em 21 segundos, saída 0. Dois clientes no mesmo Samsung SM-G781B/API 33, não dois aparelhos independentes.
- **Erros corrigidos:** estilo de fluxo e assinatura `RepositoryProvider.dispose` na análise; primeira integração Android conservava referência da base fechada na sessão de teste. Ajustados ciclo de vida e momento de recriar a sessão; suíte repetida e aprovada. O erro SQLCipher de chave incorreta é esperado pelo teste negativo.
- **Limites dos CTs:** CT-03 coberto por sessões reais; componentes de confirmação/estoque do CT-05 e persistência/sincronização do CT-08 executados. Silenciar/disparar alarmes depende da etapa 5. A indisponibilidade usou endpoint loopback fechado e `disableNetwork` do SDK; não foi alterado modo avião/Wi-Fi. Reabertura da base não equivale a matar/reiniciar o processo Android.
- **Não executados/dependentes de recursos externos:** iOS/Keychain no iPhone, migração/reinstalação/perda de chave, interrupção de processo/SO durante gravação, modo avião físico, dois celulares, TalkBack/VoiceOver e nuvem/App Check/FCM/Tasks. Demais CTs completos pertencem às etapas seguintes.
- **Segurança/ambiente:** configuração Firebase real continua ignorada, nenhum arquivo já ignorado rastreado, varredura do conteúdo versionável sem achados de valores reais conhecidos/padrões de segredo; scripts PowerShell analisados pelo parser. `prompt.md` conferido com o hash original. Nenhuma imagem/AVD Android, configuração global, faturamento, deploy ou publicação.
- **APK normal aprovado:** build debug ARM64 do `lib/main.dart`, modo local, instalado por USB com `Success`; 139.070.335 bytes, SHA-256 `5CA495A2B59F24359C352DCF1A11C7757FCE4BA4AE149F7D3B18B07571F747A4`. Os servidores locais precisam ser iniciados para uso manual, conforme [ETAPA4_USO.md](ETAPA4_USO.md). Relatório em [RELATORIO_ETAPA4.md](RELATORIO_ETAPA4.md).
- **Limpeza aprovada:** daemon Gradle local encerrado; removidos somente `build/app/intermediates`, a cópia duplicada `build/app/outputs/apk` e `.dart_tool/flutter_build`, após conferir caminhos e ausência de redirecionamentos. APK final, SDKs de compilação e configuração de pacotes preservados. Espaço livre ao final da limpeza: 11,23 GB. Nenhum emulador Android instalado.
- **Git:** commit local de fechamento registrado após validação; revisão do conteúdo e do histórico sem achados de arquivos privados/segredos nas verificações aplicadas. Artefatos e credenciais permanecem fora do versionamento. Sem push nesta etapa.
- Próxima etapa: 5, alarmes/adiamento/TTS/restauração, somente após nova autorização. Renovação autônoma e distribuição FCM permanecem etapa 6.

## 30/11/2026 — etapa 5 em desenvolvimento
- Usuário autorizou a etapa 5. Prioridade de apresentação em 04/12: MVP Android USB; funcionamento independente via nuvem continua adicional, sem autorização para custos/deploy. Etapa 6 não iniciada.
- Implementados adiamento idempotente com limite de duas ações, versão/prazo efetivo e auditoria no backend; migração SQLCipher v2 para permitir adiamento pendente seguido de tomada, preservando a fila anterior. Agenda local usa tokens opacos e conteúdo genérico; tela da dose só após desbloqueio no caminho de destaque Android.
- Integrados notificações por dose, permissões e alternativa aproximada, cancelamento após tomada/ignoramento, reconciliação, receptor de boot e tela de lembrete com TTS controlável/áudio. Não declarar ainda homologação de tela bloqueada, reinício, voz, Doze ou iOS.
- **Aprovados nesta execução até aqui:** 30 testes Flutter; 8 cenários clínicos/regras no Firestore isolado (porta 8180). Instância manual nas portas 9099/8080/5001 preservada, sem limpar cadastros. Prompt conferido com hash original.
- **Problemas encontrados:** primeira configuração de testes isolados fora da raiz foi recusada pelo Firebase CLI; corrigida com configuração local ignorada na raiz. Primeiro build Android falhou por compileSdk 36 incompatível com dependências; alterado para 37 conforme o diagnóstico já existente, nova compilação em andamento. Ajustes de estilo apontados pela análise estão em validação.
- **Em andamento:** análise final, testes nativos por USB com concessão manual de notificação, compilação/instalação do APK, verificação de restauração e testes dos novos fluxos. Não fazer commit da etapa antes de validar. Dependências fixadas: flutter_local_notifications 23.0.4, timezone 0.11.2, flutter_tts 4.2.5, audioplayers 6.8.1.

### Fechamento da implementação da etapa 5
- **Aprovados:** análise final sem apontamentos, 35 testes Flutter, sintaxe e 6 unitários Node, 11 cenários de regras/integração clínica/HTTP nos servidores isolados. Adiamento HTTP usou token Auth local real, sem criar credenciais de produção.
- **Aprovados no Android USB:** migração SQLCipher v1→v2 preservando ações antigas; notificações registradas/observadas, retirada ao adiar, agendamento posterior, reabertura do banco e cancelamento por tomada persistida. Voz Samsung iniciou/parou no dispositivo após ajuste regional, suporte nativo=1, voz local disponível; o usuário confirmou ouvir a voz. As execuções iniciais puladas de TTS não foram contabilizadas como voz aprovada.
- **Correção Samsung:** idiomas relatados como `por-default`/`por-x-lvariant-f00`, não `pt-BR`. A seleção rígida confundia a identificação do mecanismo com ausência de voz. Fallback usa prova regional e rede desnecessária via API Android, sem mudar o mecanismo preferido ou configurações globais. Acrescentados testes de aceitação/recusa do fallback e foco de áudio.
- **APK normal aprovado:** compilado em ARM64/modo local, instalado com `Success` e aberto no celular. SHA-256 `13C58C1672E7CF0E15FB317C9409BAB35409C55FE59F392AD5B8B9C048116D49`, 140.770.568 bytes. USB 9099/8080/5001 restaurado para o ambiente manual. Sem apagar contas/dados desse ambiente.
- **Pendências de homologação:** tela bloqueada/full-screen efetivamente exibido pelo SO, reinício físico, Doze/parada forçada, interrupção por chamada, retirada de permissão durante disparo, TalkBack/VoiceOver, iOS e nuvem. Prazo de 15 minutos comprovado em política/backend e agendamento, sem aguardar o segundo disparo por quinze minutos completos. Não declarar CTs completos homologados fora dos cenários executados.
- Relatório e instruções em [RELATORIO_ETAPA5.md](RELATORIO_ETAPA5.md) e [ETAPA5_USO.md](ETAPA5_USO.md). Encerramento inclui limpeza de artefatos regeneráveis, integridade do prompt e revisão Git; código validado pronto para commit local. Etapa 6 não iniciada.
- Na revisão final, adicionada identidade de origem às chamadas clínicas: o backend impede atribuir uma ação à conta errada se a sessão mudar durante o envio. Fingerprints mantêm compatibilidade/idempotência com operações anteriores. Suíte repetida: análise sem apontamentos, 34 testes Flutter, 6 unitários Node e 11 cenários locais de integração/regras/HTTP aprovados.
- Validação final após a proteção de leitura de instruções: análise sem apontamentos, 35 testes Flutter aprovados; APK normal recompilado, instalado e aberto. Confirmação de audibilidade recebida do usuário. Os três cenários nativos são resultados da execução documentada anterior; não foram repetidos após essa proteção de apresentação, coberta por teste unitário.
- Limpeza final executada: worker Gradle local encerrado e removidos somente intermediários regeneráveis e cópia duplicada do APK; APK final preservado. Espaço livre medido: 9,99 GiB. Nenhuma imagem/AVD ou alteração global.
- Revisão pré-commit: 266 arquivos versionáveis examinados, sem achados de valores reais conhecidos ou padrões de credenciais; nenhum arquivo já ignorado rastreado e `git diff --check` sem erros. Hash original de `prompt.md` preservado. Commit local registra a implementação e os limites de homologação; sem push, deploy ou início da etapa 6.

## 30/11/2026 — validação das datas de tratamento
- Captura enviada pelo usuário mostra início/fim em DD-MM-AAAA, enquanto o contrato do servidor exige AAAA-MM-DD. A tela não validava esse formato e exibia falha genérica. A captura não permite excluir outros problemas nos campos não visíveis ou na conexão.
- Adicionada validação local antes da chamada: formato explícito, calendário estrito (sem normalizar dias inexistentes) e fim não anterior ao início. Mensagens de conversão são apresentadas ao usuário; autorização e validação no servidor preservadas. Nenhuma data é reinterpretada silenciosamente.
- **Aprovados:** `flutter analyze --no-pub --fatal-infos` sem apontamentos e 38 testes Flutter, incluindo três novos testes de regressão para a captura, formato ISO, fim opcional, ano bissexto e datas/intervalos inválidos. Revisão de 268 arquivos sem achados nas verificações de credenciais aplicadas; `git diff --check` e hash original do prompt conferidos.
- **Não executados nesta correção:** novo build/instalação no celular e cadastro ponta a ponta com os valores completos da captura. O APK instalado continua sendo o da etapa 5; a mensagem nova requer recompilar com `scripts/Run-LocalAndroid.ps1`. Na versão atual, usar início `2026-12-04` e fim `2027-01-04` para as datas mostradas.
- Etapa 6 não iniciada; sem deploy, push ou mudança de regras de negócio.

## 30/11/2026 — versão atual enviada ao GitHub
- Usuário solicitou preservar a versão atual antes da reorganização da interface. `git push origin main` executado com sucesso: remoto atualizado de `81a1651` para `6bf52de`, incluindo tratamentos/offline, alarmes/voz e validação das datas.
- Revisão anterior ao envio: 312 blobs alcançáveis e 13 objetos de metadados examinados, além de 268 arquivos versionáveis, sem achados nas verificações de valores reais conhecidos e padrões de credenciais. Nenhum arquivo já ignorado rastreado; ferramentas, configurações privadas e APKs continuam excluídos. Hash original do prompt preservado.
- Nenhuma alteração funcional nesta operação: análise/testes não repetidos. Resultados das versões estão registrados acima. Sem deploy ou publicação do aplicativo; melhorias de interface autorizadas ficam para o próximo trabalho.

## 30/11/2026 — organização da interface antes da etapa 6
- Usuário autorizou a revisão visual e de navegação. Separadas seções iniciais de acompanhamento, adicionar pessoa e conta/sincronização. Área clínica separa doses pendentes, histórico, tratamentos/estoque e configurações de lembretes. Permissões, vínculos, revisão de rejeições e funcionalidades anteriores preservados; sem mudanças em contratos/backend.
- Cadastro usa calendário (exibição DD/MM/AAAA, transmissão ISO), dias nomeados e seletor 24h, com remoção de horários e fim opcional. Região/fuso permanece explícita e editável; novos cadastros sugerem America/Sao_Paulo com orientação de conferência.
- **Aprovados:** análise Flutter sem apontamentos, 43 testes Flutter, build debug ARM64 local, instalação USB com `Success` e abertura da atividade do aplicativo. APK 175.534.974 bytes, SHA-256 `945A21A8914FCBC4AD77EB48A6A833043729437697CA5F85508E2962C07A8AA5`.
- Dois testes iniciais de navegação em fonte 4 tocavam o centro do texto fora da área visível. Ajustada a interação para a região visível do botão; repetição aprovada. Não foram alteradas as proteções clínicas para fazer testes passarem. O aviso conhecido do KGP/TTS não impediu o build atual.
- **Não executados nesta revisão:** testes backend/serviços e alarmes nativos (código dessas integrações não alterado), cadastro ponta a ponta no celular após instalar, TalkBack/VoiceOver completos, seletores com todas as escalas/teclados e iOS. Validação física das novas telas com o usuário ainda pendente.
- Limpos intermediários regeneráveis e cópia duplicada do APK, preservando o artefato final. Medição após limpeza: 5,23 GiB livres. Sem alterações globais ou emulador Android. Revisão de 273 arquivos sem achados nas verificações de credenciais aplicadas; diff sem erros e hash original do prompt preservado.
- Documentação: [INTERFACE_USO.md](INTERFACE_USO.md) e [RELATORIO_INTERFACE.md](RELATORIO_INTERFACE.md). Commit local após validação; sem novo push/deploy/publicação. Próximo passo: avaliar as novas telas no celular e, após autorização, implementar a etapa 6.

## 30/11/2026 — cadastro indisponível por perda da conexão USB local
- Usuário relatou falha genérica ao salvar com datas válidas. Diagnóstico: serviços 9099/8080/5001 ativos, celular autorizado, mas `adb reverse --list` vazio. Restaurados os três encaminhamentos; usuário confirmou que o cadastro funcionou após atualizar e tentar novamente. Não foram lidos ou alterados tratamentos pelo diagnóstico.
- `Run-LocalAndroid.ps1` removia os encaminhamentos no `finally`, interrompendo a comunicação do app instalado ao encerrar a sessão Flutter. Agora mantém as conexões por padrão; `-DisconnectOnExit` preserva a opção explícita de removê-las. Desconectar/reiniciar USB/ADB ainda pode exigir reconexão.
- Criado `Connect-LocalAndroid.ps1`: valida aparelho/servidores e restaura conexões sem recompilar. Executado no celular com sucesso. Guias das etapas 3/4 atualizados.
- Formulário passa a distinguir códigos seguros de falha de conexão, autenticação, acesso, campos e concorrência, sem exibir resposta bruta nem dados de saúde. Mantém os campos e não repete automaticamente uma operação cujo resultado pode ser incerto.
- **Aprovados:** análise sem apontamentos, 45 testes Flutter (incluindo preservação do formulário e envio único em falhas de conexão/acesso), parser dos dois scripts, portas locais abertas, três encaminhamentos restaurados, desafio de autenticação do endpoint saveTreatment retornando HTTP 401 com corpo válido e confirmação manual do usuário de cadastro funcionando. Uma primeira sondagem retornou 400 por corpo malformado no comando; repetida corretamente, sem apresentar a primeira como prova de autenticação.
- **Não executados:** novo build/instalação das mensagens aprimoradas, nem simulação automática de encerrar `flutter run`/retirar cabo. O app instalado já voltou a salvar com a conexão restaurada; mensagens novas entrarão na próxima compilação. Backend e regras não alterados; testes backend/iOS não repetidos.
- Prompt preservado pelo hash original; revisão de 274 arquivos sem achados nas verificações aplicadas; diff sem erros. Commit local, sem push/deploy ou início da etapa 6. Próximo passo: manter servidor/cabo ativos e usar a reconexão quando necessário.

## 30/11/2026 — revisão completa dos fluxos da interface
- Usuário solicitou melhorar todas as interfaces, especialmente estoque e confirmação de dose, com padrões mobile conhecidos antes de avançar o desenvolvimento. Implementados barra de navegação inferior com alternativa acessível rolável, cartões/contexto por tarefa, telas de revisão/confirmar/cancelar, validação de campos e feedback persistente de estado. Guia atual: [REVISAO_USABILIDADE.md](REVISAO_USABILIDADE.md).
- Estoque: adicionar/retirar com quantidade positiva e motivo, revisão do saldo previsto, correção sem perder campos, cancelamento sem criar operação e bloqueio de confirmação repetida. Operação continua persistida na fila e validada atomicamente pelo backend; saldo previsto não garante saldo final sob concorrência.
- Dose: cartão → detalhes → confirmação contextual com medicamento/horário, motivo obrigatório para cuidador e dose não tomada, distinção de pendente/recebida/confirmada/recusada, bloqueio de ação repetida e adiamento preservado. Idoso mantém voz/sinal e passa a poder registrar dose não tomada na tela de detalhes. Troca de conta encerra as rotas clínicas empilhadas. Contratos, autorização e políticas do backend não modificados.
- Cadastro organizado em medicamento, quantidades/estoque e horários/período; exemplos e erros junto aos campos. Região por seleção com nomes conhecidos e opção IANA adicional, preservando valores existentes. Conta ganha mostrar/ocultar senha e explicação dos perfis. Vínculos têm cartões e validação do código. Sincronização exibe contexto disponível do cache privado e revisão explícita; reconhecer recusa não confirma dose/estoque.
- **Aprovados:** análise Flutter final sem apontamentos e 59 testes Flutter. Novos testes cobrem adicionar/retirar, revisão e correção, quantidade fracionária exata, zero/negativo/retirada excessiva, cancelamento, motivo obrigatório, fonte 1/4, navegação inferior e cadastro vazio sem chamada ao serviço. Testes anteriores de fila, idempotência, política, alarmes e formulário continuam na suíte.
- Falhas intermediárias: importação de SafeFailure e apontamentos de estilo corrigidos; dois testes de confirmação com fonte 4 revelaram interação de foco/caret com posicionamento de rolagem. Botões visíveis de rolagem agora encerram a edição; helper de teste fecha o foco e toca a região visível. Suíte repetida integralmente após os ajustes, sem desligar validações clínicas. Feedback de estoque revisado para distinguir servidor confirmado, pendência e envio recusado.
- **Aprovados:** build debug ARM64 final em modo Firebase local, instalação USB com `Success` e comando de abertura da atividade. APK `build/app/outputs/flutter-apk/app-debug.apk`, 175.569.248 bytes, SHA-256 `6497FED0F615588AFE4C3913DFA2FEF794E692CB0D499C43E08D01B5D7675212`. Conexões locais restauradas pelo script. Aviso conhecido KGP/flutter_tts permanece; compilação atual passou.
- **Não executados nesta revisão:** roteiros nativos de identidade/clínica (adaptados aos novos caminhos e analisados estaticamente, sem nova execução), integrações backend/FCM, teste de alarme físico, ensaio ponta a ponta das novas telas com usuário, TalkBack/VoiceOver completos e build/homologação iOS. Fixtures de widgets não substituem serviços reais; resultados anteriores não foram promovidos a homologação nova.
- Limpeza restrita aos intermediários regeneráveis e cópia duplicada do APK, preservando artefato final; worker Gradle encerrado e 5,40 GiB livres na medição. Sem nova dependência, emulador Android ou alteração global. Revisão de 281 arquivos versionáveis sem achados de valores reais conhecidos/padrões de credenciais; nenhum arquivo já ignorado rastreado; diff sem erros e hash original do prompt conferido.
- Commit local após validação. Sem push/deploy/faturamento/publicação. Próximo passo: avaliação manual da revisão no celular; etapa 6 permanece aguardando autorização.

## 30/11/2026 — etapa 6 autorizada e implementada localmente
- Usuário aprovou a revisão de interface e autorizou a etapa 6. Atualizados AGENTS/plano e criado [ETAPA6_PLANO.md](ETAPA6_PLANO.md). Etapa 7 não iniciada; autorização de desenvolvimento não habilita faturamento, deploy ou publicação.
- Implementados intenções Tasks atômicas por dose/versão, handler privado com revalidação, alertas de atraso e episódios de estoque, fanout persistente, outbox por instalação, lease/backoff/retries e reconciliação paginada com renovação da janela sem cliente. Métodos internos não são exportados como callables públicas. Terminal/cancelada não vira atrasada; confirmação tardia resolve o alerta atual, preservando histórico.
- Registro de dispositivos exige conta verificada, perfil Cuidador, origem e limite de tentativas; token/geração/índice de proprietário privados. Envio revalida vínculo, perfis, instalação e fonte ativa. Rotação/conta trocada/remoção/token inválido não reativam associação anterior. Push genérico, sem medicamento/nome/dosagem. Não prometer exatamente uma entrega: teste de falha após efeito externo executou duas tentativas e recuperou o lease.
- Painel real por pessoa vinculada: alertas ativos, estoque de medicamentos ativos e adesão das últimas 168 horas com denominador explícito. Recebimento pelo servidor antes do prazo, tardio e horário desconhecido separados; sem dados não vira porcentagem falsa. Campos e streams respeitam regras atuais e falha/revogação não mantém números apresentados como atualizados.
- SDK FCM 17.1.0 integrado com Core 5.2.0; auto-init desativado inicialmente, opt-in do cuidador, canal privado e limpeza no logout. O backend Admin 13.7 usa registration tokens; mantidas três chamadas legadas ainda suportadas com exceções pontuais documentadas, sem migração implícita para FID. Modo demo não registra token nem envia para serviços reais. Logout com associação ativa aguarda remoção segura; falha informa pendência e impede concluir saída.
- **Aprovados:** análise Flutter final sem apontamentos; 65 testes Flutter; sintaxe Node de entrada/src/scripts/testes; 10 unitários Node; 23 cenários de integração/regras/Tasks isolados. Incluem concorrência, tarefa velha, adiamento, terminais/cancelamento, revogação, conta trocada, remoção/rotação/token inválido, retomada após falha, estoque arquivado e renovação sem app aberto. Erros PERMISSION_DENIED nas provas negativas são esperados, sem abrir regras para contorná-los.
- **Aprovado em transporte local:** gatilho Firestore → API real do emulador Tasks → handler de atraso → alerta persistido. Fixture com horário vencido; não se esperaram 30 minutos reais. POST da rotina local de reconciliação retornou HTTP 200 e `{ok:true}` no projeto isolado. Isso não homologa IAM, Scheduler ou push real.
- **Falhas corrigidas:** duas primeiras provas de transporte expiraram na descoberta de metadata da service account pelo Admin SDK. Detecção de metadata isolada não bastou no runtime serverless emulado. Adaptador local passou a usar HTTP do Tasks em loopback/projeto demo, sem credenciais fictícias ou alteração do SDK; produção continua Admin/IAM. CLI instalado não aguarda scheduleTime: handler recusa execução antecipada, e rotina local recupera vencidas. Corrigidos sintaxe/estilo intermediários; testes finais repetidos. Aviso KGP/TTS permanece, com compilação aprovada.
- **APK final aprovado:** debug ARM64 em modo local, instalação USB `Success` e comando de abertura concluído; 141.016.840 bytes, SHA-256 `4FE54BED88138714FF1A23A55593909DA95BAC8DE6F7FDB9B54B123536A42CA8`. Conexão manual preservada/restaurada; nenhum dado do usuário foi apagado, exportado ou alterado por fixtures. Arquivos privados e APK seguem ignorados.
- **Aprovados:** parser PowerShell dos dois novos scripts, JSON de índices e sintaxe plist. Código de produção não foi implantado. Índices em nuvem, SDK real FCM/APNs e build iOS não foram executados.
- **Dependentes de configuração/dispositivo externo:** FCM/APNs recebido no celular, ciclo real de permissão/rotação/logout, IAM/Tasks/Scheduler em nuvem, provisionamento Apple e build/homologação iPhone. CT-07 tem evidência de processamento/transporte local; não declarar aprovação completa do push real. CT-01 a CT-13 completos e TalkBack/VoiceOver continuam com limites anteriores.
- Runner encerrou somente os serviços isolados (9199/8180/5101); servidores manuais 9099/8080/5001 preservados. Para renovar/verificar autonomamente no ambiente manual, executar `Watch-LocalCare.ps1`; o Scheduler não é disparado automaticamente pelo CLI. Script validado sintaticamente e endpoint provado em ambiente isolado, sem manter loop adicional em execução no ambiente manual. Guia inclui exportação antes de eventual reinício manual, para não perder dados voláteis.
- Limpeza final restrita aos intermediários regeneráveis e cópia duplicada do APK; worker Gradle encerrado, artefato preservado e 8,98 GiB livres na medição. Sem emulador Android, alterações globais ou novos serviços pagos. Revisão de 302 arquivos versionáveis sem achados nas verificações de credenciais/valores reais conhecidos; nenhum já ignorado rastreado; diff sem erros e hash original do prompt conferido.
- Relatório: [RELATORIO_ETAPA6.md](RELATORIO_ETAPA6.md). Uso: [ETAPA6_USO.md](ETAPA6_USO.md). Configurações externas e passos do titular: [ETAPA6_CONFIGURACAO_NUVEM.md](ETAPA6_CONFIGURACAO_NUVEM.md). Implementação local validada, homologação externa pendente; commit local após revisão, sem push. Próximos passos: avaliar o painel no celular, decidir/configurar homologação em nuvem e autorizar a etapa 7 quando apropriado.
