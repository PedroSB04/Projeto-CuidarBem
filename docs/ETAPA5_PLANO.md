# Etapa 5 — execução autorizada em 30/11/2026

Prioridade do MVP para apresentação em 04/12: fluxo Android USB com backend local. Funcionamento independente por nuvem é adicional, condicionado à autorização/configuração externa; não ativar serviços pagos ou implantar automaticamente. Preservar demais etapas e funcionalidades.

1. Integrar adiamento transacional/idempotente, com versão, limite de duas ações e prazo `max(original+30min, adiado+15min)`. Persistir intenção offline e manter explícita a ausência de conhecimento da nuvem.
2. Integrar notificações reais por dose, conteúdo genérico na tela bloqueada, som, permissões de notificação/precisão, alternativa aproximada e horizonte instalado. Restaurar pelo SO no boot e reconciliar ao abrir/retomar; cancelar tomadas/ignoradas/canceladas/contas encerradas.
3. Integrar tela de alarme, confirmação offline, adiamento local, TTS pt-BR controlável e acessibilidade. Não disputar áudio com leitor de tela nem falar dados de saúde automaticamente em background/tela bloqueada.
4. Executar unitários, widgets, backend/regras, análise, build e testes Android disponíveis. CT-04/05/06/08: distinguir provas de agendamento, disparo, background/tela bloqueada, ações e restauração. Reinício físico/Doze/parada forçada/iOS exigem evidência própria.
5. Registrar resultados, limites e APK; commit após validação. Etapa 6 requer autorização.

Referências: [alarmes Android](https://developer.android.com/develop/background-work/services/alarms), [permissão de precisão](https://developer.android.com/about/versions/14/changes/schedule-exact-alarms), [notificações Flutter](https://pub.dev/packages/flutter_local_notifications). Consultadas em 30/11/2026; não garantem pontualidade absoluta nem homologação por si só.
