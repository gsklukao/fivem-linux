# F0 — Baseline do host

- **Data:** 2026-10-31 15:06 -03
- **Host:** servidor de teste (Ubuntu 26.04 LTS, kernel kernel LTS)
- **Operador:** administrador do host, via OpenCode
- **Escopo:** coleta **somente leitura** (sem instalar, sem abrir porta, sem alterar firewall)
- **Log bruto:** não publicado — a saída crua de `hostnamectl`/`dmidecode`/`ss -p`
  traz Machine ID, UUID e PIDs da máquina. Ficou só o resumo abaixo;
  reproduza no seu host com `scripts/f0-baseline.sh`.
- **Script:** [`../../scripts/f0-baseline.sh`](../../scripts/f0-baseline.sh)

---

## 1. Veredito rápido

| Dimensão | Resultado | Status |
|---|---|---|
| SO / kernel | Ubuntu 26.04, kernel kernel LTS | OK |
| CPU | 4 vCPU, 4C/8T, 3.4–3.8 GHz, **sem AVX2** | ATENÇÃO |
| RAM | RAM suficiente, com folga, swap 4 GiB | OK |
| Disco | disco suficiente, com folga (24% usado) | OK |
| Upload | **114,5 Mbps** | OK |
| Download | **567,7 Mbps** | OK |
| Latência | ~15 ms até 1.1.1.1, 0% perda | OK |
| IP público | 203.0.113.10 (Provedor Local, Cidade Exemplo/MG) | OK |
| Entrada WAN | TCP 30120 acessível de 4 países; UDP a validar no join real | OK (TCP) |
| Firewall | 30120 LAN liberado; 40120 só UDP (txAdmin é TCP) | ATENÇÃO |
| Serviços | 1 failed: `upower.service` | ATENÇÃO |
| Pacotes | `restic`, `mariadb-server`, `iotop` ausentes | OK (previsto) |
| Updates | Nenhum upgrade pendente | OK |

**Conclusão:** o host tem folga para **32 slots** (upload e RAM), mas o CPU é o limite real. O próximo passo obrigatório é testar se a operadora deixa entrar conexão na 30120.

---

## 2. Hardware

| Item | Valor |
|---|---|
| Placa | placa comum (BIOS 4.6.5, 2021-09-26) |
| CPU | Intel Core 4 vCPU @ 3.40 GHz (geração antiga, 4 núcleos / 8 threads) |
| Cache | L3 8 MiB |
| Flags | `sse4_2`, `avx`, `aes`, `vmx` — **sem `avx2`** |
| RAM | RAM suficiente |
| Swap | 4 GiB (`/swap.img`), 0 em uso |
| Disco | SSD comum (`sda`), LVM em `sda3`, `/` com disco suficiente |
| GPU | GPU dedicada (driver proprietário, `driver proprietário` ativo) |

**Leitura:** o FXServer exige SSE4.2, então deve rodar. Recursos que compilam binários com AVX2 (alguns anticheats/voice/ML) podem falhar — testar na F1/F4.

---

## 3. Sistema operacional

| Item | Valor |
|---|---|
| Distro | Ubuntu 26.04 LTS (Resolute Raccoon) |
| Kernel | kernel LTS-generic |
| systemd | 259 |
| nftables | 1.1.6 |
| Timezone | America/Sao_Paulo (-03) |
| NTP | chrony sincronizado (offset ~0,6 ms) |
| Audit | `auditd` ativo |
| Fail2ban | ativo, jail `sshd`, 0 banidos, 2 falhas totais |
| Unbound | 1.24.2 |
| Kea DHCP | 3.0.3 |

---

## 4. Rede e ISP

| Item | Valor |
|---|---|
| WAN | `wan0`, MTU 1492, IP 203.0.113.10 |
| LAN | `lan1` 192.168.1.1/24 |
| WAN física | `wan1` 192.168.0.2/24 |
| Tailscale | 100.64.0.10 |
| IPv6 global | não (só link-local) |
| PTR | `203-0-113-10.example.net` |
| ASN | AS64512 — Provedor Local S/A |
| Cidade | Cidade Exemplo/MG |
| CGNAT | **não** — o IP do `wan0` é o mesmo visto na saída |

**Observação:** o IP é público e não parece CGNAT, mas isso **não prova** que a operadora aceita conexão de entrada. O teste da 30120 continua pendente.

---

## 5. Throughput e latência

| Teste | Resultado |
|---|---|
| Download (Cloudflare, 50 MB) | 70.964.463 B/s ≈ **567,7 Mbps** |
| Upload (Cloudflare, 20 MB) | 14.307.012 B/s ≈ **114,5 Mbps** |
| Ping 1.1.1.1 | 13,3–15,9 ms, média **14,9 ms**, 0% perda |
| MTR até 1.1.1.1 | ~15,6 ms no destino; 30% de perda **apenas no hop 6** (ICMP rate limit), destino 0% |

**Leitura:** 114 Mbps de upload é suficiente para 32 slots. O tráfego de jogo é pequeno; o pico é o download inicial de resources/cache pelos clientes. O gargalo vai ser CPU (main thread do FXServer + OneSync), não link.

---

## 6. Firewall e portas

Estado atual do `nftables` (LAN):

```nft
iif "lan1" udp dport { 53, 67, 30120, 40120 } accept
iif "lan1" tcp dport { 53, 30120 } accept
```

| Porta | Protocolo | Estado | Comentário |
|---|---|---|---|
| 30120 | TCP + UDP | aberta **só na LAN** | jogo; falta abrir na WAN |
| 40120 | UDP | aberta na LAN | **txAdmin é TCP**; provável engano |
| 40120 | TCP | fechada | abrir só LAN/tailnet na F2 || 22 | TCP | LAN/tailnet | SSH |
| 41641 | UDP | pública | Tailscale |

**Achado importante:** o `/etc/nftables.conf` foi alterado às **15:01:20** (antes do F0), adicionando 30120/40120 na LAN. O backup de 15:05 já inclui essa versão. **Confirmar se foi você**; se não foi, investigar. O arquivo em disco e o ruleset em memória estão iguais (sem drift).

> **Atualização (F1b):** autoria confirmada pelo dono. A regra foi revisada: `40120/UDP` removida e `40120/TCP` liberada apenas em `lan1`/`tailscale0`. O arquivo ganhou comentários, contadores e o bloco da WAN comentado. Ver `f1-install.md` §1.9.

---

## 7. Serviços e saúde

- 31 serviços ativos, incluindo roteador (`kea`, `unbound`, `systemd-networkd`), `tailscaled`, `fail2ban`, `auditd`, `chrony`, `gestor-shopee`, `evolution-bridge`, `ollama`.
- **1 failed:** `upower.service` — “Failed to set up user namespacing: No space left on device”.
- `gestor-shopee` escuta em `0.0.0.0:8090/8091/8092`; o firewall bloqueia WAN, mas LAN/tailnet alcançam. Fora do escopo FiveM, mas vale revisar.
- `ollama` em `127.0.0.1:11434`; `evolution-bridge` em `127.0.0.1:9100`.

---

## 8. Pacotes e updates

Instalados: `xz-utils`, `git`, `curl`, `jq`, `fail2ban`, `unattended-upgrades`, `tmux`, `screen`, `htop`, `sysstat`, `lsof`, `tcpdump`, `mtr-tiny`, `netcat-openbsd`, `rsync`.

Ausentes (previstos): `restic`, `mariadb-server`, `iotop`.

`apt list --upgradable`: **vazio** — sistema em dia.

---

## 9. Erros encontrados e correções

> Esta seção é o coração do tutorial: cada erro com sintoma, causa provável, correção e como evitar.

### 9.1 `cp -n` avisa que é não portável

- **Sintoma:** `cp: warning: behavior of -n is non-portable and may change in future; use --update=none instead`
- **Causa:** versão nova do coreutils.
- **Correção:** usar `cp --update=none`.
- **Status:** cosmético; corrigir nos próximos scripts.

### 9.2 `upower.service` failed

- **Sintoma:** `Failed to set up user namespacing: No space left on device` + `status=217/USER`.
- **Causa:** `kernel.unprivileged_userns_clone = 1`, mas `user.max_user_namespaces = 0`. O hardening do host desliga user namespaces; o `upower` tenta usar e falha.
- **Correção:** em servidor headless, **mascarar** o serviço:
  ```bash
  systemctl mask --now upower.service
  ```
- **Alternativa:** reabilitar user namespaces (`sysctl -w user.max_user_namespaces=...`) — **não recomendo**, enfraquece o hardening.
- **Status:** aplicar na F1.

### 9.3 `wan-client` erros de IPv6

- **Sintoma:** `sif6addr_rtnetlink: Permission denied` e `sif6addr: ioctl(SIOCSIFADDR): Permission denied`.
- **Causa:** o `wan-client` tenta configurar IPv6, mas o link/ISP não fornece IPv6 global e o processo não tem permissão.
- **Correção:** ignorar (não há IPv6 em uso) ou desabilitar IPv6 explicitamente no `wan-client`/interface.
- **Status:** cosmético; não bloqueia. Não mexer no link durante o F0.

### 9.4 journald com arquivos corrompidos

- **Sintoma:** `File /var/log/journal/.../system.journal corrupted or uncleanly shut down, renaming and replacing`.
- **Causa:** desligamento não limpo em algum momento.
- **Correção:** monitorar; rodar `journalctl --verify` e garantir desligamentos limpos.
- **Status:** observar; não é bloqueio.

### 9.5 MTR com 30% de perda no hop 6

- **Sintoma:** perda no hop intermediário, destino final 0%.
- **Causa:** rate limit de ICMP no backbone.
- **Correção:** nenhuma; olhar o destino final, não hops intermediários.
- **Status:** falso positivo.

### 9.6 `40120/UDP` aberta na LAN

- **Sintoma:** regra `udp dport { 53, 67, 30120, 40120 }` na LAN.
- **Causa:** provável engano; o txAdmin usa **TCP 40120**.
- **Correção:** na F2, trocar por `tcp dport 40120` restrito a `lan1`/`tailscale0` e remover o UDP.
- **Status:** pendente (F2).

### 9.7 CPU sem AVX2

- **Sintoma:** flag `avx2` ausente no `lscpu`.
- **Causa:** geração antiga (2011).
- **Correção:** testar o artefato 35245 na F1; se algum resource exigir AVX2, substituir o resource.
- **Status:** risco monitorado.

### 9.8 `vm.swappiness=60`

- **Sintoma:** padrão de desktop.
- **Causa:** Ubuntu default.
- **Correção:** para servidor com RAM suficiente, testar `vm.swappiness=10` na F5.
- **Status:** pendente (hardening).

### 9.9 `gestor-shopee` em `0.0.0.0`

- **Sintoma:** painel escuta em todas as interfaces.
- **Causa:** configuração do app.
- **Correção:** firewall já bloqueia WAN; se quiser, restringir a LAN/tailnet ou bind específico.
- **Status:** fora do escopo FiveM; anotado.

---

## 10. Capacidade para 32 slots

| Recurso | Cálculo | Veredito |
|---|---|---|
| Upload | 114 Mbps; jogo usa pouco, pico é download inicial | OK |
| RAM | RAM suficiente; Qbox + MariaDB + FXServer ≈ 6–8 GiB | OK |
| CPU | 4C/8T sem AVX2; main thread do FXServer pesa | **Limite** |
| Disco | com folga; base + assets + backups | OK, monitorar |
| Conntrack | 301/262144 (0,11%) | OK |

**Recomendação:** começar com `sv_maxclients 32` e medir CPU/tick com 16, 24 e 32. Se o main thread passar de ~70% com 24, reduzir para 24 ou migrar para VPS/dedicado.

---

## 11. Decisões para a F1

1. Instalar `restic` e `iotop`; deixar `mariadb-server` para a F4.
2. Criar usuário `fivem` sem shell e grupo `fivemadm`.
3. Baixar artefato **35245**, conferir SHA-256 e extrair em `/opt/fivem/artifacts/35245`.
4. Clonar `cfx-server-data` em commit pinado.
5. `server.cfg` mínimo + `secrets.cfg` com `sv_lan 1`.
6. Boot manual na 30120, validar `info.json` e join pela LAN.
7. Mascarar `upower.service`.
8. Não abrir WAN ainda.

---

## 12. Teste de entrada WAN (30120/TCP)

- **Método:** servidor HTTP temporário em `0.0.0.0:30120` + **uma** regra `nft` em runtime (`iifname "wan0" tcp dport 30120 accept`), sem editar `/etc/nftables.conf`.
- **Teste externo:** check-host.net, 4 nós — Bulgária, Suíça, Irã e Polônia.
- **Resultado:** **4/4 OK**, tempo de conexão entre 0,21 s e 0,32 s.
- **Limpeza:** regra removida pelo handle, servidor parado; nova checagem externa depois da limpeza retornou `Connection timed out` em 2 nós.
- **Conclusão:** a operadora **não bloqueia** entrada TCP na 30120 e o IP **não é CGNAT**.
- **Pendente:** validar **UDP** com o cliente FiveM real (F1/F2), porque este teste foi apenas TCP.

Evidência: o relatório do check-host não é publicado (contém o IP de origem do
 teste); os números acima são o resumo do que ele retornou.

## 13. Pendências do F0

- [x] Teste de entrada WAN **TCP** na 30120.
- [ ] Validar **UDP** com o cliente FiveM real (F1/F2).
- [x] Confirmar autoria das regras 30120/40120 adicionadas às 15:01 (e corrigi-las).
- [ ] Testar o artefato 35245 no kernel 7.0 (F1).
- [ ] Medir CPU/tick com carga real (F4/F5).
