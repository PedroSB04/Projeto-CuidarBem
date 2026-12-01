# Etapa 6 — execução autorizada em 30/11/2026

1. Persistir intenções de agendamento nas transações clínicas. Consumidor real via Tasks, IDs determinísticos por versão e prazo; tarefa revalida dose e prazo antes da transição. Testar duplicidade, concorrência, versões antigas e terminais.
2. Criar alertas de atraso e episódios de estoque com outbox persistente. Revalidar fonte, vínculo e instalação no envio; lease e resultados por entrega, sem promessa de push exatamente uma vez. Testar falhas entre efeito externo e gravação, tokens inválidos e revogação.
3. Renovar janela por rotina de reconciliação paginada e Scheduler, preservando histórico e recuperando trabalho perdido. Serviços locais isolados para testes; rotina local explícita não equivale ao Scheduler em nuvem.
4. Registro/rotação/remoção de tokens privados no backend, SDK FCM real no app, autorização explícita de notificações, limpeza no logout e proteção contra troca de conta. Modo demo não busca tokens nem envia mensagens externas.
5. Painel acessível com atrasos, estoque e adesão com denominador/período explícitos; dados reais autorizados, falhas e ausência de dados visíveis. Testar regras e widgets.
6. Executar sintaxe/unitários/backend/regras, análise/testes Flutter e build Android; integração local de Tasks quando suportada. Registrar separadamente FCM/APNs/IAM/Cloud Scheduler e iOS não executados. Documentar configurações externas sem ativar serviços, fazer deploy ou inventar credenciais.
7. Registrar progresso, conferir integridade do prompt/segredos e commit da unidade validada. Não iniciar etapa 7 sem autorização.
