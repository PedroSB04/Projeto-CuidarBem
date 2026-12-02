# Rastreabilidade acadêmica — posição em 01/12/2026

Etapa 9: textos de interface e documentação de entrega revisados, diagnóstico redundante removido. Aprovados 26 testes de domínio, 91 Flutter na última execução, 13 Node e 41 cenários locais backend/regras/HTTP/Tasks. Artefato e limitações de instalação em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md). Não reclassificar provas físicas anteriores como repetidas no release; as lacunas abaixo permanecem até observação correspondente.

Atualização em 01/12/2026: etapa 8 implementada; relatório em [RELATORIO_ETAPA8.md](RELATORIO_ETAPA8.md). Plano original/backend local escolhido; Spark e internet entre aparelhos permanecem evolução futura.

Consolidação dos resultados efetivamente executados em cada etapa, com novas verificações na etapa 8 indicadas abaixo. CTs correspondem à especificação original, preservada em `prompt.md`. Evidência parcial não é aprovação integral do cenário ou do ambiente Spark.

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
| Fonte ampliada / CT-11 | Títulos roláveis, Voltar e alvos grandes sem limitar escala | Etapa 8: widgets nas escalas 1/4, guidelines de toque/rótulos e contraste numérico do botão SOS | Fonte máxima do SO em todas as telas e contraste raster completo pendentes |
| Leitores de tela / CT-12 | Semântica contextual SOS/doses/rolagem e revisão comum | Etapa 8: widgets; usuário confirmou “Tudo certo” após roteiro de navegação/rótulos com TalkBack no APK normal | Relato manual limitado ao roteiro; cobertura exaustiva, VoiceOver e outros aparelhos pendentes |
| SOS / CT-13 | Contato protegido, cache, telefonia/sinal Android e permissões explícitas | Etapa 8: backend/regras/HTTP, widgets e três provas nativas sem chamada; validação antes do intent, sinal aceito e SQLCipher reaberto | Ligação real/atendimento e audibilidade percebida não testados; iOS futuro; CT completo não aprovado |
| Segurança | Regras restritivas e autorização backend | Etapa 6: testes negativos/revogação/concorrência | Nova arquitetura exige novas regras/testes; sem produção homologada |
| APK | Release acadêmico ARM64/x86_64, assinatura local | Etapa 9: build, assinatura, instalação no Samsung API 33, abertura e hash coincidente no celular | Roteiro conectado/manual do release, AVD externo e instalação limpa pendentes |
| iOS | Estrutura Flutter preservada | Nenhum build iOS aprovado | Evolução futura, não critério de conclusão Android |

Etapa 8: análise Flutter sem apontamentos, 90 testes Flutter, 13 unitários Node, 41 cenários locais de integração/regras/HTTP/Tasks e três provas nativas sem ligação aprovados. Contagens são de suítes diferentes e não significam quantidade de requisitos integralmente atendidos. TalkBack: aprovação relatada pelo usuário para o roteiro manual após instalação, sem telefonia. Detalhes: `RELATORIO_ETAPA8.md` e `PROGRESSO.md`; histórico de diagnóstico: `MATRIZ_TESTES.md`.
