# CuidarBem

Aplicativo comunitário de acompanhamento de saúde de idosos e cuidadores, em desenvolvimento com Flutter e Firebase.

## Estado atual
Protótipo acadêmico da CSI991 — Projeto Integrador II / Sistemas de Informação / UFOP, em dupla, com entrega em 04/12/2026. Prioridade: APK Android; iOS é evolução futura, sem build/homologação executados. Não há publicação em lojas.

Etapas 0–8 implementadas nos limites documentados: autenticação, perfis/vínculos, tratamentos, doses, estoque, fila offline criptografada, lembretes/voz, painel/alertas, agenda de consultas/exames com jejum informado e SOS Android com revisão de acessibilidade. Roteiro manual de TalkBack confirmado pelo usuário; telefonia real ainda não testada. Etapa 9 é estabilização e entrega. O app principal está na raiz; código diagnóstico não é o app final.

O ambiente usa servidores Firebase locais no computador e Android USB. Em 01/12/2026 o usuário escolheu manter o plano original; alternativas Spark não aprovadas. Nuvem, push remoto real e comunicação pela internet ficam como evolução futura. Nenhum faturamento ou deploy realizado. A entrega incluirá instruções opcionais para emulador Android externo e APK compatível; não há ensaio dessa distribuição nesta etapa.

Começar pelo [uso local da etapa 3](docs/ETAPA3_USO.md), [tratamentos e estoque](docs/ETAPA4_USO.md) e [painel/reconciliação da etapa 6](docs/ETAPA6_USO.md). Não usar as instruções do diagnóstico abaixo para executar o aplicativo principal. Instalação limpa e roteiro final ainda serão ensaiados.

Etapa 8: análise Flutter sem apontamentos, 90 testes Flutter, 13 unitários Node, 41 cenários locais de integração/regras/HTTP/Tasks e três provas nativas SOS sem ligações aprovados. APK normal ARM64/debug instalado, checksum conferido no celular. Limites de CTs e condições não testadas: [relatório](docs/RELATORIO_ETAPA8.md). Uso: [SOS e acessibilidade](docs/ETAPA8_USO.md), [agenda](docs/ETAPA7_USO.md). Na demonstração, use **Ouvir sinal local — sem ligação**; não acione telefonia com números fictícios.

Entrega: [organização acadêmica e pitch](docs/ENTREGA_ACADEMICA.md), [rastreabilidade](docs/RASTREABILIDADE_ACADEMICA.md), [implantação](docs/IMPLANTACAO_ACADEMICA.md), [limitações](docs/LIMITACOES.md) e [alternativas Spark](docs/ALTERNATIVAS_SPARK.md). Usar dados fictícios; não é sistema de saúde homologado nem substitui acompanhamento real de medicamentos/emergências.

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
