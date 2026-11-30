# Etapa 5 — lembretes, adiamento e voz

Autorizada em 30/11/2026. Prioridade do MVP de 04/12: Android USB com Firebase local. Etapa 6 não iniciada; sem deploy, publicação ou habilitação de faturamento.

## Implementação

- `notification_service.dart`: notificações nativas por ocorrência, recursos de som, permissões explícitas e alternativa aproximada. Payload contém token opaco; mensagem/canal não exibem medicamento, dosagem ou pessoa.
- `alarm_coordinator.dart` e `alarm_plan.dart`: planejamento a partir de doses/cancelamentos e fila persistente, registro criptografado das rotas, idempotência, cancelamento após tomada/ignoramento e reconciliação ao abrir/retomar. O horizonte instalado é mostrado ao usuário. O receptor Android restaura agendamentos conforme permissões do SO.
- `alarme_modal.dart` e `dose_action_buttons.dart`: ações visíveis JÁ TOMEI/LEMBRAR EM 15 MINUTOS, semântica com descrição da dose, fonte ampliável, alvos >=56, controle de voz/sinal e indicação de pendências. A atividade Android `AlarmGateActivity` apresenta apenas aviso genérico antes do desbloqueio quando o sistema permitir destaque.
- `tts_service.dart` e ponte Android: seleção de voz local, controle de áudio/interrupção, preferência explícita de voz ao abrir e supressão quando a plataforma sinaliza navegação acessível. Samsung usa identificadores legados `por-default`/`por-x-lvariant-f00` neste aparelho; o fallback exige confirmação regional e voz sem rede via API Android, sem presumir que todo `por` seja pt-BR.
- Backend `confirmDose`: adiamento auditado/idempotente, máximo duas vezes, ação +15 minutos, prazo máximo entre original +30 e adiado +15, versão incrementada. Não adia antes da hora; não apaga alerta existente; não consome estoque. Repetição não cria novo adiamento.
- SQLCipher v2 preserva a fila v1 e permite registrar tomada depois de um adiamento ainda pendente. A nuvem continua sem conhecer ações offline até recebê-las. Rejeições permanecem visíveis.
- Dependências fixadas/lockfiles: flutter_local_notifications 23.0.4, timezone 0.11.2, flutter_tts 4.2.5, audioplayers 6.8.1. Android compileSdk 37, desugaring 2.1.4. Nenhuma imagem/AVD instalada. O template Gradle permitia heap de 8 GB; limitado no projeto a 2 GB e dois workers, com compilador Kotlin no processo, para reduzir pressão de memória/disco sem mudar configurações globais.

## Resultados executados

| Verificação | Resultado |
| --- | --- |
| Análise Flutter e testes finais | **Aprovados**: análise sem apontamentos e 35 testes Flutter, incluindo proteção contra repetir instruções de uma dose finalizada ou com tomada local rejeitada |
| Suíte Flutter anterior à correção Samsung | **Aprovada**, 32 testes incluindo planejamento, reconciliação, fila e controles ampliados/semânticos |
| Backend | **Aprovado**, sintaxe e 6 unitários Node; **11 cenários** de integração/regras em Auth/Firestore/Functions isolados, incluindo token Auth/callable HTTP e troca de conta durante envio |
| Migração Android SQLCipher | **Aprovada**, fixture v1 com ação pendente preservada ao migrar para v2 e novos adiamento/tomada gravados |
| Notificações Android | **Aprovado no cenário executado**, agendamento, disparo observado em notificações ativas, retirada da notificação após adiar, agendamento posterior, reabertura da base e cancelamento por tomada persistida; o teste não abre Firebase nem chama backend, sem alterar Wi-Fi/modo avião do aparelho |
| Voz Android | Inicialmente **não executada**, pois a seleção rígida não reconhecia os identificadores Samsung; depois da correção, **fala iniciada e interrompida no aparelho** e **audibilidade confirmada pelo usuário**. API regional retornou suporte 1 e voz local disponível |
| APK normal final | **Aprovado**, build debug ARM64 do aplicativo normal, instalação USB com `Success` e abertura pela atividade de entrada; encaminhamentos 9099/8080/5001 restaurados |

Hardware: Samsung SM-G781B, Android 13/API 33, celular USB autorizado. Notificações concedidas manualmente pelo usuário. A suíte nativa contém três cenários reais; o item extra de teardown não é funcionalidade testada. O texto falado foi genérico de fixture, sem medicamento ou dados de paciente.

APK normal: `build/app/outputs/flutter-apk/app-debug.apk`, 140.770.568 bytes, SHA-256 `13C58C1672E7CF0E15FB317C9409BAB35409C55FE59F392AD5B8B9C048116D49`. Artefato ignorado pelo Git. O usuário confirmou ouvir a fala de teste; não extrapolar essa confirmação para voz em chamadas ou background.

Os emuladores de teste usam Auth 9199, Firestore 8180 e Functions 5101, projeto demo separado. O ambiente manual 9099/8080/5001 foi preservado. Contas e bancos de fixture não substituem os adaptadores reais do aplicativo.

## Falhas e correções

- Primeira compilação: compileSdk 36 incompatível com o requisito 37 das notificações; corrigido e compilação Android executada com sucesso.
- Primeira configuração isolada de Firestore: caminho fora da raiz recusado pelo CLI; corrigido gerando configuração local ignorada dentro da raiz.
- Apontamentos de estilo e nulabilidade corrigidos; análise final executada sem apontamentos.
- Duas verificações de voz foram puladas, sem serem apresentadas como voz aprovada. Diagnóstico mostrou vozes Samsung locais com nomes legados. Ajustado fallback com prova de suporte ao idioma/região e rede desnecessária; o usuário confirmou ouvir a voz após o teste.
- flutter_tts aplica KGP legado: o Flutter emite aviso de compatibilidade futura. A versão atual compila, mas upgrades de Flutter exigem reavaliar o plugin; não afirmar compatibilidade ilimitada.
- Instruções de uma dose finalizada ou com tomada local, inclusive rejeitada pelo servidor, não são repetidas pela voz. Proteção coberta por teste unitário; os três cenários nativos documentados antecedem esse último ajuste de apresentação.
- Limpeza final removeu somente intermediários regeneráveis e a cópia duplicada do APK, preservando o artefato instalado. Espaço livre medido: 9,99 GiB; nenhum emulador Android instalado.

## Limites de homologação

**Não executados:** reinício físico, parada forçada, Doze prolongado, entrega com tela bloqueada/full-screen efetivamente exibida pelo SO, revogação de permissões durante disparo, interrupção por chamada real, TalkBack/VoiceOver completos, iOS/AlarmKit e instalação em nuvem. O teste de 15 minutos verifica prazo nas políticas/backend e agendamento futuro no dispositivo; não equivale a observar quinze minutos completos até o segundo disparo.

CT-04/05/06/08 têm provas dos componentes descritos acima. Não declarar todos os cenários completos homologados por causa de uma execução em foreground. Não prometer voz clínica automática em background, pontualidade absoluta ou renovação indefinida com app encerrado. Dados já entregues offline não podem ser apagados remotamente enquanto desconectados.

Implementação e validações disponíveis concluídas, com limites de homologação explicitados. Próximos passos: executar as provas manuais restantes. Tasks, FCM, painel e reconciliação autônoma permanecem na etapa 6, dependente de nova autorização. Instruções: [ETAPA5_USO.md](ETAPA5_USO.md).
