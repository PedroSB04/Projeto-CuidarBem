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

Depois do aceite, instalar os componentes compatíveis com as dependências fixadas pelo script: plataformas 36 e 37.0, build-tools 37.0.0 e NDK 28.2.13676358. O emulador usa API 36; a compilação do plugin de notificações requer API 37:

```powershell
.\scripts\Initialize-AndroidSdk.ps1 -AcceptLicenses -IncludeEmulator
```

O Android Studio é opcional para builds pela CLI. A ausência dele pode aparecer no doctor mesmo com toolchain Android funcional.
Command-line Tools 23 usa a nova Android CLI. O script chama essa CLI diretamente com caminhos `/`, métricas desabilitadas e verificação de `package.xml`. O wrapper legado retornou 0 sem instalar pacotes e também não conseguiu instalar automaticamente o NDK durante o primeiro build; por isso o NDK é preparado explicitamente.

## Emulador
- Usar SDK Emulator e imagem estável compatível; dados AVD em `.tools/android-avd`.
- Executar `emulator -accel-check` antes de criar/iniciar o aparelho virtual.
- Se faltar virtualização/Windows Hypervisor Platform, a habilitação é uma alteração global e NÃO está autorizada automaticamente. Documentar a necessidade antes de qualquer mudança ou reinício.
- Para configurar manualmente, abrir “Ativar ou desativar recursos do Windows”, verificar “Plataforma de Hipervisor do Windows” e seguir a documentação do fabricante para virtualização. Não alterar BIOS/Windows sem decisão do usuário.
- Um emulador não comprova audibilidade, telefonia real, comportamento de fabricantes ou economia de energia de celulares físicos.
- O helper inicia em modo headless e sem áudio. Para revisão manual com janela/áudio, após encerrar a instância de teste, execute por sua própria sessão ativada: `emulator -avd cuidarbem_api36 -port 5560 -no-snapshot -gpu swiftshader -memory 1536 -cores 2`. Depois use `flutter run -d emulator-5560` no diretório do diagnóstico. Essa revisão manual não substitui aparelhos físicos.
- Nesta máquina foi observada carga de RAM de 88% durante os testes. O System UI inicialmente apresentou ANR; liberar o daemon Gradle do projeto e aguardar a recuperação permitiu revisar a interface. Não encerrar processos de outros projetos para contornar isso.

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
