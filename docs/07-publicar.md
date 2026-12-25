# 7. Publicar o servidor

**Ao final:** qualquer jogador encontra o servidor e entra pela internet.

## Passo 1: teste a porta por dentro

Na VPS:

```bash
sudo /root/FIVEM/scripts/wan-check --yes
```

As linhas das seções 1 a 3 devem ser `[ok]`.

## Passo 2: teste a porta por fora

Testar da própria VPS não prova nada, porque o pacote não passa pela internet.

1. No **seu computador**:

   ```bash
   curl -s -o /dev/null -w '%{http_code}\n' http://<IP_DA_VPS>:30120/info.json
   ```

   O esperado é `200`.
2. De outros países: abra <https://check-host.net> e faça um teste **TCP port** com
   `<IP_DA_VPS>:30120`.
3. UDP só se confirma no jogo. Entre pelo FiveM e, na VPS, veja os contadores
   subirem:

   ```bash
   nft list chain inet filter input | grep 30120
   ```

| Resultado | Onde está o problema |
|---|---|
| Falha por dentro | o servidor não está no ar: `fivem log 100` |
| Funciona por dentro, falha por fora | nftables ou firewall do provedor ([capítulo 2](02-firewall-nftables.md)) |
| TCP funciona, mas o jogador não entra | `30120/udp` bloqueado em um dos dois firewalls |

## Passo 3: aponte um domínio (opcional)

No DNS do seu domínio, crie um registro:

| Tipo | Nome | Valor |
|---|---|---|
| A | `jogar` | `<IP_DA_VPS>` |

Na Cloudflare, deixe como **DNS only** (nuvem cinza). O proxy dela não repassa o
tráfego do jogo.

Os jogadores entram com:

```text
connect jogar.seudominio.com:30120
```

## Passo 4: preencha a página do servidor

Nome, descrição, tags e imagem da lista pública são configurados em
<https://portal.cfx.re>, e não no `server.cfg`.

Para aparecer na lista, o servidor precisa de `sv_lan false` (já está no
`server.cfg` do tutorial) e da porta `30120` acessível de fora. Pode levar alguns
minutos.

## Passo 5: revise a segurança

- [ ] `curl -m 5 http://<IP_DA_VPS>:40120` dá *timeout* (txAdmin fechado)
- [ ] `ss -lnt | grep 3306` mostra só `127.0.0.1`
- [ ] Login SSH por senha desligado
- [ ] `secrets.cfg` com permissão `600`
- [ ] Backup automático ligado ([capítulo 8](08-operacao.md))
- [ ] Lista de [segurança e governança](09-seguranca-e-governanca.md#confira-antes-de-abrir-ao-público) conferida
- [ ] Você sabe se o provedor tem proteção contra DDoS que cobre UDP

> Não publique o conteúdo do `/info.json`: ele traz um token ligado à sua license
> key.

**Próximo:** [8. Operação do dia a dia](08-operacao.md)
