# Etapa 3 — contas, perfis e vínculos

O aplicativo principal está na raiz. A etapa 3 usa Authentication, Firestore e Functions direcionados aos servidores locais para desenvolver/testar sem deploy nem cobrança. O modo local utiliza `Firebase.initializeApp(demoProjectId: 'demo-cuidarbem')`, recurso de demonstração fornecido pelo próprio SDK, em instância separada da configuração real. Os valores de demonstração são gerados pela biblioteca; não são credenciais reais inventadas pelo projeto. Todos os três serviços são redirecionados antes do uso, sem fallback para nuvem. O arquivo real `firebase.local.json` continua ignorado; não é incluído no APK de testes locais.

## Abrir no celular USB

Use somente contas de teste neste ambiente. É necessário manter dois terminais abertos e o celular conectado/desbloqueado e autorizado.

Terminal 1, PowerShell:

```powershell
cd "C:\Users\renat\OneDrive\Documentos\ProjetoCuidarBem"
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions
```

Deixe esse terminal aberto. São servidores Firebase locais, não um Android virtual. Sem exportação, os dados de teste são descartados ao encerrar.

Terminal 2:

```powershell
cd "C:\Users\renat\OneDrive\Documentos\ProjetoCuidarBem"
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
flutter devices
.\scripts\Run-LocalAndroid.ps1 -DeviceId ID_DO_CELULAR
```

Substitua `ID_DO_CELULAR` pelo identificador realmente listado. O script encaminha 9099/8080/5001 por USB e mantém os encaminhamentos ao terminar a sessão Flutter, para permitir abrir o app instalado novamente. A opção `-DisconnectOnExit` remove os encaminhamentos ao finalizar. Desconexão/reinício do celular ou do ADB pode exigir executar `Connect-LocalAndroid.ps1` novamente. Não concede permissões por shell. Não usar `10.0.2.2`: no aparelho físico esse endereço não aponta para o computador.

## Fluxo manual

1. Criar uma conta com e-mail de teste e senha com pelo menos oito caracteres. A senha não é salva em preferências nem logs pelo aplicativo.
2. No ambiente local o terminal 1 mostra o link de verificação. Abra-o no navegador do computador, depois toque **Já verifiquei meu e-mail** no celular. Não compartilhe links de verificação/recuperação nem logs com dados de contas. Não há entrega real de e-mail pelo emulador.
3. Informe nome e perfil. Essa escolha é confirmada no servidor uma única vez; nenhuma seleção visual concede acesso sozinha.
4. Perfil Idoso: gerar convite, com código e QR equivalentes. Uso único, validade de dez minutos; novo convite revoga o anterior. O código some da tela ao expirar ou sair. Falha em gerar permite repetir a mesma operação sem criar vários convites.
5. Perfil Cuidador: entrar/criar outra conta verificada, escolher perfil e digitar código ou ler QR. O QR precisa estar visível em outro aparelho/tela; a câmera é solicitada apenas ao abrir o leitor. Se negar a câmera, usar digitação. Ler o QR preenche o campo; o cuidador confirma o vínculo pelo botão.
6. Conferir a lista de vínculos e revogar após confirmação. A revogação é feita no backend; repetir o convite consumido não reativa um vínculo revogado. Novo convite autorizado permite novo vínculo. N:M exige convites separados.
7. Recuperar senha pelo e-mail na tela de entrada. No ambiente local, abrir o link mostrado no terminal. O aplicativo informa uma resposta genérica para não revelar quais e-mails possuem conta.

Nomes/estado dos vínculos são exibidos somente após confirmação do servidor. Sem rede, não afirmar que uma autorização permanece ativa. Persistência em disco do Firestore está desativada nesta etapa para evitar cache entre contas; ações clínicas offline e segregação do armazenamento pertencem à etapa 4. O identificador aleatório da instalação persiste apenas para combinar os limites de tentativas; não é token de autenticação ou prova de confiança.

## Segurança e limites

- Cliente lê somente seu próprio perfil e vínculos dos quais participa. Não lista outros usuários nem escreve perfis, vínculos, convites, limites ou auditoria diretamente.
- Cadastro de perfil e todas as callables exigem e-mail verificado. UIDs, campos, perfis e participação são conferidos no servidor; o usuário não escolhe a identidade sobre a qual opera.
- Convite aleatório criptográfico de seis caracteres; lookup privado por SHA-256. Idempotência por requestId e uso único transacionais, com proteção contra concorrência. Resgate/geração contam tentativas mesmo em falhas, combinando usuário, instalação e IP resumido por hash, em janela de dez minutos. Limites atuais: geração 5/usuário/instalação e resgate 10; IP admite vinte vezes esses valores para redes compartilhadas. App Check de produção é obrigatório nas callables; desabilitado somente pelo ambiente oficial de Functions local.
- Auditoria privada registra ativação e revogação, sem código do convite. Coleções privadas temporárias (`_invites`, `_requests`, `_activeInvites`, `_limits`) não são consultáveis pelo cliente. Expiração é validada pelo servidor em toda operação; limpeza física/retentiva dessas coleções precisa ser configurada e homologada antes de uso real em nuvem, sem habilitar serviços automaticamente.
- Informações de medicamentos, consultas, estoque, notificações FCM e SOS ainda não são funcionalidades da etapa 3.
- O SDK pode emitir avisos de App Check/Firebase Installations em modo demo. Eles não comprovam funcionamento de push ou atestação: esses recursos exigem validação própria. Nenhuma proteção de produção foi desligada para fazer testes passarem. Logs nativos não devem ser publicados nem versionados.

## Configuração externa para futura nuvem

Não fazer deploy nesta autorização. Para testar e-mail real futuramente, habilitar **Authentication → Sign-in method → E-mail/senha** no console do projeto de desenvolvimento, revisar templates/domínios e proteção contra enumeração de e-mails. Registrar App Check para Android Play Integrity e iOS DeviceCheck antes de usar callables fora do ambiente local. A configuração e homologação desses provedores não são presumidas; não ativar debug em produção.

As Functions não estão publicadas e as regras locais não são enviadas automaticamente. Sem backend implantado/regras homologadas, não usar o aplicativo com dados reais em nuvem. Requisitos de faturamento/IAM do provedor permanecem uma dependência externa sem autorização de ativação. O fluxo local permite desenvolver sem contornar a arquitetura.

## Reproduzir verificações

O teste REST de Auth do backend lê a chave real de cliente de `firebase.local.json` somente para uma requisição ao loopback, sem imprimir valores. O APK demo dispensa esse arquivo. O preflight `Assert-LocalFirebase.ps1` confirma que as quatro callables rejeitam pedidos sem autenticação antes de abrir o app.

QR óptico, câmera recusada, leitores de tela e iOS precisam de homologação manual. Widgets com fonte 4×/teclado não substituem o ajuste real do SO.

`scripts/Test-Stage3.ps1 -BuildAndroid` executa análise, testes Flutter, Node, regras/Functions/Auth locais e build debug ARM64. `scripts/Test-Stage3Android.ps1 -DeviceId ID` executa o cenário no celular quando os três servidores locais estiverem rodando. O APK de integração executa testes: para voltar ao uso manual, execute `Run-LocalAndroid.ps1`, que recompila `lib/main.dart`. Emuladores são efêmeros; se reiniciar os servidores, saia da sessão antiga e crie novas contas de teste.

Referências: [callables](https://firebase.google.com/docs/functions/callable), [App Check](https://firebase.google.com/docs/app-check/cloud-functions), [e-mail e senha no Flutter](https://firebase.google.com/docs/auth/flutter/password-auth).
