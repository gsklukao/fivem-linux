# 8. Operação do dia a dia

**Ao final:** o servidor tem backup automático, e você sabe restaurar, atualizar e
voltar atrás.

Rode tudo como root (`sudo -i`).

## Ligar o backup automático

O script salva o banco e os dados do txAdmin todo dia às 4h30. Ele guarda 7 cópias
diárias e 4 semanais em `/opt/fivem/backups`.

```bash
cd "$HOME/FIVEM"
install -m 755 scripts/fivem-backup            /usr/local/sbin/fivem-backup
install -m 644 templates/fivem-backup.service  /etc/systemd/system/
install -m 644 templates/fivem-backup.timer    /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now fivem-backup.timer
```

Rode uma vez para testar:

```bash
systemctl start fivem-backup
journalctl -u fivem-backup -n 10 --no-pager
ls -lh /opt/fivem/backups/db /opt/fivem/backups/txdata
```

O log deve terminar com `ok`.

O script não inclui o `server.cfg`, o `secrets.cfg` nem os resources. Salve-os
quando mudar algo:

```bash
tar -czf "/opt/fivem/backups/config-$(date +%F).tar.gz" \
  -C /opt/fivem/server-data server.cfg secrets.cfg resources
chmod 600 /opt/fivem/backups/config-*.tar.gz
```

### Leve uma cópia para fora da VPS

Backup no mesmo disco não protege contra a perda da VPS. Na VPS, junte tudo num
arquivo que o seu usuário possa ler:

```bash
tar -czf /home/<SEU_USUARIO>/backup-fivem.tar.gz -C /opt/fivem backups
chown <SEU_USUARIO>: /home/<SEU_USUARIO>/backup-fivem.tar.gz
chmod 600 /home/<SEU_USUARIO>/backup-fivem.tar.gz
```

No **seu computador**:

```bash
scp <SEU_USUARIO>@<IP_DA_VPS>:backup-fivem.tar.gz .
```

Guarde em lugar seguro, porque ele contém a license key e a senha do banco. Depois
apague a cópia da pasta do usuário na VPS.

## Restaurar o banco

> Isto substitui os dados atuais. O primeiro comando salva o estado de agora.

```bash
fivem db backup
fivem stop -y
ls -1t /opt/fivem/backups/db/
zcat /opt/fivem/backups/db/<ARQUIVO>.sql.gz | mariadb qbox
fivem start
```

Teste a restauração antes de precisar dela, num banco separado:

```bash
mariadb -e 'CREATE DATABASE qbox_teste'
zcat /opt/fivem/backups/db/<ARQUIVO>.sql.gz | mariadb qbox_teste
mariadb qbox_teste -e 'SELECT COUNT(*) FROM players;'
mariadb -e 'DROP DATABASE qbox_teste'
```

## Atualizar o FXServer

O txAdmin vem junto com o FXServer e é atualizado com ele.

**1. Veja a versão em uso e a recomendada:**

```bash
API=https://changelogs-live.fivem.net/api/changelog/versions/linux/server
readlink /opt/fivem/current
BUILD=$(curl -fsS "$API" | jq -r .recommended)
URL=$(curl -fsS "$API" | jq -r .recommended_download)
echo "$BUILD"
```

**2. Baixe e extraia ao lado da versão atual:**

```bash
cd /opt/fivem/packages
curl -fL -o "fx-$BUILD.tar.xz" "$URL"
xz -t "fx-$BUILD.tar.xz" && sha256sum "fx-$BUILD.tar.xz" | tee -a SHA256SUMS
mkdir "/opt/fivem/artifacts/$BUILD"
tar -xJf "fx-$BUILD.tar.xz" -C "/opt/fivem/artifacts/$BUILD" --no-same-owner
chown -R root:fivemadm "/opt/fivem/artifacts/$BUILD"
chmod -R g+rX,o-rwx "/opt/fivem/artifacts/$BUILD"
```

**3. Faça backup e troque:**

```bash
systemctl start fivem-backup
fivem stop -y
ln -sfn "artifacts/$BUILD" /opt/fivem/current
fivem start
```

**4. Entre no jogo e teste.** Se der problema, volte para a versão anterior:

```bash
fivem stop -y
ls /opt/fivem/artifacts
ln -sfn "artifacts/<BUILD_ANTERIOR>" /opt/fivem/current
fivem start
```

Apague a versão antiga só depois de alguns dias sem problema.

## Atualizar um resource

1. Leia as notas da versão no GitHub. Procure mudanças de banco ou de configuração.
2. Faça backup: `fivem db backup`.
3. Guarde a pasta atual **fora** de `resources`, senão o FXServer acha dois
   resources com o mesmo nome:

   ```bash
   mkdir -p /opt/fivem/backups/resources
   mv "/opt/fivem/server-data/resources/[qbox]/<RESOURCE>" \
     "/opt/fivem/backups/resources/<RESOURCE>-$(date +%F)"
   ```

4. Instale de novo com as funções do [capítulo 6](06-recursos.md#antes-de-começar)
   e reaplique os patches.
5. Copie de volta as suas mudanças em `config/`.
6. Rode `fivem restart` e teste.

Para desfazer, apague a pasta nova e mova a antiga de volta.

## Atualizar o sistema

O `unattended-upgrades` já instala correções de segurança. Uma vez por mês:

```bash
fivem db backup
apt update && apt full-upgrade -y
[ -f /var/run/reboot-required ] && echo "precisa reiniciar"
```

O servidor volta sozinho depois do `reboot`.

## Diagnosticar problemas

Siga nesta ordem:

```bash
fivem                                  # esta no ar?
fivem log 100                          # ultimas mensagens
fivem boot | grep -E 'SCRIPT ERROR'    # erros de resource
df -h / && free -h                     # disco e memoria
systemctl status mariadb --no-pager    # banco
nft list chain inet filter input       # firewall
```

| Sintoma | Provável causa | O que fazer |
|---|---|---|
| Travadas para todos | um resource pesado | no jogo, `F8` e `resmon`; no txAdmin, veja o gráfico de performance |
| Travadas para um jogador | conexão dele | peça o ping e um teste de rota |
| Servidor reinicia sozinho | falta de memória | `journalctl -k \| grep -i oom`; reduza resources ou aumente o plano |
| Disco cheio | logs, cache ou backups | `du -xh /opt/fivem --max-depth=2 \| sort -h \| tail` |
| Ninguém conecta | firewall ou serviço parado | [capítulo 7, passo 2](07-publicar.md#passo-2-teste-a-porta-por-fora) |

## Se um segredo vazar

1. **License key:** crie outra no portal Cfx.re e apague a antiga.
2. **Senha do banco:** troque com `ALTER USER` para os dois usuários `qbox`.
3. Atualize o `secrets.cfg` e rode `fivem restart`.

Mais detalhes em [`SEGREDOS.md`](SEGREDOS.md).

**Próximo:** [9. Segurança e governança](09-seguranca-e-governanca.md)
