# Progresso do CuidarBem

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
- URL inicial dos metadados Flutter retornou 404; corrigir caminho para `/flutter_infra_release/flutter/releases_windows.json`.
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

### Em andamento
- Emulador local criado e processo iniciado em modo headless, sem áudio do host; boot ainda em acompanhamento.
- Etapa 0 validada quanto a ferramentas/Android SDK e diagnóstico; provas de execução no dispositivo pertencem à etapa 1.
- Etapa 1 autorizada: políticas testáveis e diagnóstico isolado de plataforma. Etapa 2 continua não autorizada.

### Testes
Nenhum teste do aplicativo executado até este registro. CT-01 a CT-13: não executados.

### Próximos passos
1. Preparar ferramentas locais e executar doctor.
2. Resolver requisitos manuais de Android sem aceitar licenças pelo usuário.
3. Implementar/validar somente a primeira etapa quando os requisitos de ferramentas permitirem.
4. Atualizar este documento com comandos, resultados, pendências e commits reais.
