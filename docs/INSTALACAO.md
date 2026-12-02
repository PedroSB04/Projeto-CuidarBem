# Instalação e execução — guia para avaliação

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

## 4B. Sem celular: emulador Android externo

1. Instale Android Studio por [download oficial](https://developer.android.com/studio). Isso exige espaço adicional; não faz parte do instalador deste projeto.
2. No Studio, abra **More Actions → Virtual Device Manager**, ou **Tools/View → Device Manager**, conforme a versão. Crie um dispositivo de telefone com imagem Android API 33 ou superior, arquitetura **x86_64** em Windows x64, preferencialmente com Google APIs. Leia os termos dos componentes. Aceleração/virtualização dependem do computador e podem exigir configuração manual pelo proprietário.
3. Inicie o dispositivo no Device Manager. Não é necessário abrir o projeto Flutter no Studio. Se o `adb devices` do terminal não enxergar o AVD, confira versão/conflito dos ADBs do SDK local e do Studio; use um único servidor ADB compatível. Não é necessário criar o AVD dentro do repositório.
4. Repita a listagem no terminal C. O ID costuma ser `emulator-5554`, mas use o efetivamente listado.
5. Execute Connect e Run do passo 4A com esse ID, ou instale o APK do passo 5. Usamos `adb reverse` também no emulador: o APK aponta para loopback; não precisa editar código para `10.0.2.2`.

A documentação de [criação de AVDs](https://developer.android.com/studio/run/managing-avds) orienta a configuração externa. **Esta execução no emulador não foi ensaiada na etapa 9**: não se instalou AVD nesta máquina. Emulador não valida telefonia real, Doze/fabricante, audibilidade física ou atendimento SOS.

## 5. Gerar e instalar APK de entrega

```powershell
.\scripts\Build-Delivery.ps1
```

Saída: `build/app/outputs/flutter-apk/app-release.apk`. APK release inclui ARM64 (celular usado) e x86_64 (emulador Windows x64); não inclui ARM32. Usa assinatura local debug para avaliação acadêmica, sem chave de loja. Builds feitos por colegas podem ter certificados locais diferentes: atualização sobre outra assinatura pode ser recusada. Não apague dados automaticamente; sincronize/exporte primeiro e peça orientação.

Para gerar e instalar num Android já autorizado/iniciado:

```powershell
.\scripts\Build-Delivery.ps1 -DeviceId ID
```

Se recebeu o APK por canal de entrega dos autores, confira o SHA-256 informado no relatório e instale sem recompilar:

```powershell
Get-FileHash .\app-release.apk -Algorithm SHA256
.\scripts\Connect-LocalAndroid.ps1 -DeviceId ID
adb -s ID install -r .\app-release.apk
```

No celular também pode abrir o APK e autorizar manualmente a instalação por aquela origem. Isso não conecta o backend sozinho; prepare o computador/ADB. APK não é armazenado no Git por padrão; os autores devem fornecer o arquivo junto da entrega por canal acordado. Não há release GitHub publicado automaticamente.

## 6. Primeiro acesso e demonstração

Não há login universal. Crie contas fictícias pelo aplicativo. O terminal A mostra o link local de verificação do e-mail; abra no navegador do computador e volte ao app em **Já verifiquei meu e-mail**. Não há e-mail real enviado. Escolha perfil uma vez, gere convite no Idoso e resgate pelo Cuidador. No mesmo aparelho, sincronize antes de sair e alterne contas; isso não comprova dois celulares simultâneos.

Depois siga [o roteiro de demonstração](DEMONSTRACAO.md). Permissões de notificações, precisão, câmera e telefonia são decididas manualmente pelo usuário. Voz pt-BR depende de dados TTS instalados no Android. Não acione ligação SOS com números fictícios.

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
