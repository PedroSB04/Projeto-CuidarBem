# Decisões técnicas vigentes

Estas decisões aprovadas prevalecem sobre divergências de `prompt.md`, preservado integralmente. Histórico de discussão e documentos por etapa: Git até `c679b0c`. A entrega mantém apenas a documentação consolidada.

| Tema | Decisão |
| --- | --- |
| Escopo de desenvolvimento | Android prioritário; iOS futuro, sem lojas ou homologação assistencial. Prazo 04/12/2026. Dados fictícios, sem alegações de impacto não comprovadas |
| Ambiente | Arquitetura original com backend local. Alternativas Spark/processador/cliente direto foram avaliadas e não adotadas. Não habilitar faturamento, publicar ou fazer deploy sem autorização |
| Aplicativo | Flutter, Cubit/flutter_bloc, separação entre apresentação, aplicação, modelos e repositórios. Políticas independentes no pacote de domínio |
| Segurança | Auth verificado, autorização por identidade/vínculo no servidor e regras; escritas clínicas privilegiadas somente no backend. Sem credencial administrativa no APK |
| Integridade | Dose e estoque transacionais, idempotência por operação/dose, versão otimista, autoria/auditoria e histórico preservado |
| Offline | SQLCipher por conta, chave no armazenamento seguro. Intenção local não equivale a confirmação sincronizada. Revogação só chega ao aparelho após conexão |
| Adiamento | Cada ação soma 15 minutos ao instante da ação, no máximo duas vezes; atraso em max(original +30min, adiado_ate +15min) |
| Estoque | Unidade/consumo separados da descrição clínica. Falta não impede registrar tomada; registrar divergência. Ignorar dose não consome estoque nem equivale a tomar |
| Automação | Tasks versionadas, outbox e reconciliação com retries; sem promessa de push exatamente uma vez. Watch-LocalCare é execução local, sem equivalência a Scheduler/FCM reais |
| Agenda | Instantes UTC e fuso IANA; jejum informado explicitamente. Avisos somente futuros e anteriores ao exame; edição remota exige sincronização para retirar aviso local |
| SOS | Contato principal definido por cuidador vinculado; nome derivado no servidor, versão/opId e revogação atômica. Android solicita chamada com permissão ou discador; sinal respeita áudio/TalkBack. Nenhuma chamada automatizada ou promessa de atendimento |
| Acessibilidade | Fonte base >=20, alvos >=56, escala do SO sem corte artificial, navegação visível e semântica contextual. Provas automatizadas não substituem leitores de tela reais |
| APK | Release de desenvolvimento com assinatura local de desenvolvimento; AOT ARM64/x86_64. HTTP restrito a 127.0.0.1 via ADB; não é configuração de nuvem. Certificado diferente pode impedir atualização |
| Entrega | README como índice. Removidos diagnóstico redundante e documentos por etapa, mantendo testes, evidências úteis e documentação final. Limitações/testes pendentes permanecem explícitos |

Contratos: [CONTRATO_FUNCIONAL.md](CONTRATO_FUNCIONAL.md). Resultados e limitações: [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).
