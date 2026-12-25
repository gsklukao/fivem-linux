# Como começar

Este tutorial leva você de uma VPS vazia a um servidor FiveM de roleplay no ar.
Siga os capítulos na ordem. Cada passo traz o comando, o resultado esperado e, no
fim do capítulo, os problemas comuns.

## Do que você precisa

| Item | Mínimo | Recomendado |
|---|---|---|
| VPS | 2 vCPU com SSE4.2, 4 GB de RAM, 40 GB de disco | 4 vCPU rápidas, 8 GB de RAM, 80 GB SSD |
| Sistema | Ubuntu 24.04 LTS | Ubuntu 24.04 LTS |
| Rede | IPv4 público | IPv4 público com proteção DDoS para UDP |
| Conta | [Cfx.re](https://portal.cfx.re) | a mesma |
| No seu PC | cliente SSH, GTA V e FiveM | o mesmo |

O FXServer depende muito da velocidade de um único núcleo. Prefira poucas vCPUs
rápidas a muitas lentas.

O Ubuntu 22.04 não serve sem adaptação: o MariaDB dele é mais antigo que o exigido
pelo Qbox.

Você precisa saber usar o terminal e editar um arquivo com `nano`.

## Valores que você vai trocar

Sempre que aparecer algo entre `< >`, troque pelo seu valor, sem os sinais:

| No tutorial | Troque por |
|---|---|
| `<IP_DA_VPS>` | o IPv4 público que o provedor informou |
| `<SEU_USUARIO>` | o usuário que você cria no capítulo 1 |
| `<SUA_CHAVE_PUBLICA>` | a linha do arquivo `.pub` da sua chave SSH |
| `<SUA_LICENSE_KEY>` | a key criada no portal Cfx.re |
| `<SEU_ID_FIVEM>` | o seu número de identificação FiveM (capítulo 5) |
| `<EX_MEMBRO>` | o usuário de quem saiu da equipe (capítulo 9) |
| `<NOME_DO_SERVIDOR>` | o nome público do seu servidor |
| `<ARQUIVO>`, `<RESOURCE>`, `<BUILD_ANTERIOR>` | o nome que o comando anterior listou |

## Os capítulos

| # | Capítulo | Resultado |
|---|---|---|
| 1 | [Preparar a VPS](01-preparar-vps.md) | SSH com chave e sistema atualizado |
| 2 | [Firewall com nftables](02-firewall-nftables.md) | só SSH e jogo abertos para a internet |
| 3 | [Instalar o FXServer](03-instalar-fxserver.md) | servidor sobe e aceita a license key |
| 4 | [Serviço e txAdmin](04-txadmin.md) | servidor liga com a VPS; painel por túnel SSH |
| 5 | [Banco de dados e Qbox](05-banco-e-qbox.md) | personagem, inventário e banco |
| 6 | [Recursos de roleplay](06-recursos.md) | roupas, documentos, carros, polícia, celular |
| 7 | [Publicar o servidor](07-publicar.md) | jogadores entram pela internet |
| 8 | [Operação do dia a dia](08-operacao.md) | backup, atualização e diagnóstico |
| 9 | [Segurança e governança](09-seguranca-e-governanca.md) | acessos, registros e resposta a incidentes |

## Regras de segurança

- Nunca rode o FXServer como root.
- Nunca abra as portas `40120` (txAdmin) e `3306` (banco) no firewall.
- Nunca coloque a license key ou a senha do banco em print, chat ou commit.
- Teste o SSH em outro terminal **antes** de fechar o atual, sempre que mexer em
  SSH ou firewall.
- Faça backup antes de instalar ou atualizar qualquer coisa.

## Precisa de ajuda?

Veja a tabela "Problemas comuns" do capítulo em que você está. Se não resolver,
abra uma [issue](https://github.com/gsklukao/fivem-linux/issues/new/choose) com a
versão do artefato, o Ubuntu, o passo e o trecho do log, sem segredos nem o seu IP.

**Comece agora:** [1. Preparar a VPS](01-preparar-vps.md)
