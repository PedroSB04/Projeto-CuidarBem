# Estado da entrega — 02/12/2026

## Validado

- Código funcional até SOS/acessibilidade, interface com mensagens comuns e documentação consolidada. Sem mudança de arquitetura, faturamento ou deploy.
- Análise domínio/Flutter sem apontamentos; 26 testes de domínio, 91 Flutter, 13 Node e 41 cenários locais backend/regras/HTTP/Tasks aprovados em 01/12. Não repetidos na limpeza exclusivamente documental de 02/12.
- APK release compilado, assinatura inspecionada e instalado no Samsung API 33 com dados preservados. Hash do pacote instalado coincide com o artefato. Metadados em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).
- Removidos diagnóstico antigo e scripts exclusivos. Limpeza adicional autorizada em 02/12: 33 documentos redundantes e dois JSONs do diagnóstico inicial removidos, dez documentos finais mantidos; decisões e este estado resumidos. Histórico recuperável pelo Git até c679b0c. Código/APK/testes preservados; não foram executados novamente por uma revisão exclusivamente documental. Conferidos links, diff e hash original do prompt.

## Pendências reais

- Backend local estava desligado na retomada; usuário consultado sobre iniciar seu ambiente habitual ou um novo fictício. Roteiro conectado/revisão visual manual do release não executados; não reiniciar ambiente vazio presumindo recuperação dos cadastros.
- Instalação limpa externa, AVD externo, telefonia real, iOS/VoiceOver e nuvem/push real não validados. TalkBack e provas nativas anteriores têm os limites registrados no relatório.
- [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0) publicada em 02/12 após autorização, como pré-lançamento, com APK e SHA256SUMS.txt. Tag aponta para 06569025b2b628688ed967609a618f7bd4d1f74d; código executável inalterado desde c679b0c. Tamanho/digest dos dois assets conferidos pela API antes de publicar. Download público do APK repetido e hash conferido; ZIP da tag baixado e arquivos essenciais presentes. Guia reorganizado para backend com Node/JDK/Firebase CLI e Android Studio/ADB, sem Flutter obrigatório no caminho do APK pronto. Não existe validação assistencial ou impacto medido comprovado.
- Código executável registrado em c679b0c; documentação e Release enviadas ao GitHub sob autorização. A tag v0.1.0 permanece fixada em 06569025b2b628688ed967609a618f7bd4d1f74d; registros posteriores de verificação podem existir na branch main sem alterar o APK publicado.

Revisão documental: removido o roteiro de apresentação; implantação e rastreabilidade renomeadas sem sufixo de contexto. Nove documentos mantidos. Instruções do emulador ampliadas com criação do AVD, identificação, conexão, instalação, abertura e diagnóstico. Código e APK preservados; execução no emulador continua não validada.

Verificações desta revisão: 29 links locais válidos, diff sem erros, prompt original intacto e hash do APK inalterado. Varredura textual do inventário de 238 arquivos versionáveis sem achados dos padrões/valores conhecidos pesquisados. Testes de produto não repetidos por ausência de alterações executáveis.

Verificações da distribuição: 11 blocos PowerShell do guia analisados sem erros de sintaxe; 32 links locais válidos; publicação e downloads públicos verificados, incluindo o conteúdo UTF-8 do checksum. Nenhum AVD foi instalado/iniciado nesta máquina. O preparo de backend sem Flutter foi documentado a partir dos instaladores existentes, sem alegar execução completa em máquina limpa. Nenhuma suíte de produto foi repetida nessa revisão documental/de distribuição.

Próxima verificação: retomar backend conscientemente e conferir os fluxos de acesso, vínculos, tratamentos, doses, estoque e agenda. Procedimento: [INSTALACAO.md](INSTALACAO.md).
