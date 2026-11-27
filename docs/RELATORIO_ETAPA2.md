# Relatório — etapa 2, 26/11/2026

Autorização recebida após o usuário relatar sucesso na primeira etapa pelo celular USB. Esse relato não foi convertido em homologação de alarmes/telefonia. Etapa 3 não iniciada.

## Entrega
- Projeto Flutter principal na raiz, Android/iOS, Cubit e dependência do domínio existente. Pastas `models`, `services`, `views/idoso` e `views/cuidador` preservadas para as funcionalidades das próximas etapas.
- Inicialização Firebase real com opções externas; ausência/falha tem estado explícito e tentativa repetível. Sem dados simulados, login, perfil selecionável ou operações de saúde nesta etapa.
- Backend Node 22/JavaScript modular com `functions/index.js`, Function HTTP de disponibilidade sem dados pessoais e testes reais no servidor local.
- Servidores locais Auth/Firestore/Functions em loopback, projeto reservado de demonstração; regras Firestore negam todo acesso até a etapa 3. Nenhum deploy ou serviço pago ativado.
- Lockfiles, scripts de restauração/validação e documentação de configuração. Instruções em [ETAPA2_AMBIENTES.md](ETAPA2_AMBIENTES.md).

## Verificações executadas
| Verificação | Resultado |
| --- | --- |
| `flutter analyze --fatal-infos` | Aprovado, sem apontamentos na execução final |
| `flutter test --reporter=expanded` | 7 aprovados: 3 de inicialização e 4 de widgets, escalas 1 e 4 |
| `dart format --output=none --set-exit-if-changed lib test` | Aprovado, 5 arquivos sem mudanças |
| `npm run lint` / `npm test` em functions | Aprovados; 3 testes unitários |
| `firebase emulators:exec ... node --test functions/test/emulators.test.js` | 2 aprovados após a última alteração de dependências: regras e Function HTTP real |
| Regras | Negadas leituras/gravações em 4 áreas e listagem, para visitante, próprio usuário e outro usuário; fixture inserida somente no teste privilegiado |
| Auth local | Servidor iniciou; cadastro/login não testados, pertencem à etapa 3 |
| Instalação npm com `--engine-strict` | Aprovada após correções de compatibilidade |
| `npm audit` em functions | Aprovado: zero vulnerabilidades reportadas na última execução |
| `flutter build apk --debug --target-platform android-arm64` | Aprovado, 211,2 segundos de tarefa Gradle |
| PowerShell / JSON / Git | Sintaxe dos scripts aprovada; JSON validado com Node; `git diff --check` sem erros |
| Hash original `prompt.md` | Preservado |

Não executados nesta etapa: execução do novo app no celular, inicialização com configuração Firebase real, build iOS, regras de autorização por perfil e CT-01 a CT-13 completos. A execução USB relatada pelo usuário era do diagnóstico anterior.

## Problemas e correções
- Consulta npm bloqueada pelo sandbox: repetida com acesso autorizado à rede. Diretório de instalação do backend explicitado por `Push-Location functions` para evitar resolução no diretório raiz.
- SDKs JavaScript recentes resolveram dependências incompatíveis com Node 22. Selecionados Admin 13.7.0, Functions 7.4.0, Firebase cliente de testes 12.0.0 e rules-unit-testing 5.0.0. Pins compatíveis de app/app-compat/database-compat registrados no package.json.
- Auditoria inicial encontrou gRPC vulnerável e, depois, UUID vulnerável em dependências transitivas. Fixados gRPC 1.14.7 e UUID 11.1.1 (CommonJS) com overrides explícitos. Repetidos instalação com engine-strict, auditoria, unitários e testes de regras/Function: aprovados. Isso não homologa todos os recursos futuros do Admin SDK. Reavaliar os overrides ao atualizar dependências.
- Analyzer encontrou um bloco `if` sem chaves; corrigido e análise repetida com sucesso.
- ConvertFrom-Json do PowerShell 5.1 não processa a chave vazia válida do lockfile npm. Validação repetida com `JSON.parse` do Node; não foi alterado o formato do lockfile. Uma tentativa de chamada inline também falhou por quoting; validação final usou código pelo stdin.
- Removida configuração Gradle duplicada no VS Code; incluído Android do app principal na lista de projetos.
- Plugins instalaram plataforma Android 34 adicional de compilação com licença já aceita. Nenhuma imagem/VM Android instalada.

## APK e espaço
APK debug ARM64, 94.350.620 bytes: `build/app/outputs/flutter-apk/app-debug.apk` (ignorado pelo Git).

SHA-256: `23350F8C8192C3FC39D0EC77F81AB751062CCDF49DC13A481FEBA80CD0BA9C40`.

O espaço livre observado caiu de 12,7 GB para cerca de 3,9 GB durante preparação/build. Removidos o build antigo do diagnóstico e três ZIPs já extraídos de Node/JDK/Android CLI, preservando os SDKs e o novo APK. Medição após limpeza: 5.550.510.080 bytes livres (cerca de 5,6 GB decimais). Não atribuir toda a variação a um único diretório; caches/ferramentas e builds continuam consumindo espaço. Antes de novas compilações grandes, conferir capacidade.

## Pendências
- Configuração Firebase real e identidades de publicação: instruções detalhadas em `ETAPA2_AMBIENTES.md`. Nenhuma chave ou projeto real foi inventado. Sem configuração, o novo APK abre em **Configuração necessária**.
- iOS exige Mac/Xcode e validação; mínimo iOS 15.0 confere com o podspec Core instalado.
- Auditoria da ferramenta Firebase CLI mantém o histórico separado da auditoria do backend; a aprovação do backend não elimina a pendência antiga do CLI.
- Próxima etapa 3: autenticação, perfis, convites, vínculos e regras específicas. Aguardar autorização; nenhuma funcionalidade clínica/estoque/FCM é considerada concluída.
