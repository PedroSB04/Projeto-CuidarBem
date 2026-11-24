# Contrato funcional da etapa 1

Este documento detalha decisões aprovadas; não afirma que backend, persistência, UI final ou integrações de nuvem já existam. A implementação final começa nas etapas seguintes, mediante autorização.

## Identidade e autorização
- `usuarios/{uid}` e `idosos/{uid}` usam o UID real do Authentication; não gerar UUID concorrente para a mesma identidade.
- Perfis `Idoso` e `Cuidador`. Seleção visual não concede acesso. Identidade e perfil validam-se no servidor e nas regras.
- Cadastro e-mail/senha, recuperação e verificação de e-mail. IDs, perfil e campos administrativos não são livremente alteráveis depois do cadastro.
- `vinculos/{idIdoso}~{idCuidador}`: par único, caminho calculável pelas regras. Validar que os UIDs não contenham `~` nem `/`; não usar hash que as regras não consigam calcular. Os UIDs do provedor escolhido são verificados, não inventados.
- Vínculos ativos são criados/revogados apenas pelo backend. Participantes podem consultar seus vínculos, sem listar outros usuários.
- Cuidador vinculado pode gerenciar tratamentos, consultas e reposição/ajustes autorizados. Confirmação assistida identifica autor e motivo. Idoso registra suas ações e lê seus dados. Nenhum cliente altera diretamente campos derivados de estoque, processamento ou auditoria.
- Funções Admin repetem validações: Firestore Rules não as protegem. Endpoints de tarefas têm identidade de serviço; endpoints do app exigem Authentication, autorização e proteção contra abuso.

## Convites
- Seis caracteres ASCII alfanuméricos, sem diferenciação de caixa; espaços externos são removidos. QR representa o mesmo convite, não um UID que conceda acesso direto.
- Código gerado no backend com aleatoriedade criptográfica e unicidade verificada atomicamente; validade curta (padrão técnico de 10 minutos), uso único e revogação.
- Resgate autentica cuidador, valida perfil e convite, cria um único vínculo e consome o convite em transação. Repetição não cria vínculo duplicado.
- Consultas anônimas/listagens de convites proibidas. Limitação de tentativas combina usuário, instalação e sinais de abuso; App Check não substitui autorização.
- `InvitationPolicy` desta etapa valida formato/expiração. Não implementa resgate seguro nem rate limiting; isso pertence à etapa 3.

## Tratamentos e ocorrências
- Horários recorrentes `HH:mm`, dias de uso, início/fim, fuso IANA, unidade/consumo por dose e versão do tratamento.
- Materialização no backend em janela renovável; consulta futura permanece armazenada mesmo fora do limite de Tasks.
- Identidade de ocorrência determinística baseada em idoso, tratamento e instante UTC. Edição cancela/recria apenas ocorrências futuras afetadas; não reescrever histórico.
- `scheduledAt`, `snoozedUntil` e `confirmedAt` na política são instantes UTC. Conversão de horário de parede pertence ao agendador com fuso IANA, incluindo testes de transições de fuso/horário de verão.
- Cancelamento é marcador separado para preservar os cinco status originais: pendente, tomado, adiado, ignorado e atrasado.
- Tomado: terminal e repetível sem alterar primeira confirmação. Ignorado: terminal, dose não tomada, com autoria/motivo. Atrasado pode receber confirmação tardia; alerta atual é resolvido sem apagar histórico.
- Correções posteriores a estados terminais exigem operação explícita, autorizada e auditada; não sobrescrever silenciosamente.

## Adiamento e atraso
- Cada ação válida de adiamento agenda lembrete para instante da ação +15 minutos; máximo de dois adiamentos por ocorrência.
- Não adiar antes do horário previsto, dose tomada/ignorada/cancelada nem além do limite.
- Prazo efetivo: `max(horario_previsto + 30min, adiado_ate + 15min)`.
- Exemplo aprovado: dose 08h; adiamento às 08h20 → lembrete 08h35, atraso a partir de 08h50.
- Tarefas carregam versão da ocorrência. Versão antiga não altera dados; versão atual antes do prazo aguarda/reagenda. Tomada, ignorada, cancelada ou já atrasada não é marcada novamente.
- Adiamento após alerta não apaga a condição já comunicada.
- Nuvem não sabe de ações ainda offline. Mensagem descreve confirmação não recebida, não afirma que a pessoa deixou de tomar.
- Horário da fila não é SLA de execução pontual. Persistir intenção de agendamento/envio, processar com idempotência e reconciliar falhas entre transação e serviço externo.

## Confirmação, offline e estoque
- Ações locais persistentes têm identidade única, usuário/dose de origem e estado local/sincronizado/processado/rejeitado. Não confundir chegada ao Firestore com conclusão do processamento backend.
- Interface deve reagir à persistência local sem aguardar resposta de callable offline. Reabertura e retorno da conexão serão testados na etapa 4.
- Servidor valida acesso vigente e aplica dose + movimentação + marcador de consumo em transação. Duas sessões, duas operações e retries devem gerar uma só baixa por dose.
- Horário declarado pelo aparelho e horário recebido no servidor são distintos; o relógio do cliente não concede privilégios nem muda a auditoria retroativamente.
- Estoque separa unidade de quantidade de dosagem clínica. Representação canônica com escala explícita para evitar deriva de frações; exibir na unidade cadastrada.
- Se a quantidade disponível for insuficiente, registrar tomada e divergência de estoque. Não bloquear informação clínica nem esconder falta em saldo negativo silencioso.
- Reposição e ajuste são movimentos auditados. Alerta de estoque baixo persiste por episódio, evitando spam; reposição resolve quando ultrapassa o mínimo.
- Revogação bloqueia novas autorizações e envios. Operações offline rejeitadas precisam de indicação clara e reconciliação; não descartar confirmação silenciosamente.
- Cache já entregue não pode ser considerado apagado remotamente. Planejar limpeza/segregação local e tratamento de ações pendentes no logout sem perder registros.

## Consultas e jejum
- Data/hora absoluta + fuso, descrição, local, especialidade e instruções cadastradas.
- Avisos de 24h e 2h; ao cadastrar perto da data, não disparar uma série de avisos retroativos.
- Jejum: início e instruções informados pelo responsável; não inferir regras clínicas por processamento de texto. Avisos na noite anterior/manhã são configuráveis e sempre anteriores ao exame.
- Mudança de horário, cancelamento ou fuso cancela os avisos obsoletos; versões protegem tarefas antigas.

## Notificações, voz e SOS
- Lembrete local previamente agendado funciona sem internet dentro do horizonte instalado; o app informa esse horizonte. Não prometer renovação indefinida no iOS fechado.
- Android: permissões separadas para notificação, precisão e tela cheia. Alternativa aproximada é identificada na UI, não rotulada como exata.
- TTS no app/fluxo de alarme e voz pt-BR instalada. Não supor callback Dart no disparo em background; estudar áudio pré-gerado e integração nativa conforme prova de plataforma.
- Som e TTS respeitam leitor de tela, interrupções e chamada. Não ampliar volume do sistema automaticamente.
- iOS: notificações padrão; prova AlarmKit 26+ depende de Mac/iPhone. Não declarar equivalência ao Android nem concessão de Critical Alerts.
- SOS usa contato principal real e previamente configurado. Android pede CALL_PHONE quando necessário ou usa discador; iOS preserva confirmação do sistema. Abrir telefonia não comprova conexão da chamada.
- FCM avisa sobre alerta persistido; não é mecanismo garantido de emergência. Por padrão, conteúdo de tela bloqueada não expõe saúde/nome completo.

## Acessibilidade e adesão
- Alvos >=56 pixels lógicos, fonte base >=20, escala do SO sem limite artificial, cores com contraste e semântica explícita sem perder ação de toque.
- Ações/navegação visíveis; paginação acessível por botões. Leitor de tela deve alcançar todo conteúdo. Nenhuma funcionalidade depende de swipe/gesto complexo.
- Adesão do período usa doses elegíveis e exclui canceladas; discrimina pontual, tardia, ignorada e pendente. Pendência de sincronização aparece separadamente.

## Isolamento do diagnóstico
`probes/platform_probe` não usa dados de paciente, credenciais ou projeto Firebase. O namespace `local.cuidarbem.cuidarbem_platform_probe` é exclusivo do diagnóstico local, não um applicationId de publicação.
`packages/cuidarbem_domain` é código reutilizável real, sem integrações simuladas. Fakes só estão em `test/`.
