# Matriz de validação — etapa 1

Etapa 3 em 29/11/2026: [relatório próprio](RELATORIO_ETAPA3.md). Aprovados 19 testes Flutter, 3 unitários Node, 8 cenários locais de backend/regras e 1 cenário completo no celular USB (incluindo senha e vínculos). CT-01/02 digitado aprovados no Android local; QR óptico, iOS e nuvem pendentes. Cenários clínicos permanecem nas etapas futuras. As tabelas abaixo registram o histórico da etapa 1.

Etapa 2: resultados próprios em [RELATORIO_ETAPA2.md](RELATORIO_ETAPA2.md): 7 testes Flutter, 3 unitários Node, 2 testes de regras/Function e build ARM64 aprovados. Não representam aprovação dos CT completos nem conexão com projeto Firebase real.

Resultados executados em 24/11/2026. Em 25/11/2026, o ambiente virtual Android e artefatos de build foram removidos a pedido do usuário. As aprovações abaixo são históricas; não representam nova execução após a limpeza. Evidências textuais e testes fonte foram preservados.

## Execuções locais
| Verificação | Resultado observado |
| --- | --- |
| Scripts PowerShell | Sintaxe conferida no PowerShell 5.1 |
| Versões dos SDKs e CLI | Executadas com saída 0 |
| `flutter doctor -v` | Android toolchain aprovado; avisos web/desktop fora do escopo |
| `emulator -accel-check` | WHPX utilizável, saída 0 |
| `dart analyze --fatal-infos` | Sem apontamentos |
| `dart test` | 26 aprovados |
| `flutter analyze --fatal-infos` | Sem apontamentos, incluindo driver |
| `flutter test` | 13 aprovados |
| Build APK Android x64/debug | Aprovado em 24/11; APK removido na limpeza de 25/11 |
| Integração Android real | Aprovada: agendar/cancelar, background, pedidos de áudio/voz e rejeição de número inválido |
| Tela desligada e processo encerrado | Aprovado no diagnóstico: notificação registrada em 61,6 s para agendamento de um minuto |
| `npm audit` + tentativa sem force | Não aprovado: 14 alertas moderados persistentes no CLI |

## Cenários originais
| Cenário | Estado completo | Evidência parcial / dependência |
| --- | --- | --- |
| CT-01 Perfis | Não executado | Login e roteamento na etapa 3 |
| CT-02 Vínculos | Não executado | Formato/expiração aprovados em unitários; resgate, QR e regras na etapa 3 |
| CT-03 N:M/realtime | Não executado | Múltiplas sessões e Firestore, etapas 3/4 |
| CT-04 Alarme bloqueado/background | Não executado no aplicativo final | Diagnóstico aprovado para background e tela desligada/processo encerrado. Audibilidade, tela cheia, reinício, parada forçada e fabricantes não homologados |
| CT-05 Confirmação/estoque | Não executado | Confirmação repetida/tardia validada como política; transação na etapa 4 |
| CT-06 Adiamento | Não executado | Prazos, limite e versão aprovados em unitários; integração backend na etapa 5 |
| CT-07 Atraso/FCM | Não executado | Limite temporal aprovado em unitários; Tasks/FCM exigem homologação externa |
| CT-08 Offline | Não executado | Persistência de ações, reabertura e sincronização na etapa 4 |
| CT-09 Consultas | Não executado | Etapa 7 |
| CT-10 Jejum | Não executado | Etapa 7 |
| CT-11 Fonte máxima | Evidência parcial no app final, etapa 8 | Widgets escalas 1/4, cabeçalho rolável e Voltar; guidelines de toque/rótulos e contraste numérico do botão SOS. Todas as telas na fonte máxima do SO ainda pendentes |
| CT-12 TalkBack/VoiceOver | TalkBack manual relatado aprovado no roteiro da etapa 8 | Usuário respondeu “Tudo certo” após instalação normal e roteiro de rótulos/navegação sem telefonia. Não é cobertura exaustiva; VoiceOver futuro |
| CT-13 SOS | Implementado Android; CT integral pendente | Etapa 8: backend/regras/HTTP, widgets e três provas nativas sem chamada. Sinal aceito e cache reaberto. Ligação real/atendimento/audibilidade percebida não testados; iOS futuro |

## Cenários adicionais
- Aprovados em políticas: expiração inclusiva, código inválido/Unicode, UTC obrigatório, limite de adiamentos, tarefa obsoleta, ignorado/cancelado sem atraso, repetição/tomada tardia e preservação de alerta ocorrido.
- Aprovados no estado do diagnóstico: duplo toque não duplica pedido, falha não aparece como sucesso, cancelamento limpa estado, callback tardio após fechamento é tolerado, inicialização repetível e interrupção de áudio mesmo com operação ocupada.
- Ainda não executados: regras/autorização reais, resgate concorrente, revogação offline, transações/múltiplos aparelhos, falhas entre gravação e Task/push, rotação FCM, edição/fuso/horário de verão e limpeza de cache com ações pendentes.
- iOS/AlarmKit/APNs: dependentes de Mac, Xcode, iPhone e configurações reais. Não há build iOS executado no Windows.

## Reprodução
Após ativar o ambiente na raiz, a suíte sem dispositivo pode ser repetida com:

```powershell
.\scripts\Test-Stage1.ps1
flutter devices
```

Para integração, inicie externamente um dispositivo Android de teste, conceda as permissões pelos botões do diagnóstico e execute `scripts/Run-AndroidProbeIntegration.ps1 -DeviceId ID`, substituindo `ID` pelo identificador realmente listado. O script não cria VM, não concede permissões por shell e não efetua ligações. A nova forma de execução precisa ser validada no dispositivo externo; não foi executada após a limpeza.

Os resultados históricos estão em [integração](evidencias/etapa1_integracao_android.json) e [tela desligada/processo encerrado](evidencias/etapa1_alarme_tela_desligada.json). O script específico de controle do emulador/tela desligada foi removido com esse ambiente. Som headless não comprova audibilidade. A prova histórica não demonstrou sobrevivência a force-stop.

`flutter drive` gera um APK que executa testes. Para revisão manual, executar `flutter run` em `probes/platform_probe`, compilando o alvo `lib/main.dart`. Builds e testes recriam arquivos e exigem espaço; nenhum APK anterior está mais preservado em `artifacts/local`.
