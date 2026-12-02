# Entrega acadêmica — CuidarBem

Disciplina: CSI991 — Projeto Integrador II, Sistemas de Informação, UFOP. Trabalho em dupla, extensionista, comunitário e sem fins lucrativos. Desenvolvimento/apresentação: 04/12/2026. Nomes e matrículas serão fornecidos pelos autores, não inferidos de contas GitHub.

Referência lida: `T01 Trabalho 1 (1).pdf`, três páginas, fornecido pelo usuário. Desenvolvimento/testes: 40%, sendo funcionamento/requisitos priorizados 60%, código/testes 20% e usabilidade 20% dentro dessa etapa. Implantação/apresentação: 30%; vídeo de até três minutos com impacto, limitações e próximos passos. O enunciado não exige lojas, iOS ou hospedagem paga. Aceitação da demonstração local como implantação deve ser confirmada pelos autores com o professor.

## Critérios da entrega

Protótipo Android/APK, arquitetura iOS preservada quando possível como evolução futura. Decisão final em 01/12/2026: manter arquitetura original/backend local. Alternativas Spark não aprovadas; sincronização pela internet e nuvem ficam como próximos passos. Etapa 9 autorizada e em fechamento: interface, organização, build e guias atuais em `docs/README.md`. Não declarar todos os requisitos cumpridos.

| Entregável solicitado | Evidência atual / trabalho restante |
| --- | --- |
| 1. Repositório organizado | Diagnóstico redundante removido; fontes/testes e guias atuais organizados. Etapa 9 ainda sem push automático |
| 2. README reproduzível | README reestruturado e INSTALACAO com USB/AVD, build e persistência; instalação limpa externa não ensaiada |
| 3. Protótipo Android | Release da etapa 9 compilado/instalado; roteiro conectado/manual do release aguarda backend. TalkBack confirmado na etapa 8 |
| 4. APK instalável | Release acadêmico ARM64/x86_64, assinatura/instalação/hash conferidos em 02/12; checksum em RELATORIO_ENTREGA. AVD e distribuição externa pendentes |
| 5. Arquitetura/integrações | ARQUITETURA com camadas, dados e diagrama conceitual; conferir com material acadêmico já submetido pelos autores |
| 6. Relatório de testes | RELATORIO_ENTREGA registra 26 domínio, 91 Flutter, 13 Node e 41 cenários locais aprovados; testes físicos/externos restantes explícitos |
| 7. Rastreabilidade | `RASTREABILIDADE_ACADEMICA.md` relaciona requisitos, evidências e lacunas; atualizar nas próximas etapas |
| 8. Implantação | `IMPLANTACAO_ACADEMICA.md`, plano local atualizado com passos, papéis, critérios, riscos e recuperação; não equivale a execução externa concluída |
| 9. Demonstração | `DEMONSTRACAO.md`, roteiro e checklist; ensaio final e tempos reais pendentes |
| 10. Limitações/trabalhos futuros | `LIMITACOES.md`; atualizar após testes finais |
| 11. Subsídios do pitch | Estrutura abaixo; gravação e evidências comunitárias não realizadas por esta revisão |

Escopo, requisitos/casos de uso, arquitetura e modelo de dados devem ser comparados com o material já submetido pelos autores, ainda não fornecido para esta conferência. Não presumir que documentação técnica substitui automaticamente os documentos acadêmicos exigidos.

## Roteiro inicial de demonstração e pitch (a ensaiar)

| Tempo alvo | Conteúdo |
| --- | --- |
| 0:00–0:25 | Problema de organização de rotinas e apoio entre idosos/cuidadores; contribuição esperada, sem alegação de impacto medido |
| 0:25–0:45 | Mostrar perfis e vínculo com contas fictícias previamente preparadas |
| 0:45–1:20 | Tratamento, estoque e dose; destacar quantidades, horários e estado de sincronização |
| 1:20–1:50 | Lembrete, voz e confirmação; se usar gravação anterior, identificar o trecho e o ambiente |
| 1:50–2:15 | Painel do cuidador; mostrar segundo aparelho apenas se efetivamente testado, sem confundir sessões com dois celulares |
| 2:15–2:35 | Agenda e contato SOS; demonstrar sinal pelo botão “Ouvir sinal local — sem ligação”, sem discar números fictícios ou alegar telefonia validada |
| 2:35–3:00 | Testes reais, limitações (modo de backend, push, iOS), contribuição esperada e próximos passos |

Preparar dados fictícios e estados antes da gravação; não alterar relógio/política de atraso para apresentar fixture como espera real. Não é necessário exibir todas as telas. Vídeo não substitui instruções reproduzíveis nem relatório. Autores também devem atender à avaliação/feedback dos vídeos dos colegas exigida pelo PDF.

## Ordem de trabalho

1. Manter o modo local escolhido em 01/12/2026; documentar também emulador Android externo do avaliador, APK compatível e serviços locais. Não instalar AVD nesta máquina.
2. Etapas 7/8 implementadas: consultas, exames, jejum, SOS e acessibilidade Android; registrar limitações das provas físicas pendentes.
3. Etapa 9: corrigir falhas, ensaiar CTs possíveis e dois aparelhos, congelar versão e gerar APK.
4. Consolidar README, arquitetura/modelagem, rastreabilidade e implantação; ensaiar instalação, registrar limitações, preparar pitch e revisar Git antes da entrega.

Validação comunitária: pendente de evidência fornecida/obtida pelos autores com consentimento. Não afirmar entrevistas ou uso assistencial. Protótipo acadêmico não homologado para saúde, medicamentos ou emergências.
