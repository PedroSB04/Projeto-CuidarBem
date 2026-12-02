# Arquitetura e integrações

## Componentes

Flutter mantém apresentação em `lib/views`, estado/casos de uso em `lib/application`, modelos em `lib/models` e adaptadores em `lib/services`. Cubits recebem repositórios, relógio e interfaces de plataforma para permitir testes de política sem serviços externos. O pacote `packages/cuidarbem_domain` reúne políticas independentes. Kotlin integra alarmes, foco de áudio e SOS; iOS permanece evolução futura.

Auth autentica, Functions autoriza e executa mutações, Firestore guarda estado e protege leituras por regras. O cliente não recebe Admin SDK, chaves privadas nem acesso administrativo. Um vínculo visual não concede autorização: servidor e regras consultam o par determinístico idoso/cuidador.

## Dados principais

| Caminho / componente | Responsabilidade |
| --- | --- |
| `usuarios/{uid}` | Perfil único e identidade do participante |
| `vinculos/{idoso}~{cuidador}` | Associação N:M, estado e revogação |
| `idosos/{uid}/medicamentos` | Tratamentos, consumo por dose e estoque |
| `idosos/{uid}/registros_doses` | Ocorrências, prazo/versionamento e estado |
| `idosos/{uid}/movimentos_estoque` | Movimentos e autoria |
| `idosos/{uid}/alertas_doses`, `alertas_estoque` | Alertas persistidos e resolução |
| `idosos/{uid}/consultas_exames` | Agenda, preparo e cancelamento preservado |
| `idosos/{uid}/configuracoes/emergencia` | Contato SOS principal protegido |
| `idosos/{uid}/auditoria` | Histórico clínico autorizado |
| Coleções privadas `_...` | Convites, recibos de operação, limites, dispositivos/outbox e processamento; acesso do cliente negado |
| SQLCipher por conta | Cache e fila durável; chave no armazenamento seguro Android |

```mermaid
erDiagram
    USUARIO ||--o{ VINCULO : participa
    IDOSO ||--o{ VINCULO : recebe_acompanhamento
    CUIDADOR ||--o{ VINCULO : acompanha
    IDOSO ||--o{ MEDICAMENTO : possui
    MEDICAMENTO ||--o{ DOSE : origina
    MEDICAMENTO ||--o{ MOVIMENTO : registra
    IDOSO ||--o{ COMPROMISSO : agenda
    IDOSO ||--o| CONTATO_SOS : configura
```

Diagrama conceitual: Idoso/Cuidador são papéis do perfil, não coleções adicionais. Campos e contratos detalhados em [CONTRATO_FUNCIONAL.md](CONTRATO_FUNCIONAL.md), regras e serviços de `functions/src`. Estruturas históricas canceladas não são apagadas por edição.

## Fluxo de dose e estoque

1. Usuário confirma ação com contexto e autoria. Aplicativo persiste intenção local com identificador antes do envio.
2. Estado pendente permanece visível; reconexão permite retry sem fingir confirmação remota.
3. Function revalida usuário, vínculo, origem e dose. Transação altera dose/estoque, guarda recibo e intenções de efeitos derivados.
4. Replay reconhece operação recebida, concorrência não duplica consumo e operação recusada exige revisão explícita.
5. Tasks verificam versão/prazo atuais; outbox e reconciliação recuperam falhas parciais. Push externo não tem garantia de exatamente uma entrega.

Horários civis usam fuso IANA; instantes persistidos usam UTC. Ignorar não equivale a tomar. Falta de estoque não impede registrar tomada: registra divergência. Jejum é informação explícita, sem inferência de aconselhamento.

## Ambiente da entrega

Todos os serviços de dados são locais, com `USE_FIREBASE_EMULATORS=true`, instância demo oficial e endpoints loopback encaminhados por ADB. Firestore nativo não persiste cache compartilhado; o cache clínico é segregado pela aplicação. A rotina local não equivale à implantação de Scheduler/IAM/FCM.

Configuração de nuvem existente é preservada para evolução, mas não basta substituir o endpoint: exige projeto, segurança, permissões e testes próprios. Nenhum faturamento/deploy foi autorizado. Referências técnicas e decisões em [DECISOES_TECNICAS.md](DECISOES_TECNICAS.md).
