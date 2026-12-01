# Plano de implantação/demonstração acadêmica

Decisão vigente em 01/12/2026: caminho local. A seção Spark é alternativa futura, não aprovada nem necessária para a entrega atual. Preparar instruções opcionais para dispositivo virtual instalado pelo avaliador; não confundir emulador Android com emuladores Firebase. APK ARM64 atual não comprova compatibilidade x86_64; essa distribuição e seu ensaio ficam para o fechamento da entrega.

Versão inicial, 30/11/2026. Plano não é registro de implantação concluída. Responsáveis por papel: autores (configuração, demonstração e documentação), titular Firebase (acesso/permissões/cotas), desenvolvedor (código/testes), professor (avaliação). Nomes serão preenchidos pelos autores. Não habilitar faturamento/publicar lojas.

## Caminho existente — computador e Android USB

1. Autores: clonar a revisão escolhida, conferir espaço, preparar ferramentas nas versões registradas em `AMBIENTE_WINDOWS.md`/`ETAPA2_AMBIENTES.md`. `.tools` não é distribuída pelo Git. Não instalar emulador Android.
2. Autores: seguir `ETAPA3_USO.md`, `ETAPA4_USO.md` e `ETAPA6_USO.md` para iniciar serviços locais, conectar o aparelho e executar reconciliação. Exportar dados voláteis antes de reiniciar servidores em uso.
3. Desenvolvedor/autores: executar análise e testes pertinentes, compilar o APK local; conferir instalação no aparelho e encaminhamento USB. `Connect-LocalAndroid.ps1` restaura encaminhamentos quando necessário, sem recompilar.
4. Autores: preparar contas e tratamentos fictícios pelo fluxo do aplicativo; não depender de fixtures administrativas como funcionalidade de produto. Ensaiar roteiro e registrar versão/APK, data, aparelho e resultados.
5. Autores: encerrar preservando/exportando o ambiente quando aplicável; manter dados, credenciais, logs sensíveis e APK fora do Git. Distribuir APK final por canal acordado após validação.

Esse caminho tem evidências anteriores, mas instalação limpa e roteiro final ainda não foram ensaiados. Não permite afirmar atendimento do requisito novo de internet entre Androids.

## Caminho Spark — condicionado à decisão de arquitetura

1. Titular: confirmar projeto real de testes no Spark, região, apps Android e acesso ao console. Fornecer configurações por arquivos locais ignorados; nunca enviar chave administrativa ao chat.
2. Titular: conferir Auth e-mail/senha e banco Firestore restrito. Não recriar banco existente nem usar regras abertas. Autores: conferir cotas oficiais antes da apresentação.
3. Desenvolvedor: implementar alternativa aprovada de `ALTERNATIVAS_SPARK.md`, separar ambientes e adaptar testes. Credencial do processador fica somente no PC, com menor privilégio viável.
4. Desenvolvedor/titular: revisar e obter autorização para publicar somente regras/índices necessários no projeto confirmado; isso não exige ativar Functions/Blaze. Não implantar regras de propostas ainda não implementadas.
5. Autores: manter processador ativo e testar dois Androids em redes distintas, pedidos pendentes, reconexão, revogação, concorrência e reinício. Registrar resultados, consumo e limitações; push real é prova separada.
6. Autores: gerar/instalar APK configurado para o ambiente aprovado, sem segredos, e repetir o roteiro completo. Só então registrar implantação concluída.

## Riscos e recuperação

| Risco | Medida / responsável |
| --- | --- |
| PC suspenso/processo parado | Autores mantêm sessão durante demonstração; aplicativo deve indicar pendência, recuperação idempotente ao retomar |
| Cota gratuita/rede indisponível | Titular monitora uso; autores ensaiam caminho local. Troca exige APK/ambiente coerentes e declaração explícita, sem migrar contas/dados automaticamente |
| Perda de dados locais | Exportar antes de parar servidores; conferir backup, sem apagar instância manual durante testes |
| Regras/credenciais incorretas | Desenvolvedor executa provas negativas; titular limita acesso e revoga credencial comprometida; nunca abrir escritas clínicas |
| Alarme/áudio bloqueado pelo SO | Autores verificam permissões manualmente e ensaiam no aparelho; documentar limitação em vez de prometer entrega |
| Código/documentação divergentes | Autores congelam revisão, revisam README, matriz e APK; commit validado, sem presumir GitHub atualizado |

Reversão Spark: parar o processador, restringir área de pedidos e revogar sua credencial se necessário, sem apagar dados clínicos. Retomar ambiente local somente pelo procedimento conhecido, com contas/armazenamento segregados. Não há migração automática de dados neste plano.
