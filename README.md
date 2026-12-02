# CuidarBem

Aplicativo Android para organizar rotinas de medicamentos e facilitar o acompanhamento entre idosos e cuidadores. Desenvolvido em Flutter e Firebase, com foco em acessibilidade, privacidade e integridade dos registros.

> A entrega usa backend local no computador. Não é sistema de saúde homologado nem substitui acompanhamento de medicamentos ou serviços reais de emergência. Demonstrações usam dados fictícios. iOS, implantação em nuvem e push remoto real não estão validados.

## Comece aqui

**[Baixar o APK pronto — v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0)**. Não precisa compilar o app. O [guia de instalação](docs/INSTALACAO.md) explica como baixar os arquivos, preparar o backend e instalar no celular ou emulador, sem Flutter no caminho do APK pronto.

| Objetivo | Documento |
| --- | --- |
| Instalar ferramentas, executar por USB ou emulador, gerar APK | [Instalação passo a passo](docs/INSTALACAO.md) |
| Entender componentes e modelo de dados | [Arquitetura](docs/ARQUITETURA.md) |
| Reproduzir verificações e interpretar resultados | [Testes](docs/TESTES_ENTREGA.md) |
| Conferir limitações, próximos passos e implantação | [Relatório de entrega](docs/RELATORIO_ENTREGA.md) |
| Localizar requisitos e evidências CT-01 a CT-13 | [Rastreabilidade](docs/RASTREABILIDADE.md) |

## Funcionalidades

- Cadastro, login, recuperação/verificação de e-mail, perfis Idoso/Cuidador.
- Vínculos por convite temporário de uso único, código/QR, múltiplos cuidadores e revogação.
- Tratamentos por dias/horários, região dos horários, doses e histórico.
- Confirmação de tomada, dose não tomada e até dois adiamentos; estoque atualizado atomicamente no backend, com prevenção de duplicidade.
- Registros pendentes em armazenamento local criptografado e sincronização explícita.
- Lembretes locais, fala pt-BR e controle de áudio, sujeitos às permissões/restrições Android.
- Resumo do cuidador, alertas de atraso/estoque, consultas/exames e instruções de jejum informadas pelo responsável.
- Contato SOS protegido, sinal local e telefonia Android com permissão ou confirmação pelo discador.
- Fontes ampliadas sem limite artificial de escala, botões grandes, navegação visível e rótulos semânticos.

## Como funciona

Flutter usa **Cubit/flutter_bloc** para estado e separa telas, casos de uso, repositórios e integrações. Firebase Authentication identifica usuários; regras Firestore protegem leituras. Escritas privilegiadas passam pelas Cloud Functions Node.js, que validam acesso, vínculo, origem e versão. Doses/estoque são transacionais e idempotentes.

Na entrega, Auth, Firestore e Functions são executados pelos **emuladores Firebase no computador**, sem deploy. A rotina `Watch-LocalCare.ps1` executa reconciliação local; Tasks/outbox permanecem na arquitetura. O celular ou AVD usa `adb reverse` para acessar esses serviços. **Um APK instalado não torna o backend independente do computador.** Alarmes previamente agendados e contato SOS guardado têm comportamento local, com limites descritos no relatório.

```mermaid
flowchart LR
    Tela[Flutter / Cubit] --> Repo[Repositórios]
    Repo --> Auth[Authentication local]
    Repo --> Func[Functions locais]
    Repo --> DB[Firestore / regras]
    Func --> DB
    Func --> Outbox[Tasks / outbox / reconciliação]
    Repo --> Cache[SQLCipher por conta]
    Tela --> Android[Alarmes / TTS / SOS Android]
```

## Desenvolvimento — execução em debug com ambiente completo

Na raiz, abra uma sessão temporária PowerShell, ative as ferramentas e restaure dependências:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass
. .\scripts\Enter-DevEnvironment.ps1
.\scripts\Restore-Stage2.ps1
```

Terminal A: backend local. Não reinicie serviços já ativos sem preservar seus dados.

```powershell
firebase emulators:start --project demo-cuidarbem --only auth,firestore,functions --export-on-exit=emulator-data
```

Terminal B, também na raiz/com ambiente ativado:

```powershell
.\scripts\Watch-LocalCare.ps1
```

Terminal C: celular USB autorizado ou emulador externo já iniciado. Substitua `ID` pelo identificador listado:

```powershell
flutter devices
.\scripts\Connect-LocalAndroid.ps1 -DeviceId ID
.\scripts\Run-LocalAndroid.ps1 -DeviceId ID
```

O backend local não exige credenciais administrativas nem plano pago. Não há conta padrão: cadastre usuários fictícios. A verificação de e-mail é aberta pelo link exibido no terminal Firebase; não há envio real de e-mail. O guia completo explica instalação do SDK, emulador externo, persistência dos dados e problemas comuns.

## APK de entrega

Disponível na [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0), com [APK](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/CuidarBem-0.1.0.apk) e [checksum SHA-256](https://github.com/PedroSB04/Projeto-CuidarBem/releases/download/v0.1.0/SHA256SUMS.txt). O download é separado do clone/ZIP de código-fonte. O backend continua local e deve estar ativo durante o uso conectado.

Para recompilar, opcionalmente:

```powershell
.\scripts\Build-Delivery.ps1
# Para gerar e instalar num dispositivo autorizado/iniciado:
.\scripts\Build-Delivery.ps1 -DeviceId ID
```

Artefato: `build/app/outputs/flutter-apk/app-release.apk`, ARM64 + x86_64, modo release, backend local. Assinado com certificado de desenvolvimento, sem chave de loja. Certificados de máquinas diferentes podem impedir atualização sobre instalação anterior; preserve operações pendentes. APK, certificados e configurações privadas ficam fora do Git; a distribuição do binário é separada do código-fonte. Consulte o relatório para o hash e os resultados verificados.

## Testes

```powershell
.\scripts\Test-Delivery.ps1
```

Inclui domínio, análise Flutter, testes unitários/widgets, sintaxe Node, unitários e Firebase isolado para regras/Functions/HTTP/Tasks. Testes HTTP completos exigem configuração de cliente local ignorada; detalhes em [Testes](docs/TESTES_ENTREGA.md). Não concedem permissões nem realizam ligações. Suítes nativas Android são separadas.

Etapa 9: **91 testes Flutter, 26 testes de domínio, 13 unitários Node e 41 cenários locais de backend aprovados**, com análise estática sem apontamentos. Etapa 8 registrou três provas nativas SOS sem chamadas e TalkBack manual confirmado pelo usuário. Esses números não aprovam integralmente todos os CTs: [resultados da etapa 9](docs/RELATORIO_ENTREGA.md) distinguem o que foi repetido, falhou, foi corrigido ou permanece pendente.

## Organização do código

```text
lib/
  application/       # Cubits, sincronização e políticas de aplicação
  models/            # Modelos tipados
  services/          # Firebase, armazenamento, notificações e pontes
  views/             # Telas comuns, idoso/ e cuidador/
packages/cuidarbem_domain/  # Políticas independentes e testes
android/             # Integração nativa e build Android
ios/                 # Estrutura para evolução futura, não homologada
functions/           # index.js, serviços Node e testes de backend
test/                # Unitários e widgets Flutter
integration_test/    # Provas com plugins/dispositivo real
test_driver/         # Driver de integração
scripts/             # Instalação local, build, execução e testes
docs/                # Documentação de instalação, arquitetura e manutenção
```

`prompt.md` é a especificação original preservada. Decisões vigentes estão em [DECISOES_TECNICAS.md](docs/DECISOES_TECNICAS.md), regras detalhadas em [CONTRATO_FUNCIONAL.md](docs/CONTRATO_FUNCIONAL.md) e pendências em [PROGRESSO.md](docs/PROGRESSO.md). Os planos, guias e relatórios por etapa foram removidos da entrega; permanecem recuperáveis pelo Git até `c679b0c`. O índice de leitura é a tabela “Comece aqui” deste README.

## Segurança e limites

Não versionar `.tools`, `node_modules`, build, dumps, arquivos Firebase reais ou chaves de assinatura. Não expor emuladores na internet. Não há credencial administrativa no APK. Leitura depende de identidade/vínculo; escritas clínicas seguem backend confiável. Registro salvo no celular não equivale a registro sincronizado; revogação remota só chega a aparelho offline após reconexão.

Telefonia real, iOS/VoiceOver, push em nuvem, dois aparelhos pela internet e todas as condições de bateria/tela bloqueada não estão homologados. Na apresentação use **Ouvir sinal local — sem ligação**; não disque números fictícios. Consulte [limitações](docs/RELATORIO_ENTREGA.md) e [plano de implantação](docs/IMPLANTACAO.md).

Referências oficiais: [Flutter Android](https://docs.flutter.dev/deployment/android), [Firebase Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure), [AVDs no Android Studio](https://developer.android.com/studio/run/managing-avds).
