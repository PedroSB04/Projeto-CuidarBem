# Etapa 7 — consultas, exames e jejum

Autorização em 01/12/2026. Manter arquitetura original/backend local; alternativas Spark não aprovadas. Não iniciar etapa 8. Preservar prompt, dados manuais e arquivos privados; sem deploy/faturamento/publicação.

1. Backend modular: salvar/cancelar compromisso em `consultas_exames`, validação Auth/vínculo/campos, idempotência, versão e auditoria. Regras permitem somente leituras autorizadas; mutações continuam no servidor.
2. Modelo e política temporal: UTC + fuso IANA, horário civil coerente, instruções/início de jejum fornecidos explicitamente; nunca inferir aconselhamento. Avisos 24h/2h, noite/manhã configuráveis e início do jejum, sempre antes do exame. Sem avisos retroativos.
3. Agenda com lista de próximos/histórico, formulário com seletores, edição/cancelamento confirmados; cache criptografado por conta, indicação de desatualização e remoção após recusa de autorização. Edição depende de resposta do servidor, sem simular salvamento offline.
4. Agendamento nativo genérico/privado no Android do idoso e rota de abertura. Registro durável de tokens, cancelamento de avisos obsoletos, IDs separados das doses, permissões e alternativa aproximada. Alterações remotas só afetam aparelho após sincronização.
5. Executar análise, unitários/widgets, testes backend/regras/HTTP com servidores isolados. Testar CT-09/10 por política e transporte; aprovação de disparo físico depende de teste real. Compilar APK e instalar se aparelho autorizado disponível.
6. Atualizar guias, decisões, rastreabilidade/progresso, conferir integridade do prompt, revisar Git e commitar somente a unidade validada. Registrar pendências físicas/iOS/nuvem sem homologação implícita.
