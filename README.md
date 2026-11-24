# CuidarBem

Aplicativo comunitário de acompanhamento de saúde de idosos e cuidadores, em desenvolvimento com Flutter e Firebase.

## Estado atual
Autorizadas as etapas 0 (ambiente Windows/Android) e 1 (contrato funcional, políticas e provas de plataforma). A etapa 2 e a criação do aplicativo final/integrado aguardam nova autorização. O diagnóstico não usa pacientes fictícios para simular uma integração concluída.

- `prompt.md`: especificação original preservada.
- `packages/cuidarbem_domain`: políticas reais e testes independentes de Flutter/Firebase.
- `probes/platform_probe`: diagnóstico Flutter com plugins reais de notificações, TTS, áudio e ponte nativa de telefonia; não é o aplicativo final.
- `scripts`: toolchain local, ativação do terminal, validações e emulador.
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

Build de diagnóstico x64 para emulador:

```powershell
.\scripts\Build-Probe.ps1
.\scripts\Start-AndroidEmulator.ps1
```

SDKs/caches ficam em `.tools/`, ignorada pelo Git. Não há PATH persistente, credenciais, publicação ou serviços pagos habilitados.

O APK manual validado fica em `artifacts/local/cuidarbem-diagnostico-android-x64.apk`. A integração usa um APK que executa testes; não confundir com o diagnóstico manual. A prova de tela desligada/processo encerrado pode ser repetida com `scripts/Test-ProbeLockedAlarm.ps1` após instalar o APK manual no emulador.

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
