# FiveM no Linux: do zero ao servidor no ar

**by XxKingxX**

[![CI](https://github.com/gsklukao/fivem-linux/actions/workflows/ci.yml/badge.svg)](https://github.com/gsklukao/fivem-linux/actions/workflows/ci.yml)

Tutorial passo a passo para montar um servidor FiveM de roleplay numa **VPS com
Ubuntu**: firewall, txAdmin, MariaDB, Qbox, recursos, backup e atualização.

### [Comece aqui →](docs/COMO-COMECAR.md)

## Passo a passo

| # | Capítulo | O que você faz |
|---|---|---|
| 1 | [Preparar a VPS](docs/01-preparar-vps.md) | SSH com chave, atualizações e fail2ban |
| 2 | [Firewall com nftables](docs/02-firewall-nftables.md) | abre só SSH e a porta do jogo |
| 3 | [Instalar o FXServer](docs/03-instalar-fxserver.md) | baixa, configura e testa o servidor |
| 4 | [Serviço e txAdmin](docs/04-txadmin.md) | liga com a VPS e abre o painel por túnel SSH |
| 5 | [Banco de dados e Qbox](docs/05-banco-e-qbox.md) | instala MariaDB, framework e inventário |
| 6 | [Recursos de roleplay](docs/06-recursos.md) | roupas, documentos, carros, polícia, celular |
| 7 | [Publicar o servidor](docs/07-publicar.md) | testa de fora, domínio e lista pública |
| 8 | [Operação do dia a dia](docs/08-operacao.md) | backup, restauração, atualização e diagnóstico |
| 9 | [Segurança e governança](docs/09-seguranca-e-governanca.md) | papéis, auditoria, privacidade e incidentes |

## O que você vai ter

```text
Internet
   │
   ├── 22/tcp ────────── SSH (só com chave) ── túnel ──► txAdmin (40120)
   └── 30120/tcp+udp ─── FXServer
                            └── Qbox + ox ──► MariaDB (só 127.0.0.1)
```

- Servidor com usuário próprio, sem root, isolado pelo `systemd`
- Firewall que bloqueia tudo que não foi liberado
- Painel e banco fora da internet
- Troca de versão com volta rápida para a anterior
- Backup diário automático

## Do que você precisa

VPS com Ubuntu 24.04, 2 vCPU, 4 GB de RAM, 40 GB de disco e IPv4 público (recomendado:
4 vCPU e 8 GB), além de uma conta [Cfx.re](https://portal.cfx.re). Detalhes em
[Como começar](docs/COMO-COMECAR.md).

## O que tem no repositório

| Pasta | Conteúdo |
|---|---|
| [`docs/`](docs/) | o tutorial e guias de apoio |
| [`templates/`](templates/) | arquivos prontos: nftables, systemd, `server.cfg`, MariaDB e modelos de governança |
| [`scripts/`](scripts/) | backup, verificação de portas e migrations do banco |
| [`patches/`](patches/README.md) | ajustes em resources de terceiros |
| [`resources/local/`](resources/local/) | resources próprios (`srv1_*`) |
| [`docs/_lab/`](docs/_lab/README.md) | diário de laboratório: histórico, testes e pendências |
| [`kb/`](kb/) e [`tools/`](tools/) | ferramentas de desenvolvimento (opcionais) |

## Guias de apoio

- [Teclas, comandos e como testar cada recurso](docs/GUIA-RECURSOS.md)
- [Checklist de testes no jogo](docs/VALIDACAO.md)
- [Como guardar senhas e keys](docs/SEGREDOS.md)
- [Erros conhecidos e correções](docs/BUGS/README.md)
- [Estado do projeto e pendências](docs/_lab/estado-do-projeto.md)

## Links oficiais

- FXServer: <https://docs.fivem.net/docs/server-manual/>
- txAdmin: <https://docs.fivem.net/docs/server-manual/setting-up-a-server-txadmin/>
- Qbox: <https://docs.qbox.re/installation>
- ox: <https://overextended.dev>
- nftables: <https://wiki.nftables.org>
- Portal Cfx.re: <https://portal.cfx.re>

## Contribuir

Veja [`CONTRIBUTING.md`](CONTRIBUTING.md). Para falhas de segurança, siga
[`SECURITY.md`](SECURITY.md) e não abra issue pública.

## Licença

Código e scripts sob [MIT](LICENSE); documentação sob CC BY-SA 4.0. Recursos de
terceiros mantêm as licenças de origem.
