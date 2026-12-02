# Instalação e execução

## Visão geral

**O APK pronto está disponível na [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0). Não é necessário compilar o aplicativo para instalá-lo.**

O funcionamento envolve duas partes:

| Parte | Onde fica | Para que serve |
| --- | --- | --- |
| Aplicativo APK | Celular Android ou emulador Android | Interface do CuidarBem |
| Backend local | Computador | Contas, vínculos, dados e processamento das operações |

O emulador Android é um celular virtual. Ele substitui o aparelho físico, mas não substitui o backend. O computador deve manter os serviços descritos abaixo em execução. Não há contratação de nuvem ou habilitação de faturamento neste procedimento.

O guia principal é para **Windows x64 com APK pronto**. Ele não exige Flutter. Instalação limpa em outra máquina e execução em AVD externo ainda não foram validadas; o APK possui código x86_64 compatível com a configuração indicada, sem garantia de todas as condições de emulação. Telefonia real, fabricantes e políticas de bateria exigem testes próprios.

## 1. Baixar os arquivos

1. Abra a [página da versão v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0).
2. Na seção **Assets**, baixe:
   - [CuidarBem-0.1.0.apk](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/CuidarBem-0.1.0.apk): aplicativo pronto.
   - [SHA256SUMS.txt](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/SHA256SUMS.txt): checksum para conferir o download.
   - **Source code (zip)**: arquivos necessários para iniciar o backend e seus scripts. Não será necessário compilar esse código para usar o APK.
3. No Explorador de Arquivos, clique com o botão direito no ZIP e escolha **Extrair Tudo**. Não execute scripts de dentro da pasta compactada.
4. Abra a pasta extraída que contém **scripts**, **functions**, **lib** e **firebase.json**. Essa é a **raiz do projeto**. Salve o APK baixado nessa pasta, mantendo o nome `CuidarBem-0.1.0.apk`.

O APK e o ZIP têm funções diferentes: o APK é instalado no Android; os arquivos do ZIP permitem executar o backend no computador. O APK não fica dentro do ZIP de código-fonte nem é enviado ao Git como arquivo comum.

## 2. Preparar o emulador Android

Se for usar celular físico, pule para o passo 3 e depois siga a alternativa USB do passo 5.

1. Baixe e instale o [Android Studio oficial](https://developer.android.com/studio), seguindo o instalador. Reserve espaço adicional para o programa e a imagem Android; downloads podem ocupar vários GB.
2. Na tela inicial do Studio, abra **More Actions → Virtual Device Manager**. Com um projeto aberto, procure **View → Tool Windows → Device Manager**. Não precisa importar o projeto Flutter.
3. Clique em **Create Virtual Device** ou **+**. Escolha um telefone, por exemplo Pixel, e clique em **Next**.
4. Escolha uma imagem **Android API 33 ou superior**, arquitetura **x86_64**, preferencialmente **Google APIs**. Não escolha x86 de 32 bits. Se a imagem ainda não estiver instalada, faça o download, leia os termos e conclua com **Finish**.
5. Clique no botão triangular de iniciar ao lado do dispositivo. Espere aparecer a tela inicial do Android; a animação de inicialização ainda não significa que terminou.
6. Confira o local do SDK em **More Actions → SDK Manager**, campo **Android SDK Location**. Anote esse caminho. O valor padrão costuma ser `C:\Users\SEU_USUARIO\AppData\Local\Android\Sdk`, mas use o que o Studio mostrar. Em **SDK Tools**, confira se **Android SDK Platform-Tools** está instalado: ele fornece o comando ADB usado adiante.

Se o Studio informar problema de aceleração/virtualização, siga seu diagnóstico; configurações de Windows/BIOS devem ser feitas pelo proprietário do computador. Referência: [criar dispositivos virtuais](https://developer.android.com/studio/run/managing-avds).

## 3. Preparar o backend — uma vez por computador

O backend precisa de Node.js/npm, Java JDK e Firebase CLI. Os scripts abaixo instalam essas ferramentas em `.tools`, dentro do projeto, sem alterar o PATH global. Downloads precisam de internet. Não são instalados Flutter ou imagens de emulador por esses comandos.

1. Na raiz do projeto, clique na barra de endereço do Explorador, digite `powershell` e pressione Enter. Isso abre um terminal já na pasta correta.
2. Copie e execute os comandos abaixo, um bloco de cada vez. Aguarde cada instalação terminar; se houver erro, corrija antes de continuar.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
.\scripts\Install-LocalToolchain.ps1 -Component Node
.\scripts\Install-LocalToolchain.ps1 -Component Jdk
.\scripts\Install-LocalToolchain.ps1 -Component FirebaseCli
. .\scripts\Enter-DevEnvironment.ps1
```

O Bypass é restrito à sessão e termina ao fechar o terminal. Não altera a política global do Windows. Agora instale as bibliotecas do backend:

```powershell
cd functions
npm.cmd ci --ignore-scripts --engine-strict
cd ..
node --version
java -version
firebase --version
```

`npm ci` deve terminar sem erro. As versões usadas no projeto são Node 22.23.5, JDK 21.0.13.1 e Firebase CLI 15.37.0; fontes/hashes estão em `scripts/toolchain.json`. As bibliotecas seguem `functions/package-lock.json`.

## 4. Manter dois terminais abertos

### Terminal A — contas e banco de dados

No terminal preparado no passo 3, execute:

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --export-on-exit=emulator-data
```

Na primeira execução, o Firebase pode baixar seus componentes locais. Espere a mensagem indicando que os emuladores estão prontos e confira se não houve erro de inicialização. Aqui “emuladores” significa serviços Firebase, não o celular virtual.

**Deixe esse terminal aberto.** Não precisa fazer login Firebase, informar cartão ou fornecer credencial administrativa. `demo-cuidarbem` é um ambiente local oficial do SDK. Não exponha suas portas na internet.

Se já existe uma exportação de uma sessão anterior, use **em vez do comando anterior**:

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --import=emulator-data --export-on-exit=emulator-data
```

Não inicie outra instância sobre um ambiente já ativo. Não confunda iniciar um banco novo com recuperar cadastros antigos.

### Terminal B — processamento periódico

Abra outra janela PowerShell na mesma raiz, como no passo 3. Execute:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Watch-LocalCare.ps1
```

**Deixe também esse terminal aberto.** Ele renova ocorrências e processa prazos/alertas por reconciliação local. Não equivale a Scheduler ou FCM em nuvem. Limitações em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

## 5. Instalar o APK — terminal C

O emulador precisa estar na tela inicial e os terminais A/B devem continuar abertos. Abra uma terceira janela PowerShell na raiz.

Primeiro execute:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
$studioSdk = "$env:LOCALAPPDATA\Android\Sdk"
. .\scripts\Enter-DevEnvironment.ps1
```

Se o caminho anotado no SDK Manager for diferente do padrão, ajuste `$studioSdk` antes de prosseguir, por exemplo `$studioSdk = "D:\Android\Sdk"`. A variável é capturada antes da ativação porque o projeto isola preferências locais. Agora disponibilize o ADB somente neste terminal:

```powershell
$env:PATH = (Join-Path $studioSdk "platform-tools") + ";" + $env:PATH
adb devices
```

Procure uma linha como `emulator-5554 device`. O ID pode ser diferente. Se nenhum dispositivo aparecer, confirme que o emulador terminou de iniciar e se o caminho do SDK está correto.

### Alternativa: celular por USB

Habilite Opções do desenvolvedor e Depuração USB no Android, conecte cabo de dados e aceite a autorização RSA no aparelho desbloqueado. O `adb devices` deve mostrar seu ID seguido de `device`. Drivers do fabricante podem ser necessários. Use esse ID em vez do ID do emulador. Não conceda permissões por comandos.

### Conferir arquivo, conexão e instalação

No terminal C, substitua o valor da primeira linha pelo ID realmente listado:

```powershell
$androidId = "emulator-5554"
$apkPath = Join-Path (Get-Location) "CuidarBem-0.1.0.apk"
Test-Path -LiteralPath $apkPath
Get-FileHash -LiteralPath $apkPath -Algorithm SHA256
```

`Test-Path` deve retornar **True**. Se retornar False, confira se o APK foi salvo na raiz e se não foi renomeado pelo navegador. O hash deve coincidir com o do arquivo `SHA256SUMS.txt` da mesma Release; letras maiúsculas/minúsculas não mudam o valor. Não instale se o download não corresponder.

Conecte o Android aos serviços do computador:

```powershell
.\scripts\Connect-LocalAndroid.ps1 -DeviceId $androidId
adb -s $androidId reverse --list
```

Devem aparecer encaminhamentos **9099, 8080 e 5001**. Se Connect informar indisponibilidade, confira o terminal A e resolva os erros antes de continuar. O APK usa loopback via `adb reverse`; não é necessário editar o código para `10.0.2.2`.

Instale e abra:

```powershell
adb -s $androidId install -r $apkPath
adb -s $androidId shell am start -n local.cuidarbem.cuidarbem/.AlarmGateActivity
```

A instalação deve retornar **Success**. Também pode abrir pelo ícone **CuidarBem** na lista de aplicativos do Android virtual. Não precisa executar `flutter run`. Se houver assinatura incompatível, preserve os dados antes de qualquer reinstalação; não desinstale automaticamente.

## 6. Primeiro acesso

Não há conta universal. Crie contas fictícias pelo aplicativo. O terminal A mostra o link local de verificação do e-mail: abra esse link no navegador do computador, conclua a verificação e volte ao app em **Já verifiquei meu e-mail**. Não há envio real de e-mail nesse ambiente.

Escolha os perfis e gere um convite no Idoso para resgate pelo Cuidador. Em um aparelho, sincronize antes de sair e alternar contas. Isso não comprova uso simultâneo em dois dispositivos. Notificações, precisão, câmera e telefonia são permissões manuais. Voz pt-BR requer dados de texto para fala instalados no Android. Não acione SOS com números fictícios; para conferir o áudio use **Ouvir sinal local — sem ligação**.

## 7. Fechar e abrir novamente

- Durante o uso, mantenha o Android e os terminais A/B ativos. O terminal C não precisa executar um processo Flutter.
- Para encerrar, pare primeiro a reconciliação no terminal B com **Ctrl+C**. Depois encerre o terminal A com **Ctrl+C** e espere a exportação concluir antes de fechar a janela. Preserve a pasta privada `emulator-data`.
- Na próxima sessão, use o comando com `--import=emulator-data` se a exportação existir. Abra novamente A/B, inicie o Android, confira o ID e repita Connect no terminal C.
- Desconectar USB ou reiniciar ADB/emulador pode retirar os encaminhamentos. O APK permanece instalado; basta restaurar a conexão quando necessário.

## Problemas comuns

| Sintoma | O que conferir |
| --- | --- |
| Script não encontrado | Terminal na raiz que contém `scripts` e `firebase.json`, com ZIP extraído |
| Comando não encontrado | Ativação do ambiente; para ADB, Platform-Tools e caminho do SDK |
| `offline` ou nenhum emulador listado | Espere inicialização, confira SDK/ADB e se o dispositivo está ativo |
| `unauthorized` no celular | Desbloqueie e aceite a autorização RSA manualmente |
| Falha de login/salvamento | Terminal A pronto, projeto demo correto e três encaminhamentos ativos |
| Alertas não atualizam | Terminal B ativo, horário/fuso e sincronização |
| Dados antigos ausentes | Confira importação/exportação; iniciar vazio não recupera contas anteriores |
| `INSTALL_FAILED_NO_MATCHING_ABIS` | Imagem de arquitetura incompatível; use x86_64 em Windows x64 ou aparelho ARM64 |
| Assinatura incompatível | Atualize com arquivo do mesmo certificado; preserve pendências antes de reinstalar |

Referências oficiais: [Device Manager](https://developer.android.com/studio/run/managing-avds), [ADB](https://developer.android.com/tools/adb), [Firebase local](https://firebase.google.com/docs/emulator-suite/install_and_configure).

## Desenvolvimento: compilar em vez de usar o APK fornecido

Esta seção é opcional. Exige Git e o ambiente completo; planeje dezenas de GB para SDKs/caches, além do espaço do emulador. Na raiz, em sessão PowerShell temporária:

```powershell
.\scripts\Install-LocalToolchain.ps1 -Component All
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Initialize-AndroidSdk.ps1 -AcceptLicenses
.\scripts\Restore-Stage2.ps1
flutter doctor -v
.\scripts\Build-Delivery.ps1
```

Leia [os termos Android](https://developer.android.com/studio/terms) antes de aceitar licenças. A saída é `build/app/outputs/flutter-apk/app-release.apk`, com código Flutter ARM64/x86_64, sem suporte ARM32. Certificado de desenvolvimento (debug), sem chave de loja. Um APK recompilado em outra máquina pode ter hash/certificado diferentes: registre o hash do novo build em vez de compará-lo ao binário distribuído.

Para execução em debug com ferramentas completas e backend ativo: `scripts/Run-LocalAndroid.ps1 -DeviceId ID`. Testes em [TESTES_ENTREGA.md](TESTES_ENTREGA.md). A distribuição pela Release não altera as limitações de backend, iOS, push real ou validação em AVD.
