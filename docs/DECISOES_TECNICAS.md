# Decisões técnicas aprovadas

## Etapa 9 — entrega acadêmica, 01/12/2026
- Autorizada após confirmação do usuário do funcionamento da etapa 8. Limpar mensagens de teste/infraestrutura na interface; preservar avisos de pendência, autorização e sincronização em linguagem comum. Limitações técnicas ficam explícitas na documentação, sem apresentar o protótipo como sistema homologado.
- APK release ARM64/x86_64 para avaliação, assinado localmente com certificado debug, sem chave de publicação. Não publicar lojas nem habilitar faturamento. Assinaturas locais diferentes podem impedir atualização; preservar dados e não desinstalar automaticamente.
- Backend continua local. No release permitir HTTP somente para 127.0.0.1, encaminhado por ADB, com bloqueio base de tráfego claro para outros destinos. A configuração local não é configuração de produção em nuvem. Referência: [Network Security Configuration](https://developer.android.com/privacy-and-security/security-config).
- Aceitar ID de AVD já iniciado no script de conexão. Não instalar/criar AVD aqui; orientar instalação externa e declarar ensaio pendente. Manter arquitetura iOS e suas limitações.
- Removidos diagnóstico antigo `probes/` e seis scripts exclusivos, preservando domínio/testes atuais e relatórios históricos. Recuperação pelo Git até e5e9ae7; docs antigas não são guias ativos. Não remover testes de segurança nem simplificar regras.
- Guias atuais em INSTALACAO, ARQUITETURA, TESTES_ENTREGA, DEMONSTRACAO e RELATORIO_ENTREGA; detalhes históricos preservados para rastreabilidade.

## Etapa 8 — SOS e acessibilidade, 01/12/2026
- Usuário autorizou etapa 8 após sucesso manual da agenda. Mantida arquitetura original/local; etapa 9 ainda separada. iOS e VoiceOver são evolução futura, sem implementação nativa SOS nesta etapa.
- Contato principal em `idosos/{uid}/configuracoes/emergencia`: leitura própria/vinculada, nenhuma escrita direta. Cuidador ativo informa seu telefone, servidor deriva nome/identidade. Idoso pode remover; cadastro/substituição cabe ao cuidador. Versão, opId, origem, autorização no replay e limite de tentativas; revogação do vínculo principal desativa o contato atomicamente. Sem armazenamento de telefone em histórico de auditoria ou logs.
- Cache SQLCipher por conta, aviso de atualização não confirmada. O SOS usa contato previamente guardado sem consultar servidor; alteração/revogação só alcança aparelho após sincronização. Não prometer remoção remota instantânea offline nem verificação de titularidade da linha.
- Android: ACTION_CALL somente com permissão manual, ACTION_DIAL como alternativa. Pedir permissão não liga. Nenhum número padrão ou credencial administrativa no APK. Validar número novamente em Dart/Kotlin e recusar códigos/URI livre. Solicitação ao Android não comprova chamada conectada/atendida; telefonia depende do aparelho e da operadora.
- Sinal breve sem alterar volume, respeitando áudio ocupado/foco e TalkBack. Interromper TTS pendente com geração global; não retomar fala após SOS. Toques concorrentes/recentes e mudanças de conta/contato/background protegidos. Nenhuma ligação durante automação; demonstração segura pelo botão de sinal sem ligação.
- Títulos roláveis e Voltar explícito em fonte ampliada/tela estreita, alvos e semântica contextuais; não limitar escala do SO. Guidelines automatizadas e contraste numérico do botão não substituem TalkBack/avaliação visual. Matcher raster bloqueado não foi aprovado. Usuário confirmou “Tudo certo” no roteiro manual de TalkBack após instalar o APK normal; registrar esse escopo, sem inferir auditoria completa.
- Sem novas dependências. Build em processo sem daemon Gradle, preservando configuração global. Guia e evidências: `ETAPA8_USO.md`, `RELATORIO_ETAPA8.md`.

## Decisão final do ambiente e etapa 7 — 01/12/2026
- Após comparar alternativas, o usuário escolheu manter arquitetura original e backend local para concluir o protótipo Android. Auth/Firestore Spark com processador ou cliente direto não foram aprovados. A prioridade Spark da revisão de 30/11 foi superada; internet entre aparelhos e implantação em nuvem ficam como próximos passos explícitos. Não alterar regras para permitir mutações clínicas diretas.
- Etapa 7 autorizada: cuidador com vínculo ativo gerencia consultas/exames; idoso consulta sua agenda. Servidor valida UTC/fuso/horário civil, instruções/início de jejum e avisos estritamente anteriores ao exame. Nenhuma orientação médica é inferida.
- Alterações e cancelamentos versionados/idempotentes, com estado anterior auditado. Formulários precisam de conexão e resposta do backend; cache offline não representa salvamento novo. Lembretes são preparados no aparelho do idoso ao sincronizar; edição remota não retira avisos de um aparelho ainda offline.
- Lembretes de 24h/2h e início de jejum mais avisos configuráveis de noite/manhã; somente instantes futuros, sem recuperação retroativa. Canal genérico privado, tokens opacos e registro criptografado. Reserva iOS: 48 doses + 12 avisos da agenda; Android: até 400 doses + 80 avisos da agenda por reconciliação. Limites/horizonte não equivalem a renovação indefinida nem pontualidade garantida.
- Entrega incluirá instruções para emulador Android externo com APK compatível; desenvolvimento aqui permanece em celular USB, sem reinstalar imagem/AVD. iOS e nuvem continuam sem homologação. Etapa 8 não iniciada.

## Contexto acadêmico — 30/11/2026
- Diretriz aprovada pelo usuário: CSI991/UFOP, entrega 04/12/2026, caráter comunitário e sem fins lucrativos, protótipo/APK Android e onze entregáveis acadêmicos. iOS passa a evolução futura; lojas não são necessárias. Isso não autoriza remover funcionalidades Android.
- Priorizar Auth e Firestore reais no Spark com sincronização entre Androids pela internet, respeitando cotas. O código atual ainda depende de callables para mutações e não atende esse novo ambiente somente mudando opções Firebase.
- A nova solicitação autoriza avaliar alternativas à implantação Functions/Tasks; supera a restrição anterior de não considerar outra arquitetura, mas não constitui aceite de uma implementação específica. Comparação e proposta em `ALTERNATIVAS_SPARK.md`; decisão da alternativa pendente.
- Manter código e modo local existentes. Não alterar regras de saúde/vínculos nem distribuir credenciais administrativas para contornar custos. Não habilitar faturamento; nenhuma configuração ou implantação em nuvem executada nesta revisão.
- Dados fictícios nas demonstrações. Impacto esperado não é impacto medido; não inventar entrevistas, usuários ou evidências. Registrar limitações e testes não executados. Protótipo não homologado para uso assistencial.
- DT-01, DT-15 e DT-23 devem ser lidas com esta atualização: compatibilidade iOS preservada quando possível, sem homologação obrigatória para a entrega; prioridade de implantação gratuita, sem promessa de disponibilidade permanente.

## Etapa 6 — autorizada em 30/11/2026
- Intenções Tasks na transação clínica, IDs por dose/versão e revalidação do prazo. Eventos de atraso/episódio de estoque e entregas persistentes separados; lease/retry/reconciliação recuperam falhas parciais, sem envio exatamente uma vez.
- Produção usa Admin SDK/Tasks, handler privado e Scheduler. No emulador instalado, metadata do Admin 13.7 causava timeout; transporte local usa a API HTTP real da fila, restrito a loopback e projeto demo, sem credenciais fictícias. O emulador não respeita espera de scheduleTime; a prova local cobre dispatch e revalidação, com reconciliação explícita. Nada disso substitui validação de IAM/Scheduler em nuvem.
- Tokens por instalação em `_devices` e índice privado `_token_owners`, geração de associação, limites, perfil e origem verificados. Logout remoto obrigatório quando há registro de push; falha informa a conexão pendente e impede concluir saída. Notificações permanecem genéricas. Registros sem atualização por 90 dias são inelegíveis ao envio.
- Flutter Messaging 17.1.0 com Core 5.2.0, lockfile resolvido e build Android validado. Manter registration tokens compatíveis com o backend Admin 13.7; três APIs legadas documentadas pontualmente, sem migração implícita para FID. FCM/APNs reais não homologados.
- Adesão nas últimas 168 horas: previstas até agora, não canceladas; tomadas/total. Recebimento anterior ao prazo efetivo é no prazo; a partir dele é tardio. Não usar horário declarado como prova de pontualidade nem atribuir horário quando desconhecido. Avisos ativos podem ser mais antigos que a janela. Falha de acesso não vira resumo zerado.
- Sem nova política de retenção/deleção clínica, implantação, faturamento, publicação ou equivalência ao funcionamento independente em nuvem. Guias e evidências: `ETAPA6_USO.md`, `ETAPA6_CONFIGURACAO_NUVEM.md`, `RELATORIO_ETAPA6.md`.

## Revisão de interface autorizada em 30/11/2026
- Na segunda revisão solicitada, adotar lista/cartão → detalhes → confirmação, estoque com direção separada da quantidade e revisão do saldo previsto. Ações continuam persistidas pelos casos de uso existentes; não há mutação por troca de aba/cancelamento. Navegação inferior é substituída por controles roláveis quando fonte/tela exigem. Campos e estados usam linguagem de tarefa sem esconder pendências/rejeições. Guia: `REVISAO_USABILIDADE.md`.
- Separar doses pendentes, histórico, tratamentos/estoque e configurações por botões visíveis, sem gestos obrigatórios. Identidade, vínculos e fila permanecem nos serviços reais; pendências/rejeições continuam visíveis independentemente da seção clínica.
- Datas por calendário são exibidas em DD/MM/AAAA e transmitidas em ISO. Dias usam nomes e mantêm números ISO 1–7 no servidor; horários usam seletor 24h, no máximo seis valores distintos. O término permanece opcional. Fuso continua explícito e editável; novos cadastros sugerem America/Sao_Paulo com orientação de conferência, sem reinterpretar tratamentos existentes.
- Antecipar organização visual não conclui a homologação de acessibilidade da etapa 8 nem inicia o backend da etapa 6. Não apresentar agenda/SOS/push ainda ausentes como botões funcionais.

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
| DT-27 | Etapa 2 autorizada em 26/11/2026; app principal na raiz, namespace apenas de desenvolvimento `local.cuidarbem.cuidarbem` | Identidade de publicação continua pendente. Configuração Firebase via opções reais externas; ausência é estado explícito, sem credenciais fictícias |
| DT-28 | Servidores Firebase locais em loopback e projeto reservado `demo-cuidarbem`; regras negam tudo nesta etapa | Sem login, deploy, Android virtual ou dados reais. Autorizações específicas serão implementadas/testadas na etapa 3 |

## Compatibilidade das dependências da etapa 2
Flutter: firebase_core 5.2.0, firebase_auth 7.1.0, cloud_firestore 7.2.0, cloud_functions 7.1.0, flutter_bloc 9.1.2 e material_ui 1.11.1; dependências diretas e lockfile fixados. iOS gerado com mínimo 15.0, correspondente ao podspec do Firebase Core instalado; compilação exige Mac.

Backend Node 22: firebase-functions 7.4.0, firebase-admin 13.7.0, rules-unit-testing 5.0.0 e SDK de testes firebase 12.0.0. Versões mais recentes das bibliotecas cliente passaram a exigir Node 24 em dependências transitivas; pins explícitos de app 0.14.0, app-compat 0.5.0 e database-compat 2.1.0 preservam Node 22. Metadados oficiais npm conferidos, instalação com engine-strict executada.

Overrides de segurança: grpc-js 1.14.7 corrige os alertas encontrados; uuid 11.1.1 é a versão CommonJS corrigida para o alerta de limites de buffer. Este último muda a versão principal transitiva; é um ajuste deliberado de dependência, não uma supressão de auditoria. Inicialização real de Functions e testes de regras foram repetidos após a alteração. A cobertura desta etapa não homologa todas as APIs Admin futuras; repetir testes transacionais quando forem implementadas. Não aplicar `audit fix --force` nem atualizar automaticamente estes pins sem nova validação.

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

## Etapa 3 — autorização e execução local em 29/11/2026
- Usuário confirmou inicialização Firebase no celular e autorizou etapa 3. Etapa 4 segue dependente de autorização.
- Perfil imutável criado por callable após e-mail verificado; regras permitem leitura apenas do próprio perfil e dos vínculos participantes. Escritas administrativas e coleções privadas são exclusivas do backend. Dados clínicos continuam negados até suas etapas.
- Convites têm validade de dez minutos, aleatoriedade criptográfica, consumo transacional, substituição do anterior e idempotência por requestId. Limites por usuário/instalação/IP são transacionais e contam falhas. Vínculos usam o par determinístico, com auditoria privada de ativação/revogação; replay de convite não reativa vínculo revogado.
- Modo Android USB usa a API oficial `demoProjectId` do Firebase Core em instância nomeada. A interface Firestore 8.2.0 também consulta a instância padrão ao criar delegates: inicializar essa instância pelo mesmo modo demo e recusar ambiente padrão divergente. Não modificar SDKs em cache nem copiar opções reais para o ambiente demo. Todos os acessos de negócio usam a instância nomeada e endpoints loopback redirecionados por USB.
- Em nuvem, App Check é obrigatório nas callables e o cliente usa provedores padrão Play Integrity/DeviceCheck. Exceção somente no runtime oficial de Functions local; a flag Flutter local não desliga proteção de um backend publicado.
- Persistência Firestore em disco desativada durante esta etapa de identidade. Não há ações clínicas pendentes. Na etapa 4 implementar armazenamento offline segregado e filas persistentes conforme contrato, sem tratar cache como autorização vigente.
- `qr_flutter` 4.1.0, `mobile_scanner` 7.5.0, `shared_preferences` 2.5.6 e `firebase_app_check` 0.5.2 fixados. Podspec instalado do scanner pede iOS 12.0 e App Check pede 15.0; projeto permanece em 15.0. Compilação iOS não foi executada no Windows.

## Pendências após a etapa 3
- Bundle ID, applicationId e projetos Firebase de publicação: serão fornecidos/definidos com o usuário. Namespaces de diagnósticos locais não são identidades de publicação.
- Regiões de dados, política de retenção e bases/requisitos de privacidade antes de dados reais.
- Não remover Tasks, FCM ou função de emergência para tentar tornar produção gratuita.
- Não assumir aprovação de entitlement Apple nem permissões especiais Google Play.

## Etapa 4 — execução autorizada em 29/11/2026
- Tratamentos versionados materializam uma janela de sete dias no backend. IDs de dose incluem pessoa, tratamento, UTC e versão para preservar ocorrências canceladas nas edições. Histórico e estados terminais não são reescritos. Arquivamento é lógico; editar um tratamento arquivado não o reativa implicitamente.
- Recorrência usa Luxon 3.7.2 e fuso IANA informado pelo responsável. Hora inexistente é omitida com aviso persistido; ambiguidade escolhe o primeiro instante. Não extrapolar esta decisão para aconselhamento clínico. Renovação atual sob demanda; intenção `_maintenance` prepara o processamento autônomo da etapa 6.
- `estoque_milesimos`, `consumo_milesimos` e `estoque_minimo_milesimos` são inteiros com `escala_estoque=1000`. Substituem o contador genérico da especificação, conforme o contrato aprovado de unidade/consumo separados. Limite técnico de 1.000.000.000 milésimos por quantidade; até seis horários e sete dias distintos por tratamento. Dosagem clínica permanece texto independente.
- `confirmDose` confirma/ignora com auditoria e autor. Tomada e movimento ocorrem na mesma transação; repetição da mesma dose, inclusive com outro opId, preserva a primeira confirmação e não consome novamente. Falta não bloqueia a tomada: saldo físico fica em zero e a divergência fica explícita. Confirmação tardia resolve o alerta atual, mantendo seu registro histórico.
- Reposição/ajuste têm opId persistido e movimento auditado. Saldo inicial não é regravado nas edições. Estoque baixo usa episódio persistente, resolvido quando a reposição ultrapassa o mínimo; entrega de push pertence à etapa 6.
- Backend exige e-mail verificado, perfil e vínculo ativo com ambos os IDs corretos, inclusive em retries. Callables clínicas têm limite transacional de 300 solicitações por usuário/minuto e App Check fora do ambiente local. Regras permitem apenas leitura dos dados clínicos ao idoso e cuidadores ativos; escritas e operações internas continuam privadas.
- Persistência Firestore em disco permanece desativada. Cache/fila reais usam `sqflite_sqlcipher` 3.4.1 e `flutter_secure_storage` 11.2.0, com base por conta, chave aleatória protegida pelo SO e ausência de alternativa em texto claro. Falha de chave preserva a base e bloqueia seu uso; não gerar substituta sobre base existente. Backup automático Android desativado. iOS recebe os arquivos de Keychain, com build/segurança/migração ainda dependentes de Mac/iPhone.
- Ações são gravadas antes do envio e mantêm opId nos retries. Estado pendente/rejeitado não equivale a confirmação no servidor. Logout manual bloqueia pendências/rejeições não revisadas; expiração de sessão preserva a base segregada. Rejeições podem ser reconhecidas sem alterar dose/estoque e continuam registradas.
- Sincronização enquanto aberto, ao retomar e manualmente. Não garantir processamento com o app encerrado. Recusa de acesso limpa o cache clínico afetado; não prometer apagar remotamente dados já entregues enquanto o aparelho estiver offline.
- Telas usam eventos Firestore para atualização entre cuidadores e paginação visível. A consulta de acompanhamento apresenta os últimos 30 dias e as ocorrências futuras disponíveis; o histórico completo permanece no servidor para o painel da etapa 6.
- Não foram implantados serviços, ativado faturamento nem alteradas configurações globais. Android USB permanece a plataforma de teste; nenhuma imagem/AVD foi instalada. Etapa 5 depende de nova autorização.

Referências dos componentes: [SQLCipher Flutter](https://pub.dev/packages/sqflite_sqlcipher), [armazenamento seguro](https://pub.dev/packages/flutter_secure_storage), [Luxon](https://moment.github.io/luxon/api-docs/index.html). A compatibilidade Android é verificada pelos testes/builds, não apenas pela declaração dos pacotes.

## Etapa 5 — autorização em 30/11/2026
- MVP de 04/12 prioriza Android USB e Firebase local; nuvem independente permanece adicional e depende de autorização/configuração externa. Não remover funcionalidades futuras nem ativar custos/deploy. Etapa 6 depende de nova autorização.
- Notificações do SO armazenam somente conteúdo genérico, instante e token opaco. Rota dose/token permanece SQLCipher por conta. Atividade Android de entrada/destaque separada, sem dados clínicos, exige desbloqueio antes do Flutter. Tela cheia é opt-in, sujeita à permissão/decisão do Android; manter notificação padrão como alternativa.
- Agendamentos são instantes UTC materializados no backend. Limitar janela instalada às primeiras 400 ocorrências Android/60 iOS e informar o horizonte. Reconciliar ao abrir/retomar, cancelar doses resolvidas antes de tentar novos agendamentos e preservar rotas de notificações já disparadas até resolver a dose. Boot usa o receptor oficial do plugin; isso não comprova restauração física sem teste específico.
- Adiamento usa `min(instante declarado, recebido)+15min`, no máximo dois, mantendo prazo `max(original+30min,adiado+15min)` e versão. Não apagar atraso existente. Cliente fora de tolerância de relógio pode ter ação rejeitada; nunca ocultar essa rejeição. Migração SQLCipher v2 mantém filas antigas e separa adiamento de confirmação pendente.
- Voz do app somente em primeiro plano e fora do sinal de navegação acessível; automática apenas por escolha explícita. Respeitar interrupções e controle de parada sem alterar volume global. Não presumir callback Dart durante o disparo em background.
- Samsung deste aparelho informa identificadores legados `por-default`, apesar da configuração pt_BR. O fallback usa uma instância nativa temporária apenas para verificar suporte regional (>=LANG_COUNTRY_AVAILABLE), selecionar voz portuguesa e verificar ausência de rede/dados faltantes. Não inferir Brasil de `por` isolado nem substituir o mecanismo preferido. Instância de verificação é encerrada sem falar ou alterar preferências globais.
- Pacotes fixados: flutter_local_notifications 23.0.4, timezone 0.11.2, flutter_tts 4.2.5, audioplayers 6.8.1. compileSdk 37 já disponível localmente, desugaring 2.1.4. Limitar heap Gradle do projeto a 2 GB, dois workers e Kotlin no processo; o template permitia 8 GB mais metaspace de 4 GB. Aviso de KGP legado do TTS requer reavaliação em upgrades futuros, sem afirmar incompatibilidade na versão atual compilada.
- Testes Firebase isolados usam projeto demo e portas 9199/8180/5101, preservando o ambiente manual. Fala genérica iniciada/parada no aparelho e audibilidade confirmada pelo usuário; não extrapolar para telefonia, TalkBack, tela bloqueada, Doze ou iOS não testados.
- Operações clínicas enviam a identidade de origem capturada antes da chamada assíncrona. O backend confere essa origem contra o UID do token, prevenindo atribuição errada se a conta mudar durante o envio. Divergência retorna erro transitório de autenticação e preserva a fila da conta original. Metadado opcional para compatibilidade de clientes anteriores, excluído do fingerprint para manter idempotência de operações já recebidas antes da atualização; autorização continua derivada do token e do vínculo vigente.
