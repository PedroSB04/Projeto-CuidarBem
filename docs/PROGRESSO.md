# Estado da versão — 02/12/2026

## Validado

- Código funcional até SOS/acessibilidade e interface com mensagens comuns. Análise domínio/Flutter sem apontamentos; 26 testes domínio, 91 Flutter, 13 Node e 41 cenários locais backend/regras/HTTP/Tasks aprovados em 01/12. Não repetidos na revisão documental.
- APK release compilado, assinatura/hash inspecionados e instalação no Samsung API 33 registrada, preservando dados. Código executável inalterado desde c679b0c; metadados em [RELATORIO_ENTREGA.md](RELATORIO_ENTREGA.md).
- [Release v0.1.0](https://github.com/PedroSB04/Projeto-CuidarBem/releases/tag/v0.1.0) publicada sob autorização, com APK e SHA256SUMS.txt. Tag fixa em 06569025b2b628688ed967609a618f7bd4d1f74d. Digests dos assets, download público do APK e ZIP com arquivos essenciais conferidos.
- **Ensaio manual assistido em 02/12:** usuário extraiu o ZIP em nova pasta no disco D do mesmo computador. Capturas mostraram Node 22.23.5, JDK 21.0.13.1, Firebase CLI 15.37.0, instalação npm concluída, serviços nas portas 9099/8080/5001 e emulador identificado como emulator-5554. Houve falha inicial de carga da função; após nova tentativa, terminal B mostrou dois ciclos concluídos. Usuário confirmou que conseguiu testar o aplicativo e que “funcionou tudo”. Registro é relato de execução básica, sem inventário de fluxos ou observação detalhada de cada CT.
- Guia de instalação reescrito a partir dessas dúvidas: pasta interna/extração, APK separado, uma preparação por cópia, comandos individuais e resultados esperados, terminais A/B/C, caminho SDK antes da ativação, timeout inicial da reconciliação, checksum, instalação, abertura e retomada. Nove documentos consolidados; histórico removido continua recuperável pelo Git.

## Pendências reais

- Instalação em outro computador limpo e matriz detalhada de fluxos/dispositivos ainda não validadas. O ensaio em nova pasta no mesmo computador não substitui essa prova.
- Telefonia real, atendimento, condições completas de alarmes/bateria/reinício, iOS/VoiceOver e nuvem/push real continuam pendentes. TalkBack e integrações nativas têm os limites registrados no relatório.
- Exportação/importação completa e recuperação após falhas precisam de ensaio próprio. Não reiniciar banco vazio presumindo recuperação de cadastros.
- Nenhum faturamento, deploy Firebase ou publicação em lojas. Nenhuma validação assistencial ou impacto comunitário medido comprovado.

Próximo passo: registrar fluxos e condições efetivamente exercitados, ampliar testes restantes e reproduzir o [guia](INSTALACAO.md) em outra máquina. A branch main mantém a documentação atualizada; a tag e o APK v0.1.0 permanecem inalterados.

Verificação desta revisão: 20 blocos PowerShell do guia analisados sem erros, 33 links locais com destinos presentes, diff sem erros, prompt preservado e APK com hash original inalterado. Apenas documentação modificada, sem repetir testes automatizados de produto. Ensaio em emulador registrado por relato/capturas do usuário, não como execução automatizada pelo agente. As notas da Release passam a apontar para o guia atual da branch main; o ZIP da tag conserva a documentação da publicação.
