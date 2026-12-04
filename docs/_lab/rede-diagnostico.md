# Rede: diagnóstico de link, firewall, DNS e relógio (exemplo)

Roteiro para quando o servidor "está lento" ou "cai a conexão". Os endereços,
números e saídas abaixo são **ilustrativos**: meça o seu ambiente.

Três causas que costumam se misturar: **porta aberta sem querer**, **perda de
pacotes no link** e **relógio dessincronizado**.

---

## 1. Tráfego de saída

Liste quem fala com quem antes de suspeitar de vazamento:

```bash
ss -tunp
nft list ruleset
```

Um pico de download costuma ser atualização de pacotes. Confira o histórico do
`apt` no mesmo horário.

---

## 2. Porta de jogo aberta na WAN

Numa chain `input` com `policy drop`, uma regra **sem `iif`** vale para todas as
interfaces, inclusive a WAN:

```nft
tcp dport 30120 accept        # errado: abre para a internet inteira
iifname "lan1" tcp dport 30120 accept   # certo: só a LAN
```

Depois de editar, valide e aplique:

```bash
nft -c -f /etc/nftables.conf
nft -f /etc/nftables.conf
nft list chain inet filter input | grep -vE 'iif|^table|^}'
```

> Conectar no próprio IP público a partir do servidor **não é teste**: o pacote
> sai pelo loopback. A fonte de verdade é o ruleset.

---

## 3. DNS lento por perda de pacotes

Meça salto a salto, do modem até um destino externo:

| Salto | Perda (exemplo) | Como ler |
|---|---|---|
| Modem `192.168.0.1` | 0% | rede local saudável |
| Primeiro salto do provedor `203.0.113.1` | 0% | acesso saudável |
| Destino externo `1.1.1.1` | 30% | perda acima do acesso: provedor |

ICMP em roteador de operadora é limitado de propósito. Confirme com
retransmissão TCP (`nstat -az TcpRetransSegs TcpOutSegs`) durante um download:
saudável fica abaixo de 0,5%.

Sob perda, consulta DNS por UDP é tentativa única. DNS sobre TLS mantém a
conexão e retransmite (`unbound`):

```conf
forward-zone:
    name: "."
    forward-tls-upstream: yes
    forward-addr: 1.1.1.1@853#cloudflare-dns.com
    forward-addr: 8.8.8.8@853#dns.google
```

```conf
server:
    serve-expired: yes
    prefetch: yes
    tls-cert-bundle: "/etc/ssl/certs/ca-certificates.crt"
```

---

## 4. Relógio dessincronizado

```
$ chronyc tracking
Stratum         : 0
Leap status     : Not synchronised
```

Relógio errado quebra TLS, a ordem dos logs e o licenciamento do FiveM. Se as
fontes padrão (NTS) estiverem inalcançáveis, use fontes próximas, por exemplo
as do NTP.br:

```
server a.st1.ntp.br iburst
server c.st1.ntp.br iburst
```

---

## 5. Conexão PPPoE que cai

Com `lcp-echo-failure` baixo, poucos pacotes perdidos já derrubam a sessão, e
toda conexão TCP morre junto:

```
lcp-echo-interval 20
lcp-echo-failure 10     # tolerância maior em link com perda
```

Se um script de reconexão recarrega o firewall, a queda **parece** ser culpa do
firewall. Antes de mexer nas regras, conte os descartes com `counter`.

---

## 6. Evidência e rollback

- Registre perda e latência de tempos em tempos (cron + CSV). Isso é a prova
  para abrir chamado no provedor.
- Copie `nftables.conf`, a configuração do `unbound` e as fontes do `chrony`
  antes de alterar, e teste a volta.
