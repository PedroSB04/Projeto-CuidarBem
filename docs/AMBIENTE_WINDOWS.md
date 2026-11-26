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

## Celular Android por USB — caminho adotado em 26/11/2026
O emulador, imagem e AVD locais já foram removidos. Não é necessário instalar Android Studio nem outro emulador para este fluxo; usamos o SDK de compilação existente.

O diagnóstico atual exige Android 7.0/API 24 ou superior, conforme `flutter.minSdkVersion` do SDK fixado. O modelo e a versão do seu aparelho ainda precisam ser conferidos.

1. No celular, abra **Configurações → Sobre o telefone** e toque sete vezes em **Número da versão/compilação**. O caminho varia por fabricante e pode pedir o PIN do aparelho.
2. Abra **Opções do desenvolvedor** e ative **Depuração USB**. Não é necessário desbloquear bootloader, habilitar root ou depuração sem fio.
3. Conecte um cabo USB que transfira dados, desbloqueie a tela e, se necessário, selecione transferência de arquivos. Confira e aceite no celular o pedido **Permitir depuração USB** deste computador. Essa autorização não é concedida por script.
4. Em um terminal na raiz do projeto, execute:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
adb devices -l
flutter devices
cd probes/platform_probe
flutter run -d ID_DO_CELULAR
```

Substitua `ID_DO_CELULAR` pelo identificador real listado, sem compartilhar esse identificador em logs públicos. `flutter run` compila para a arquitetura detectada e instala somente o diagnóstico. A compilação ainda ocupa espaço no computador.

5. No diagnóstico, conceda notificações e acesso a alarmes pelos botões próprios; outras permissões são opcionais e devem ser verificadas individualmente. Não conceder tudo via ADB. Em alguns fabricantes, a instalação USB também pede confirmação no aparelho.
6. Para integração automatizada, após configurar as permissões, volte à raiz e execute `scripts/Run-AndroidProbeIntegration.ps1 -DeviceId ID_DO_CELULAR`. Essa execução instala o APK de testes e pode substituir o diagnóstico manual. Depois, use `flutter run -d ID_DO_CELULAR` novamente para abrir a interface manual. Nenhum teste automatizado faz ligações.

Se `adb devices -l` mostrar `unauthorized`, desbloqueie e aceite a autorização RSA. Se mostrar `offline`, reconecte o cabo. Lista vazia: teste outro cabo/porta; se necessário, instale manualmente o [driver oficial do fabricante](https://developer.android.com/studio/run/oem-usb). Nenhum driver ou configuração global será alterado automaticamente.

Para gerar um APK avulso, `scripts/Build-Probe.ps1` usa ARM64; aparelhos ARM de 32 bits podem usar `-TargetPlatform android-arm`. Para executar por USB, prefira `flutter run`, que detecta a arquitetura. Compatibilidade de versão do Android e recursos será conferida no aparelho real; não foi presumida.

Roteiro manual: agendar alarme, ir à tela inicial e bloquear o celular; verificar entrega, som, abertura e cancelamento; testar voz offline e TalkBack; aumentar a fonte do sistema e percorrer todas as páginas. Registrar versão Android, fabricante, permissões e resultado real. Não presumir pontualidade/tela cheia em todos os aparelhos. Não testar SOS com números de emergência; uma prova manual de chamada requer destinatário de teste consentido. Ao terminar, pode desativar Depuração USB e revogar autorizações no celular.

Referência: [configurar dispositivo Android por USB](https://developer.android.com/studio/run/device).

## VS Code e importações de SDK
As extensões Java/Gradle estavam tentando importar projetos internos do SDK Flutter em `.tools/flutter/engine`. As exclusões de Java, busca e observação em `.vscode/settings.json` evitam tratar ferramentas como fonte do aplicativo; a descoberta Gradle fica limitada ao Android do diagnóstico, com detecção automática de tarefas desligada. Execute **Developer: Reload Window** para recarregar a configuração. A aplicação efetiva na interface do VS Code não foi validada automaticamente. O build Flutter usa seu próprio wrapper, independente da descoberta de tarefas da extensão.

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
