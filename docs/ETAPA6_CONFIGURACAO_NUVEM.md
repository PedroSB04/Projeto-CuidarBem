# Configuração externa da etapa 6 — pendente de autorização

> Atualização acadêmica de 30/11/2026: este guia descreve o caminho gerenciado Functions/Tasks/Blaze, que permanece sem autorização. A prioridade agora é Auth/Firestore Spark, com alternativas e decisão pendente em [ALTERNATIVAS_SPARK.md](ALTERNATIVAS_SPARK.md). Não seguir o requisito Blaze deste guia como obrigação da entrega acadêmica nem como autorização de faturamento. A sincronização Spark ainda não foi implementada/testada.

Nenhuma ação desta lista foi executada em nuvem. O objetivo é deixar explícito o que o titular precisará fornecer/configurar para funcionar sem computador. Sem mudar a arquitetura para contornar faturamento.

## 1. Projeto e autorização

1. Defina o projeto Firebase de **homologação**, região de dados e região das funções. O código está consistente com `us-central1`, que é a região padrão atual; uma mudança exige atualizar todos os clientes, gatilhos e filas juntos antes do deploy.
2. A implantação de Functions exige Blaze/faturamento vinculado. Finalidade comunitária não dispensa esse requisito. O titular precisa autorizar separadamente a configuração e o deploy. Não há garantia de custo zero; alertas de orçamento não são um bloqueio automático de gastos.
3. Após autorização, revisar os serviços que o provedor solicitar para Functions gen2, build/artefatos, Eventarc, Tasks, Scheduler e FCM, antes de habilitá-los. Não executar habilitação automática irrestrita de APIs.
4. Defina applicationId Android e Bundle ID iOS definitivos, assinatura de homologação e mantenha credenciais/arquivos reais ignorados. Não enviar chaves ao chat.

## 2. Firebase e segurança

1. No console, habilite Authentication por e-mail/senha e cadastre os aplicativos com os identificadores corretos.
2. Android: baixar o `google-services.json` correto para `android/app/` e atualizar os valores de `firebase.local.json` conforme a configuração existente. iOS: colocar `GoogleService-Info.plist` em `ios/Runner` e incluí-lo no alvo pelo Xcode; fornecer também as opções reais iOS utilizadas pelo bootstrap.
3. Configure Firestore na região decidida. Depois da autorização de deploy, publicar **as regras e os índices versionados**; não usar regras abertas para testes.
4. Configure App Check para o aplicativo/assinatura de homologação. As callables exigem App Check fora do emulador. Sideload debug e Play Integrity precisam de uma estratégia de homologação válida; não desligar a exigência do servidor para fazer login/cadastro funcionar.

## 3. Functions, Tasks e Scheduler

Depois da revisão/autorização de implantação, a conta executora precisa de acesso ao Firestore e às operações de fila. A identidade que agenda precisa poder enfileirar; a identidade de chamada da tarefa precisa invocar o serviço gen2 privado. Conforme a configuração, isso envolve Cloud Tasks Enqueuer, permissão de usar a service account e Cloud Run Invoker. Conceder no recurso específico, sem tornar o handler público e sem criar chaves JSON para o aplicativo.

Fila: `checkDoseDeadline`, na mesma região. Handler com invocação privada, limite de concorrência e retries. Não permitir que um cliente móvel escolha arbitrariamente uma dose para marcar como atrasada.

Rotina: `reconcileCare`, a cada cinco minutos. A implantação da função agendada cria/associa o job; **não criar outro job manual duplicado**. Revisar identidade/autenticação e permissões geradas. A reconciliação usa lease, cursor persistente, lotes e intenções persistidas; é eventual, sem pontualidade absoluta.

Em homologação, verificar índices prontos, fila/handler/IAM, evento Firestore criando tarefa, execução no prazo, retry, entrega duplicada, reconciliação após interrupção e renovação da janela sem cliente aberto. O teste local de Tasks não valida IAM nem Cloud Scheduler reais.

## 4. FCM e Apple

1. Android: validar Google Play services no aparelho e configuração Firebase correspondente. Abrir Cuidador > Conta > Avisos e permitir notificações pelo sistema quando solicitado. Auto-init é inicialmente desativado; tokens ficam apenas em coleções privadas controladas pelo backend.
2. iOS: exige Mac/Xcode e iPhone. No alvo Runner, configurar Signing, Push Notifications e Background Modes/Remote notifications. O plist já declara o modo remoto; isso não substitui o entitlement/perfil de provisionamento. Definir assinatura/ambiente Apple adequados pelo Xcode.
3. No Firebase > Configurações do projeto > Cloud Messaging > aplicativo Apple, o titular envia a chave APNs e identifica Key ID/Team ID. A chave `.p8` fica fora do Git e do chat. Conferir recebimento do token APNs antes do registro FCM e manter o swizzling padrão do SDK.
4. `firebase_messaging` 17.1.0 foi resolvido com Core 5.2.0. O backend fixado Admin 13.7 usa `Message.token`; o cliente mantém as APIs documentadas de **registration token**, ainda suportadas, com três avisos de depreciação tratados de forma pontual/documentada. A API nova de FID requer migração coordenada e não é substituída cegamente pelo analisador. Não foi validado transporte FCM real nesta etapa.
5. Logout explícito remove o vínculo remoto do token, desativa auto-init, apaga token local do SDK e limpa notificações antes de sair. Falha na remoção impede concluir logout e informa a conexão pendente. Troca inesperada de sessão não recolhe mensagens já em trânsito; conteúdo de push continua genérico, sem nomes, medicamentos ou dosagem.
6. Registros sem atualização por 90 dias deixam de ser elegíveis a envio; abrir a conta com avisos ativados renova a instalação. Tokens inválidos são desativados sem apagar uma renovação mais recente. Testar rotação, reinstalação, conta compartilhada, logout offline e permissão revogada.

## 5. Critérios de homologação externa

- Android: FCM em primeiro plano/background/encerramento comum, permissão recusada/revogada, isolamento entre cuidadores e conta trocada. Parada forçada e restrições de bateria têm limites do sistema.
- iPhone: build assinado, APNs/FCM, notificações, comportamento em background e logout. Alarme/iOS/AlarmKit continuam com suas provas específicas.
- Cloud Tasks + Scheduler: transportes e IAM reais, execução/retry/reconciliação, índices e renovação sem app aberto.
- Monitorar erros/backlog e definir retenção antes de dados reais. Outboxes/dados clínicos não foram apagados automaticamente para inventar uma política de retenção.

Fontes: [Tasks e IAM](https://firebase.google.com/docs/functions/task-functions), [Scheduler](https://firebase.google.com/docs/functions/schedule-functions), [FCM Flutter/APNs](https://firebase.google.com/docs/cloud-messaging/flutter/get-started), [destinos de envio Admin](https://firebase.google.com/docs/cloud-messaging/send/admin-sdk), [requisito de implantação](https://firebase.google.com/docs/functions/get-started).
