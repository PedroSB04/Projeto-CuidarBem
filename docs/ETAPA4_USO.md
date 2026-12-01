# Etapa 4 — tratamentos, doses e estoque

O cuidador com vínculo ativo abre **Tratamentos de [pessoa]**. Pode cadastrar/editar/arquivar tratamentos e repor/ajustar estoque. O idoso abre **Meus tratamentos e doses** para consultar e registrar tomada ou dose não tomada. Confirmação assistida e dose ignorada exigem motivo. Arquivar preserva histórico e cancela as doses futuras pendentes.

Informe o medicamento e a dosagem conforme a orientação recebida. A unidade de estoque e a quantidade consumida são campos separados: por exemplo, texto clínico conforme receita, unidade `comprimido`, consumo `0,5`. Aceitam-se até três casas decimais; não há inferência de prescrição. Saldo inicial só no cadastro; depois, use movimentação auditada.

Horários são `HH:mm`, separados por vírgula; dias vão de segunda=1 a domingo=7; início/fim usam `AAAA-MM-DD`. O responsável informa o fuso IANA. Mudança de fuso/horário não reescreve doses históricas. Horas inexistentes em transição de verão são omitidas com aviso; horas ambíguas usam o primeiro instante. O backend materializa sete dias e renova sob demanda. A renovação autônoma será implementada na etapa 6.

## Executar no Android USB

Use dois terminais PowerShell abertos na raiz do projeto. Em **cada um**, ative somente o ambiente do processo:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
. .\scripts\Enter-DevEnvironment.ps1
```

No primeiro:

```powershell
firebase.cmd emulators:start --project demo-cuidarbem --only auth,firestore,functions
```

No segundo, conecte e autorize o celular, confira seu identificador e inicie:

```powershell
flutter.bat devices
.\scripts\Run-LocalAndroid.ps1 -DeviceId IDENTIFICADOR_DO_CELULAR
```

Substitua `IDENTIFICADOR_DO_CELULAR` pelo valor retornado. Os encaminhamentos USB são feitos pelo script e mantidos ao sair da sessão Flutter. Esta execução usa exclusivamente os servidores Firebase locais; o computador e o terminal do servidor precisam continuar ligados. Não há emulador Android nem imagem de dispositivo virtual instalados por esta etapa.

Se o aplicativo instalado abrir, mas não conseguir salvar/sincronizar após reconectar o USB, execute na raiz, com os servidores ativos, sem recompilar:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Connect-LocalAndroid.ps1 -DeviceId IDENTIFICADOR_DO_CELULAR
```

Volte à lista e atualize antes de repetir um cadastro, pois uma resposta perdida não prova que o servidor deixou de gravar. A conexão depende do cabo e pode precisar ser refeita após reiniciar o aparelho/ADB. `Run-LocalAndroid.ps1 -DisconnectOnExit` permite remover os encaminhamentos explicitamente ao encerrar a sessão.

As contas do ambiente local são separadas das contas reais. Cadastre/verifique os dois perfis e crie um vínculo, como na [etapa 3](ETAPA3_USO.md). As mensagens/links do Auth Emulator pertencem somente ao ambiente de teste. A suíte automatizada prepara contas fictícias apenas nos servidores locais; isso não substitui cadastros e integrações reais do aplicativo.

## Sem conexão e ações deste aparelho

- A confirmação é persistida antes do envio. **Pendente** significa que a nuvem ainda não confirmou; o estoque exibido continua sendo o último recebido.
- A fila usa opId estável. O servidor impede nova baixa inclusive quando duas operações diferentes confirmam a mesma dose.
- Sincronização acontece com o app aberto, ao retomá-lo e pelo botão. Encerrado, o app aguarda a próxima execução; não há promessa de serviço permanente no Android/iOS.
- **Ações deste aparelho** permite sincronizar/revisar mesmo após revogação do vínculo. Rejeições não são descartadas silenciosamente. Reconhecê-las não aplica a operação; comunique o responsável e confira o histórico.
- Logout manual é bloqueado enquanto houver ações pendentes/rejeitadas não revisadas. A saída autorizada limpa o cache; o histórico local de operações permanece criptografado e separado por conta. Não desinstale nem apague os dados com pendências, pois isso elimina registros ainda não enviados.
- A chave do banco fica no Keystore/Keychain, sem recuperação automática destrutiva se ela faltar. Falha de armazenamento impede registrar a ação e é mostrada ao usuário. Backup Android desativado; reinstalação/migração e iOS precisam de validação específica.
- Cache offline já entregue não pode ser apagado remotamente enquanto o aparelho estiver desconectado. Ao receber recusa de acesso, o aplicativo remove o cache clínico afetado e mantém a informação da rejeição na fila privada.

A consulta da tela cobre os últimos 30 dias e as próximas ocorrências disponíveis, com páginas de 10. O histórico completo permanece no servidor para o painel da etapa 6. Para alarmes, adiamento, áudio e TTS implementados na etapa seguinte, consulte [ETAPA5_USO.md](ETAPA5_USO.md).

## Configurações externas

Esta etapa local não precisa de novas credenciais. Os arquivos reais `firebase.local.json` e `android/app/google-services.json` continuam privados/ignorados. Não habilitar serviços pagos nem executar deploy.

Para homologação futura em nuvem, o titular terá de autorizar os pré-requisitos de Functions, regras/índices, região e App Check. A exigência de faturamento do provedor não é dispensada pela finalidade comunitária; isso permanece pendente, sem alteração da arquitetura. A configuração de Tasks/FCM/Scheduler será detalhada na etapa 6. iOS requer Mac/Xcode, identidade de assinatura e validação de Keychain/SQLCipher em iPhone; os arquivos de entitlements foram preparados, sem afirmar build iOS.

## Reproduzir os testes

```powershell
.\scripts\Test-Stage4.ps1 -BuildAndroid
firebase.cmd emulators:exec --project demo-cuidarbem --only auth,firestore,functions "powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/Test-Stage4Android.ps1 -DeviceId IDENTIFICADOR_DO_CELULAR"
```

Não execute os dois comandos simultaneamente nem com outro servidor usando as mesmas portas. O segundo comando prepara fixtures exclusivamente locais e instala um APK de integração; depois, use `Run-LocalAndroid.ps1` para voltar ao aplicativo de uso manual.
