# Revisão da interface — 30/11/2026

Autorizada para execução antes da etapa 6, após o envio da versão anterior ao GitHub. Implementados componentes reutilizáveis `SectionNavigation` e `TreatmentScheduleEditor`, integrados às telas reais. Contratos, regras e código do backend não foram modificados.

## Entrega

- Página inicial com tarefas separadas: acompanhamento, adicionar pessoa e conta/sincronização. Código, scanner, convite, expiração, revogação e saída preservados.
- Doses pendentes e histórico em seções próprias, com paginação. Tratamentos e estoque separados dos controles de notificação. Pendências/rejeições permanecem visíveis.
- Cadastro com dias nomeados, seletor de horários 24h e calendário, sem digitar números de dias ou datas ISO. Até seis horários distintos. Campos de dosagem, consumo e estoque preservados; região/fuso explícito e editável.
- Contornos e rótulos permanentes nos campos; navegação por botões, fontes do sistema e alvos mínimos existentes mantidos.
- Não acrescentados controles de funcionalidades futuras: painel de adesão, consultas e SOS final seguem no plano.

## Validação executada

- **Aprovada:** análise Flutter sem apontamentos.
- **Aprovados:** build debug ARM64 em modo Firebase local, instalação USB com `Success` e comando de abertura da atividade principal. APK: `build/app/outputs/flutter-apk/app-debug.apk`, 175.534.974 bytes, SHA-256 `945A21A8914FCBC4AD77EB48A6A833043729437697CA5F85508E2962C07A8AA5`. O aviso conhecido do KGP no flutter_tts permanece; a compilação atual passou.
- **Aprovados:** 43 testes Flutter. Cinco novos cenários cobrem navegação entre seções nos dois perfis, fonte 1 e 4 em viewport 320×640, seleção de dias, remoção de horário, calendário mantendo ISO e remoção do término. O teste de edição existente verifica payload/versão/unidade/quantidade e horários preservados.
- **Falha inicial corrigida:** dois testes tocavam o centro de texto ampliado fora da área visível. Corrigida a interação para tocar a região visível superior do botão após posicioná-lo; ambos passaram na repetição. Isso não equivale à avaliação manual com TalkBack.
- **Não repetidos:** testes Node/Firebase e alarmes nativos, pois os respectivos códigos/contratos não foram alterados. Resultados anteriores são históricos.
- **Pendentes:** avaliação física das novas telas com o usuário, leitores de tela, abertura dos seletores nativos com todas as combinações de escala/teclado e compilação/homologação iOS. Testes de widget não equivalem a ensaio completo de tratamento no celular.

Instruções de navegação e atualização: [INTERFACE_USO.md](INTERFACE_USO.md). O funcionamento do servidor continua local; não houve deploy, faturamento ou publicação. A etapa 6 permanece aguardando autorização após esta revisão.

Limpeza executada após compilar: encerrado worker Gradle local e removidos intermediários regeneráveis e cópia duplicada do APK. Artefato final preservado; 5,23 GiB livres na medição após a limpeza. Nenhuma mudança global ou emulador Android instalado. `prompt.md` preservado com seu hash original; revisão de 273 arquivos versionáveis sem achados nas verificações de valores reais conhecidos/padrões de credenciais.
