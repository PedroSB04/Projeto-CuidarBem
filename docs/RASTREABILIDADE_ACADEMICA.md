# Rastreabilidade acadêmica — posição em 01/12/2026

Atualização em 01/12/2026: etapa 7 implementada; relatório em [RELATORIO_ETAPA7.md](RELATORIO_ETAPA7.md). Plano original/backend local escolhido; Spark e internet entre aparelhos permanecem evolução futura.

Consolidação documental dos resultados registrados; nenhuma suíte foi executada novamente nesta revisão. CTs correspondem à especificação original, preservada em `prompt.md`. Evidência parcial não é aprovação integral do cenário ou do ambiente Spark.

| Requisito / cenário | Implementação | Evidência registrada | Lacuna atual |
| --- | --- | --- | --- |
| Perfis / CT-01 | Auth, perfil e roteamento, etapa 3 | `RELATORIO_ETAPA3.md`: fluxo Android local | Revalidar Auth real e novo transporte |
| Vínculos / CT-02 | Convite curto, uso único, limite e revogação | Relatório etapa 3, regras e integração | QR óptico completo e ambiente Spark |
| N:M / CT-03 | Acesso por vínculo e streams Firestore | Etapa 4: duas sessões no mesmo aparelho | Dois Androids independentes pela internet não testados |
| Alarme / CT-04 | Agendamento Android, permissões e alternativa | `RELATORIO_ETAPA5.md`; diagnóstico histórico separado | Tela bloqueada, reinício, Doze e parada forçada no app final não homologados integralmente |
| Dose/estoque / CT-05 | Transação backend, opId e fila criptografada | Etapa 4: integração e idempotência; etapa 6: regressões | Novo transporte deve preservar atomicidade/replay |
| Adiamento / CT-06 | Até dois, prazo/versionamento | Etapa 5: política e integração | Espera física completa e condições do SO pendentes |
| Atraso/push / CT-07 | Tasks/outbox/reconciliação e painel | Etapa 6: transporte Tasks local e alertas persistidos | FCM real/IAM/Scheduler não validados; alternativa Spark não implementada |
| Offline / CT-08 | SQLCipher por conta, fila e sincronização | Etapa 4: persistência/reabertura e transporte indisponível | Reinício de processo/SO, modo avião físico e internet multiaparelho pendentes |
| Consultas / CT-09 | Agenda, edição/cancelamento, cache e plano 24h/2h | Etapa 7: políticas, widgets, regras, HTTP e agendamento nativo Android | Ensaio manual completo, clique em aviso e condições físicas restantes pendentes; sem espera real de 24h/2h |
| Exames/jejum / CT-10 | Instruções/início explícitos, avisos anteriores ao exame | Etapa 7: validação, política temporal, integração e transporte nativo em intervalo curto | Noite/manhã físicas, background/bloqueio e iOS não homologados |
| Fonte ampliada / CT-11 | Componentes acessíveis e revisão de interface | Testes widgets com escala alta nas revisões | Conferência completa no aparelho pendente |
| Leitores de tela / CT-12 | Semântica existente; etapa 8 final | Widgets não equivalem a TalkBack | TalkBack final pendente; VoiceOver futuro |
| SOS / CT-13 | Ponte diagnóstica; integração final etapa 8 | Diagnóstico sem discagem automatizada | Fluxo final/permissões/telefonia pendentes |
| Segurança | Regras restritivas e autorização backend | Etapa 6: testes negativos/revogação/concorrência | Nova arquitetura exige novas regras/testes; sem produção homologada |
| APK | Flutter Android ARM64 debug | Etapa 6: build, instalação e abertura aprovados | APK final e instalação limpa a ensaiar |
| iOS | Estrutura Flutter preservada | Nenhum build iOS aprovado | Evolução futura, não critério de conclusão Android |

Etapa 7: análise Flutter sem apontamentos, 76 testes Flutter, 12 unitários Node, 29 cenários locais de integração/regras/HTTP/Tasks e uma prova nativa de agenda aprovados. Contagens são de suítes diferentes e não significam quantidade de requisitos integralmente atendidos. Detalhes: `RELATORIO_ETAPA7.md` e `PROGRESSO.md`; histórico de diagnóstico: `MATRIZ_TESTES.md`.
