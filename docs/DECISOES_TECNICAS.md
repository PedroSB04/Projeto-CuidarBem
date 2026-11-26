# Decisões técnicas aprovadas

Referência: análise aprovada na conversa em 24/11/2026, com exceção da autorização de faturamento.

| ID | Decisão | Consequência |
| --- | --- | --- |
| DT-01 | Flutter Android/iOS, Cubit/flutter_bloc; apresentação separada de domínio e repositórios | Políticas testáveis sem Firebase/Flutter; Android primeiro |
| DT-02 | Backend JavaScript modular, entrada `functions/index.js` | Evitar divergência TypeScript/arquivo de saída exigido |
| DT-03 | Backend confirma dose + estoque em transação idempotente | Transações Firestore do cliente não funcionam offline |
| DT-04 | Operações locais persistentes e estado de sincronização visível | Confirmação local não é confirmação recebida na nuvem |
| DT-05 | Prazo = max(original + 30 min, adiado_ate + 15 min); até 2 adiamentos, cada um para agora + 15 min | Versionar prazo e tarefas; não prometer supressão de alerta se adiamento estiver offline |
| DT-06 | Apenas pendente/adiado elegíveis a novo atraso; tomado/ignorado/cancelado não elegíveis | Confirmação tardia resolve alerta, preserva auditoria; ignorado é não tomado |
| DT-07 | Tasks podem atrasar/repetir; usar idempotência, outbox e reconciliação | Não prometer execução/entrega exatamente uma vez |
| DT-08 | Gerar doses no servidor em janela renovável; Tasks até 30 dias | Cloud Scheduler renova janela; app não precisa ficar aberto |
| DT-09 | Fuso IANA e UTC; histórico preservado nas edições | Evitar datas locais ambíguas e doses recriadas |
| DT-10 | Unidade de estoque e consumo por dose separados da dosagem clínica | Registrar divergência de estoque, sem impedir tomada; reposição resolve alerta |
| DT-11 | Convite alfanumérico de 6 caracteres, temporário, único, uso atômico e limite de tentativas | Sem convite permanente público; um convite autorizado por novo cuidador |
| DT-12 | Vínculo por ID determinístico do par; mutações privilegiadas no backend | Regras podem consultar caminho conhecido; cliente não concede acesso a si próprio |
| DT-13 | Tokens por instalação privada; rotação e limpeza | Sem compartilhamento de tokens entre cuidadores |
| DT-14 | Notificações discretas por padrão, sem dados de saúde em logs | Conteúdo detalhado somente por preferência explícita |
| DT-15 | Permissões e alternativas por SO; sem garantia universal de tela cheia/TTS em background | Testar Android; prova AlarmKit iOS 26+ em Mac/iPhone |
| DT-16 | TTS no app; som previamente disponível para o sistema | Não assumir execução de Dart quando notificação agendada dispara |
| DT-17 | SOS Android com telefonia/permissão; iOS exige confirmação | Não chamar números automaticamente em testes; áudio respeita chamada |
| DT-18 | Fonte >=20 escalável, toque >=56, semântica, navegação visível | Paginação por botões se texto ampliado não couber; sem ações dependentes de swipe |
| DT-19 | Jejum informado, não inferido clinicamente; avisos nunca após exame | Armazenar início e horários de aviso explicitamente |
| DT-20 | Adesão separa pontual/tardia/ignorada/pendente; exclui canceladas | Definir período e denominador de doses elegíveis |
| DT-21 | Login e-mail/senha, recuperação e verificação; perfil restrito após cadastro | Não usar seleção visual como autorização |
| DT-22 | Preservar pastas solicitadas, acrescentar arquivos necessários | Árvores do prompt não bastam para compilar/testar |
| DT-23 | Sem faturamento/serviços pagos/deploy autorizado | Emuladores para desenvolvimento; implantação de Functions/Tasks permanece dependência externa, sem trocar arquitetura |
| DT-24 | SDKs/caches locais, PATH de processo; sem mudanças globais | JRE 8 existente não será substituído; licenças e aparelho exigem intervenção |
| DT-25 | Emulador Android externo, gerenciado pelo usuário; remover VM/imagem/AVD e artefatos gerados locais | Pedido de 25/11/2026 após esgotamento do disco. Não recriar nem iniciar VM automaticamente. Preservar código e ferramentas de compilação; testar em dispositivo externo explicitamente identificado |
| DT-26 | Testes em celular Android conectado por USB, substituindo a escolha de emulador externo | Pedido de 26/11/2026. Autorização RSA e permissões manuais; execução seleciona aparelho real por ID; APK avulso ARM64 por padrão, ARM32 opcional |

## Referências primárias
- [Transações e offline](https://firebase.google.com/docs/firestore/manage-data/transactions)
- [Tasks: atrasos e repetições](https://docs.cloud.google.com/tasks/docs/common-pitfalls)
- [Tasks: limites](https://docs.cloud.google.com/tasks/docs/quotas)
- [Regras Firestore](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Functions e eventos repetidos](https://firebase.google.com/docs/functions/firestore-events)
- [FCM: prioridade e limitações](https://firebase.google.com/docs/cloud-messaging/customize-messages/setting-message-priority)
- [Requisito de implantação de Functions](https://firebase.google.com/docs/functions/get-started)
- [Instalação Flutter](https://docs.flutter.dev/install/manual)
- [Android no Flutter](https://docs.flutter.dev/platform-integration/android/setup)
- [Emuladores Firebase](https://firebase.google.com/docs/emulator-suite/install_and_configure)
- [AlarmKit](https://developer.apple.com/documentation/alarmkit)
- [Telefonia Android](https://developer.android.com/guide/components/intents-common#Phone)
- [Telefonia iOS](https://developer.apple.com/library/archive/featuredarticles/iPhoneURLScheme_Reference/PhoneLinks/PhoneLinks.html)

## Pendências que não são decisões implícitas
- Bundle ID, applicationId e projetos Firebase de publicação: serão fornecidos/definidos com o usuário. Namespaces de diagnósticos locais não são identidades de publicação.
- Regiões de dados, política de retenção e bases/requisitos de privacidade antes de dados reais.
- Não remover Tasks, FCM ou função de emergência para tentar tornar produção gratuita.
- Não assumir aprovação de entitlement Apple nem permissões especiais Google Play.
