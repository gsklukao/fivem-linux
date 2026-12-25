# 1. Preparar a VPS

**Ao final:** você entra na VPS por SSH com chave, sem senha, e o sistema está
atualizado e com os pacotes que os próximos capítulos usam.

## Passo 1: entre na VPS

No **seu computador** (PowerShell, Terminal ou similar):

```bash
ssh root@<IP_DA_VPS>
```

Se o provedor criou outro usuário (por exemplo, `ubuntu`), entre com ele e rode
`sudo -i` para virar root.

Confira o sistema e o processador:

```bash
. /etc/os-release && echo "$PRETTY_NAME"
grep -o -m1 'sse4_2' /proc/cpuinfo
```

O primeiro comando deve mostrar Ubuntu 24.04 ou mais novo. O segundo deve
imprimir `sse4_2`. Se não imprimir nada, o FXServer não roda nesse processador:
troque de plano antes de continuar.

## Passo 2: atualize e instale os pacotes

```bash
apt update && apt full-upgrade -y
apt install -y ca-certificates curl git jq nano openssl patch tmux unzip xz-utils \
  nftables fail2ban unattended-upgrades
```

Se existir o arquivo `/var/run/reboot-required`, reinicie com `reboot` e entre de
novo.

## Passo 3: ajuste o fuso horário

```bash
timedatectl set-timezone America/Sao_Paulo
timedatectl
```

Confira a linha `System clock synchronized: yes`. Relógio errado atrapalha TLS e
logs.

## Passo 4: crie o seu usuário

```bash
adduser <SEU_USUARIO>
usermod -aG sudo <SEU_USUARIO>
```

Guarde a senha: ela é pedida pelo `sudo`.

## Passo 5: configure a chave SSH

No **seu computador**, crie uma chave se ainda não tiver:

```bash
ssh-keygen -t ed25519
```

Mostre a chave **pública** e copie a linha inteira:

```bash
cat ~/.ssh/id_ed25519.pub
```

Na **VPS**, como root, cole a linha no lugar de `<SUA_CHAVE_PUBLICA>`:

```bash
install -d -m 700 -o <SEU_USUARIO> -g <SEU_USUARIO> /home/<SEU_USUARIO>/.ssh
echo '<SUA_CHAVE_PUBLICA>' >> /home/<SEU_USUARIO>/.ssh/authorized_keys
chown <SEU_USUARIO>:<SEU_USUARIO> /home/<SEU_USUARIO>/.ssh/authorized_keys
chmod 600 /home/<SEU_USUARIO>/.ssh/authorized_keys
```

Abra **outro terminal** no seu computador e teste:

```bash
ssh <SEU_USUARIO>@<IP_DA_VPS>
sudo -i
```

Só continue se os dois comandos funcionarem.

## Passo 6: desligue o login por senha

Na VPS, como root:

```bash
cat > /etc/ssh/sshd_config.d/00-seguranca.conf <<'CONF'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
CONF
sshd -t && systemctl reload ssh
```

> **Não feche a sessão atual.** Abra um terminal novo e entre com
> `ssh <SEU_USUARIO>@<IP_DA_VPS>`. Se falhar, apague o arquivo
> `00-seguranca.conf` pela sessão antiga e rode `systemctl reload ssh`.

## Passo 7: ligue o fail2ban

Ele bloqueia IPs que erram o login várias vezes:

```bash
cat > /etc/fail2ban/jail.local <<'CONF'
[DEFAULT]
banaction = nftables-multiport
banaction_allports = nftables-allports

[sshd]
enabled = true
backend = systemd
CONF
systemctl enable --now fail2ban
systemctl restart fail2ban
fail2ban-client status sshd
```

## Passo 8: baixe este repositório

Os próximos capítulos copiam arquivos dele. Rode como root e mantenha esse
caminho, porque os scripts procuram por `$HOME/FIVEM`:

```bash
git clone https://github.com/gsklukao/fivem-linux.git "$HOME/FIVEM"
```

## Confira antes de seguir

- [ ] `ssh <SEU_USUARIO>@<IP_DA_VPS>` entra com a chave
- [ ] `ssh root@<IP_DA_VPS>` é recusado
- [ ] `ls /root/FIVEM/templates` lista os arquivos
- [ ] Você sabe abrir o console da VPS no painel do provedor (é a saída de
      emergência se o SSH parar)

**Próximo:** [2. Firewall com nftables](02-firewall-nftables.md)
