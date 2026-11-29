# CuidarBem

Aplicativo comunitário de acompanhamento de saúde de idosos e cuidadores, em desenvolvimento com Flutter e Firebase.

## Estado atual
Autorizadas etapas 0/1/2 e etapa 3 (autenticação e vínculos, em 29/11/2026). O aplicativo principal está na raiz. Cadastro, verificação de e-mail, perfis e convites têm integrações reais com Firebase; a nuvem não foi implantada. Para executar no celular com servidores locais, veja [uso da etapa 3](docs/ETAPA3_USO.md). Funcionalidades de saúde pertencem às próximas etapas.

- `prompt.md`: especificação original preservada.
- `lib/`, `android/`, `ios/`: aplicativo principal e inicialização Firebase real, condicionada à configuração externa.
- `functions/`, `firebase.json`, `firestore.rules`: backend e testes locais com acesso inicialmente negado.
- `packages/cuidarbem_domain`: políticas reais e testes independentes de Flutter/Firebase.
- `probes/platform_probe`: diagnóstico Flutter com plugins reais de notificações, TTS, áudio e ponte nativa de telefonia; não é o aplicativo final.
- `scripts`: toolchain de compilação local, ativação do terminal e validações.
- `docs`: plano, decisões, contrato, resultados e configurações externas.

## Começar no Windows
Se a política do PowerShell bloquear scripts, abra uma sessão temporária, sem mudar a configuração global:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Test-DevEnvironment.ps1
.\scripts\Restore-Stage1.ps1
.\scripts\Test-Stage1.ps1
```

Para abrir o diagnóstico da etapa 1, conecte um celular Android por USB, habilite a depuração e autorize este computador no próprio aparelho. No terminal ativado:

```powershell
flutter devices
cd probes/platform_probe
flutter run
```

Use `flutter run -d ID`, substituindo `ID` pelo identificador do celular listado. Configuração USB em [Ambiente Windows](docs/AMBIENTE_WINDOWS.md).

O emulador local, sua imagem, AVD, APKs e artefatos temporários foram removidos em 25/11/2026 a pedido do usuário. Código e evidências históricas textuais foram preservados. Flutter, Android SDK de compilação e caches de dependências permanecem em `.tools/`, ignorada pelo Git; não incluem mais um dispositivo virtual. Nenhum script instala ou cria o emulador. Não há PATH persistente, credenciais, publicação ou serviços pagos habilitados. Uma nova compilação recria arquivos de build e exige espaço em disco.

## Documentação
- [Aplicativo principal e ambientes Firebase](docs/ETAPA2_AMBIENTES.md)
- [Plano](docs/PLANO_IMPLEMENTACAO.md)
- [Decisões](docs/DECISOES_TECNICAS.md)
- [Progresso e evidências](docs/PROGRESSO.md)
- [Relatório da etapa 1](docs/RELATORIO_ETAPA1.md)
- [Matriz de testes](docs/MATRIZ_TESTES.md)
- [Contrato funcional](docs/CONTRATO_FUNCIONAL.md)
- [Ambiente Windows](docs/AMBIENTE_WINDOWS.md)
- [Configurações externas](docs/CONFIGURACOES_EXTERNAS.md)
- [Diagnóstico de plataforma](probes/platform_probe/README.md)

Os resultados do diagnóstico não comprovam CT-01 a CT-13 no aplicativo final. Aparelhos físicos, serviços de nuvem e iOS têm validação própria.
