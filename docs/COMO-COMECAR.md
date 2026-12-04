# Como começar

Este repositório é o registro de um servidor **FiveM em Linux** montado do zero:
instalação, txAdmin, MariaDB, Qbox, recursos base e o que quebrou no caminho.
Não é um "pack para copiar": é o caminho com as pedras marcadas.

> **Leia antes:** o que está aqui foi validado **em bancada** (boot limpo,
> `selftest 79/79`, banco conectado). O que depende de estar com alguém no jogo
> está marcado em [`VALIDACAO.md`](VALIDACAO.md) — e **não** é apresentado como
> pronto. Status por fase fica no topo do [README](../README.md#fases).

## Para quem é

- Quem já administra Linux (pacotes, systemd, permissões) e quer subir um servidor FiveM.
- Quem quer **entender** o que cada peça faz, para conseguir manter depois.
- Quem vai hospedar em **VPS ou máquina própria** com Ubuntu LTS.

**Não é para quem** quer um servidor pronto em 10 minutos, nem para quem nunca
usou terminal. Nada aqui depende de Windows.

## O que você termina com

Servidor de RP com Qbox no ar, `systemd` + `txAdmin`, MariaDB local, e a base de
recursos instalada (identidade/CNH, polícia/cadeia, garagem, casas, HUD, celular,
voz). Na referência: **46 resources**, artefato **38055**, Qbox **1.24.1**.

## Pré-requisitos

| Item | Mínimo | Recomendado |
|---|---|---|
| CPU | 2 vCPU com **SSE4.2** | 4 vCPU (alguns recursos compilam com AVX) |
| RAM | 4 GiB | 8–16 GiB |
| Disco | 40 GiB | 200 GB SSD |
| Sistema | Ubuntu 22.04/24.04 LTS | Ubuntu LTS mais recente |
| Acesso | root/sudo | — |
| Conta | [portal.cfx.re](https://portal.cfx.re) com license key | — |
| Rede | LAN já funciona; WAN é opcional | ver [`03-wan-f3.md`](03-wan-f3.md) |

O FXServer exige **SSE4.2**. Recursos que compilam binários com AVX2 (alguns
voice/anticheat/ML) podem falhar em CPU antiga — teste antes de prometer ao
jogador.

## Mapa: quero X → leia Y

| Quero… | Leia |
|---|---|
| Medir a máquina antes de instalar | [`_lab/f0-baseline.md`](_lab/f0-baseline.md) |
| Instalar pacotes, usuário e artefato | [`01-instalacao.md`](01-instalacao.md) · [`_lab/f1-install.md`](_lab/f1-install.md) |
| Subir o txAdmin (painel) | [`_lab/f2-txadmin.md`](_lab/f2-txadmin.md) |
| Atualizar o artefato sem perder dados | [`_lab/f2b-artifact-38055.md`](_lab/f2b-artifact-38055.md) |
| Instalar MariaDB + Qbox + ox | [`_lab/f4-qbox-mariadb.md`](_lab/f4-qbox-mariadb.md) |
| Migrar o schema com segurança | [`DECISOES/ADR-010-runner-de-migracao-e-hardening-do-banco.md`](DECISOES/ADR-010-runner-de-migracao-e-hardening-do-banco.md) |
| Saber qual tecla abre o quê | [`GUIA-RECURSOS.md`](GUIA-RECURSOS.md) |
| Saber o que ainda não foi testado | [`VALIDACAO.md`](VALIDACAO.md) |
| Abrir para a internet | [`03-wan-f3.md`](03-wan-f3.md) |
| Guardar senha e license key | [`SEGREDOS.md`](SEGREDOS.md) |
| Entender uma decisão de arquitetura | [`DECISOES/`](DECISOES/) |
| Ver um erro real e a correção | [`BUGS/`](BUGS/) e o índice do README |

## Caminho mínimo (5 passos)

1. **Baseline** — `hostnamectl`, `lsblk`, `free -h`, `ss -lntup`, `ip addr`.
   Guarde a saída: ela é o "antes" que você vai consultar quando algo quebrar.
2. **Instalação base** — usuário `fivem` sem login, `/opt/fivem`, artefato com
   SHA-256 conferido, `systemd` com sandbox. → [`01-instalacao.md`](01-instalacao.md)
3. **txAdmin** — painel em `40120` **só na LAN/tailnet**, nunca na WAN.
4. **Banco e framework** — MariaDB, `qbox`, `ox_lib`/`oxmysql`/`ox_inventory`/`ox_target`.
5. **Recursos** — identidade, polícia, garagem, casas, HUD, celular e voz,
   seguindo [`GUIA-RECURSOS.md`](GUIA-RECURSOS.md).

Cada passo tem uma nota de bancada correspondente em [`_lab/`](_lab/) com os
comandos reais e a saída. Quando o documento e o código divergirem, **o código
manda** — e a correção vale um PR.

## Convenções deste repositório

- **Todos os valores do host de referência são substituídos por genéricos:**
  IP público em `203.0.113.x`, LAN em `192.168.1.x`, interface WAN como `wan0`.
  Ajuste ao seu caso (`ens18`, `eth0`, `enp1s0`…).
- Nomes de resource `srv1_*` são do projeto de referência — renomeie se quiser,
  mas mantenha o `fxmanifest.lua` coerente.
- Toda nota de bancada segue a forma **sintoma → causa → correção → como evitar**.

## O que não fazer

- **Nunca** rode o FXServer como `root` (o `systemd` do repositório usa usuário dedicado).
- **Nunca** exponha `40120` (txAdmin) na WAN. Painel é LAN/tailnet.
- **Nunca** use `flush ruleset` no `nftables` se houver Tailscale na máquina:
  apaga as tabelas da VPN e derruba o acesso.
- **Nunca** cole license key, senha de banco ou webhook em issue, print ou commit.
- Não confie em "está concluído" sem ler [`VALIDACAO.md`](VALIDACAO.md).

## Como pedir ajuda

Abra uma issue usando um dos modelos (`Erro na instalação`, `Erro em resource`,
`Sugestão de documentação`). Inclua: versão do artefato, distribuição, o resource,
o trecho do log e **o que você esperava**. Para falha de segurança, veja
[`SECURITY.md`](../SECURITY.md) — não abra issue pública.
