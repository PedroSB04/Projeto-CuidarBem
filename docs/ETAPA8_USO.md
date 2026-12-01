# Uso da etapa 8 — SOS e acessibilidade

Android com backend Firebase local, mantendo a arquitetura original. O APK normal foi instalado em 01/12/2026. A etapa 9 de estabilização e entrega permanece separada. Resultados e limites em [RELATORIO_ETAPA8.md](RELATORIO_ETAPA8.md).

## Preparação

1. Siga [ETAPA7_USO.md](ETAPA7_USO.md) e [ETAPA6_USO.md](ETAPA6_USO.md) para preservar os dados e manter Auth/Firestore/Functions locais funcionando. Não reinicie servidores sem conferir exportação/importação.
2. Confirme no terminal Firebase o carregamento de `saveEmergencyContact` e `clearEmergencyContact` e das regras atuais. Não libere escrita direta para resolver erros de configuração.
3. Conecte o Android autorizado por USB. Na raiz, em sessão PowerShell temporária com scripts habilitados, ative o ambiente e confira o identificador:

```powershell
. .\scripts\Enter-DevEnvironment.ps1
flutter devices
.\scripts\Connect-LocalAndroid.ps1 -DeviceId ID
```

Substitua `ID` pelo identificador listado. Não digite literalmente `ID`. O script prepara encaminhamentos locais; não expõe os servidores na internet. Para gerar e instalar o aplicativo normal:

```powershell
.\scripts\Build-Stage8Android.ps1 -Install -DeviceId ID
```

O APK ARM64/debug fica em `build/app/outputs/flutter-apk/app-debug.apk`, ignorado pelo Git. A instalação preserva os dados existentes. Esta versão usa o computador para operações de backend; não é uma distribuição independente pela internet.

## Cadastrar o contato principal

1. Entre como **Cuidador**, com e-mail verificado e vínculo ativo com o idoso.
2. No cartão da pessoa, abra **Contato SOS de [nome]**.
3. Informe seu telefone com DDD. É permitido código internacional com `+`. Não use códigos de operadora, USSD, extensões, pausas ou links `tel:`.
4. Toque **Salvar meu telefone como contato SOS** e aguarde confirmação. O nome é obtido do perfil pelo servidor; não é informado livremente nessa tela. O aplicativo não verifica a titularidade nem a disponibilidade da linha.
5. No perfil **Idoso**, mantenha a conexão e atualize o contato em **Contato e opções do SOS**. Confira nome e telefone. Existe um contato principal por idoso; outro cuidador vinculado pode substituí-lo com sua própria identidade/telefone.

Idoso e cuidador autorizado podem remover o contato com confirmação. Revogar o vínculo do cuidador principal desativa seu contato atomicamente no servidor. Uma alteração só chega ao aparelho após sincronização. Aparelho offline ainda pode guardar o contato anterior.

## Usar no Android

- O cartão **Pedir ajuda**, na tela inicial do Idoso, mostra o contato e o botão vermelho **SOS — ligar para o contato**. Não há número padrão oculto.
- Com permissão de telefonia concedida manualmente, um toque solicita uma chamada direta ao Android. Sem essa permissão, abre o discador para confirmação do usuário. **Abrir discador** sempre escolhe essa alternativa.
- Em **Contato e opções do SOS**, **Permitir chamada direta no Android** solicita somente a permissão; não liga. Recusar mantém a alternativa do discador. Não concedemos permissões por comandos.
- O sinal é breve e usa o volume existente. Respeita áudio ocupado e leitura de tela; com TalkBack ativo, o sinal automático é omitido. TTS pendente é interrompido para não disputar áudio.
- Solicitação enviada ao Android não comprova chamada conectada nem atendimento. Falta de sinal, SIM, plano de telefonia, discador e restrições do aparelho podem impedir a ligação. A operadora pode cobrar chamadas conforme seu contrato; o aplicativo não contrata serviços.
- Toques repetidos são bloqueados durante a operação e por um breve intervalo após uma solicitação. Confira o aplicativo de telefone antes de repetir quando houver dúvida.

## Demonstração acadêmica sem ligações

Use contas e dados fictícios. Para mostrar o áudio, em **Contato e opções do SOS** escolha **Ouvir sinal local — sem ligação**. **Parar sinal local** interrompe a reprodução. Não acione SOS ou Abrir discador com números fictícios; um número sintaticamente válido pode pertencer a alguém. Não use serviços públicos de emergência em testes. Uma eventual prova manual de ligação exige contato participante e consentimento prévio; não foi executada nesta etapa.

O contato previamente recebido fica na base SQLCipher da conta. A solicitação de telefonia não consulta o backend; pode ser iniciada sem internet com o contato guardado, sujeita à rede de telefonia. Cadastro/troca/remoção exigem servidor. Cache offline não recebe revogação instantânea. Não há envio de push SOS ou central de atendimento implementados por este fluxo.

## Teste manual de TalkBack

Executado pelo usuário após a instalação normal em 01/12/2026, com resposta “Tudo certo” para o roteiro abaixo. A aprovação relatada limita-se à navegação/rótulos conferidos; não implica todas as telas/estados auditados nem VoiceOver. Roteiro para repetir:

1. No Android, abra **Configurações → Acessibilidade → TalkBack** e ative manualmente. Em Samsung, a busca das Configurações também encontra TalkBack.
2. Um toque seleciona e lê, dois toques ativam, dois dedos rolam. Navegue por títulos, tratamentos, doses, estoque, agenda, configurações, Voltar e botões de rolagem. Observe ordem, contexto dos rótulos e controles acessíveis.
3. Na tela inicial Idoso, selecione SOS somente para ouvir o rótulo; **não dê dois toques em SOS nem em Abrir discador**. Leia as opções do contato sem conceder permissão ou apagar dados.
4. Informe o que ficou sem leitura, confuso ou inacessível. A semântica automatizada não substitui esta observação.
5. Desative o TalkBack manualmente nas mesmas configurações ao terminar. Para conferir fonte do SO, ajuste manualmente em Tela/Tamanho e estilo da fonte, repita a navegação e registre o ajuste usado. Escalas de widget não comprovam todas as telas no aparelho.

## Reproduzir verificações automatizadas

```powershell
.\scripts\Test-Stage8.ps1
```

Executa análise/testes Flutter, sintaxe/unitários Node e integração Firebase isolada. `-BackendOnly` pula explicitamente Flutter. Exige dependências locais e configuração real ignorada para os testes HTTP; não invente chave. Serviços isolados usam 9199/8180/5101, hub 4410 e logging 4510. O runner recusa portas em uso; não encerra o ambiente manual 9099/8080/5001. Eventarc/Tasks escolhem portas livres quando necessário.

Prova nativa separada, sem número válido enviado à operação de chamada:

```powershell
.\scripts\Build-Stage8Android.ps1 -NativeProof -DeviceId ID
.\scripts\Build-Stage8Android.ps1 -Install -DeviceId ID
```

O primeiro comando substitui temporariamente a interface pelo teste; o segundo restaura o aplicativo normal. Não pede permissão de telefonia, não liga e não altera cadastros manuais. Testa validação nativa, aceitação do sinal e reabertura de contato fictício em armazenamento criptografado separado. Aceitação do sinal não comprova audibilidade percebida. iOS, VoiceOver e chamadas reais permanecem não validados.
