Para hospedar um servidor FiveM no Linux, utilize o binário FXServer junto com o gerenciador web txAdmin, que simplifica a configuração e administração. O processo envolve criar um usuário dedicado, instalar dependências como xz-utils e git, baixar os artefatos do repositório oficial da Cfx.re, configurar o arquivo server.cfg com a chave de licença e iniciar o serviço via systemd ou tmux para garantir a persistência.

Passos Essenciais para Instalação:

Preparação do Sistema: Instale as dependências necessárias (xz-utils, curl, git, screen ou tmux) e crie um usuário específico (ex: fivem) para executar o servidor, nunca como root. 
Baixar Artefatos: Obtenha a versão mais recente dos builds Linux na página de artefatos da Cfx.re, baixe o arquivo fx.tar.xz e extraia-o em um diretório dedicado (ex: ~/FXServer/server).
Configuração dos Dados: Clone o repositório oficial cfx-server-data em um diretório separado (ex: ~/FXServer/server-data) para obter os recursos básicos e o template de configuração. 
Arquivo server.cfg: Edite o server.cfg para definir o nome do servidor, portas (30120 TCP/UDP), o número máximo de clientes e, crucialmente, insira sua chave de licença gerada no Keymaster da FiveM. 
Execução e Persistência: Inicie o servidor executando ./run.sh no diretório dos binários; na primeira execução, o txAdmin será iniciado automaticamente. Configure um serviço systemd para reiniciar o servidor automaticamente em caso de falha ou reinicialização do sistema. 




https://docs.fivem.net/docs/server-manual/setting-up-a-server/


https://docs.fivem.net/docs/server-manual/setting-up-a-server-vanilla/#linux


