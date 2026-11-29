# Configurações externas e homologação

## Etapa atual

Etapa 3 autorizada em 29/11/2026: para contas e vínculos no celular sem deploy/cobrança, seguir [ETAPA3_USO.md](ETAPA3_USO.md). Firebase real inicializou no aparelho conforme relato do usuário; isso não publica Functions nem regras. E-mail/senha e App Check reais continuam configurações externas necessárias para uma futura homologação em nuvem autorizada.
Etapas 0/1 não precisam de conta Firebase, chave APNs, cartão de crédito, projeto real ou credencial. Etapa 2 autorizada: a base compila sem configuração e informa sua ausência; os servidores locais usam apenas projeto de demonstração. Para inicializar o SDK no app com configuração real, seguir [ETAPA2_AMBIENTES.md](ETAPA2_AMBIENTES.md). Não usar valores fictícios para aparentar integração Firebase.

## Android local
- Licenças do SDK: aceite autorizado na conversa de 24/11/2026 e realizado somente para componentes estáveis selecionados.
- Celular Android por USB: habilitar depuração, conectar cabo de dados e autorizar este computador no aparelho conforme [AMBIENTE_WINDOWS.md](AMBIENTE_WINDOWS.md). Não é necessário instalar emulador ou Android Studio. Driver oficial do fabricante pode ser necessário no Windows.
- Voz offline: no aparelho/emulador, abrir Configurações → Acessibilidade ou Sistema → Texto para fala → mecanismo e dados de voz. Instalar português do Brasil e selecionar voz que funcione sem rede. A localização varia por versão/fornecedor. Se o mecanismo não estiver instalado, usar um provedor confiável disponível no aparelho. Não instalar APK de origem desconhecida.
- Alarmes: em Configurações → Aplicativos → Acesso especial, permitir alarmes/lembretes e tela cheia quando disponíveis. No diagnóstico, botões separados abrem as solicitações pertinentes.
- Som, telefonia real, TalkBack e políticas de fabricantes exigem aparelho físico; emulador headless não substitui essas provas.
- Drivers USB, recursos do Windows e BIOS não serão alterados automaticamente.

## Firebase — somente em etapa futura autorizada
1. Entrar no console Firebase com a conta responsável e escolher/criar projeto real para desenvolvimento, separado de produção.
2. Definir região de dados e identificadores Android/iOS antes de registrar os aplicativos. Não usar o namespace do diagnóstico como identidade final.
3. Fornecer o project ID real e os applicationId/Bundle ID escolhidos; não enviar senhas, chaves administrativas ou tokens no chat.
4. Baixar `google-services.json` e `GoogleService-Info.plist` para os caminhos pedidos pelo prompt, mantidos fora do Git.
5. Configurar FlutterFire na etapa 2/3, gerando `firebase_options.dart` real, também ignorado. Não copiar exemplos como configuração definitiva.
6. Habilitar o provedor e-mail/senha do Authentication e configurar os fluxos/domínios de recuperação e verificação.
7. Firestore: instalar regras e índices testados, sem abrir modo público para facilitar testes. Definir retenção, exclusão e acesso aos dados reais.
8. App Check: registrar a aplicação Android e iOS nos provedores adequados; usar provedores de debug apenas no ambiente local controlado.
9. Nuvem Functions/Tasks/Scheduler: implantação depende dos requisitos de faturamento/IAM do provedor. **Não está autorizada nesta fase**; ausência de fins lucrativos não dispensa esses requisitos. Não executar passos para habilitar cobrança ou substituir silenciosamente a arquitetura.

## iOS e APNs — homologação futura
1. Disponibilizar Mac com Xcode compatível e iPhone.
2. Selecionar equipe de desenvolvimento e Bundle ID real; configurar assinatura/provisionamento com o titular da conta.
3. Ativar capacidades de push e modos necessários à integração FCM, seguindo a documentação oficial na etapa correspondente.
4. Criar chave APNs pelo portal Apple e enviá-la diretamente ao console Firebase, com Key ID/Team ID; não versionar `.p8`.
5. Compilar/testar o código Swift e plugins. Validar notificações bloqueadas, voz offline, interrupções, VoiceOver e confirmação de chamada.
6. Prova AlarmKit requer iOS 26+; Critical Alerts requer autorização especial independente da Apple. Nenhuma dessas aprovações será presumida.

## Identidades e segredos
Tokens de dispositivos, credenciais administrativas, chaves de assinatura e dumps de dados não entram em commits. Fornecer acessos por mecanismos apropriados da plataforma, com privilégios mínimos.
