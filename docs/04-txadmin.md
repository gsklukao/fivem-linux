# 4. Serviço e txAdmin

**Ao final:** o servidor sobe sozinho com a VPS e você o administra pelo txAdmin,
sem expor o painel na internet.

O txAdmin já vem dentro do FXServer. O `systemd` inicia o txAdmin, e o txAdmin
inicia o servidor de jogo.

Rode tudo como root (`sudo -i`), exceto onde indicado.

## Passo 1: instale as ferramentas e o serviço

```bash
cd "$HOME/FIVEM"
install -m 755 templates/fivem           /usr/local/bin/fivem
install -m 755 scripts/fivem-console     /usr/local/bin/fivem-console
install -m 755 scripts/fivem-send        /usr/local/bin/fivem-send
install -m 755 templates/fivem-preflight /usr/local/sbin/fivem-preflight
install -m 644 templates/fivem.service   /etc/systemd/system/fivem.service
systemctl daemon-reload
```

O `fivem.service` já vem com limites e isolamento: usuário sem privilégio, sistema
de arquivos somente leitura fora de `server-data` e `logs`, e teto de 80% da RAM.

## Passo 2: inicie

```bash
systemctl enable --now fivem
fivem log 60
```

O log mostra um **PIN** para o primeiro acesso. Anote. Nessa hora só o txAdmin
está no ar; o jogo sobe depois do passo 4.

## Passo 3: abra o painel por túnel SSH

A porta `40120` está fechada no firewall, e deve continuar assim. No **seu
computador**, abra um túnel e deixe o terminal aberto:

```bash
ssh -L 40120:127.0.0.1:40120 <SEU_USUARIO>@<IP_DA_VPS>
```

No navegador do seu computador, acesse:

```text
http://localhost:40120
```

O tráfego vai criptografado pelo SSH. Quando fechar o terminal, o painel deixa de
abrir, mas o servidor continua no ar.

## Passo 4: configure o txAdmin

1. Digite o PIN e vincule a sua conta Cfx.re.
2. Crie uma senha de backup.
3. Dê um nome ao servidor.
4. Em tipo de instalação, escolha **Existing Server Data**.
5. Em pasta do servidor, informe `/opt/fivem/server-data`.
6. Em arquivo de configuração, informe `server.cfg`.
7. Salve e inicie o servidor.

## Passo 5: confira

```bash
fivem
ss -lntu | grep -E ':(30120|40120)\b'
```

O `fivem` deve mostrar `NO AR`. O `ss` deve listar `30120` em TCP e UDP e `40120`
em TCP. O `40120` aparece em `0.0.0.0`, mas quem barra a internet é o nftables.

Do **seu computador**, sem usar o túnel, confirme que o painel está fechado:

```bash
curl -m 5 http://<IP_DA_VPS>:40120
```

O esperado é dar *timeout*.

> Não defina `TXHOST_INTERFACE=127.0.0.1` para "esconder" o painel: essa variável
> também prende o servidor de jogo no mesmo endereço, e ninguém consegue entrar.

## Passo 6: entre no jogo

No FiveM, aperte `F8` e digite:

```text
connect <IP_DA_VPS>:30120
```

Você deve aparecer no mapa. Isso prova que firewall, key e serviço estão certos.

## Comandos do dia a dia

| Comando | O que faz |
|---|---|
| `fivem` | mostra o estado |
| `fivem restart` | reinicia e espera voltar |
| `fivem log -f` | acompanha o log (`Ctrl+C` sai) |
| `fivem boot` | mostra o log desde que a VPS ligou |
| `fivem edit` | edita o `server.cfg` |
| `fivem help` | lista todos os comandos |

Comandos do jogo (`ensure`, `refresh`, `say`) vão no console do txAdmin, aba
**Live Console**.

## Problemas comuns

| Sintoma | Causa | Correção |
|---|---|---|
| `start-limit-hit` | cinco falhas seguidas ao subir | leia `fivem log 100`, corrija e rode `systemctl reset-failed fivem && systemctl start fivem` |
| `FATAL ERROR: E1005` | `+exec server.cfg` na unit | use a unit do repositório, sem `+exec` |
| `requires every player to have at least one identifier` | `sv_lan true` | use `set sv_lan false` e reinicie |
| `Quitting: Ctrl-C pressed in server console` | a unit não abre a entrada do console | use a unit do repositório |
| `SIGSEGV` ao parar o serviço | falha do FXServer ao encerrar | se aparecer depois de `Quitting: host shutting down`, pode ignorar |
| O painel não abre em `localhost:40120` | túnel fechado ou porta ocupada no seu PC | reabra o túnel, ou use `-L 40121:127.0.0.1:40120` e acesse `localhost:40121` |

**Próximo:** [5. Banco de dados e Qbox](05-banco-e-qbox.md)
