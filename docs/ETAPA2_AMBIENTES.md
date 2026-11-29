# Etapa 2 — base do aplicativo e backend

Atualização da etapa 3: autenticação e vínculos já têm implementação própria. Para testar no celular com serviços locais, seguir [ETAPA3_USO.md](ETAPA3_USO.md); as limitações descritas abaixo registram o estado histórico da etapa 2.

O aplicativo principal está na raiz (`lib/`, `android/`, `ios/`). O diagnóstico em `probes/platform_probe` continua disponível para homologar recursos de plataforma. Nesta etapa a tela principal informa o estado real de inicialização; não contém login, medicamentos nem dados fictícios.

## Executar sem credenciais

Na raiz, ative `scripts/Enter-DevEnvironment.ps1` no PowerShell e execute `flutter run -d ID_DO_CELULAR` com o ID realmente listado por `flutter devices`. Será exibido **Configuração necessária**. Não é erro de instalação: não há configuração Firebase fornecida. A inicialização não realiza leituras, login ou gravações nesta etapa. O namespace `local.cuidarbem.cuidarbem` identifica apenas este build de desenvolvimento; não é identidade de publicação aprovada.

## Configuração Firebase real — intervenção do responsável

1. Escolha um projeto Firebase de desenvolvimento separado de produção, sem habilitar cobrança, e informe a identidade Android/iOS definitiva antes da publicação. Não envie chaves administrativas no chat.
2. Registre o app Android com o applicationId de desenvolvimento realmente usado (`local.cuidarbem.cuidarbem` nesta etapa). Baixe `google-services.json` para `android/app/`; esse arquivo é ignorado. Não há configuração fictícia no repositório.
3. Crie localmente `firebase.local.json` (ignorado) com os campos `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID` e `FIREBASE_SENDER_ID`, copiando valores reais do aplicativo registrado. Correspondem a `api_key.current_key`, `client_info.mobilesdk_app_id`, `project_info.project_id` e `project_info.project_number` do JSON Google. Se houver vários clientes, selecione o package_name correto. Não usar conta de serviço ou chave privada.
4. Execute na raiz `flutter run -d ID_DO_CELULAR --dart-define-from-file=firebase.local.json`. O bootstrap utiliza opções explícitas, portanto não precisa do plugin Gradle Google Services para essa inicialização. O estado pronto significa SDK inicializado; não comprova conexão, permissões nem operações de negócio.
5. Para iOS, registrar o Bundle ID real, obter `GoogleService-Info.plist` e usar valores específicos do app iOS mais `FIREBASE_IOS_BUNDLE_ID`. Compilação e assinatura exigem Mac/Xcode; não foram executadas no Windows.

Valores de configuração de cliente não são credenciais administrativas; mantê-los fora do Git evita confundir ambientes. Sem arquivo real, o aplicativo continua em estado de configuração pendente. Regras locais não são publicadas automaticamente: não usar dados reais em nuvem sem homologação das regras e autorização de implantação.

## Servidores Firebase locais

Após ativar o ambiente na raiz: `scripts/Restore-Stage2.ps1` restaura os lockfiles e `scripts/Test-Stage2.ps1 -FirebaseLocal -BuildAndroid` executa análise, testes e build ARM64. A primeira execução baixa o servidor Firestore; conferir espaço antes. Não inicia Android virtual nem instala APK no celular. Para manter os servidores locais ativos, executar `firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions`; encerrar com Ctrl+C. A configuração real do aplicativo descrita acima não é automaticamente redirecionada aos servidores locais; a conexão cliente/backend e os fluxos de autenticação pertencem à próxima etapa.

São processos locais de Auth/Firestore/Functions; não são um emulador Android, não usam AVD nem imagem de sistema. Apenas loopback, UI desabilitada e dados descartáveis de teste. `demo-cuidarbem` é um identificador reservado de demonstração local; não representa projeto existente, chave ou conta Firebase. Nenhuma conta/login ou cobrança é necessária para testes do backend.

```powershell
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Test-Stage2.ps1
.\scripts\Test-Stage2.ps1 -FirebaseLocal
.\scripts\Test-Stage2.ps1 -BuildAndroid
```

Dependências Node: dentro de `functions`, executar `npm ci --ignore-scripts` usando o ambiente ativado. Lockfiles são versionados. O primeiro teste local pode baixar o binário oficial do Firestore para `.tools/firebase-emulators`; conferir espaço antes. Não executar `firebase deploy` nem apontar os testes para produção.

Regras da etapa 2 negam todas as leituras/gravações, inclusive autenticadas; políticas de perfis e vínculos virão na etapa 3. `functions/index.js` exporta apenas uma verificação de disponibilidade sem informações pessoais, com métodos restritos. Tasks/FCM/Scheduler não são simulados como integração concluída e ficam para etapas futuras.

A integração entre aplicativo no celular e esses servidores não está habilitada neste bootstrap. O uso de `adb reverse` e SDKs direcionados aos endpoints locais será acrescentado junto aos fluxos de autenticação na etapa 3. Nunca usar `10.0.2.2` para um aparelho USB nem presumir que localhost do celular é o computador.

Referências: [Flutter/Firebase](https://firebase.google.com/docs/flutter/setup), [servidores locais](https://firebase.google.com/docs/emulator-suite/install_and_configure), [testes de regras](https://firebase.google.com/docs/rules/unit-tests).
