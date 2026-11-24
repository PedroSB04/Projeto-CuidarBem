# Matriz de validação — etapa 1

Atualizada em 24/11/2026. Resultados se referem ao código executado.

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
| Build APK Android x64/debug | Aprovado; artefato manual preservado em `artifacts/local/` |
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
| CT-11 Fonte máxima | Não executado no aplicativo final | Diagnóstico aprovado em 320×640, escalas lineares 1/2/3,2/4. SO real, teclado e telas finais ainda pendentes |
| CT-12 TalkBack/VoiceOver | Dependente de prova manual | Semântica do diagnóstico aprovada; leitores de tela reais não executados |
| CT-13 SOS | Não executado | Ponte nativa implementada. Testes não discam. Telefonia e confirmação iOS exigem aparelho |

## Cenários adicionais
- Aprovados em políticas: expiração inclusiva, código inválido/Unicode, UTC obrigatório, limite de adiamentos, tarefa obsoleta, ignorado/cancelado sem atraso, repetição/tomada tardia e preservação de alerta ocorrido.
- Aprovados no estado do diagnóstico: duplo toque não duplica pedido, falha não aparece como sucesso, cancelamento limpa estado, callback tardio após fechamento é tolerado, inicialização repetível e interrupção de áudio mesmo com operação ocupada.
- Ainda não executados: regras/autorização reais, resgate concorrente, revogação offline, transações/múltiplos aparelhos, falhas entre gravação e Task/push, rotação FCM, edição/fuso/horário de verão e limpeza de cache com ações pendentes.
- iOS/AlarmKit/APNs: dependentes de Mac, Xcode, iPhone e configurações reais. Não há build iOS executado no Windows.

## Reprodução
Após ativar o ambiente na raiz:

```powershell
.\scripts\Test-Stage1.ps1
.\scripts\Build-Probe.ps1
.\scripts\Start-AndroidEmulator.ps1
.\scripts\Run-AndroidProbeIntegration.ps1
.\scripts\Test-ProbeLockedAlarm.ps1
```

Os resultados reais estão em [integração](evidencias/etapa1_integracao_android.json) e [tela desligada/processo encerrado](evidencias/etapa1_alarme_tela_desligada.json). Scripts configuram permissões somente no pacote do diagnóstico do emulador e usam alternativa sem tela cheia. Som headless não comprova audibilidade e nenhum teste automatizado efetua ligação.

`flutter drive` gera um APK que executa testes. Antes da prova pela UI, instalar o APK manual preservado em `artifacts/local/cuidarbem-diagnostico-android-x64.apk` ou recompilar o alvo `lib/main.dart`. A limpeza usa force-stop somente depois da observação; não há afirmação de sobrevivência de alarmes a force-stop.
