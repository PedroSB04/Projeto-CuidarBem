# Revisão antes do primeiro push — 29/11/2026

Destino indicado pelo usuário: `https://github.com/PedroSB04/Projeto-CuidarBem.git`. Na imagem apresentada, o repositório está público. Nenhuma mudança de visibilidade foi solicitada ou realizada. Publicar o código no GitHub não publica o aplicativo nem implanta Firebase.

Conferidos `.gitignore`, índice e objetos alcançáveis do histórico local. No início: 7 commits e 223 blobs, sem arquivo rastreado que correspondesse às exclusões. Busca por valores reais da configuração local e padrões de chaves privadas, tokens GitHub/JWT, chaves Google/AWS, conta de serviço e senha em URL: nenhuma ocorrência detectada. Valores não foram impressos no relatório. Metadados usuais de autoria e caminhos de desenvolvimento permanecem no histórico/documentação.

Exclusões confirmadas: `firebase.local.json`, `android/app/google-services.json`, `.tools`, builds, logs e artefatos locais. Removidas duplicações e acrescentadas exclusões de runtime config, segredos locais, npmrc, certificados, APK/AAB/IPA, heap dumps, exportações Firebase e diretórios destinados a dados privados/backups. Bancos locais de desenvolvimento/exportação também ficam fora do Git. Lockfiles, regras, código, testes e documentação continuam versionados.

A conferência combina padrões, valores conhecidos e caminhos; não reconhece automaticamente qualquer dado pessoal em nomes arbitrários. Dados reais de saúde e novas credenciais devem permanecer fora do repositório, inclusive quando privado. Repetir a revisão antes de envios futuros se houver novos arquivos sensíveis.

`git ls-remote` confirmou destino acessível e vazio antes do primeiro envio. O push depende da autenticação GitHub do titular no computador; não colocar tokens na URL, em scripts ou no chat. Resultados finais serão registrados em `PROGRESSO.md`.
