# CuidarBem — diretrizes de desenvolvimento

## Escopo e precedência
- `prompt.md` é a especificação original: preservar seu conteúdo byte a byte.
- Em 02/12/2026 o usuário autorizou publicar o APK existente com checksum em uma Release do GitHub e atualizar/enviar os guias necessários. Não inclui deploy Firebase, faturamento ou lojas. Identificar revisão de código, conferir artefatos e registrar limites; não declarar AVD ou instalação limpa testados sem execução.
- Limpeza final autorizada em 02/12/2026: não recriar planos, guias ou relatórios por etapa nem roteiro de apresentação. README é o índice; manter nove documentos consolidados em docs, com linguagem profissional e limitações explícitas. Histórico permanece no Git.
- As decisões aprovadas na conversa e registradas em `docs/DECISOES_TECNICAS.md` prevalecem sobre divergências do prompt.
- Executar as etapas em ordem. Etapa 9 autorizada em 01/12/2026 após sucesso da etapa 8: estabilização, APK de desenvolvimento, instalação USB/emulador externo e documentação. Usuário escolheu manter o plano original/backend local após avaliar Spark; não implementar alternativas A/B. Faturamento e publicação continuam sem autorização.
- Em 30/11/2026 o usuário autorizou reorganizar a interface antes da etapa 6, preservando funcionalidades e contratos do servidor. Não antecipar funcionalidades ainda não implementadas com botões fictícios.
- Não apresentar protótipos, testes locais ou mocks como aplicativo final ou homologação em dispositivos.

## Arquitetura
- Aplicativo Flutter Android/iOS; priorizar Android nesta máquina Windows. Estado com flutter_bloc/Cubit.
- Preservar os caminhos `lib/models`, `lib/services`, `lib/views/idoso`, `lib/views/cuidador` e `functions/index.js` quando o aplicativo for criado.
- Separar apresentação, casos de uso, repositórios e integrações. Políticas independentes de Flutter/Firebase devem ser testáveis sem serviços externos.
- Backend Node.js/JavaScript modular, Firebase Authentication, Firestore, Functions, FCM, Cloud Tasks e rotina de reconciliação com Cloud Scheduler.
- Nunca substituir definitivamente uma integração real por dados simulados.

## Entrega de desenvolvimento — atualização de 30/11/2026
- Priorizar APK Android; iOS é evolução futura, sem condicionar a entrega à sua compilação/homologação. Não publicar em lojas nesta etapa.
- Decisão final de 01/12/2026: manter a arquitetura original e demonstração Android com backend local. Spark/processador e cliente direto foram avaliados, não aprovados. Internet entre dispositivos e implantação em nuvem ficam como evolução futura explícita. Análises históricas recuperáveis pelo Git; decisões vigentes consolidadas em docs/DECISOES_TECNICAS.md.
- Não habilitar Blaze nem expor emuladores Firebase na internet. Nenhuma chave administrativa no aplicativo, repositório ou chat. Configurações reais e permissões externas exigem titular; não implantar sem revisar destino/regras e obter autorização correspondente.
- Preservar contratos e funcionalidades. Propor alternativas gratuitas e limitações; não relaxar autorização, idempotência, estoque ou vínculos para eliminar Functions/Tasks.
- Entrega: código organizado, README, APK Android, arquitetura, testes, rastreabilidade, implantação e limitações no relatório final. Usar dados fictícios em testes; nenhuma validação, impacto ou teste pode ser inventado. Não apresentar a versão como sistema de saúde homologado.

## Integridade e segurança
- Confirmar doses e movimentar estoque no servidor, atomicamente, com idempotência por dose; operações locais persistentes aguardam sincronização.
- Distinguir confirmação local de confirmação recebida pelo servidor. Offline, a nuvem não conhece operações pendentes no aparelho.
- Tratar reexecução, desordenação, concorrência e falhas parciais em Functions/Tasks. Efeitos externos usam uma caixa de saída persistente e reconciliação; não prometer entrega exatamente uma vez de push.
- Vínculos ativos e resgate de convites são controlados pelo backend. Convites alfanuméricos de seis caracteres, temporários, uso único e limitação de tentativas.
- Usar IDs determinísticos dos pares de usuários para autorização; validar identidade, vínculo, campos e operação tanto em regras quanto em Functions.
- Tokens FCM por instalação em área privada; limpar no logout e renovar. Não expor dados de saúde, tokens, convites ou credenciais em logs.
- Não versionar credenciais, arquivos Firebase reais, chaves de assinatura, dumps de dados ou certificados. Nenhum segredo administrativo no aplicativo.

## Regras aprovadas
- Prazo de atraso: máximo entre horário original + 30 min e adiado_ate + 15 min. Cada adiamento soma 15 min ao instante da ação; máximo de dois por dose.
- Tarefas antigas verificam versão e prazo atuais; dose tomada/ignorada/cancelada não deve ser transformada em atrasada.
- Ignorar não equivale a tomar; preservar autoria e mostrar como dose não tomada. Confirmação tardia é permitida e resolve o alerta atual, preservando auditoria.
- Unidade de estoque e quantidade consumida por dose são separadas da descrição clínica da dosagem. Falta de estoque não impede registrar tomada; registrar divergência.
- Preservar ocorrências históricas ao editar tratamentos; horários usam fuso IANA e instantes UTC.
- Jejum é informado pelo responsável; não inferir aconselhamento médico de texto livre. Não criar avisos após o exame.

## Plataformas e acessibilidade
- Não prometer tela cheia, voz em background, pontualidade absoluta ou chamadas automáticas em todas as plataformas.
- Verificar permissões e oferecer alternativa explícita. AlarmKit é uma prova específica de iOS 26+, a ser validada no Mac/iPhone.
- SOS: Android com permissão e telefonia; iOS exige confirmação do sistema. Não fazer ligações durante testes automatizados.
- Idoso: alvos >= 56 pixels lógicos, fonte base >= 20 respeitando a escala do SO, alto contraste e rótulos semânticos. Navegação visível por botões e paginação acessível; nenhuma ação depende de gesto complexo.
- Não disputar áudio com leitores de tela; permitir controle de TTS e respeitar interrupções de áudio.

## Ambiente, validação e versionamento
- Instalar ferramentas preferencialmente em `.tools/`, ignorada pelo Git, com caches locais. Não alterar PATH/registro/configurações globais sem autorização.
- Por decisão do usuário em 25/11/2026, não instalar, criar ou iniciar emulador Android, imagem de sistema ou AVD neste repositório. Usar dispositivo de teste já iniciado externamente pelo usuário. Preservar ferramentas de compilação; verificar espaço e tamanho antes de novos downloads grandes.
- Entrega de desenvolvimento deve incluir instruções opcionais para emulador Android instalado externamente pelo operador e APK com arquitetura compatível; não autoriza reinstalar AVD neste computador nem declarar ensaio não executado.
- Em 26/11/2026 o usuário escolheu celular Android por USB como alvo de testes. Solicitar autorização RSA no próprio aparelho; não conceder permissões via shell nem realizar chamadas automatizadas. Builds avulsos usam ARM64 por padrão; `flutter run -d ID` seleciona a arquitetura do aparelho.
- O usuário autorizou expressamente em 24/11/2026 o aceite das licenças dos componentes Android estáveis necessários à instalação local. Não alterar virtualização nem autorizar aparelho físico automaticamente. Documentar passos manuais quando necessários.
- Conferir versões e hashes de downloads oficiais. Fixar versões resolvidas das dependências.
- Nunca habilitar faturamento, serviços pagos, fazer deploy/publicar ou mudar arquitetura para contornar custo sem autorização explícita.
- Finalidade comunitária não elimina pré-requisitos de implantação do provedor. Emuladores não equivalem a Functions/FCM/Tasks em produção.
- Executar análise estática, testes pertinentes e verificações de compilação quando as ferramentas estiverem disponíveis. Não marcar como aprovado algo não executado.
- Registrar resultados como aprovado, reprovado, não executado ou dependente de dispositivo/configuração externa em `docs/PROGRESSO.md`.
- Fazer commit da etapa apenas após sua validação; preparação documental validada pode ter commit próprio, com bloqueios explicitados.
- Antes de encerrar, atualizar progresso, pendências, próximos passos e verificar que `prompt.md` não mudou.
