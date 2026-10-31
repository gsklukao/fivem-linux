# Comandos FIVEM

Atalhos do CLI `/usr/local/bin/fivem` (funciona pra qualquer shell).

## Gestão do servidor

```bash
fivem start        # inicia
fivem stop         # para
fivem restart -y   # reinicia (sem prompt)
fivem status       # status + info.json
fivem boot         # mostra últimos boot logs
fivem log -f       # tail em tempo real
fivem console      # console via tmux/FIFO
```

## Jogadores e console

```bash
fivem players      # lista jogadores
fivem send "..."   # envia pro console (bloqueado em txAdmin mode, usar console)
fivem say "..."    # bloqueado em txAdmin mode
```

## Banco de dados

```bash
fivem db           # resumo do banco qbox (tabelas/tamanhos)
fivem db backup    # dump + gzip (mantém últimos 14)
```

## Edição rápida

```bash
fivem edit server.cfg
```

## Gate de fase

```bash
cd $HOME/FIVEM
./scripts/fase-check.sh f4c1
```

## Selftest manual

No console do txAdmin ou via `fivem console`:

```text
srv1_selftest
```

## Dicas

- Em modo txAdmin (monitor) **não** usar `fivem send/say`. Usar o console do txAdmin.
- Sempre reiniciar com `fivem restart -y`.
- Nunca usar `flush ruleset` no nftables (mata tabelas do Tailscale).
- Firewall: validar com `nft -c -f /etc/nftables.conf` e aplicar com `nft -f`.
