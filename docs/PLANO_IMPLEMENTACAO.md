# Plano de implementação aprovado — CuidarBem

Data de início: 24/11/2026. Especificação original: `../prompt.md`.
Autorização vigente: etapas 0/1/2/3/4 e etapa 5, autorizada em 30/11/2026. Etapa 6 aguarda nova autorização. Prioridade do MVP em 04/12: Android USB; nuvem independente é adicional e depende de configuração/autorização externa.

## Restrições vigentes
- Segunda revisão de usabilidade solicitada em 30/11/2026: revisar os fluxos completos de estoque, dose e demais telas existentes antes de continuar o desenvolvimento. Entregas e evidências em `REVISAO_USABILIDADE.md` e `PROGRESSO.md`; etapa 6 continua sem início.
- Revisão de interface autorizada em 30/11/2026 antes da etapa 6: separar tarefas em seções visíveis, simplificar datas/dias/horários e manter pendências e permissões acessíveis. Preservar contratos, autorização e funcionalidades; não antecipar agenda/SOS/push com controles fictícios. Guia em `INTERFACE_USO.md`.
- Aplicativo comunitário, sem autorização para habilitar faturamento, serviços pagos, deploy ou publicação.
- Preservar Firebase/Functions/Tasks na arquitetura. Sua implantação exige requisitos externos do provedor que não são dispensados por ausência de fins lucrativos. Desenvolvimento e validação local não ativam esses recursos.
- Não alterar configurações globais. Instalações portáteis/caches locais ao projeto e PATH apenas do processo.
- Nenhuma credencial, projeto Firebase real ou identidade de publicação será inventada.
- Não ultrapassar um critério de conclusão pendente. Continuar apenas atividades da etapa corrente independentes do bloqueio.

## Etapa 0 — preparação
1. Inventariar Windows, ferramentas, versões, caminhos, espaço e estrutura.
2. Criar documentos de controle, `.gitignore` e repositório Git, preservando o hash do prompt.
3. Preparar Flutter com Dart incluído, Node.js LTS compatível com Functions, npm, Firebase CLI, JDK compatível e Android SDK.
4. Usar downloads oficiais verificados; documentar instalação e ativação local reproduzíveis.
5. Executar `flutter doctor -v`, verificar dispositivo/emulador e compilar um diagnóstico Android quando possível.
6. Registrar impedimentos: licenças, SDK, rede, espaço, virtualização e conexão de aparelho. Não aceitar licenças nem alterar sistema automaticamente.

Saída: ferramentas verificadas, diagnóstico real e instruções de qualquer intervenção necessária. A preparação não equivale à homologação de alarmes.

## Etapa 1 — contrato funcional e provas de plataforma
- Codificar/testar políticas de atraso/adiamento, elegibilidade de dose, estados e validade de convite sem dependências de nuvem.
- Documentar contrato de dados, permissões, recorrência, sincronização, idempotência, estoque, privacidade e acessibilidade.
- Implementar diagnóstico isolado de alarmes locais, permissões, TTS/áudio e SOS, sem dados de saúde reais e sem confundir diagnóstico com aplicativo final.
- Verificar compatibilidade dos pacotes e executar análise estática, testes e build Android do diagnóstico.
- Registrar testes manuais de alarme em tela bloqueada, background, reinício, permissões recusadas e telefonia somente quando aparelho estiver disponível.
- iOS: preservar interface de plataforma e especificar prova AlarmKit em Mac/iPhone; não afirmar compilação ou homologação pelo Windows.

Critério: políticas testadas e limites por plataforma registrados com evidências. Provas que exigem dispositivo permanecem pendentes até execução. Usuário relatou sucesso ao executar o diagnóstico no celular e autorizou a etapa 2; isso não homologa automaticamente som, alarmes ou chamadas.

## Etapa 2 autorizada e etapas futuras
| Etapa | Entrega | Validação exigida |
| --- | --- | --- |
| 2 | Projeto Flutter final, Functions e emuladores, ambientes e dependências fixadas | Análise estática, testes iniciais e builds disponíveis |
| 3 | Login, cadastro, perfis, convites, vínculos e regras | CT-01/02, acesso indevido, expiração, repetição e revogação |
| 4 | Tratamentos, doses, operações offline e estoque | CT-03/05/08, concorrência e idempotência |
| 5 | Alarmes, adiamento, TTS e restauração | CT-04/06 em dispositivos reais |
| 6 | Tasks, FCM, reconciliação, painel e alertas | CT-07, tarefas antigas/duplicadas e falhas parciais |
| 7 | Consultas, exames e jejum | CT-09/10, edição, cancelamento e fuso |
| 8 | Acessibilidade e SOS finais | CT-11/12/13, TalkBack e VoiceOver |
| 9 | Homologação, builds e entrega | Matriz com evidências e pendências explícitas |

## Estratégia de testes
- Unitários: relógio controlável, transições e políticas; não simulam entrega de push.
- Widgets: textos extensos, escala máxima, semântica, estados e erros.
- Emuladores Firebase: autenticação, autorização, regras e efeitos transacionais.
- Integração: persistência/reabertura offline, múltiplas sessões, revogação e falhas entre gravação e efeitos externos.
- Nuvem de homologação: transporte Cloud Tasks, FCM/APNs, IAM e retries; depende de configuração externa autorizada.
- Aparelhos: Doze, tela bloqueada, encerramento comum/parada forçada, reinício, mudança de fuso, áudio, telefonia e leitores de tela.
- Reportar separadamente aprovado, reprovado, não executado e dependente de recursos externos. Registrar comando, versão e resultado.

## Controle de avanço
Atualizar `PROGRESSO.md` em cada etapa; fazer commit somente da unidade validada. Não declarar etapa concluída enquanto provas obrigatórias estiverem pendentes.

## Execução verificável da etapa 4
1. Validar recorrência, fusos IANA, datas, unidades e quantidades inteiras com escala 1000.
2. Implementar e testar callables de tratamentos, materialização de sete dias, arquivamento, confirmação e movimentação, com autorização repetida no servidor.
3. Liberar somente leituras clínicas autorizadas nas regras; manter operações, limites e manutenção privados. Testar revogação e vínculos com campos inconsistentes.
4. Implementar cache/fila SQLCipher por conta, chave no armazenamento seguro do SO, persistência anterior ao envio, retries e revisão explícita de rejeições; proteger logout.
5. Integrar telas de tratamentos/estoque/doses e assinaturas Firestore para atualização entre cuidadores.
6. Executar análise, unitários, widgets, integração/regras locais, build e integração Android USB com SDKs reais. Documentar separadamente os trechos de CT-05/08 referentes a alarmes, que pertencem à etapa 5.
7. Atualizar documentação, conferir `prompt.md` e segredos/arquivos gerados, e registrar commit após validação. Parar antes da etapa 5.
