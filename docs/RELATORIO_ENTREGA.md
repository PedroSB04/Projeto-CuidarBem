# Relatório de estabilização e entrega — etapa 9

Execução iniciada em 01/12/2026; fechamento técnico em 02/12/2026. Esta revisão abrange estabilização, APK release, organização do repositório e documentação operacional. Publicação em lojas, faturamento e mudança de arquitetura permanecem fora do escopo autorizado.

## Resultado implementado

- Interface com mensagens comuns de carregamento, falha e sincronização. Retiradas orientações sobre scripts, servidor local e etapas futuras das telas. Avisos de operações pendentes, conexão, autorização, permissões e contato desatualizado permanecem, em linguagem de tarefa. A limpeza visual não apresenta operação local como sincronizada.
- Build release de desenvolvimento com ARM64 e x86_64, sem modo de depuração, assinatura local de desenvolvimento. Exceção de HTTP limitada a 127.0.0.1 para backend local via ADB; não libera tráfego claro geral. Sem credencial administrativa ou chave de publicação.
- Script de conexão aceita aparelho USB e AVD externo já iniciado. O agente não instalou AVD; houve ensaio manual posterior pelo usuário, descrito abaixo. `Build-Delivery.ps1` compila, informa hash e opcionalmente instala; `Test-Delivery.ps1` centraliza validação de domínio/aplicativo/backend.
- README reestruturado como índice, guias de instalação/testes, arquitetura/modelo conceitual, roteiro de demonstração e plano de implantação. Limpeza final de 02/12 removeu 33 documentos redundantes, incluindo planos/guias/relatórios por etapa, mantendo dez documentos consolidados. Decisões e pendências foram resumidas; limitações ficaram neste relatório e instruções úteis foram incorporadas aos guias finais. Histórico recuperável pelo Git até c679b0c.
- Removidos `probes/` e seis scripts exclusivos do diagnóstico inicial; código recuperável no histórico até e5e9ae7. Mantidos domínio, fontes atuais Android/iOS, testes, fixtures seguras e evidências de etapas. Configuração IDE/análise não aponta mais para o diagnóstico removido.

## Testes da revisão

| Verificação | Situação |
| --- | --- |
| Domínio: análise e testes | **Aprovados**, sem apontamentos e 26 testes |
| Flutter: análise e testes | **Aprovados**, sem apontamentos e 91 testes na última execução após todos os ajustes de interface |
| Node: sintaxe e unitários | **Aprovados**, 13 testes |
| Backend/regras/HTTP/Tasks isolados | **Aprovados**, 41 cenários, zero falhas/skips, runner terminou com código 0 |
| APK release | **Aprovados build, assinatura v2, inspeção e instalação com `adb install -r`**; hash do pacote instalado coincide com o artefato, abertura da atividade concluída |
| TalkBack | Roteiro manual confirmado pelo usuário na etapa 8; não repetido ainda no release |
| Provas nativas SOS/agenda | Resultados anteriores preservados nos relatórios, não reclassificados como repetidos nesta etapa |
| AVD externo / nova cópia no mesmo computador | **Sucesso relatado pelo usuário em 02/12** após acompanhamento do preparo; escopo básico, sem lista detalhada de fluxos/CTs |
| Instalação limpa em outro computador | **Não executada** |
| Telefonia real, iOS/VoiceOver, nuvem/FCM real | **Não executados** |

Primeira execução após trocar mensagens: análise passou e 89 testes Flutter passaram, um falhou por procurar o texto antigo “Sem resposta do servidor”. Corrigida a expectativa para o novo texto, preservadas as verificações de formulário e envio único. A suíte completa seguinte passou com 90 testes e executou domínio/backend. Na revisão final foi acrescentado o caso de erro interno sem código técnico visível; uma vírgula indevida na mensagem de perfil foi detectada pela análise e corrigida. A última análise passou e os 91 testes Flutter passaram. Nenhuma regra de segurança foi relaxada.

Primeiro build release falhou por registrador debug reaproveitado com plugin de integração ausente no release; removido `--no-pub` dos scripts de build para o Flutter regenerar metadados por variante. Segunda tentativa chegou ao lint Android, que exigiu `includeSubdomains` explícito: configurado `false` para loopback, mantendo lint e bloqueio base de HTTP. SDK e fontes geradas não foram editados para contornar o erro. Aviso conhecido KGP/flutter_tts permanece, a acompanhar antes de atualizações futuras.

Os números são de suítes diferentes; não equivalem a todos os CTs aprovados. [Rastreabilidade](RASTREABILIDADE.md) mantém lacunas por requisito. Fonte ampliada e semântica automatizadas não substituem observação completa no dispositivo. Nenhuma ligação foi realizada pelos testes.

## APK release

Distribuição: [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0), publicada como pré-lançamento em 02/12/2026. Assets `CuidarBem-0.1.0.apk` e `SHA256SUMS.txt`; código-fonte da tag disponível como ZIP. Revisão da tag: `06569025b2b628688ed967609a618f7bd4d1f74d`, com código executável inalterado desde c679b0c. Tamanho e digest dos dois assets conferidos pela API; APK baixado publicamente e hash verificado, ZIP baixado com arquivos essenciais do backend presentes. Isso valida a distribuição dos arquivos, sem homologar AVD ou instalação limpa. Guia: [INSTALACAO.md](INSTALACAO.md).

- Arquivo: `build/app/outputs/flutter-apk/app-release.apk`, ignorado pelo Git.
- Tamanho: **73.095.907 bytes**; versão **0.1.0+1**; pacote `local.cuidarbem.cuidarbem`.
- SHA-256: **`63C0317A9D3FCEDA58FEC744CBCCDAFC377E97A750125387FC1CF61146F6F92E`**.
- Compilado em 01/12/2026; instalado no Samsung Android 13/API 33 em 02/12/2026, preservando dados. O comando de instalação retornou `Success`; hash conferido no próprio pacote instalado e comando de abertura da atividade concluído.
- `apksigner verify --verbose`: assinatura v2 válida, um signatário local. Manifesto sem flag DEBUGGABLE; kernel Dart de debug ausente. Código AOT `libapp.so` presente para ARM64 e x86_64. Há bibliotecas JNI auxiliares armeabi-v7a, mas não existe aplicação Flutter ARM32: essa arquitetura não é suportada por este APK.
- SDK mínimo 24, alvo 36 e compilação 37, conforme inspeção do pacote. Esses números não homologam todas as versões/dispositivos Android.
- Configuração de rede compilada inspecionada: tráfego claro bloqueado na base e permitido somente para `127.0.0.1`, sem subdomínios. Não foi desligada validação de certificados.

A primeira tentativa de instalação pelo wrapper parou no preflight porque os servidores locais estavam desligados. **O build já havia passado**. Instalado depois diretamente por ADB, sem reiniciar servidor vazio nem apagar cadastros. Esse registro de instalação no Samsung não comprovava fluxos conectados. Posteriormente, em 02/12, o usuário preparou uma nova cópia no disco D, iniciou os serviços locais e a reconciliação, identificou o emulador e informou que conseguiu testar o APK e que “funcionou tudo”. É evidência manual de execução básica; não aprova cada fluxo, permissões, áudio, alarmes ou SOS individualmente. Instalação em outro computador limpo continua não executada.

## Limitações atuais

1. **Backend local:** PC e serviços precisam estar ativos para autenticação, novas configurações e sincronização. APK não oferece operação independente pela internet. Sem sincronização, intenções locais não chegaram ao backend.
2. **Automação local:** Watch-LocalCare substitui acionamento periódico de Scheduler no ambiente de demonstração; Tasks local pode antecipar dispatch e o handler revalida prazo/versão. Não é prova de pontualidade nem de IAM/infraestrutura em nuvem.
3. **Push:** painel e notificações locais não comprovam push FCM/APNs real. Não há promessa de aviso remoto ao cuidador com app fechado neste ambiente.
4. **Android:** notificações, precisão, tela bloqueada, bateria, Doze, reinício/parada forçada e áudio dependem de permissões/SO/fabricante e não foram homologados em todas as combinações. Voz offline pt-BR precisa ser instalada no dispositivo.
5. **SOS:** linha não tem titularidade/disponibilidade verificada. Intent de chamada não comprova conexão/atendimento. Contato offline pode estar desatualizado, inclusive após revogação remota. Sinal aceito pelo mecanismo de áudio não comprova audibilidade percebida. Demonstração segura pelo botão de sinal sem ligação.
6. **iOS:** estrutura arquitetural preservada, sem compilação/assinatura/VoiceOver ou ponte SOS homologados. Exige Mac/Xcode e provas próprias; evolução futura.
7. **Distribuição:** o APK release usa certificado de desenvolvimento (debug), não uma chave de publicação. Execução básica em AVD foi relatada pelo usuário; ARM32, instalação limpa em outra máquina, matriz de AVDs e migração entre certificados não estão validados. APK distribuído separadamente, fora do Git.
8. **Validação comunitária:** não há entrevistas, aprovação assistencial ou impacto medido inventados. Aplicativo de desenvolvimento não homologado para saúde; usar dados fictícios.

## Próximos passos priorizados

Prioridade imediata: reproduzir a instalação em outra máquina, detalhar os fluxos exercitados no APK release e validar exportação/recuperação de dados. Falhas observadas devem ser corrigidas e testadas, mantendo o registro das condições executadas.

Depois da entrega: ampliar matriz física Android e acessibilidade com usuários mediante consentimento, avaliar infraestrutura permanente/segurança/retentiva, obter decisão de custos e configuração antes de deploy, validar FCM/Tasks/Scheduler reais e comunicação entre aparelhos, e desenvolver/homologar iOS em ambiente apropriado.

## Plano de implantação

Sequência com passos, responsáveis, critérios, riscos e recuperação em [IMPLANTACAO.md](IMPLANTACAO.md). Procedimento operacional em [INSTALACAO.md](INSTALACAO.md). A Release inclui o checksum do APK. Não houve publicação em lojas, alteração externa Firebase ou habilitação de faturamento.

## Auditoria de fechamento

Limpeza documental de 02/12: removidos 33 documentos redundantes e dois JSONs do diagnóstico inicial; dez documentos finais mantidos. Inventário resultante de 239 arquivos versionáveis, varredura textual sem achados dos padrões/valores conhecidos pesquisados e 34 links locais válidos. Código/APK não alterados; nenhuma nova execução de testes de produto foi alegada nessa limpeza. Relatórios históricos recuperáveis no Git até c679b0c. A auditoria abaixo registra o fechamento anterior à redução documental.

Inventário de 274 arquivos versionáveis, com varredura textual por padrões de chaves privadas/tokens e valores reais de configuração conhecidos, sem achados nessas verificações; 96 links locais conferidos sem destino ausente. Binários e lockfiles não foram examinados como texto nessa varredura. Parser dos quatro scripts de build/teste/conexão revisados aprovado e diff sem erros. Dependências/lockfiles preservados. Essa varredura não é auditoria de segurança exaustiva.

`prompt.md` permanece byte a byte com SHA-256 `883934E104551C4BA4D2372722BE1CE36EFFC455FEC854202E8E093EA92EA272`. APK, ferramentas, dados e configurações privadas continuam ignorados. As pendências de backend/revisão manual e instalação externa continuam explícitas, sem declaração de homologação integral.
