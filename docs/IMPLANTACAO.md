# Plano de implantação

Posição: 01/12/2026. Entrega 04/12/2026, ambiente local aprovado. Plano é orientação com responsáveis; não comprova execução em outro computador. Procedimento operacional: [INSTALACAO.md](INSTALACAO.md). APK e resultados: [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

## Responsáveis e sequência

| Passo | Responsável | Critério verificável |
| --- | --- | --- |
| Congelar código | Equipe de desenvolvimento | Commit identificado, análise/testes registrados, prompt intacto e segredos excluídos |
| Preparar ambiente de execução | Operador | Clone, toolchain/dependências restaurados, doctor Android sem erros bloqueantes, espaço disponível |
| Iniciar dados locais | Operador | Auth/Firestore/Functions locais saudáveis em loopback; sem serviços expostos na internet |
| Iniciar reconciliação | Operador | Watch-LocalCare ativo e ciclo local concluído; limitações de Tasks explícitas |
| Preparar Android | Proprietário do aparelho/computador | USB autorizado manualmente ou AVD externo iniciado; ID listado e ADB reverse funcionando |
| Instalar APK | Operador | Hash conferido, ABI compatível, assinatura aceita, dados preservados; app abre |
| Preparar demonstração | Equipe responsável | Contas fictícias verificadas, vínculo real no ambiente, tratamento/agenda e permissões manuais |
| Aceitar versão | Equipe responsável | Roteiro reproduzido, falhas/pendências registradas; não confundir prova local com nuvem |
| Encerrar e recuperar | Operador do backend | Exportação confirmada antes de desligar; próxima sessão importa dados privados sem publicá-los |

Publicação do código no GitHub e distribuição do APK exigem revisão da versão; este procedimento não executa deploy nem publica uma release remota automaticamente.

## Topologia e operação

Computador executa serviços Firebase e rotina de reconciliação; Android acessa endpoints loopback por ADB. A interface não exige manter `flutter run` ativo após instalar APK, mas operações remotas precisam do computador/cabo ou AVD com reverse. Não há servidor público ou sincronização homologada pela internet.

APK release de desenvolvimento usa certificado local de desenvolvimento. Não distribuir chave privada. APK compilado em outra máquina pode ter assinatura diferente. AVD deve ser instalado externamente pelo operador, com x86_64 no Windows x64; não foi instalado neste repositório. Telefonia real deve ser avaliada em aparelho apropriado, somente com consentimento e nunca contra emergência/número fictício.

## Riscos, prevenção e recuperação

| Risco | Prevenção / recuperação | Responsável |
| --- | --- | --- |
| PC suspenso ou backend parado | Manter alimentação/processos durante sessão; retomar serviços e sincronizar intenções idempotentes | Operador |
| Cabo/reverse perdido | Reconectar e repetir Connect para o ID correto; não reinstalar como primeira medida | Operador |
| Perda de dados dos emuladores | Exportar ao encerrar; importar backup confirmado, não sobrescrever sem conferência | Equipe responsável |
| Assinatura incompatível | Atualizar com APK do mesmo certificado; preservar pendências antes de qualquer reinstalação | Equipe responsável |
| SDK/portas/espaço indisponíveis | Conferir pré-requisitos e processos existentes; não apagar dados nem parar serviço desconhecido | Proprietário da máquina |
| Alarme bloqueado pelo SO | Conferir permissões/bateria manualmente, documentar estado observado e não prometer pontualidade | Equipe responsável |
| Dados sensíveis em vídeo/log | Dados fictícios, revisão do material e exclusão de dumps/links/tokens | Equipe responsável |
| Expectativas de nuvem/push/iOS | Informar suporte e limitações na documentação de operação e versão | Equipe responsável |

Rollback: manter APK anterior com checksum e revisão correspondente em canal privado de entrega, sincronizar/exportar antes da troca. Android pode impedir downgrade; não executar desinstalação automática nem prometer migração inversa de dados. Histórico de código permite recompilar revisão anterior, sujeito a compatibilidade de schema/assinatura.

## Evolução futura

Implantação permanente exige nova decisão de ambiente, configuração Firebase/Google Cloud, segurança, IAM, App Check, regras/índices, retenção/backup, transporte Tasks/FCM/Scheduler e ensaios entre dispositivos. Custos e pré-requisitos devem ser avaliados pelo titular antes de qualquer habilitação. Alternativas Spark foram analisadas e não adotadas; discussão histórica recuperável pelo Git até c679b0c. Nenhum faturamento foi habilitado.
