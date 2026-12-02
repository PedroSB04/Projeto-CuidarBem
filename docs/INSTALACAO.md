# Instalação e execução

Execute na raiz, onde estão `pubspec.yaml` e `firebase.json`. Servidores Firebase emulados são processos no computador; emulador Android é um celular virtual separado. Ambos podem ser usados juntos. O APK não inclui os servidores.

## 1. Obter código e preparar ferramentas (Windows)

Instale Git. Abra PowerShell e escolha uma pasta com espaço livre; planeje pelo menos 30 GB livres para SDKs, downloads, caches e compilação, acrescentando espaço para Android Studio/imagem virtual. É uma reserva recomendada, não um limite máximo garantido; confira o disco antes de downloads grandes.

```powershell
git clone https://github.com/PedroSB04/Projeto-CuidarBem.git
cd Projeto-CuidarBem
powershell.exe -NoProfile -ExecutionPolicy Bypass
.\scripts\Install-LocalToolchain.ps1 -Component All
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Initialize-AndroidSdk.ps1 -AcceptLicenses
.\scripts\Restore-Stage2.ps1
flutter doctor -v
```

Leia [os termos Android](https://developer.android.com/studio/terms) antes de executar `-AcceptLicenses`. Não é necessário aceitar uma alteração global do Windows: a sessão Bypass termina ao fechar o terminal. Downloads exigem internet. Ferramentas/caches ficam em `.tools/`, fora do Git; repetir instalações não exige limpar essa pasta.

Versões fixadas: Flutter 3.50.1/Dart 3.14, Node 22.23.5, JDK 21.0.13.1, Firebase CLI 15.37.0; Android compile SDK 37 e NDK 28.2.13676358. URLs e hashes em `scripts/toolchain.json`. Dependências em `pubspec.lock` e `functions/package-lock.json`; não executar atualizações indiscriminadas. O script instala SDK de compilação, sem AVD. Avisos de Chrome/Windows desktop no doctor não bloqueiam Android; erros no Android toolchain precisam ser resolvidos antes do build.

Se as ferramentas já estiverem em `.tools`, basta ativar o ambiente e restaurar dependências. Em cada novo terminal, entre na raiz e execute `. .\scripts\Enter-DevEnvironment.ps1`. Os comandos abaixo pressupõem essa ativação. SDKs instalados externamente podem ser usados configurando o ambiente manualmente; o script prioriza as ferramentas locais do projeto.

## 2. Iniciar backend local — terminal A

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --export-on-exit=emulator-data
```

Não exige login Firebase nem Blaze para executar o app nesse modo. `demo-cuidarbem` é identificador de ambiente local suportado pelo SDK, não credencial de produção. Primeira execução baixa os emuladores necessários. Não abra as portas na internet. Não inicie uma segunda instância sobre os servidores existentes.

Ao terminar, encerre com Ctrl+C e aguarde exportação. Para retomar **quando a exportação já existir**:

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --import=emulator-data --export-on-exit=emulator-data
```

`emulator-data` é privado/ignorado. Não distribua dumps de contas. Servidores sem exportação são efêmeros. Não interrompa um ambiente existente antes de conferir seus dados e backup.

## 3. Manter automação — terminal B

```powershell
.\scripts\Watch-LocalCare.ps1
```

Deixe aberto: executa reconciliação periódica para materializar doses, processar prazos/alertas e recuperar pendências. É a alternativa local ao Scheduler. A entrega de Tasks no ambiente local tem limitações temporais; FCM real não é demonstrado por esses processos. Consulte [limitações](RELATORIO_ENTREGA.md).

## 4A. Celular Android por USB — terminal C

1. Ative Opções do desenvolvedor e Depuração USB no celular. Conecte cabo de dados, desbloqueie e aceite a autorização RSA no aparelho.
2. Liste os dispositivos:

```powershell
flutter devices
adb devices
```

3. Copie o identificador do celular; nos comandos abaixo substitua `ID` pelo valor listado, sem sinais `< >`:

```powershell
.\scripts\Connect-LocalAndroid.ps1 -DeviceId ID
.\scripts\Run-LocalAndroid.ps1 -DeviceId ID
```

Para avaliar o APK release em vez de compilar em modo debug, use o passo 5. Depois de instalar, abra CuidarBem pelo ícone. A interface funciona sem uma sessão `flutter run`, mas o backend exige os terminais A/B e o encaminhamento USB. Ao reconectar cabo, reiniciar aparelho/ADB ou computador, repita Connect. Não desinstale para resolver erros sem considerar perda de dados pendentes.

## 4B. Abrir o APK pronto no emulador — Windows x64

O APK contém código Flutter x86_64 e deve ser compatível com esse ambiente, mas a execução em AVD ainda não foi validada. O emulador substitui o celular; os servidores Firebase continuam rodando no computador. Com o APK pronto, não é necessário executar `flutter build` ou `flutter run`.

### Preparar o computador

Conclua o passo 1 deste guia e mantenha os terminais A e B dos passos 2 e 3 abertos. Tenha o arquivo `app-release.apk` fornecido pela equipe ou gerado pelo passo 5. O clone do repositório não contém esse binário.

### Criar e iniciar o celular virtual

1. Instale o [Android Studio oficial](https://developer.android.com/studio). Reserve espaço adicional para o programa e a imagem Android. Isso não faz parte do instalador do projeto.
2. Na tela inicial do Studio, escolha **More Actions → Virtual Device Manager**. Se um projeto estiver aberto, procure **View → Tool Windows → Device Manager**. Não precisa importar o projeto Flutter.
3. Clique em **Create Virtual Device** ou no botão **+**, selecione um telefone, por exemplo Pixel, e avance em **Next**.
4. Selecione uma imagem **Android API 33 ou superior**, com arquitetura **x86_64**, preferencialmente **Google APIs**. Faça o download se solicitado, leia os termos e conclua em **Finish**. Não escolha imagem x86 de 32 bits.
5. Clique no botão de iniciar, normalmente um triângulo, ao lado do dispositivo. Espere até aparecer a tela inicial do Android, não apenas a animação de inicialização.

A criação de AVD e os nomes dos menus dependem da versão do Studio: [guia oficial](https://developer.android.com/studio/run/managing-avds). Se aparecer erro de aceleração/virtualização, siga o diagnóstico do Studio; configurações de Windows/BIOS precisam ser feitas pelo proprietário da máquina.

### Instalar e abrir o APK

No terminal C, entre na raiz do projeto. Ative o ambiente e liste os dispositivos:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
adb devices
```

Procure uma linha como `emulator-5554 device`. Se houver mais de um Android conectado, use o ID do emulador. Nos comandos seguintes, altere o valor da primeira linha para o ID listado e o caminho da segunda para o arquivo APK existente:

```powershell
$androidId = "emulator-5554"
$apkPath = "C:\Downloads\app-release.apk"
Test-Path -LiteralPath $apkPath
```

O resultado deve ser `True`. Se for `False`, corrija o caminho antes de continuar. Para usar o APK compilado neste repositório, o caminho é `.\build\app\outputs\flutter-apk\app-release.apk`.

Se recebeu o APK pronto, confira seu hash com o relatório da versão. Um APK recompilado em outra máquina pode ter hash e certificado diferentes; nesse caso, registre o hash do novo build. Em seguida, conecte o emulador ao backend:

```powershell
Get-FileHash -LiteralPath $apkPath -Algorithm SHA256
.\scripts\Connect-LocalAndroid.ps1 -DeviceId $androidId
adb -s $androidId reverse --list
```

Devem aparecer encaminhamentos para **9099, 8080 e 5001**. Se Connect informar que os servidores estão indisponíveis, confira o terminal A, o projeto `demo-cuidarbem` e os erros de inicialização. Não prossiga presumindo que instalar o APK iniciará o backend.

Instale e abra:

```powershell
adb -s $androidId install -r $apkPath
adb -s $androidId shell am start -n local.cuidarbem.cuidarbem/.AlarmGateActivity
```

A instalação deve retornar **Success**. Também é possível abrir pelo ícone **CuidarBem** na lista de aplicativos do Android virtual. Se houver incompatibilidade de assinatura, preserve os dados e consulte o passo 5; não desinstale automaticamente.

Mantenha em execução o emulador e os terminais A/B. O terminal C pode permanecer aberto para reconectar quando necessário; não precisa manter `flutter run`. Depois de reiniciar emulador, ADB ou computador, liste os dispositivos novamente e repita Connect com o ID atual. O aplicativo usa loopback via `adb reverse`; não altere o código para `10.0.2.2`.

### Primeiro acesso e diagnóstico

Siga o passo 6 para criar e verificar contas. No ambiente local, o link de verificação aparece no terminal A e deve ser aberto no navegador do computador. Se a tela abrir mas login/salvamento falharem, confira backend e encaminhamentos. Se o AVD não aparecer em `adb devices`, confirme que terminou de iniciar e confira conflitos entre os ADBs do SDK local e do Studio; ambos usam um servidor na porta 5037. Referência: [ADB](https://developer.android.com/tools/adb).

A documentação de [criação de AVDs](https://developer.android.com/studio/run/managing-avds) orienta a configuração externa. **Esta execução no emulador não foi ensaiada na etapa 9**: não se instalou AVD nesta máquina. Emulador não valida telefonia real, Doze/fabricante, audibilidade física ou atendimento SOS.

## 5. Gerar e instalar APK de entrega

```powershell
.\scripts\Build-Delivery.ps1
```

Saída: `build/app/outputs/flutter-apk/app-release.apk`. Código Flutter disponível para ARM64 (celular usado) e x86_64 (emulador Windows x64), sem suporte a ARM32. Usa certificado de desenvolvimento (debug), sem chave de loja. Builds feitos em outras máquinas podem ter certificados diferentes: atualização sobre outra assinatura pode ser recusada. Preserve e sincronize dados pendentes antes de qualquer reinstalação.

Para gerar e instalar num Android já autorizado/iniciado:

```powershell
.\scripts\Build-Delivery.ps1 -DeviceId ID
```

Se recebeu o APK pronto, confira o SHA-256 informado no relatório e instale sem recompilar:

```powershell
Get-FileHash .\app-release.apk -Algorithm SHA256
.\scripts\Connect-LocalAndroid.ps1 -DeviceId ID
adb -s ID install -r .\app-release.apk
```

No celular também pode abrir o APK e autorizar manualmente a instalação por aquela origem. Isso não conecta o backend sozinho; prepare o computador/ADB. APK não é armazenado no Git por padrão e deve ser fornecido separadamente. Não há release GitHub publicado automaticamente.

## 6. Primeiro acesso e demonstração

Não há login universal. Crie contas fictícias pelo aplicativo. O terminal A mostra o link local de verificação do e-mail; abra no navegador do computador e volte ao app em **Já verifiquei meu e-mail**. Não há e-mail real enviado. Escolha perfil uma vez, gere convite no Idoso e resgate pelo Cuidador. No mesmo aparelho, sincronize antes de sair e alterne contas; isso não comprova dois celulares simultâneos.

Permissões de notificações, precisão, câmera e telefonia são decididas manualmente pelo usuário. Voz pt-BR depende de dados TTS instalados no Android. Não acione ligação SOS com números fictícios.

## Problemas comuns

| Sintoma | Verificação |
| --- | --- |
| `flutter` não encontrado | Ative Enter-DevEnvironment na raiz; confira instalação local |
| `unauthorized` | Desbloqueie e aceite RSA no dispositivo; não conceda por shell |
| Falha ao entrar/salvar | Terminal A ativo, projeto demo correto, porta livre, Connect executado para o ID certo |
| Dados sumiram após reiniciar | Confira importação/exportação; não sobrescreva backups existentes |
| Alertas não mudam | Terminal B ativo; confira horário/fuso e sincronização; não encurte políticas para fingir teste real |
| Nenhum aparelho listado | Confira cabo/driver ou inicialização do AVD externo |
| Assinatura incompatível | Preserve dados; use APK do mesmo autor/certificado para atualizar |

Este roteiro está documentado; instalação limpa em outro computador e AVD externo continuam provas separadas, não presumidas pela execução no ambiente já preparado.
