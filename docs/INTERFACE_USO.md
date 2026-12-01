# Organização da interface — 30/11/2026

Atualização: a revisão completa dos fluxos substitui a navegação descrita inicialmente abaixo. Consulte [REVISAO_USABILIDADE.md](REVISAO_USABILIDADE.md) para os caminhos atuais de estoque, confirmação de dose, conta e sincronização.

Revisão autorizada após registrar a versão anterior no GitHub (`bef6f48`). Não inicia a etapa 6.

## Tela inicial

- Idoso: **Meus tratamentos e doses** continua como entrada principal. **Meus cuidadores**, **Adicionar pessoa** e **Minha conta e sincronização** separam as outras tarefas.
- Cuidador: **Pessoas que acompanho** apresenta vínculos e acesso aos tratamentos. **Adicionar pessoa** reúne código e scanner QR. **Minha conta e sincronização** permite revisar ações do aparelho e sair, com as proteções de pendências existentes.
- Convites, expiração, revogação e recuperação de erros permanecem funcionando pelos serviços existentes. Não há dados clínicos simulados na interface.

## Medicamentos

**Doses pendentes** reúne ocorrências ainda não finalizadas. **Histórico de doses** reúne tomadas e doses ignoradas. A paginação permanece disponível. **Tratamentos e estoque** concentra cadastro, edição, arquivamento e movimentação. Idosos mantêm acesso de leitura; gerenciamento continua exclusivo dos cuidadores autorizados.

**Configurar lembretes** concentra as permissões e opções de notificação para o idoso. O cuidador tem **Informações de atualização**. Mensagens de pendências, rejeições e falhas continuam visíveis em todas as seções. A troca de seção não envia uma confirmação nem altera estoque.

## Cadastro de tratamento

- Datas são escolhidas no calendário e apresentadas como dia/mês/ano. O servidor continua recebendo AAAA-MM-DD; o fim é opcional.
- Dias da semana são selecionados pelo nome. Horários usam seletor em 24 horas, com até seis horários distintos, removíveis por botão. Nenhum horário clínico é inferido.
- Região/fuso permanece visível e editável. Novos cadastros sugerem explicitamente `America/Sao_Paulo`; o responsável deve conferir a região antes de salvar. Tratamentos existentes preservam o próprio fuso.
- Quantidade por dose, unidade e estoque continuam separados da dosagem clínica. Edições preservam a versão e a unidade conforme o contrato atual.

## Verificação no aparelho

Com servidores locais ativos e celular USB autorizado, execute na raiz:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Run-LocalAndroid.ps1 -DeviceId ID_DO_CELULAR
```

Confira o fluxo de adicionar pessoa, abrir tratamentos, cadastrar datas/horários, consultar estoque e revisar pendências. Repita com fonte máxima do Android e TalkBack. Testes de widgets não substituem essa avaliação física. iOS ainda exige Mac/iPhone; não há alteração de backend ou implantação nesta revisão. Agenda, painel de adesão, SOS final e notificações remotas permanecem nas etapas previstas.
