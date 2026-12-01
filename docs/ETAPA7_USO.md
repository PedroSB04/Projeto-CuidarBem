# Uso da etapa 7 — agenda, consultas, exames e jejum

Ambiente: Android físico com backend Firebase local. Não há deploy em nuvem nem migração Spark. Etapa 8 (SOS/acessibilidade final) permanece separada.

## Preparação

1. Ative o ambiente PowerShell pelo procedimento de `ETAPA4_USO.md`; mantenha os serviços locais Auth/Firestore/Functions em execução. Preserve/exporte dados antes de reiniciar servidores, conforme `ETAPA6_USO.md`.
2. As funções locais precisam carregar `saveAppointment` e `cancelAppointment`, e o Firestore precisa usar as regras atualizadas. O CLI acompanha mudanças, mas confirme no terminal. Não abra regras de escrita para contornar falha de acesso.
3. Conecte o Android autorizado e execute `scripts/Connect-LocalAndroid.ps1 -DeviceId ID` com o identificador listado por `flutter devices`. Não conceda permissões pelo shell.
4. Para compilar/executar a versão atual, use `scripts/Run-LocalAndroid.ps1 -DeviceId ID`. O APK de testes instrumentados não é o aplicativo para demonstração manual; reinstale o APK normal depois desses testes.

## Cuidador

1. Entre com a conta verificada e mantenha um vínculo ativo com o idoso de demonstração.
2. Em Início, no cartão da pessoa, toque **Agenda de [nome]** e **Novo compromisso**.
3. Escolha Consulta ou Exame. Preencha descrição/local, especialidade opcional, data/hora pelo calendário e região dos horários.
4. Para exame com jejum, toque **Informar preparo com jejum**, copie as instruções fornecidas pelo responsável/profissional e informe o início explicitamente. O app não calcula duração de jejum a partir do texto.
5. Confira os avisos adicionais. Ao ativar jejum, noite anterior às 20h e manhã às 6h são sugestões editáveis; manhã é omitida se não anteceder o exame. Podem ser retiradas/alteradas. Nenhum início/aviso pode ser igual ou posterior ao exame. Horários já passados não geram notificações retroativas.
6. Salve com conexão. Só a resposta do servidor confirma o salvamento; erro preserva os campos. Sem resposta, confira a lista antes de criar outro compromisso. Repetir o mesmo formulário sem alteração usa a mesma operação idempotente.
7. Edite pela lista ou confirme o cancelamento no diálogo. O documento cancelado permanece no histórico; versões concorrentes são recusadas e o estado anterior fica na auditoria protegida.

## Idoso

1. Entre no próprio perfil e toque **Minha agenda de consultas e exames**.
2. Confira data, local, região e destaque de preparo/jejum. O perfil Idoso consulta a agenda; gerenciamento pertence ao cuidador vinculado.
3. Toque **Permitir notificações da agenda** e responda manualmente à solicitação do Android, se aparecer. **Configurar precisão dos lembretes** permite revisar a permissão correspondente; sem ela o app usa agendamento aproximado.
4. Atualize a agenda com conexão. São preparados somente avisos futuros de 24h/2h, início do jejum e avisos de preparo cadastrados. A notificação contém texto genérico e abre a agenda após acesso ao aplicativo; não expõe instruções de saúde na tela bloqueada.

## Offline, limites e cancelamento

- Dados recebidos ficam no armazenamento criptografado e segregado por conta. A tela distingue atualização confirmada de dados guardados. Não há criação/edição offline de compromissos nem mensagem falsa de salvamento.
- Idoso com notificações previamente agendadas pode recebê-las sem servidor/internet, sujeito às restrições do Android. Edição/cancelamento pelo cuidador somente retira os avisos no aparelho após sincronização; abrir/retomar o app ou atualizar a agenda permite isso.
- Revogação remove o cache daquele acompanhamento quando a recusa de acesso é recebida. Logout limpa cache e notificações conforme o fluxo existente.
- Até 80 avisos futuros da agenda são preparados no Android (12 previstos no iOS, ainda não validado); avisos mais próximos são priorizados. Abra a agenda periodicamente para atualizar. Até 400 doses e 80 avisos deixam margem perante o limite conhecido de alguns aparelhos. O limite efetivo e entrega dependem do SO.
- Não há TTS automático garantido para notificações da agenda com o aplicativo fechado; não confundir os lembretes locais com FCM remoto.

## Testes reproduzíveis

Na raiz, em sessão PowerShell com execução de scripts autorizada apenas para esse processo:

```powershell
.\scripts\Test-Stage7.ps1
```

O script analisa Flutter, executa testes Flutter e Node e inicia serviços Firebase isolados em 9199/8180/5101 (hub 4410/logging 4510), sem parar o ambiente manual 9099/8080/5001. Recusa portas isoladas em uso. O teste HTTP requer `firebase.local.json` real ignorado; não inserir uma chave inventada. `-BackendOnly` pula os passos Flutter explicitamente; `-BuildAndroid` acrescenta compilação ARM64.

Teste nativo separado, com aparelho autorizado, notificações permitidas manualmente e ambiente ativado:

```powershell
flutter drive --no-pub --driver=test_driver/identity_driver.dart --target=integration_test/appointment_native_test.dart -d ID --dart-define=USE_FIREBASE_EMULATORS=true
```

Usa somente armazenamento local de fixture e notificações genéricas próprias; não faz chamadas, não concede permissões nem modifica contas/tratamentos do ambiente manual. Instantes de segundos encurtam a prova de transporte nativo: não equivalem a esperar 24h/2h ou noite/manhã reais. Confira resultados e pendências em `RELATORIO_ETAPA7.md` antes de apresentar aprovação.
