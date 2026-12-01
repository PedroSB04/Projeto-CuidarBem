# Firebase Spark — alternativas para a entrega acadêmica

> Decisão em 01/12/2026: o usuário escolheu manter o plano original/backend local. As opções abaixo não foram aprovadas para implementação. Documento preservado como análise e evolução futura; não é o plano ativo de implantação.

Análise em 30/11/2026. Propostas, não implementações aprovadas. Nenhuma alteração de regras, transporte, credencial ou nuvem foi realizada nesta revisão.

## Estado observado

O cliente chama Functions para criar perfis, emitir/resgatar/revogar vínculos, salvar tratamentos, confirmar doses e movimentar estoque. `firestore.rules` permite leituras autorizadas e nega escritas nessas áreas. Auth/Firestore reais, isoladamente, não tornam esse aplicativo operacional. O transporte local usa Auth/Firestore/Functions emulados, todos em loopback.

Auth por e-mail/senha e Firestore têm uso disponível no Spark, sujeito a limites. FCM é sem custo, mas precisa de remetente confiável para envio automatizado; não há emulador FCM. A implantação das Functions exige Blaze. Nenhuma regra clínica exige a marca Functions: exige execução confiável, autorização e integridade, que precisam de implementação equivalente se o transporte mudar.

## Dependências e equivalências

| Função do aplicativo | Caminho existente | Alternativa gratuita / limite |
| --- | --- | --- |
| Login, verificação, recuperação | Firebase Auth local ou real | Auth Spark real; limites de envio/uso e configuração do titular |
| Leituras e sincronização entre aparelhos | Firestore e regras por vínculo | Firestore Spark real, índices/cotas; vínculo precisa ser criado com segurança |
| Perfis, convite de seis caracteres e limites de tentativas | Callables + transações privadas | Processo confiável fora de Functions; manter uso único, limite e autoria |
| Dose + estoque, adiamento e tratamentos | Callables transacionais/idempotentes | Mesmo serviço de domínio executado por processo confiável; fila cliente continua pendente até confirmação |
| Verificar atraso e renovar janela | Tasks + Scheduler + reconciliação | Varredura paginada em processo local com estado persistido; não executa com PC desligado, pode atrasar |
| Alertas no painel | Firestore + eventos de backend | Persistência pelo processo confiável; aparelhos observam Firestore enquanto conectados |
| Push remoto | Functions remetente + FCM | Remetente confiável local + FCM é opção sem Functions; exige configuração/validação real e PC ativo. Não está implementado neste modo |
| Alarmes, voz, acessibilidade e SOS | Integrações Android locais | Permanecem locais; permissões e restrições Android continuam aplicáveis. SOS final ainda é etapa 8 |

## Opção A — Auth/Firestore Spark + processador no computador (recomendada para avaliação)

Fluxo proposto:

```mermaid
flowchart LR
    A[Android autenticado] -->|pedido com ID estável| F[Firestore Spark: pedidos privados]
    F -->|leitura autenticada de serviço| P[Processador Node no computador]
    P -->|autorização e transação| D[Firestore Spark: dados e resultado]
    D -->|leitura pelas regras de vínculo| B[Androids pela internet]
```

O aplicativo usaria Auth/Firestore reais e enviaria comandos por uma área privada nova. Um processo Node reutilizaria os serviços existentes para executar os comandos, atualizar dados e produzir resultados. O computador faz conexões de saída; não há porta pública, túnel nem emulador exposto. Os celulares podem estar em redes diferentes. Não é uma implementação pronta, nem um deploy de Functions.

Condições de segurança para implementar:

- Regras aceitam apenas criação de pedidos limitados, com UID igual ao autenticado, e-mail verificado, envelope estrito, tamanho limitado e ID estável. Cliente não grava resultado, perfil, vínculo, dose ou estoque diretamente. A autorização clínica deve ser revalidada no momento de executar, inclusive após revogação.
- O processador consulta o estado atual da identidade no Auth real; não confia em perfil, claims, relógio ou autorização fornecidos no payload. Contexto de identidade do backend é construído somente a partir dessas verificações.
- Área de pedidos/resultados isolada por usuário; nunca publicar convites, tokens ou dados clínicos em documentos globais. Retenção precisa ser definida antes de uso de dados reais.
- Credencial de serviço fica apenas no computador, com acesso mínimo e fora do Git/chat/APK; preferir mecanismo de credencial de desenvolvimento sem chave exportada, conforme disponibilidade. Credenciais de emulador não autorizam o projeto real. SDK Admin não é protegido pelas regras do cliente: sua autorização precisa ser verificada no serviço e seus privilégios limitados por IAM.
- Leases, retries, limites, concorrência e idempotência, incluindo resultado perdido e reinício. Rate limit de negócio não impede sozinho esgotamento de cotas por criação abusiva de pedidos; mitigar e testar antes de liberar o ambiente.
- Agenda e reconciliação paginadas, checkpoint persistido, processamento apenas de doses elegíveis e respeito ao fuso. Não prometer pontualidade ou uma única entrega de push.
- Limitar listeners, paginação, varreduras e volume de testes. Atingir cotas Spark pode interromper operações; não há fallback automático para cobrança. Tratar interrupção explicitamente.

Limitações: depende de computador ligado, processo ativo e internet. Sem ele, novas operações aguardam; Auth/leituras permitidas continuam conforme disponibilidade, alarmes já agendados permanecem sujeitos ao Android. O servidor não conhece pedidos ainda restritos ao armazenamento offline do telefone. Dois aparelhos são necessários para comprovar sincronização entre dispositivos. Sem ensaio real, não declarar o modo aprovado.

Mudanças necessárias: transporte cliente de comandos/resultados, worker Node fora do runtime Functions, regras novas específicas e índices, separação de ambientes, credencial externa e novos testes. Funcionalidades e serviços de domínio existentes devem ser preservados. Aceite desta arquitetura ainda pendente.

## Opção B — cliente escreve diretamente no Firestore Spark

Viável para aplicações desenhadas para esse modelo, com regras rigorosas, transações/batches e validação cruzada por `getAfter`. No CuidarBem exigiria redesenhar contratos, idempotência, autorização, auditoria e especialmente o resgate privado de convites curtos com limitação de tentativas. Regras não são jobs nem oferecem processamento agendado; transações cliente não executam offline. Não é troca pontual de permissões. Não recomendada para o prazo e não aprovada; não substituir por `allow write: if request.auth != null`.

## Opção C — continuar o modo local existente

Menor mudança e evidências já existentes; mantém o servidor no PC e Android por USB. Útil como caminho de demonstração/recuperação. Não atende ao novo requisito de comunicação entre aparelhos pela internet. Só pode ser o escopo final com decisão explícita do usuário; não equivale a Firebase Spark configurado.

## Decisão e validação

Recomendação: opção A, se o usuário aceitar manter o PC como processador. Nenhuma redução funcional fica implicitamente aprovada. Se o objetivo for funcionamento completo sem PC ligado, nenhuma das opções acima oferece equivalência pronta e gratuita à infraestrutura gerenciada já prevista; será necessária outra decisão técnica.

Aceite mínimo da opção A: análise/testes anteriores preservados; pedidos forjados/cruzados negados; replay não duplica dose/estoque; concorrência e revogação testadas; reinício recupera pendências; processo parado aparece como pendente, nunca sucesso; Auth/Firestore reais e dois Androids em redes distintas validados; consultas/exames/SOS seguem suas etapas. Não usar túnel público de emuladores como atalho.

Fontes oficiais consultadas em 30/11/2026: [planos](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans), [preços/FCM](https://firebase.google.com/pricing), [implantação de Functions](https://firebase.google.com/docs/functions/get-started), [regras](https://firebase.google.com/docs/firestore/security/rules-conditions), [transações](https://firebase.google.com/docs/firestore/manage-data/transactions). Cotas e condições devem ser conferidas novamente na configuração real; nenhum custo zero ilimitado é prometido.
