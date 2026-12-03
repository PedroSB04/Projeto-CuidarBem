# Instalação e execução

Este guia acompanha a instalação desde a extração do ZIP. Execute uma etapa por vez e confira o **resultado esperado** antes de continuar. Durante a instalação, mantenha [a versão atualizada deste guia](https://github.com/PedroSB04/Projeto-CuidarBem/blob/main/docs/INSTALACAO.md) aberta; o ZIP da versão preserva os arquivos da data de publicação.

## Visão geral

**O APK pronto está disponível na [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0). Não é necessário compilar o aplicativo para instalá-lo.**

O funcionamento envolve duas partes:

| Parte | Onde fica | Para que serve |
| --- | --- | --- |
| Aplicativo APK | Celular Android ou emulador Android | Interface do CuidarBem |
| Backend local | Computador | Contas, vínculos, dados e processamento das operações |

O emulador Android é um celular virtual. Ele substitui o aparelho físico, mas não substitui o backend. O computador deve manter os serviços descritos abaixo em execução. Não há contratação de nuvem ou habilitação de faturamento neste procedimento.

O guia principal é para **Windows x64 com APK pronto**. Ele não exige Flutter. Em 02/12/2026, o usuário seguiu a preparação em uma nova cópia do projeto no mesmo computador, executou o backend e relatou sucesso no teste do APK em emulador Android. Isso não valida uma instalação em outro computador limpo nem todos os cenários de alarme, áudio, telefonia e permissões. Veja o escopo em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

### Como ler os comandos

- **Explorador de Arquivos** é a janela do Windows com pastas e arquivos.
- **Raiz do projeto** é a pasta que contém `scripts`, `functions`, `lib` e `firebase.json`.
- **PowerShell/terminal** é a janela onde os comandos são digitados. Depois de colar uma linha, pressione **Enter** e aguarde.
- Copie somente o conteúdo dos blocos de comandos. Não digite o prefixo `PS D:\...>` mostrado pelo terminal; ele apenas indica a pasta atual. Textos de resultado como `True` e `Success` também não são comandos.
- Um comando pode terminar e devolver o prompt `PS ...>`, ou ficar funcionando continuamente. Os terminais A/B ficarão ocupados de propósito; não espere o prompt voltar para abrir a próxima janela.

### O que ficará aberto

| Janela | Função | Como reconhecer |
| --- | --- | --- |
| Android Studio / emulador | Mostra o celular virtual | Tela inicial do Android |
| Terminal A | Mantém contas/banco/Functions | `All emulators ready!` |
| Terminal B | Executa manutenção periódica | `Ciclo local concluido.` repetidamente |
| Terminal C | Conecta e instala o APK | Aceita comandos e volta ao prompt |

São **três janelas PowerShell diferentes**, abertas na mesma raiz. O projeto não precisa estar aberto no Android Studio ou no VS Code; o Studio serve para criar/iniciar o emulador, e o VS Code é opcional.

## 1. Baixar os arquivos

1. Abra a [página da versão v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0).
2. Na seção **Assets**, baixe:
   - [CuidarBem-0.1.0.apk](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/CuidarBem-0.1.0.apk): aplicativo pronto.
   - [SHA256SUMS.txt](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/SHA256SUMS.txt): checksum para conferir o download.
   - **Source code (zip)**: arquivos necessários para iniciar o backend e seus scripts. Não será necessário compilar esse código para usar o APK.
3. No Explorador de Arquivos, clique com o botão direito no ZIP e escolha **Extrair Tudo**. Não execute scripts de dentro da pasta compactada.
4. Abra a pasta extraída que contém **scripts**, **functions**, **lib** e **firebase.json**. Essa é a **raiz do projeto**. Salve o APK baixado nessa pasta, mantendo o nome `CuidarBem-0.1.0.apk`.

### Atenção à pasta dentro da pasta

É comum a extração criar duas pastas com o mesmo nome. Exemplo:

```text
D:\Projeto-CuidarBem-0.1.0\            ← pasta externa: contém outra pasta
  Projeto-CuidarBem-0.1.0\            ← raiz correta: contém scripts/functions/lib
```

Se a janela mostrar somente uma pasta chamada `Projeto-CuidarBem-0.1.0`, entre nela. Continue até ver as pastas do projeto. O nome do disco e o caminho podem ser diferentes no seu computador.

**O ZIP precisa ser extraído; o APK não.** Copie o APK para a raiz correta junto de `scripts` e `functions`. Ele pode ficar em outro lugar, mas os comandos deste guia pressupõem esse local para evitar digitar caminhos longos.

O APK e o ZIP têm funções diferentes: o APK é instalado no Android; os arquivos do ZIP permitem executar o backend no computador. O APK não fica dentro do ZIP de código-fonte nem é enviado ao Git como arquivo comum.

## 2. Preparar o emulador Android

Se for usar celular físico, pule para o passo 3 e depois siga a alternativa USB do passo 5.

1. Baixe e instale o [Android Studio oficial](https://developer.android.com/studio), seguindo o instalador. Reserve espaço adicional para o programa e a imagem Android; downloads podem ocupar vários GB.
2. Na tela inicial do Studio, abra **More Actions → Virtual Device Manager**. Com um projeto aberto, procure **View → Tool Windows → Device Manager**. Não precisa importar o projeto Flutter.
3. Clique em **Create Virtual Device** ou **+**. Na lista de telefones, selecione **Medium Phone** e clique em **Next**. Não precisa selecionar um modelo recente ou dobrável.
4. Na tela **Configure virtual device**, clique no campo **API**: para começar, escolha **API 33 — Android 13**, se disponível. Em **Services**, pode usar **Google APIs** ou **Google Play Store**. Selecione a imagem **Intel x86_64** normal, sem a opção **16 KB Page Size** para esse primeiro teste. Se a API 33 não estiver disponível, use uma imagem estável superior compatível, registrando a versão usada; não confunda disponibilidade com teste realizado pelo projeto. Leia os termos e clique em **Finish** para baixar/criar.
5. Clique no botão triangular de iniciar ao lado do dispositivo. Espere aparecer a tela inicial do Android; a animação de inicialização ainda não significa que terminou.
6. Confira o local do SDK em **More Actions → SDK Manager**, campo **Android SDK Location**. Anote esse caminho. O valor padrão costuma ser `C:\Users\SEU_USUARIO\AppData\Local\Android\Sdk`, mas use o que o Studio mostrar. Em **SDK Tools**, confira se **Android SDK Platform-Tools** está instalado: ele fornece o comando ADB usado adiante.

Se o Studio informar problema de aceleração/virtualização, siga seu diagnóstico; configurações de Windows/BIOS devem ser feitas pelo proprietário do computador. Referência: [criar dispositivos virtuais](https://developer.android.com/studio/run/managing-avds).

## 3. Preparar o backend — uma vez por cópia do projeto

O backend precisa de Node.js/npm, Java JDK e Firebase CLI. Os scripts abaixo instalam essas ferramentas em `.tools`, dentro do projeto, sem alterar o PATH global. Downloads precisam de internet. Não são instalados Flutter ou imagens de emulador por esses comandos.

Mesmo no computador usado para desenvolver, uma nova pasta extraída não recebe automaticamente a `.tools` da cópia antiga. Para reproduzir esta preparação do zero, execute os passos nesta nova cópia; isso baixa ferramentas e ocupa espaço novamente. Para apenas reutilizar um ambiente já preparado, trabalhe na pasta antiga, ative seu ambiente e vá ao passo 4. Não copie caches indiscriminadamente entre pastas.

1. Na raiz do projeto, clique na barra de endereço do Explorador, digite `powershell` e pressione Enter. Isso abre um terminal já na pasta correta.
2. Confira o caminho mostrado após `PS`. Faça o teste abaixo:

```powershell
Test-Path .\scripts\Install-LocalToolchain.ps1
```

**Resultado esperado: `True`.** Se aparecer `False`, você pode estar na pasta externa. No exemplo acima, execute `cd .\Projeto-CuidarBem-0.1.0` e repita o teste. Se o nome da pasta for outro, entre nela pelo Explorador e abra PowerShell novamente na barra de endereço. Não prossiga enquanto o teste retornar False.

3. Prepare a sessão do PowerShell:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
```

É normal aparecer novamente o cabeçalho “Windows PowerShell” e o prompt, na mesma janela. Isso **não instala nenhuma ferramenta** e não abre uma nova janela A/B/C. Execute **uma única vez por janela nova**; não precisa repetir até aparecer outra mensagem. Se repetiu, pode continuar na sessão atual.

O Bypass é restrito à sessão e termina ao fechá-la; não altera a política global do Windows.

4. Instale **Node.js**, aguarde o download e o prompt voltar:

```powershell
.\scripts\Install-LocalToolchain.ps1 -Component Node
```

Espere mensagens de hash conferido, versão `v22.23.5` e conclusão. Só então instale **Java JDK**:

```powershell
.\scripts\Install-LocalToolchain.ps1 -Component Jdk
```

Espere a conclusão e instale **Firebase CLI**:

```powershell
.\scripts\Install-LocalToolchain.ps1 -Component FirebaseCli
```

Essa instalação pode levar alguns minutos. Linhas `npm warn deprecated` são avisos de dependências; não indicam, sozinhas, falha nem conclusão. Espere a versão `15.37.0`, a mensagem de conclusão e o prompt voltar. Se houver `npm ERR!` ou falha, registre a mensagem antes de continuar; não tente resolver com atualizações indiscriminadas.

5. Ative o ambiente nessa janela. Observe o ponto, o espaço e depois o caminho:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
```

Resultado esperado: `Ambiente CuidarBem ativado somente neste PowerShell.` Isso disponibiliza as ferramentas apenas nessa sessão.

6. Entre na pasta `functions` e instale as bibliotecas do backend:

```powershell
cd functions
npm.cmd ci --ignore-scripts --engine-strict
```

Espere o comando terminar e o prompt voltar. Avisos de depreciação podem aparecer; o número de pacotes e o resultado de auditoria variam com o ambiente e não devem ser copiados como prova de segurança. Se houver erro de instalação, não avance.

7. Volte à raiz e confira as ferramentas:

```powershell
cd ..
node --version
java -version
firebase --version
```

`npm ci` deve terminar sem erro. As versões usadas no projeto são Node 22.23.5, JDK 21.0.13.1 e Firebase CLI 15.37.0; fontes/hashes estão em `scripts/toolchain.json`. As bibliotecas seguem `functions/package-lock.json`.

`cd ..` é importante: o prompt deve terminar na raiz, e não em `\functions>`. Essa janela será o **terminal A** no próximo passo. Não é necessário reinstalar as ferramentas em cada terminal; basta ativar o ambiente da mesma cópia.

## 4. Manter dois terminais abertos

### Terminal A — contas e banco de dados

No terminal preparado no passo 3, execute:

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --export-on-exit=emulator-data
```

Na primeira execução, o Firebase pode baixar seus componentes locais. **Aguarde a mensagem `All emulators ready! It is now safe to connect your app.`** Ela deve vir acompanhada da tabela:

| Serviço | Endereço esperado |
| --- | --- |
| Authentication | `127.0.0.1:9099` |
| Functions | `127.0.0.1:5001` |
| Firestore | `127.0.0.1:8080` |

Aqui “emuladores” significa serviços Firebase, não o celular virtual. O título da aba pode mudar durante a execução; isso não indica falha. Confira os serviços e mensagens, não apenas o título.

**Deixe esse terminal aberto.** Não precisa fazer login Firebase, informar cartão ou fornecer credencial administrativa. `demo-cuidarbem` é um ambiente local oficial do SDK. Não exponha suas portas na internet.

Se já existe uma exportação de uma sessão anterior, use **em vez do comando anterior**:

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --import=emulator-data --export-on-exit=emulator-data
```

Não inicie outra instância sobre um ambiente já ativo. Não confunda iniciar um banco novo com recuperar cadastros antigos.

### Terminal B — processamento periódico

**Não digite os próximos comandos no terminal A ocupado.** Volte ao Explorador, mantenha aberta a raiz com `scripts/functions/lib`, digite `powershell` na barra de endereço e pressione Enter para abrir outra janela. Essa será o **terminal B**. Execute cada linha uma vez:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Watch-LocalCare.ps1
```

**Deixe também esse terminal aberto.** Ele renova ocorrências e processa prazos/alertas por reconciliação local. Não equivale a Scheduler ou FCM em nuvem. Limitações em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

### Como saber se o terminal B funcionou

A primeira mensagem é `Reconciliacao local ativa...`. Ela só confirma que o script começou. Espere **`Ciclo local concluido.`** para confirmar uma execução bem-sucedida; novas linhas de conclusão surgem nos ciclos seguintes. Os 30 segundos configurados são a pausa entre tentativas, não uma garantia de duração da chamada.

O aviso do terminal A de que `reconcileCare` foi ignorada porque Pub/Sub não está ativo refere-se ao disparo agendado. O script B chama `localReconcileCare` para a execução periódica local. Não é necessário habilitar nuvem ou faturamento para essa alternativa.

### Se o primeiro ciclo demorar ou falhar

O script espera a resposta por até **300 segundos (cinco minutos)** e não imprime progresso enquanto aguarda. Demora não comprova sucesso. No teste relatado, houve falha ao iniciar o processo da função na primeira chamada; tentativas posteriores concluíram. Isso não torna todo erro de inicialização inofensivo.

1. Confira as últimas mensagens do **terminal A**. `Failed to handle request`, `Failed to start functions` ou `Failed to load function` exigem atenção, mesmo que a tabela inicial estivesse pronta.
2. Se passar do limite sem conclusão, ou aparecer `Ciclo indisponivel`, pressione **Ctrl+C apenas no terminal B**. Mantenha A aberto, preservando o backend.
3. Se os serviços A permanecem ativos, tente novamente no mesmo B com o comando abaixo:

```powershell
.\scripts\Watch-LocalCare.ps1
```

4. Só considere recuperado quando aparecer **`Ciclo local concluido.`**. Uma linha `Finished` no A registra finalização da função, mas não substitui a confirmação do B.
5. Se continuar falhando, pare B e registre as últimas mensagens de A/B para diagnóstico. Não reinstale dependências, apague dados ou altere regras de segurança para fazer a mensagem desaparecer.

## 5. Instalar o APK — terminal C

O emulador precisa estar na tela inicial e os terminais A/B devem continuar abertos. **Não digite comandos de instalação na janela B, que está mostrando os ciclos.** Abra uma terceira janela PowerShell pelo Explorador, na mesma raiz, como antes. Ela será o **terminal C**.

Se já abriu C durante as etapas anteriores, continue nela quando ainda estiver com suas variáveis corretas. Em caso de dúvida, feche somente C e abra uma nova janela pelo Explorador. Não repita a instalação das ferramentas de backend.

Primeiro execute:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
$studioSdk = "$env:LOCALAPPDATA\Android\Sdk"
Test-Path (Join-Path $studioSdk "platform-tools\adb.exe")
```

**Resultado esperado: `True`.** Se retornar False, use o caminho anotado em **SDK Manager → Android SDK Location**, por exemplo `$studioSdk = "D:\Android\Sdk"`, e repita o Test-Path. Não copie `SEU_USUARIO` literalmente de um exemplo; o teste precisa apontar para um arquivo existente.

A variável é capturada **antes** da ativação porque o projeto isola preferências locais. Se capturá-la depois de ativar o ambiente, poderá obter um caminho dentro de `.tools` que não corresponde ao Studio. Quando o teste der True, ative o ambiente e disponibilize o ADB somente neste terminal:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
$env:PATH = (Join-Path $studioSdk "platform-tools") + ";" + $env:PATH
adb devices
```

**Resultado esperado**, por exemplo:

```text
List of devices attached
emulator-5554    device
```

O ID pode ser diferente; copie o que aparece **na sua tela**. `device` indica que está disponível. Se só aparecer o cabeçalho sem dispositivos, confira se o emulador está aberto e terminou de iniciar. `offline` e `unauthorized` não são os resultados esperados; consulte os problemas comuns antes de continuar. Com vários dispositivos listados, escolha o ID do emulador em uso.

### Alternativa: celular por USB

Habilite Opções do desenvolvedor e Depuração USB no Android, conecte cabo de dados e aceite a autorização RSA no aparelho desbloqueado. O `adb devices` deve mostrar seu ID seguido de `device`. Drivers do fabricante podem ser necessários. Use esse ID em vez do ID do emulador. Não conceda permissões por comandos.

### Conferir arquivo, conexão e instalação

No terminal C, substitua o valor da primeira linha pelo ID realmente listado:

```powershell
$androidId = "emulator-5554"
$apkPath = Join-Path (Get-Location) "CuidarBem-0.1.0.apk"
Test-Path -LiteralPath $apkPath
```

**Resultado esperado: `True`.** Se retornar False, salve o APK na raiz correta e confira o nome do arquivo. O navegador pode ter acrescentado `(1)` ao nome; ajuste o caminho ao arquivo realmente baixado. O APK não é uma pasta e não deve ser extraído. Para outro local, defina `$apkPath` com o caminho completo entre aspas.

Confira o download:

```powershell
Get-FileHash -LiteralPath $apkPath -Algorithm SHA256
```

Compare a coluna **Hash** com o arquivo `SHA256SUMS.txt` da mesma Release. Para o APK fornecido na v0.1.0, o valor é:

```text
63C0317A9D3FCEDA58FEC744CBCCDAFC377E97A750125387FC1CF61146F6F92E
```

Maiúsculas/minúsculas não mudam o valor. Não instale se o hash não corresponder; confira se baixou o arquivo e o checksum da mesma versão. Esse hash é do APK pronto fornecido, não de um novo build feito em outra máquina.

Conecte o Android aos serviços do computador:

```powershell
.\scripts\Connect-LocalAndroid.ps1 -DeviceId $androidId
adb -s $androidId reverse --list
```

**Resultado esperado:** script de conexão sem erro e linhas de encaminhamento contendo `tcp:9099`, `tcp:8080` e `tcp:5001`. O texto da primeira coluna pode variar entre celular e emulador. Se Connect informar indisponibilidade, confira o terminal A e resolva os erros antes de continuar. O APK usa loopback via `adb reverse`; não é necessário editar o código para `10.0.2.2`.

Instale:

```powershell
adb -s $androidId install -r $apkPath
```

**Resultado esperado:** `Performing Streamed Install` seguido de **`Success`**. Aguarde o prompt voltar. Se houver erro, pare e confira a mensagem; `Success` de um comando anterior não aprova esta instalação. Se houver assinatura incompatível, preserve os dados antes de qualquer reinstalação; não desinstale automaticamente.

Depois do Success, abra:

```powershell
adb -s $androidId shell am start -n local.cuidarbem.cuidarbem/.AlarmGateActivity
```

O terminal pode mostrar `Starting: Intent ...`. Agora olhe para a tela do emulador: o CuidarBem deve abrir. Também pode abrir pelo ícone **CuidarBem** na lista de aplicativos do Android virtual. Não precisa executar `flutter run` nem importar o projeto no Studio.

**Ponto de conferência:** Android aberto, terminal A ativo, terminal B concluindo ciclos, conexão com as três portas e APK instalado. Uma tela de login aberta ainda não comprova salvamento ou sincronização: confira esses fluxos no uso inicial.

## 6. Primeiro acesso

1. Na tela inicial, escolha criar conta. Não há login/senha universal de teste.
2. Use um e-mail fictício, por exemplo `pessoa@exemplo.test`, e uma senha com pelo menos oito caracteres.
3. Após o cadastro, confira o **terminal A**. O ambiente local imprime um link de verificação. Abra esse link no navegador do **computador**, conclua a verificação e volte ao aplicativo em **Já verifiquei meu e-mail**. Não espere uma mensagem chegar à caixa de entrada: não há envio real de e-mail nesse ambiente.
4. Escolha o perfil desejado e conclua o cadastro. A seleção do perfil é confirmada pelo backend.
5. Para conferir o acompanhamento, crie os perfis Idoso/Cuidador, gere um convite pelo Idoso e resgate-o pelo Cuidador. Em um único emulador, sincronize antes de sair de uma conta e entrar na outra.

Escolha os perfis e gere um convite no Idoso para resgate pelo Cuidador. Em um aparelho, sincronize antes de sair e alternar contas. Isso não comprova uso simultâneo em dois dispositivos. Notificações, precisão, câmera e telefonia são permissões manuais. Voz pt-BR requer dados de texto para fala instalados no Android. Não acione SOS com números fictícios; para conferir o áudio use **Ouvir sinal local — sem ligação**.

## 7. Fechar e abrir novamente

### Ao encerrar o uso

- Durante o uso, mantenha o Android e os terminais A/B ativos. O terminal C não precisa executar um processo Flutter.
- Para encerrar, pare primeiro a reconciliação no terminal B com **Ctrl+C**. Depois encerre o terminal A com **Ctrl+C** e espere a exportação concluir antes de fechar a janela. Preserve a pasta privada `emulator-data`.
- Na próxima sessão, use o comando com `--import=emulator-data` se a exportação existir. Abra novamente A/B, inicie o Android, confira o ID e repita Connect no terminal C.
- Desconectar USB ou reiniciar ADB/emulador pode retirar os encaminhamentos. O APK permanece instalado; basta restaurar a conexão quando necessário.

### Na próxima vez

1. Abra o Android virtual pelo Device Manager e espere a tela inicial.
2. Abra A na mesma raiz, execute uma vez o comando de sessão temporária e ative `Enter-DevEnvironment.ps1`. Inicie Firebase com `--import` se a exportação tiver sido concluída.
3. Abra B na mesma raiz, prepare a sessão, ative o ambiente e execute Watch. Espere um ciclo concluído.
4. Abra C na mesma raiz, prepare o caminho do SDK/ADB conforme o passo 5, liste os dispositivos e defina o ID atual. Execute Connect e confira as portas.
5. Abra CuidarBem pelo ícone. Não reinstale Node/JDK/CLI, não execute `npm ci` nem instale o APK novamente a cada abertura, salvo atualização/reparação justificada. Se apagar/mover a `.tools` ou trocar de cópia do projeto, revise a preparação dessa cópia.

## Problemas comuns

| Sintoma | O que conferir |
| --- | --- |
| Script não encontrado | Terminal na raiz que contém `scripts` e `firebase.json`, com ZIP extraído |
| `Test-Path` do instalador retorna False | Entre na pasta interna do ZIP extraído; repita o teste antes de instalar ferramentas |
| Cabeçalho do PowerShell apareceu outra vez | A sessão temporária abriu. Continue nela; isso ainda não instalou Node/JDK/CLI |
| Comando não encontrado | Ativação do ambiente; para ADB, Platform-Tools e caminho do SDK |
| `npm warn deprecated` | Aguarde o fim; aviso não é confirmação de falha nem de sucesso |
| `Reconciliacao local ativa` sem conclusão | É apenas o início do monitor. Confira o procedimento de demora/falha do terminal B |
| Primeira falha de carga da função | Mantenha A ativo, interrompa apenas B e tente novamente; falha persistente exige diagnóstico |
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
