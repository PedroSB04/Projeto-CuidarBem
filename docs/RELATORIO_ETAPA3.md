# Etapa 3 — entrega e validação, 29/11/2026

Usuário confirmou inicialização Firebase no celular e autorizou contas, perfis e vínculos. Etapa 4 não iniciada. Entrega validada nos serviços locais e Android USB, sem deploy, publicação, cobrança ou alterações globais.

## Implementação
- `lib/application/session_cubit.dart`: estados, comandos concorrentes e descarte de respostas obsoletas.
- `lib/services/auth_service.dart`: Authentication real, cadastro/login, verificação/reenvio, recuperação de senha, atualização de token, perfil via callable e logout.
- `lib/models/usuario_model.dart`, `vinculo_model.dart`, `services/firestore_service.dart`: identidade, consulta de vínculos e operações privilegiadas. Perfil vem do servidor; seleção visual não concede acesso.
- Telas em `views/session_screen.dart`, `idoso/home_idoso_screen.dart`, `idoso/qrcode_idoso_screen.dart`, `cuidador/dashboard_cuidador.dart`, `cuidador/scanner_vinculo_screen.dart` e `links_screen.dart`: conta, perfis, convites digitáveis/QR e revogação confirmada. Nenhum dado clínico simulado como funcionalidade.
- Tema compartilhado e `accessible_scroll_view.dart`: fonte base 20, alvos 56, semântica e botões de rolagem; adaptação ao teclado e fonte ampliada.
- `functions/src/identity.js`, `functions/index.js`, `firestore.rules`: perfil imutável após e-mail verificado; convites criptográficos de uso único/10 minutos; rate limiting; consumo/idempotência/vínculos/revogação transacionais; auditoria privada. Escritas administrativas e coleções privadas negadas ao cliente. Dados clínicos seguem negados até a etapa 4.
- Scripts de validação e execução USB com preflight 401, encaminhamento e remoção de portas. [Guia de dois terminais](ETAPA3_USO.md).

## Resultados efetivamente executados
| Verificação | Resultado final |
| --- | --- |
| `flutter analyze --fatal-infos` | Aprovado, sem apontamentos |
| Formatação lib/test/integration_test/test_driver | 22 arquivos, sem mudanças |
| `flutter test --reporter expanded` | 19 aprovados: 4 unitários e 15 widgets |
| Widgets | Perfis/roteamento em 320×640, escalas 1/4; teclado com fonte 4×, semântica e rolagem por botão; alvos de toque conferidos |
| Node sintaxe / unitários | Aprovados; 3 unitários |
| Firebase local, testes de integração/regras | 8 cenários aprovados na execução final |
| `npm audit` em functions | Zero vulnerabilidades reportadas |
| Android USB, `flutter drive` | 1 cenário completo aprovado; o runner conta também teardown como segundo item |
| Build manual ARM64 | Aprovado; instalação com `adb install -r` retornou Success |
| PowerShell / JSON / Git | Sintaxe conferida, configurações válidas, privados ignorados e prompt original preservado |

No celular Samsung SM-G781B, Android 13/API 33, foram executados: cadastro de duas contas, verificação de e-mail por código emitido no Auth local, criação dos perfis, roteamento Idoso/Cuidador, geração do convite/QR, resgate por digitação, revogação, recuperação/troca de senha, novo login e logout. O cenário de recuperação foi conferido também no artefato executado. Foram usados clientes reais e serviços locais com contas fictícias; não houve chamadas, câmera ou concessão de permissões por shell. Não representa entrega real de e-mail nem homologação em nuvem.

No backend foram exercitados identidade/verificação, campos extras, troca de perfil, leitura de outros perfis, listagem indevida, mutações administrativas, convites privados, expiração inclusiva, substituição, retries, resgate concorrente, limite de falhas, N:M com convites separados, revogação por terceiro, replay e revínculo autorizado com convite novo.

## Falhas e correções
- Lints de blocos/imports e entrada YAML duplicada corrigidos antes da execução final. Nenhuma regra de lint desabilitada.
- Espera/encerramento de stream sob relógio simulado bloquearam testes: diagnosticados com checkpoints temporários, removidos depois; encerramento via `tester.runAsync`. Handle de semântica liberado em `try/finally`, preservando as verificações. Execuções interrompidas ou reprovadas não contam como aprovação.
- REST Auth inicialmente retornou 403 por faltar chave. Teste passou a ler a configuração real já fornecida somente para o endpoint loopback, sem inventar ou exibir chave.
- Primeira tentativa física misturou opções reais com projectId demo e encontrou falha/cold start da Function. Substituída pela API oficial demo do Firebase Core, em instância nomeada, com preflight de endpoints. Firestore exigiu também instância padrão: inspecionado código da biblioteca, ambas foram inicializadas pelo SDK demo e acrescentada guarda contra ambiente divergente. Erro seguro `firebase/no-app` ajudou o diagnóstico sem registrar opções privadas. Bibliotecas em cache não foram alteradas.
- Avisos nativos Firebase Installations/App Check foram observados na investigação. A configuração mista foi removida; APK final local não inclui opções reais. Coleta automática desativada no manifesto debug. Avisos locais não demonstram push ou atestação reais; logs brutos permanecem fora do Git.
- Checagem extra do APK manual abortada porque não confirmou a precondição de primeiro plano, sem inspecionar outras telas. Instalação confirmada; não contar essa tentativa como aprovação adicional de interface.
- Consulta auxiliar do aparelho falhou por quoting PowerShell; repetida diretamente com sucesso, sem mudança no aplicativo.

## APK e recursos locais
APK manual debug local: `build/app/outputs/flutter-apk/app-debug.apk`, 160.744.639 bytes.

SHA-256: `957C68A7799EC0B4D5672D1DC5AA4BDAD7EDDCE0E9AFD38EFF65A9E017B39C32`.

APK de testes substituído pelo manual no aparelho. Para utilizar os fluxos completos, manter serviços locais conforme o guia. Removidos intermediários e cópia duplicada do APK, preservando código, SDKs e este artefato. Gradle do projeto encerrado. Conferidos zero listeners 9099/8080/5001, nenhum encaminhamento USB dessas portas e nenhuma imagem/AVD Android. Última medição: 12.499.349.504 bytes livres no C: (cerca de 12,5 GB).

## Pendências e próximo passo
- QR óptico/câmera e permissão recusada no aparelho, TalkBack/VoiceOver, fonte/teclado máximos do SO real e iOS. Projeto iOS mínimo 15.0 confere com podspecs; não foi compilado no Windows.
- E-mails reais, App Check, regras e Functions na nuvem dependem de configuração/homologação e autorização de implantação. Não foram habilitados serviços pagos. Expiração lógica funciona; retenção/limpeza física de coleções privadas precisa ser homologada antes de dados reais.
- CT-01 e CT-02 digitado aprovados no Android local; leitura óptica ainda pendente. CT-03 clínico e CT-04 a CT-13 completos continuam nas etapas pertinentes. Não aprovar medicamentos, estoque, offline clínico, alarmes finais, FCM ou SOS por estes resultados.
- Próxima etapa 4: tratamentos, doses, fila offline e estoque, mediante autorização.
