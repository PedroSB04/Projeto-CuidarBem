# Etapa 5 — lembretes no Android

Implementação em validação. Use a versão normal do aplicativo com os servidores locais e USB conforme [ETAPA4_USO.md](ETAPA4_USO.md). A configuração de testes não substitui o cadastro do usuário e dos medicamentos.

## Preparar o celular

1. Entre no perfil **Idoso** e abra **Meus tratamentos e doses**.
2. Toque em **Autorizar notificações** e permita no Android.
3. Toque em **Autorizar precisão no Android**. A concessão é manual, na tela do sistema. Sem essa permissão, a entrega é aproximada e fica identificada na interface.
4. Toque em **Preparar lembretes neste aparelho** e confira a quantidade e o horizonte exibidos. Não significa garantia de entrega pontual. Limite instalado: primeiras 400 ocorrências Android/60 iOS; o histórico completo permanece no servidor.
5. Se desejar, use **Ativar destaque na tela bloqueada**. O Android pode exigir permissão especial ou apresentar apenas notificação. A atividade nativa mostra somente um aviso genérico; os dados da dose ficam atrás do desbloqueio do sistema. **Usar apenas notificação padrão** desativa essa preferência.

Por padrão, notificações não exibem nome, remédio ou dosagem. O som respeita volume/canal e decisões do Android. Não são alterados volume global, modo Não Perturbe, otimização de bateria, bloqueio do aparelho ou permissões por shell.

## Confirmar ou adiar

Para ensaiar a apresentação, use contas/dados de teste: no perfil Cuidador, cadastre um tratamento claramente identificado como teste, com horário pelo menos cinco minutos à frente e fuso correto. Depois entre como Idoso, sincronize e prepare os lembretes. Confira primeiro com o app aberto; a prova com tela bloqueada é uma verificação separada. Após registrar a tomada, volte ao cuidador para conferir estado e estoque. Não altere o intervalo real de quinze minutos para acelerar a demonstração.

Abra a notificação ou o botão **Abrir lembrete de ...** na lista de doses. **JÁ TOMEI** persiste a tomada antes de tentar sincronizar e cancela o lembrete local. A confirmação do servidor e o estoque continuam transacionais, com proteção contra duplicidade.

**LEMBRAR EM 15 MINUTOS** usa o instante da ação +15 minutos, no máximo duas vezes por dose e somente a partir do horário previsto. O botão fica indisponível quando não é elegível. O adiamento também é persistente: offline, o aparelho reagenda, mas a nuvem desconhece a ação até recebê-la. Um alerta já criado não é apagado por adiar.

Consulte **Ações deste aparelho** para acompanhar pendências/rejeições. Reconhecer rejeição não confirma uma dose. Não desinstale nem apague dados com ações pendentes.

## Voz

**Ler instruções em voz alta** solicita voz pt-BR offline. Instale os dados desse idioma no mecanismo selecionado nas configurações de texto para fala do celular. Não basta selecionar o idioma sem disponibilizar a voz ao mecanismo. Se não houver voz local, o app informa a indisponibilidade.

**Voz automática ao abrir** é uma escolha explícita, inicialmente desativada. Não há fala de informações clínicas automática em background/tela bloqueada. A leitura é suprimida quando a plataforma sinaliza leitor de tela/navegação acessível. **Parar áudio** interrompe voz e sinal; mudanças de estado da aplicação também interrompem. Áudio e telefonia precisam de homologação específica; nenhuma chamada é feita nos testes automatizados.

## Restauração e limites

O receptor Android do pacote de notificações restaura agendamentos após boot/atualização quando permitido pelo SO. Abrir/retomar reconcilia os registros com o estado local. Edições remotas só são conhecidas pelo aparelho quando ele recebe os dados atualizados. Cache offline não permite cancelamento remoto imediato.

Abra os tratamentos e sincronize para renovar as ocorrências materializadas no backend. A renovação autônoma do servidor, Tasks/FCM e alertas aos cuidadores pertencem à etapa 6. App encerrado/parada forçada/Doze/permissões revogadas podem impedir entrega; não há promessa de serviço permanente. iOS usa notificações padrão, sem equivalência garantida ao destaque Android; AlarmKit permanece prova específica em Mac/iPhone.

## Testes reproduzíveis

```powershell
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Test-Stage5.ps1
flutter.bat drive --no-pub --driver=test_driver/identity_driver.dart --target=integration_test/alarm_native_test.dart -d IDENTIFICADOR_DO_CELULAR --dart-define=USE_FIREBASE_EMULATORS=true
```

A suíte backend usa portas separadas: Auth 9199, Firestore 8180, Functions 5101, hub 4410. A configuração `firebase.stage5.local.json` é gerada/ignorada. O ambiente manual 9099/8080/5001 não é apagado. O teste nativo usa contas locais de fixture do armazenamento criptografado, não altera usuários Firebase e não concede permissões automaticamente. Sua execução instala um APK de integração; depois, `Run-LocalAndroid.ps1` volta à versão normal.
