# CuidarBem — prova local de plataforma (etapa 1)

Diagnóstico Flutter isolado com Android/iOS. Não é o aplicativo final; não possui login, prontuário, estoque, backend ou dados de saúde simulados. Usa plugins reais de notificações, voz e áudio, além de ponte nativa para fuso/permissões/telefonia.

## Executar
Inicie um emulador externo pelo Android Studio ou conecte um aparelho de teste autorizado. Nenhum dispositivo virtual é criado neste projeto. Na raiz do repositório, abra PowerShell com execução de scripts permitida somente neste processo e ative o ambiente:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Restore-Stage1.ps1
flutter devices
cd probes/platform_probe
flutter run
```

Se houver vários dispositivos, acrescente `-d ID` com o identificador exibido por `flutter devices`. Veja [configuração externa](../../docs/AMBIENTE_WINDOWS.md). Compilar novamente ocupa espaço; o build anterior foi removido.

## Recursos
- Permissões solicitadas individualmente, alternativas explícitas e fuso real do aparelho.
- Agendamento real de um alarme de teste em um minuto, reagendamento em 15 minutos e cancelamento.
- Notificação Android com som próprio, receiver de boot e opção de tela cheia quando autorizada. A ação abre o diagnóstico; não grava dose nem estoque.
- TTS pt-BR exige voz offline instalada; indisponibilidade é exibida. Som/TTS podem ser interrompidos.
- SOS apenas com número digitado pelo operador, validado sem persistência. O iOS exige confirmação do sistema. Testes automatizados não discam números.
- Navegação em três páginas por botões visíveis; rótulos e tipografia ampliável.

## Segurança de uso
Nunca use número de emergência na prova de telefonia. A solicitação de chamada direta pode iniciar uma ligação real em um aparelho com permissão concedida; faça somente com destinatário de teste consentido.
Nenhum recurso de publicação, credencial real ou cobrança é habilitado.

## Validação
- `flutter analyze`, `flutter test` e `dart analyze/test` do domínio são executados pelo script da etapa.
- Integração Android usa serviços reais, fuso, alarmes, decoder de áudio e rejeição de número inválido. Requer permissões previamente concedidas no emulador. Consulta de voz registra indisponibilidade sem tratá-la como fala aprovada.
- Testes de widgets com fakes não comprovam entrega do sistema. Som em emulador headless não comprova audibilidade; ligação real, TalkBack/VoiceOver e iOS exigem homologação manual.
- O código Swift está preservado para verificação em Mac/Xcode; build iOS não foi executado pelo Windows.

Resultados e pendências reais: `../../docs/PROGRESSO.md` e `../../docs/MATRIZ_TESTES.md`.
