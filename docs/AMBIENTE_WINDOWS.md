# Preparação local no Windows

Não há instalação global nem alteração permanente de PATH. SDKs, caches e downloads ficam em `.tools/`, ignorada pelo Git. O Dart acompanha o Flutter: não instalar um Dart global concorrente.

## Abrir o terminal do projeto
No PowerShell, navegue para o diretório do projeto. Se a política de execução bloquear scripts, abra um processo temporário (não altera a política permanente):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
```

Nesse processo, execute:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
```

Este passo é necessário em cada terminal novo. As alterações desaparecem ao fechá-lo. APPDATA, LOCALAPPDATA e XDG_CONFIG_HOME desses processos apontam para `.tools/` para isolar preferências/caches; não abrir programas pessoais por esse terminal. Não usar `setx PATH` nem `git config --global safe.directory`.

## Instalações portáteis

```powershell
.\scripts\Install-LocalToolchain.ps1 -Component All
```

É necessário acesso à rede para os domínios oficiais Google/Flutter, Node.js, GitHub/Adoptium e npm. Downloads de SDKs verificam os hashes publicados pelos fornecedores. Hash divergente interrompe a instalação; não executar ou extrair o arquivo.

O script também permite componentes individuais: `Node`, `Jdk`, `Flutter`, `AndroidCommandLine`, `FirebaseCli`.
As versões de SDK estão em `scripts/toolchain.json`. As versões efetivamente executadas constam em `PROGRESSO.md`.

Não executar `firebase login`, `firebase init` ou `flutterfire configure` nesta preparação: não há projeto Firebase real configurado. Não configurar faturamento.

## Android: licenças e componentes

Em 24/11/2026, o usuário autorizou expressamente o aceite das licenças e a instalação local dos componentes estáveis necessários.
Para ler/aceitar interativamente em outro ambiente:

```powershell
sdkmanager.bat --sdk_root="$env:ANDROID_HOME" --licenses
```

Depois do aceite, instalar os componentes de compilação compatíveis com as dependências fixadas pelo script: plataformas 36 e 37.0, build-tools 37.0.0 e NDK 28.2.13676358. A compilação do plugin de notificações requer API 37. Não inclui emulador nem imagem Android:

```powershell
.\scripts\Initialize-AndroidSdk.ps1 -AcceptLicenses
```

O Android Studio é opcional para builds pela CLI. A ausência dele pode aparecer no doctor mesmo com toolchain Android funcional.
Command-line Tools 23 usa a nova Android CLI. O script chama essa CLI diretamente com caminhos `/`, métricas desabilitadas e verificação de `package.xml`. O wrapper legado retornou 0 sem instalar pacotes e também não conseguiu instalar automaticamente o NDK durante o primeiro build; por isso o NDK é preparado explicitamente.

## Emulador externo, gerenciado pelo usuário
Em 25/11/2026 foram removidos o emulador local, a imagem API 36 e o AVD. Os scripts não os reinstalam nem iniciam. A licença previamente aceita não autoriza recriar esse ambiente contra a preferência atual.

1. Instale o [Android Studio oficial](https://developer.android.com/studio) fora da pasta do projeto. Avalie o espaço antes de baixar: emulador, imagem e disco virtual continuam consumindo vários GB mesmo instalados por fora. Se houver outro disco com espaço, escolha-o nas configurações do SDK/armazenamento. Não selecione `.tools/android-sdk` como destino do emulador.
2. Abra o Android Studio pelo Windows, fora do terminal com variáveis isoladas do projeto. Na tela inicial, escolha **More Actions → Virtual Device Manager**. Com projeto aberto, use **View → Tool Windows → Device Manager**, **+ → Create Virtual Device**.
3. Escolha um telefone e uma única imagem estável compatível (API 36 Google APIs x86_64 permite repetir o alvo anterior). Confira os destinos e tamanhos antes de baixar; evite várias imagens e SDKs duplicados.
4. Crie e inicie o dispositivo pelo Device Manager. Se houver erro de virtualização, siga a documentação oficial com sua própria decisão sobre mudanças no Windows/BIOS; nenhuma será feita automaticamente aqui.
5. Em um novo terminal do projeto, execute:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
flutter devices
cd probes/platform_probe
flutter run
```

Se houver vários dispositivos, use `flutter run -d ID`, substituindo `ID` pelo identificador realmente listado. Não há ID fixo nem descoberta de AVDs locais exigida: o emulador já deve estar iniciado externamente. Se ele não aparecer, confira também `adb devices` antes de tentar compilar. O script de ativação não altera o PATH permanente.

Um emulador não comprova audibilidade, telefonia real, comportamento de fabricantes ou economia de energia de celulares físicos. Instruções oficiais de [criação e gerenciamento de dispositivos](https://developer.android.com/studio/run/managing-avds).

## VS Code e importações de SDK
As extensões Java/Gradle estavam tentando importar projetos internos do SDK Flutter em `.tools/flutter/engine`. As exclusões de Java, busca e observação em `.vscode/settings.json` evitam tratar ferramentas como fonte do aplicativo; a descoberta Gradle fica limitada ao Android do diagnóstico, com detecção automática de tarefas desligada. Execute **Developer: Reload Window** para recarregar a configuração. A aplicação efetiva na interface do VS Code não foi validada automaticamente. O build Flutter usa seu próprio wrapper, independente da descoberta de tarefas da extensão.

## Alternativa: celular Android
1. Habilitar opções do desenvolvedor tocando sete vezes no número da versão nas configurações do aparelho.
2. Ativar depuração USB e conectar por cabo de dados.
3. Autorizar a chave deste computador no aparelho.
4. Executar `adb devices` e `flutter devices` neste ambiente ativado.
5. Se necessário, instalar manualmente o driver USB oficial do fabricante; nenhuma instalação de driver será feita automaticamente.
6. Som e SOS devem usar número de teste consentido, nunca serviços de emergência.

## Diagnóstico

```powershell
.\scripts\Test-DevEnvironment.ps1
```

Inclui `flutter doctor -v`; relatório bruto em `artifacts/local/environment.txt` (não versionado).
Ausência de ferramentas, erros de download, licenças, Android toolchain e ausência de dispositivo devem ser registrados; “doctor executou” não significa “ambiente aprovado”. Visual Studio para Windows desktop não é requisito do alvo Android. Não instalar somente para remover um aviso.

## iOS
Windows não compila iOS. Após a autorização da etapa correspondente, será necessário Mac com Xcode e iPhone, assinatura e APNs reais. Nenhuma homologação iOS é inferida de testes Android.

## Referências
- https://docs.flutter.dev/install/manual
- https://docs.flutter.dev/platform-integration/android/setup
- https://developer.android.com/studio/terms
- https://firebase.google.com/docs/emulator-suite/install_and_configure
