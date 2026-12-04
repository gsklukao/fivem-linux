# 03 — Publicar na WAN (Fase F3)

> **Aviso de escopo:** a F3 **não foi validada** no host de referência (que
> ficou só em LAN). Este documento é um **guia de decisão** montado a partir de
> medições reais do link e de um vazamento de porta que aconteceu — não é um
> "copiar e colar funcionou".

Abrir a `30120` muda o modelo de ameaça: o servidor passa a ser alcançável por
qualquer um. Antes de abrir, decida **se** precisa abrir.

## Passo 0 — Diagnóstico: seu link permite?

Três perguntas, nesta ordem. Se a resposta da primeira for "não", nenhuma regra
de porta resolve.

```bash
curl -s https://api.ipify.org; echo          # IP que a internet vê
ip -br addr show scope global                # IP nas interfaces
ip route get 1.1.1.1                         # qual interface sai
```

| Resultado | Leitura |
|---|---|
| IP do `curl` aparece numa interface | você tem IP público — siga para o Passo 1 |
| IP do `curl` **não** aparece em nenhuma interface | NAT do provedor ou CGNAT — Passo 6 |
| Interface WAN em `100.64.0.0/10` | CGNAT quase certo |
| `traceroute` com vários saltos privados antes da internet | CGNAT / NAT duplo |

Teste de portas bloqueadas (alguns provedores bloqueiam mesmo com IP público):

```bash
sudo nmap -Pn -p 30120 <IP_PUBLICO>    # de outra rede, não da própria
```

## Passo 1 — Nome fixo com DDNS

O IP residencial muda. Sem DDNS, todo restart de link quebra o endereço que você
divulgou.

| Serviço | Custo | Observação |
|---|---|---|
| DuckDNS | grátis | subdomínio `seunome.duckdns.org`, atualização por `curl`/cron |
| Cloudflare | grátis (DNS) | API token, registro tipo A atualizado por script |
| No-IP | grátis com confirmação mensal | hostname expira se não confirmar |

Atualização via cron (exemplo DuckDNS):

```bash
# /etc/cron.d/ddns — a cada 5 min
*/5 * * * * root curl -fsS "https://www.duckdns.org/update?domains=SEUDOMINIO&token=SEUTOKEN" > /dev/null
```

Guarde o token em arquivo `600`, nunca no repositório.

## Passo 2 — Redirecionar as portas no roteador

O FiveM usa **duas** portas no mesmo número, protocolos diferentes:

| Porta | Protocolo | Para quê |
|---|---|---|
| 30120 | **TCP** | HTTP do servidor (`/info.json`, recursos) |
| 30120 | **UDP** | jogo (OneSync) |
| 40120 | TCP | txAdmin — **não redirecione** |

Passos genéricos (o menu muda de nome, a lógica não):

1. Reserve um IP fixo para o servidor no DHCP do roteador (evita regra órfã).
2. Crie duas regras: `30120 TCP → IP_DO_SERVIDOR:30120` e `30120 UDP → IP_DO_SERVIDOR:30120`.
3. Não crie regra para `40120`. Painel é LAN/tailnet.
4. Anote a data e a regra — daqui a três meses você não vai lembrar.

> Provedores que entregam o modem em **bridge** exigem o redirecionamento no
> roteador que faz a autenticação/DHCP, não no modem. Se o seu modem é roteado, a regra
> fica nele.

## Passo 3 — DMZ: por que não

DMZ manda **todo** tráfego não solicitado para um IP — inclusive o que você não
quer expor.

| DMZ expõe | Consequência |
|---|---|
| `40120` (txAdmin) | painel administrativo acessível da internet |
| SSH | força bruta e tentativa de exploração |
| Qualquer serviço futuro | você abre sem saber |

Se você **precisa** de DMZ por limitação do modem, a regra é: o IP em DMZ só
aceita o que o firewall do host permitir, e o firewall é `DROP` por padrão.
Nunca aponte DMZ para uma máquina com painel aberto.

## Passo 4 — Firewall do host (o erro que já aconteceu)

Regra sem `iif` (interface de entrada) vale para **qualquer** interface — foi
assim que a `30120` vazou para a WAN antes da hora:

```nft
# errado: aceita de qualquer lugar, inclusive WAN
tcp dport 30120 accept
```

```nft
# certo: só na LAN/tailnet. WAN fica para a F3, explícita e separada
iifname { "lan1", "tailscale0" } tcp dport 30120 accept
iifname { "lan1", "tailscale0" } udp dport 30120 accept
```

Quando decidir abrir (e só então):

```nft
iifname "wan0" tcp dport 30120 accept comment "F3: jogo TCP"
iifname "wan0" udp dport 30120 accept comment "F3: jogo UDP"
```

Fluxo seguro de mudança:

```bash
cp -a /etc/nftables.conf $HOME/backups/nftables-$(date +%Y%m%d-%H%M%S)
nft -c -f /etc/nftables.conf    # valida
nft -f /etc/nftables.conf       # aplica atômico
nft list ruleset | grep 30120   # confere
```

> Com Tailscale na máquina, **nunca** `flush ruleset`.

## Passo 5 — Validação em três camadas

Nunca confie em uma só. Rodar `curl` na própria máquina prova nada.

| Camada | Como | Prova |
|---|---|---|
| 1. Local | `curl -s 127.0.0.1:30120/info.json` | o servidor responde |
| 2. Externo | [check-host.net](https://check-host.net/check-tcp) no seu IP:30120 | o mundo alcança |
| 3. Humano | celular no **4G/5G** (Wi-Fi desligado) | o cliente conecta de verdade |

O script [`scripts/wan-check`](../scripts/wan-check) automatiza a camada 1 e as
checagens locais, e imprime os testes das camadas 2 e 3:

```bash
sudo scripts/wan-check --port 30120
```

Se a camada 1 passa e a 2 falha: redirecionamento, firewall do host ou CGNAT.
Se a 2 passa e a 3 falha: cliente, cache de DNS ou versão do jogo.

## Passo 6 — Meu provedor não libera

Cenário comum e não é culpa sua. Ordem do mais barato para o mais caro:

| Saída | Custo | Quando faz sentido |
|---|---|---|
| Pedir IP público / sair do CGNAT | às vezes grátis | provedor pequeno, atendimento humano |
| Plano empresarial com IP fixo | mensalidade | servidor pequeno e estável |
| Túnel (Tailscale/ZeroTier/Playit) | grátis | amigos, teste; **não** serve para lista pública |
| VPS para o servidor | ~US$ 10–30/mês | produção séria; resolve CGNAT e DDoS de uma vez |
| Hospedagem FiveM gerenciada | conforme plano | não quer administrar Linux |

Regra prática: se o objetivo é **lista pública**, CGNAT é bloqueio definitivo —
não existe "regra mágica". Túnel é para grupo fechado.

## Passo 7 — Depois de abrir: o que muda

- **txAdmin** continua LAN/tailnet. Nunca na WAN.
- **RCON** com senha longa e só em `127.0.0.1`, se usar.
- **License key** é por servidor: não compartilhe, não versione.
- **Backup** antes de abrir — servidor público atrai tentativa de abuso.
- **Monitoramento**: sem isso você descobre o problema pelo jogador.
- **DDoS**: se o link é residencial, um ataque pequeno derruba internet da casa
  inteira. Considere proxy/VPS na frente.

## O que a medição de 17/11/2026 mostrou

Três problemas no mesmo link, todos reais:

1. **Porta vazada:** regra sem `iif` deixava `30120/tcp` aberta na WAN sem
   intenção. Corrigido com `iifname`.
2. **35% de perda depois do BRAS:** DNS respondendo em ~1,8 s; o problema não
   era o servidor, era o link. Diagnóstico por `mtr`/`ping` em saltos.
3. **Relógio dessincronizado:** `chrony` sem sincronismo (NTS morto) quebra
   token/2FA e log. Ver `_lab/rede-link-2026-11-17.md`.

Lição: antes de culpar o FXServer, meça o link.

## Checklist final

- [ ] Sei se tenho IP público ou CGNAT (Passo 0)
- [ ] DDNS atualizando sozinho
- [ ] Duas regras: 30120 TCP e UDP; nenhuma para 40120
- [ ] Firewall com `iifname` explícito e validado com `nft -c`
- [ ] `nft list ruleset` confere as regras
- [ ] Camada 1, 2 e 3 de validação passaram
- [ ] txAdmin inacessível de fora
- [ ] Backup e monitoramento ativos
