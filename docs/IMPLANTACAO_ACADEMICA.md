# Plano de implantação acadêmica

Posição: 01/12/2026. Entrega 04/12/2026, ambiente local aprovado. Plano é orientação com responsáveis; não comprova execução em outro computador. Procedimento operacional: [INSTALACAO.md](INSTALACAO.md). APK e resultados: [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).

## Responsáveis e sequência

| Passo | Responsável | Critério verificável |
| --- | --- | --- |
| Congelar código | Desenvolvedor/autores | Commit identificado, análise/testes registrados, prompt intacto e segredos excluídos |
| Preparar máquina avaliadora | Autores ou professor | Clone, toolchain/dependências restaurados, doctor Android sem erros bloqueantes, espaço disponível |
| Iniciar dados locais | Autores ou professor | Auth/Firestore/Functions locais saudáveis em loopback; sem serviços expostos na internet |
| Iniciar reconciliação | Autores ou professor | Watch-LocalCare ativo e ciclo local concluído; limitações de Tasks explícitas |
| Preparar Android | Proprietário do aparelho/computador | USB autorizado manualmente ou AVD externo iniciado; ID listado e ADB reverse funcionando |
| Instalar APK | Autores ou professor | Hash conferido, ABI compatível, assinatura aceita, dados preservados; app abre |
| Preparar demonstração | Autores | Contas fictícias verificadas, vínculo real no ambiente, tratamento/agenda e permissões manuais |
| Aceitar versão | Autores/professor | Roteiro reproduzido, falhas/pendências registradas; não confundir prova local com nuvem |
| Encerrar e recuperar | Operador do backend | Exportação confirmada antes de desligar; próxima sessão importa dados privados sem publicá-los |

Nomes/matrículas devem ser preenchidos pelos autores. Publicação do código no GitHub e distribuição do APK exigem revisão final; esta etapa não executa deploy nem publica uma release remota automaticamente.

## Topologia e operação

Computador executa serviços Firebase e rotina de reconciliação; Android acessa endpoints loopback por ADB. A interface não exige manter `flutter run` ativo após instalar APK, mas operações remotas precisam do computador/cabo ou AVD com reverse. Não há servidor público ou sincronização homologada pela internet.

APK release acadêmico usa certificado local de avaliação. Não distribuir chave privada. APK compilado em outra máquina pode ter assinatura diferente. AVD deve ser instalado externamente pelo avaliador, com x86_64 no Windows x64; não foi instalado neste repositório. Telefonia real deve ser avaliada em aparelho apropriado, somente com consentimento e nunca contra emergência/número fictício.

## Riscos, prevenção e recuperação

| Risco | Prevenção / recuperação | Responsável |
| --- | --- | --- |
| PC suspenso ou backend parado | Manter alimentação/processos durante sessão; retomar serviços e sincronizar intenções idempotentes | Operador |
| Cabo/reverse perdido | Reconectar e repetir Connect para o ID correto; não reinstalar como primeira medida | Operador |
| Perda de dados dos emuladores | Exportar ao encerrar; importar backup confirmado, não sobrescrever sem conferência | Autores |
| Assinatura incompatível | Atualizar com APK do mesmo certificado; preservar pendências antes de qualquer reinstalação | Autores/avaliador |
| SDK/portas/espaço indisponíveis | Conferir pré-requisitos e processos existentes; não apagar dados nem parar serviço desconhecido | Proprietário da máquina |
| Alarme bloqueado pelo SO | Conferir permissões/bateria manualmente, documentar estado observado e não prometer pontualidade | Autores |
| Dados sensíveis em vídeo/log | Dados fictícios, revisão do material e exclusão de dumps/links/tokens | Autores |
| Nuvem/push/iOS esperados na avaliação | Declarar limites no README, vídeo e relatório antes da demonstração | Autores |

Rollback: manter APK anterior com checksum e revisão correspondente em canal privado de entrega, sincronizar/exportar antes da troca. Android pode impedir downgrade; não executar desinstalação automática nem prometer migração inversa de dados. Histórico de código permite recompilar revisão anterior, sujeito a compatibilidade de schema/assinatura.

## Evolução futura

Implantação permanente exige nova decisão de ambiente, configuração Firebase/Google Cloud, segurança, IAM, App Check, regras/índices, retenção/backup, transporte Tasks/FCM/Scheduler e ensaios entre dispositivos. Custos e pré-requisitos devem ser avaliados pelo titular antes de qualquer habilitação. Alternativas Spark foram analisadas e não adotadas; [ALTERNATIVAS_SPARK.md](ALTERNATIVAS_SPARK.md) permanece histórico de avaliação. Nenhum faturamento foi habilitado.
