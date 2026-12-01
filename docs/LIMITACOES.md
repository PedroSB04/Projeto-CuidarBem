# Limitações e trabalhos futuros

Posição em 30/11/2026; atualizar junto de cada teste/entrega. Não é prontuário nem sistema de saúde homologado, não substitui acompanhamento de medicamentos ou mecanismos reais de emergência. Usar dados fictícios na demonstração acadêmica.

- **Backend atual:** Auth/Firestore/Functions emulados no computador; Android por USB. Sem servidor/conexão, novas operações ficam pendentes conforme o fluxo; confirmação local não é confirmação recebida pelo servidor.
- **Internet/Spark:** alternativas avaliadas e não aprovadas; usuário escolheu manter backend local em 01/12/2026. Internet entre Androids e implantação em nuvem ficam como evolução futura. Nenhuma migração executada.
- **Nuvem gerenciada:** Functions, Tasks e Scheduler reais não implantados; não há faturamento autorizado. Cotas gratuitas não equivalem a disponibilidade ilimitada.
- **Push:** integração e processamento existentes; FCM/APNs reais não homologados. Painel Firestore e notificação local não são comprovação de push remoto.
- **Agendamento:** emulador Tasks instalado pode disparar antes de scheduleTime; handler revalida e reconciliação recupera pendências. No modo local, executar a rotina conforme `ETAPA6_USO.md`; não prometer pontualidade absoluta.
- **Android:** restrições de bateria, permissões, reinício, bloqueio e parada forçada exigem testes próprios. Voz em background e tela cheia não são garantidas. TTS audível foi confirmado em teste anterior, não em todos os cenários/fabricantes.
- **Funcionalidades restantes:** SOS integrado e acessibilidade final na etapa 8. Agenda/consultas/exames/jejum implementados na etapa 7, com pendências de ensaio físico indicadas no relatório. Não confundir ponte de diagnóstico com SOS final concluído.
- **Agenda:** criação/edição exigem backend disponível. Alterações remotas só atualizam lembretes após sincronização do aparelho. Prova nativa usou intervalo curto; não comprovou espera real de 24h/2h/noite/manhã nem todas as condições Android. Jejum é informado, não aconselhamento médico.
- **iOS:** código/plataforma previstos, sem build, assinatura ou teste no iPhone. Evolução futura; precisa de Mac/Xcode e validação própria.
- **Validação:** dois aparelhos Android em redes diferentes, instalação limpa e ensaio final ainda pendentes. Não há entrevistas/impacto comunitário comprovados por esta documentação.
- **Dados:** servidores locais iniciados sem exportação podem perder dados ao encerrar. Fazer backup/exportação conforme guia antes de reiniciar; não exportar dados pessoais para repositório. Política de retenção e operação com dados reais exige definição própria.

Evoluções: concluir funcionalidades Android, configurar/testar Spark segundo arquitetura escolhida, ensaiar acessibilidade com idosos/cuidadores mediante consentimento, ampliar testes de dispositivos e falhas, definir retenção/monitoramento, avaliar infraestrutura permanente e validar iOS. Manter cada limitação até existir evidência que permita removê-la.
