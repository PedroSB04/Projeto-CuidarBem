# CuidarBem

Aplicativo comunitário de acompanhamento de saúde de idosos e cuidadores, em desenvolvimento com Flutter e Firebase.

## Estado atual
Autorizadas as etapas 0 (ambiente Windows/Android) e 1 (contrato funcional, políticas e provas de plataforma). A etapa 2 e a criação do aplicativo final/integrado aguardam nova autorização. O diagnóstico não usa pacientes fictícios para simular uma integração concluída.

- `prompt.md`: especificação original preservada.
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

Para abrir o diagnóstico, inicie primeiro seu emulador externo pelo Android Studio (ou conecte um aparelho de teste autorizado). No terminal ativado:

```powershell
flutter devices
cd probes/platform_probe
flutter run
```

Se houver vários dispositivos, use `flutter run -d ID`, substituindo `ID` pelo identificador listado. Orientação de instalação externa em [Ambiente Windows](docs/AMBIENTE_WINDOWS.md).

O emulador local, sua imagem, AVD, APKs e artefatos temporários foram removidos em 25/11/2026 a pedido do usuário. Código e evidências históricas textuais foram preservados. Flutter, Android SDK de compilação e caches de dependências permanecem em `.tools/`, ignorada pelo Git; não incluem mais um dispositivo virtual. Nenhum script instala ou cria o emulador. Não há PATH persistente, credenciais, publicação ou serviços pagos habilitados. Uma nova compilação recria arquivos de build e exige espaço em disco.

## Documentação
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
