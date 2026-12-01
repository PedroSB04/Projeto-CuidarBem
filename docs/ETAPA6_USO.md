# Etapa 6 — painel, atrasos e reconciliação

Esta implementação usa serviços reais e adaptadores de produção, com validação local separada da homologação em nuvem. Não foi autorizado deploy, faturamento ou publicação. O APK local ainda depende do computador/USB; não é uma versão independente em nuvem.

## Usar no Android USB

1. Mantenha os servidores Firebase locais ativos conforme `ETAPA4_USO.md`. Ao atualizar o backend, confirme no terminal que foram carregados `checkDoseDeadline`, `scheduleDose`, `expandAlert`, `deliverAlert`, `reconcileCare`, `updateDevice` e `localReconcileCare`. Se for necessário reiniciar os servidores, **exporte primeiro os dados**, como descrito abaixo; o ambiente anterior sem import/export é volátil. Nenhum servidor manual foi encerrado pelos testes da etapa.
2. Para recompilar e abrir: `powershell -ExecutionPolicy Bypass -File .\scripts\Run-LocalAndroid.ps1 -DeviceId ID_DO_CELULAR`. Para apenas restaurar a conexão: `Connect-LocalAndroid.ps1 -DeviceId ID_DO_CELULAR`.
3. Abra outra janela PowerShell na raiz e execute:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Watch-LocalCare.ps1
```

4. Esse processo chama a rotina local a cada 30 segundos; Ctrl+C encerra somente essa rotina. Ele renova doses e verifica trabalho pendente sem depender de abrir a tela de tratamentos. **O Scheduler em nuvem não é executado automaticamente pelos emuladores.**
5. No perfil Cuidador, abra **Início**. Cada pessoa vinculada mostra os avisos ativos de atraso, medicamentos ativos com estoque baixo e adesão das últimas 168 horas. Sem dados do servidor, o painel mostra espera/erro, sem inventar um resumo zerado.
6. Em **Conta > Avisos no celular**, o modo local informa que push remoto exige nuvem e mantém os controles desativados. Não registra tokens nem envia FCM no projeto demo. Os alertas do painel são funcionais no servidor local.

Para ensaiar, use tratamentos identificados como teste e confira a região. O atraso usa o maior prazo entre original +30 minutos e adiamento +15 minutos. Adiar offline não informa imediatamente o servidor; um aviso pode surgir até a sincronização. Tomada tardia encerra o alerta atual e preserva o histórico. Não reduzir os intervalos reais para acelerar uma apresentação.

### Preservar os dados antes de reiniciar o servidor local

Com os servidores manuais ainda ativos, em outro terminal com `Enter-DevEnvironment.ps1` carregado, execute na raiz:

```powershell
$careBackup = '.tools/manual-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
firebase.cmd emulators:export $careBackup --project demo-cuidarbem
```

Somente após o CLI confirmar a exportação e o diretório conter `firebase-export-metadata.json`, encerre o terminal do servidor com Ctrl+C. Reabra com o **mesmo caminho retornado em `$careBackup`**, sem substituir por uma pasta vazia:

```powershell
firebase.cmd emulators:start --project demo-cuidarbem --only auth,firestore,functions --import $careBackup --export-on-exit $careBackup
```

Guarde o caminho se mudar de terminal. Esse export contém contas/dados locais, fica em `.tools/` ignorada e não deve ser enviado ao GitHub. O procedimento é manual e não foi executado nesta etapa contra o ambiente do usuário. Se a exportação falhar, não encerre o servidor para preservar a sessão existente.

## Cálculo da adesão

Janela móvel das últimas 168 horas até agora, em instantes UTC. Denominador: doses com horário previsto na janela, excluindo canceladas e futuras. Numerador: doses cujo estado recebido é tomado. Doses ignoradas são não tomadas, e pendentes/adiadas/atrasadas continuam sem confirmação. Sem doses, não é exibida porcentagem.

O detalhamento compara o **recebimento pelo servidor** com o prazo efetivo: antes do prazo ou a partir dele. Horário indisponível fica separado. Isso não certifica o instante real da ingestão; uma tomada offline pode chegar depois do prazo. O número de avisos ativos não se limita à janela de adesão.

## Limites da execução local

- Firebase CLI 15.37.0 emula filas/dispatch/retries, mas sua implementação instalada não aguarda `scheduleTime` antes de despachar. O handler sempre revalida o prazo e recusa transição antecipada. A rotina local recupera doses vencidas; isso não homologa pontualidade do Cloud Tasks.
- Admin SDK 13.7, no runtime local, tentava descobrir a service account por metadata e aguardava até o timeout. O adaptador local usa a API HTTP **real do emulador Tasks**, restrita a loopback e projeto `demo-`, sem inventar conta, token ou credencial. Produção continua usando Admin SDK e IAM.
- Não há emulador FCM/APNs. Testes de entrega usam transportes injetados explicitamente; o runtime demo recusa envio externo e preserva o trabalho pendente. Não declarar recebimento de push no celular com base nesses testes.
- Tasks e push podem repetir/atrasar. Se o envio ocorrer e a confirmação persistente falhar, um retry pode repetir o aviso. Payload genérico e agrupamento reduzem exposição/repetição; não há promessa de exatamente uma entrega.
- Antes de cada envio são conferidos dose/episódio ativo, vínculo, perfis e instalação/token atuais. Uma mensagem já entregue ao provedor não pode ser recolhida imediatamente após revogação.

## Testes reproduzíveis

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Test-Stage6.ps1
```

Usa Auth 9199, Firestore 8180, Functions 5101, hub 4410 e logs 4510, com Tasks/Eventarc associados ao CLI. Preserva as portas manuais 9099/8080/5001. Configuração `firebase.stage6.local.json` gerada e ignorada. Projetos `demo-` e fixtures não são credenciais nem substituem os adaptadores reais.

Configuração externa e homologações ainda necessárias: [ETAPA6_CONFIGURACAO_NUVEM.md](ETAPA6_CONFIGURACAO_NUVEM.md).
