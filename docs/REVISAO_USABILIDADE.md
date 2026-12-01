# Revisão completa de usabilidade — 30/11/2026

Autorizada pelo usuário antes de prosseguir com o desenvolvimento da etapa 6. Aplicada às telas existentes; não antecipa agenda, SOS final, adesão ou push ainda não implementados. Backend, regras, contratos e políticas clínicas preservados.

## Padrões adotados

Barra inferior com destinos fixos para dimensões/fontes compatíveis; alternativa por botões visíveis e roláveis em tela estreita/fonte ampliada. Cartões separam pessoas, medicamentos e doses. Cada tarefa tem um caminho específico, ação principal e cancelamento explícito. Informações clínicas e estado de sincronização não são inferidos da cor nem de um aviso transitório.

Referências consultadas: [familiaridade, consistência e retorno de estado — Apple HIG](https://developer.apple.com/design/human-interface-guidelines/design-principles), [seletores, rótulos e validação da entrada — Apple HIG](https://developer.apple.com/design/human-interface-guidelines/entering-data). Os componentes usados são os componentes Material disponíveis no SDK fixado; a adaptação para fonte ampliada é uma decisão do projeto, mantendo rótulos, escala e navegação por botões.

## Caminhos atuais

### Início e pessoas

- Barra **Início / Adicionar / Conta**. Em fonte ampliada, os mesmos destinos aparecem por botões com rótulos completos no conteúdo rolável.
- Idoso abre **Meus tratamentos e doses**. Cuidador abre o cartão da pessoa vinculada.
- **Adicionar** concentra convite do idoso, código do cuidador e scanner. Código precisa ter seis letras/números. Ler QR preenche o código; o usuário confirma a vinculação.
- **Conta** reúne nome, perfil, **Sincronização e registros** e saída. Convites temporários, revogação e proteções de logout continuam nos serviços existentes.

### Estoque

1. Abra o acompanhamento e a área **Remédios / Medicamentos**.
2. No cartão do medicamento, escolha **Adicionar ou retirar estoque**.
3. Escolha **Adicionar unidades** ou **Retirar unidades**. Digite quantidade positiva e motivo; não precisa digitar um número negativo.
4. **Revisar alteração** apresenta medicamento, operação, motivo e saldo previsto. **Corrigir informações** preserva o preenchimento.
5. **Confirmar alteração** retorna a intenção ao fluxo existente, que persiste a operação e sincroniza. O saldo previsto usa o último saldo exibido; não garante o saldo final se outro cuidador agir simultaneamente.

Zero, quantidade negativa e retirada acima do saldo exibido são recusados antes do envio. O servidor continua validando o saldo de forma transacional. **Cancelar sem alterar** não cria operação. Confirmar rapidamente duas vezes é protegido no controle; a idempotência do servidor permanece.

### Doses

1. **Doses** mostra cartões com medicamento, dosagem, data/hora formatadas e estado. **Ver dose** abre os detalhes.
2. Idoso usa **JÁ TOMEI** ou **Não tomei esta dose**. Cuidador usa **Confirmar que tomou** ou **Registrar que não tomou**.
3. A tela de confirmação identifica medicamento, dose e horário; só confirmar tomada depois de a dose ter sido tomada. O cuidador informa como confirmou; dose não tomada sempre exige motivo. **Cancelar sem registrar** preserva o estado.
4. Após confirmar, o caso de uso grava antes do envio. A interface distingue **salvo no celular / aguardando envio**, **recebido / atualizando**, **tomada confirmada** e **registro não aceito**. Não é necessário confirmar novamente um registro pendente.

**LEMBRAR EM 15 MINUTOS** continua disponível conforme a política aprovada, sem passar pela confirmação de tomada. Limite de dois adiamentos preservado. **Histórico** mostra as doses finalizadas. Voz, parada de áudio, preferência de leitura e teste de sinal continuam acessíveis na tela da dose; não há fala clínica automática em background.

### Cadastro, conta e sincronização

- Cadastro organizado em **Medicamento**, **Quantidades e estoque**, **Horários e período**. Rótulos permanentes e exemplos separam a dosagem clínica da quantidade consumida. Erros de campos obrigatórios/quantidades aparecem junto ao campo e impedem o envio.
- Calendário, dias nomeados e seletor 24h preservados. **Região dos horários** oferece regiões com nomes conhecidos e entrada IANA para outra região. Selecionar uma região não muda silenciosamente tratamentos existentes.
- Login tem mostrar/ocultar senha, teclado de e-mail e explicação dos perfis. Scanner mantém alternativa de digitação quando a câmera não estiver disponível.
- Sincronização mostra o contexto disponível no cache privado (medicamento e horário ou quantidade), estado legível e revisão explícita de registros recusados. Revisar não confirma dose nem altera estoque.
- Botões de rolagem fecham o teclado antes de mover o conteúdo; rolagem por gesto também pode fechá-lo, sem tornar o gesto obrigatório. Nenhum campo é apagado ao navegar para revisar/corrigir uma tarefa.

## Testes e limites

Validação final: análise Flutter sem apontamentos e **59 testes aprovados**. APK debug ARM64 compilado e instalado por USB com `Success`; comando de abertura concluído. SHA-256 `6497FED0F615588AFE4C3913DFA2FEF794E692CB0D499C43E08D01B5D7675212` (175.569.248 bytes). A versão instalada mantém Firebase local e requer servidor/cabo ativos.

As evidências executadas são registradas em `PROGRESSO.md`. Testes de widgets de estoque/dose cobrem revisão, correção, cancelamento, quantidades inválidas, motivo obrigatório e fontes 1/4. Os testes com serviços reais das etapas anteriores não são automaticamente promovidos a homologação desta interface.

Roteiros de integração de identidade e clínica foram adaptados aos novos destinos/ações. Exigem fixtures, aparelho e servidores de teste; sua análise estática não equivale à execução. Não rodar fixtures contra dados reais. Não confundir a instalação e abertura do APK com um ensaio completo de todos os fluxos no dispositivo.

Antes de prosseguir, avaliar manualmente no celular: reposição/retirada de teste, confirmação de dose de teste, cancelamento, revisão de pendências, permissões, texto máximo e TalkBack. iOS permanece dependente de Mac/iPhone.
