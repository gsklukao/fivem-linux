# 2. Firewall com nftables

**Ao final:** a VPS aceita da internet só SSH e a porta do jogo. Todo o resto é
descartado.

| Porta | Protocolo | Uso | Internet |
|---|---|---|---|
| 22 | TCP | SSH | liberada |
| 30120 | TCP | FiveM: download de resources | liberada |
| 30120 | UDP | FiveM: jogo | liberada |
| 40120 | TCP | txAdmin | **fechada** (acesso por túnel SSH) |
| 3306 | TCP | MariaDB | **fechada** (só `127.0.0.1`) |

Rode tudo como root (`sudo -i`).

## Passo 1: libere as portas no painel do provedor

Muitos provedores têm um firewall próprio, fora da VPS (*Security Group*,
*Cloud Firewall*, *Network Firewall*). Se o seu tiver, libere nele a entrada de:

- `22/tcp`
- `30120/tcp`
- `30120/udp`

Se não houver essa opção no painel, siga para o próximo passo.

## Passo 2: desligue o UFW

UFW e um arquivo próprio de nftables ao mesmo tempo confundem. Use só o nftables:

```bash
command -v ufw >/dev/null && ufw disable
```

## Passo 3: guarde o estado atual

```bash
cp -a /etc/nftables.conf /root/nftables.conf.antes
{ echo 'flush ruleset'; nft list ruleset; } > /root/nftables-desfazer.nft
nft -c -f /root/nftables-desfazer.nft && echo "desfazer pronto"
```

## Passo 4: instale as regras

```bash
install -m 644 "$HOME/FIVEM/templates/nftables.conf" /etc/nftables.conf
```

Se o seu SSH usa outra porta, edite a linha `define PORTA_SSH = 22`. Confira a
porta em uso com:

```bash
sshd -T | grep '^port'
```

Valide o arquivo. Este comando **não** aplica nada, e nenhuma mensagem significa
que está certo:

```bash
nft -c -f /etc/nftables.conf
```

## Passo 5: aplique com desfazer automático

Se uma regra errada cortar o seu SSH, o estado anterior volta sozinho em 3
minutos:

```bash
systemd-run --on-active=3min --unit=desfazer-firewall \
  /usr/sbin/nft -f /root/nftables-desfazer.nft
nft -f /etc/nftables.conf
```

Agora, **em outro terminal**, abra uma conexão nova:

```bash
ssh <SEU_USUARIO>@<IP_DA_VPS>
```

- **Entrou:** cancele o desfazer e ative as regras no boot:

  ```bash
  systemctl stop desfazer-firewall.timer
  systemctl enable nftables
  ```

- **Não entrou:** espere os 3 minutos, entre de novo e revise a porta do SSH.

## Passo 6: confira

```bash
nft list chain inet filter input
```

A saída deve ter `policy drop` e as regras de `22`, `30120` TCP e `30120` UDP.
Não deve aparecer `40120` nem `3306`.

## Entenda as regras

- `policy drop`: o que não está liberado é descartado.
- `ct state established,related accept`: deixa voltar a resposta das conexões que
  a própria VPS abriu (como `apt` e downloads).
- As regras não citam interface porque a VPS tem uma só, a da internet. O que está
  liberado ali está liberado para o mundo.
- `counter` conta pacotes. Serve para saber se o jogador chega até a VPS.

## Quando precisar mudar

Edite `/etc/nftables.conf` e repita os passos 3 e 5. Para liberar outra porta,
acrescente uma linha antes do fecha-chaves da chain:

```nft
tcp dport 443 accept comment "HTTPS"
```

> Use sempre `nft -f`. Evite `systemctl restart nftables`: ele limpa **todas** as
> tabelas antes de recarregar, inclusive as do fail2ban.

## Problemas comuns

| Sintoma | O que fazer |
|---|---|
| Perdeu o SSH e o desfazer não rodou | entre pelo console do provedor e rode `nft -f /root/nftables-desfazer.nft` |
| `nft -c` aponta erro de sintaxe | a mensagem traz a linha; compare com `templates/nftables.conf` |
| As regras somem depois do reboot | `systemctl enable nftables` |
| Porta liberada aqui, mas fechada de fora | libere também no painel do provedor (passo 1) |

**Próximo:** [3. Instalar o FXServer](03-instalar-fxserver.md)
