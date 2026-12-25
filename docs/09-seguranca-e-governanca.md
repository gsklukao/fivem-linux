# 9. Segurança e governança

**Ao final:** cada pessoa da equipe tem só o acesso de que precisa, toda mudança
deixa registro, e você sabe o que fazer se algo der errado.

Os capítulos 1 a 8 protegem a máquina. Este protege o servidor das falhas mais
comuns depois de aberto: acesso demais, resource malicioso, mudança sem registro e
dado de jogador sem cuidado.

Rode os comandos como root (`sudo -i`), exceto onde indicado.

## Passo 1: defina os papéis

Preencha esta tabela antes de dar qualquer acesso. Uma pessoa pode ter mais de um
papel, mas cada acesso precisa de um motivo.

| Papel | SSH na VPS | txAdmin | No jogo |
|---|---|---|---|
| Dono | sim | conta master | `group.admin` |
| Técnico | sim | reiniciar, console, configuração | só se precisar testar |
| Administrador | não | jogadores, avisos, logs | `group.admin`, se necessário |
| Moderador | não | avisar, expulsar, observar, logs | nenhum grupo |

- Tenha **duas pessoas** capazes de recuperar o servidor, ou um envelope de
  emergência guardado fora da VPS.
- Nunca compartilhe conta. Sem conta individual, o log não diz quem fez.
- Ative a verificação em duas etapas no provedor da VPS, no e-mail, no GitHub, no
  Discord e na conta Cfx.re. Quem controla o seu e-mail controla o resto.

## Passo 2: dê acesso mínimo no txAdmin

No painel, abra **Admin Manager** e crie uma conta para cada pessoa.

| Permissão | Quem recebe |
|---|---|
| `all_permissions`, `manage.admins` | só o dono |
| `console.write`, `server.cfg.editor`, `settings.write` | dono e técnico |
| `control.server`, `commands.resources` | técnico |
| `players.ban` | administrador |
| `players.warn`, `players.kick`, `players.spectate` | moderador |
| `txadmin.log.view`, `server.log.view` | quem investiga denúncias |

> `console.write` e `server.cfg.editor` equivalem a controle total: quem escreve no
> console ou no `server.cfg` consegue se dar qualquer outra permissão.

Lista completa: [permissões do txAdmin](https://github.com/citizenfx/txAdmin/blob/master/docs/permissions.md).

No jogo, `group.admin` libera quase todos os comandos. Confira quem está nele:

```bash
grep -nE '^[[:space:]]*add_(principal|ace)' /opt/fivem/server-data/server.cfg
```

## Passo 3: controle quem entra na VPS

Cada técnico usa o próprio usuário e a própria chave, criados como no
[capítulo 1](01-preparar-vps.md#passo-4-crie-o-seu-usuário). Liste quem tem acesso de
root e quais chaves existem:

```bash
getent group sudo
wc -l /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys 2>/dev/null
```

Veja quem entrou e o que foi feito com `sudo`:

```bash
last -n 20
journalctl _COMM=sudo --since '30 days ago' --no-pager | grep COMMAND
```

Depois de `sudo -i`, o log mostra só a abertura da sessão, não cada comando. Anote o
que mudou no registro do passo 5.

### Quando alguém sai da equipe

Faça tudo no mesmo dia. Na VPS, se a pessoa tinha SSH:

```bash
usermod --lock --expiredate 1 <EX_MEMBRO>
gpasswd -d <EX_MEMBRO> sudo
loginctl terminate-user <EX_MEMBRO>
```

- [ ] Conta removida do txAdmin
- [ ] Linha `add_principal` removida do `server.cfg`, seguida de `fivem restart`
- [ ] Acesso removido do GitHub, do Discord, do provedor e do portal Cfx.re
- [ ] Se a pessoa tinha SSH, `console.write` ou `server.cfg.editor`: license key,
      senha do banco e webhooks trocados
      ([como trocar](08-operacao.md#se-um-segredo-vazar))

## Passo 4: avalie todo resource antes de instalar

Um resource roda com os mesmos poderes do servidor: lê o `secrets.cfg`, acessa o
banco e fala com a internet. Essa é a porta de entrada mais comum de invasão.

**Recuse** se:

- for cópia "vazada" de um resource pago;
- o código estiver ofuscado e o autor não for conhecido;
- pedir `add_ace` para `command` ou `group.admin` sem explicar;
- não tiver licença, autor ou origem verificável.

Baixe para uma pasta **fora** de `resources` e procure sinais de alerta. Troque
`<RESOURCE>` pelo caminho da pasta baixada:

```bash
R=<RESOURCE>

# codigo que baixa ou executa outro codigo
grep -rnE 'PerformHttpRequest|loadstring|[^a-zA-Z_.]load\(|os\.execute|io\.popen|child_process|eval\(' "$R"

# linhas enormes ou texto codificado, tipicos de ofuscacao
grep -rlE '(\\x[0-9a-fA-F]{2}){20,}|.{5000,}' "$R" --include='*.lua' --include='*.js'

# dinheiro, item ou banco mexido no cliente
grep -rnE 'AddMoney|RemoveMoney|AddItem|RemoveItem|MySQL\.' "$R"/client* 2>/dev/null

# eventos que o jogador consegue disparar
grep -rnE 'RegisterNetEvent|RegisterServerEvent|lib\.callback\.register' "$R"/server* 2>/dev/null
```

Um resultado não prova má-fé: muitos resources usam `PerformHttpRequest` para
webhook, e interfaces compiladas têm linhas enormes. Abra cada linha e entenda para
onde ela envia dados. Nenhum resultado também não prova que é seguro.

Em cada evento do servidor, confira se o código:

- [ ] usa o `source` do evento, e não um ID enviado pelo jogador;
- [ ] calcula preço e quantidade no servidor;
- [ ] verifica dono, distância, saldo e permissão;
- [ ] limita a repetição de ações como comprar e sacar.

```lua
-- errado: o jogador escolhe o preço
RegisterNetEvent('loja:comprar', function(item, preco) end)

-- certo: o jogador só pede; o servidor consulta o preço e valida
RegisterNetEvent('loja:comprar', function(item)
    local src = source
    local preco = Precos[item]
    if not preco then return end
    -- confira distância e saldo de src antes de entregar
end)
```

Fixe a versão que você avaliou (tag ou commit) e avalie de novo ao atualizar. Mais
detalhes em [segurança de eventos do FiveM](https://docs.fivem.net/docs/developers/server-security/)
e na [regra cliente x servidor](_lab/regra-cliente-servidor.md).

## Passo 5: controle as mudanças

Regra simples: **nada vai direto para produção sem backup, teste e registro**.

1. Descreva a mudança e como desfazer.
2. Teste num servidor separado, com banco próprio e **sem** dados reais de jogadores.
3. Peça a outra pessoa para revisar, se houver.
4. Avise os jogadores e escolha um horário de pouco movimento.
5. Faça o backup, aplique e teste no jogo.
6. Registre o resultado.

Copie o modelo de registro:

```bash
install -d -m 700 /root/governanca
cp -n "$HOME"/FIVEM/templates/governanca/*.md /root/governanca/
nano /root/governanca/registro-mudancas.md
```

Se guardar a configuração em git, use um repositório **privado** e siga
[Segredos](SEGREDOS.md): `secrets.cfg`, `txData` e backups nunca entram.

## Passo 6: proteja os backups

O backup contém dados de jogadores e segredos. Criptografe a cópia que sai da VPS.
Primeiro gere o arquivo do
[capítulo 8](08-operacao.md#leve-uma-cópia-para-fora-da-vps). Depois, com o **seu
usuário** (sem `sudo -i`):

```bash
cd ~
gpg --symmetric --cipher-algo AES256 backup-fivem.tar.gz
rm backup-fivem.tar.gz
```

O `gpg` pede uma senha. Guarde-a num gerenciador de senhas, fora da VPS: sem ela, o
backup não abre. Baixe o `backup-fivem.tar.gz.gpg` com `scp`.

Para abrir:

```bash
gpg --output backup-fivem.tar.gz --decrypt backup-fivem.tar.gz.gpg
```

Mantenha três cópias, em dois lugares, uma delas fora do provedor. Uma vez por mês,
[teste a restauração](08-operacao.md#restaurar-o-banco).

## Passo 7: cuide dos dados dos jogadores

O servidor guarda identificadores, IP, histórico de punições, conversas e
personagens. No Brasil, isso entra na
[LGPD](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm).

1. **Colete o mínimo.** Não peça CPF, foto de documento nem endereço para liberar
   alguém na whitelist.
2. **Avise.** Preencha `aviso-privacidade.md` e publique no Discord ou no site.
3. **Defina prazos.** Decida por quanto tempo guarda logs e contas inativas, e apague
   depois. Lembre que os backups também contêm esses dados.
4. **Atenda pedidos.** O jogador pode pedir acesso, correção e eliminação. Tenha um
   e-mail para isso e confirme que o pedido veio do dono da conta.
5. **Limite quem vê.** Log com IP não vai para canal aberto do Discord.
6. **Trate menores com cuidado.** O tratamento deve atender ao melhor interesse deles,
   e dados de crianças exigem consentimento de um responsável. Defina a idade mínima.

Para achar as tabelas com dados de um personagem:

```bash
mariadb -e "SELECT table_name, column_name FROM information_schema.columns
  WHERE table_schema='qbox' AND column_name IN ('citizenid','license','owner');"
```

A lista ajuda, mas não é completa: resources podem usar outros nomes de coluna. Faça
backup antes de apagar.

## Passo 8: respeite as regras da plataforma

O [contrato de criadores da Rockstar](https://fivem.net/terms) (versão de 10/09/2026)
exige do dono do servidor:

- informar, no site, na loja e em outras páginas do servidor, quem o opera e um
  **e-mail válido**;
- mostrar um aviso como: `<NOME_DO_SERVIDOR> IS NOT APPROVED, SPONSORED, OR ENDORSED BY
  ROCKSTAR GAMES.`;
- não usar marcas da Rockstar no nome ou na identidade do servidor.

E proíbe, entre outras coisas:

| Proibido | Exemplo |
|---|---|
| Vender moeda do jogo por dinheiro real | pacote de "R$ 1 milhão na cidade" |
| Caixa surpresa ou sorteio, por dinheiro real **ou moeda do jogo** | roleta, *gacha*, *loot box* |
| Converter algo do jogo em dinheiro real | aposta com saque |
| Criptomoedas e NFTs | token do servidor |
| Propaganda ou patrocínio de terceiros dentro do jogo | outdoor de loja real |
| Servidor oficial de uma marca | "cidade oficial da marca X" |

A lista do contrato não é completa e pode mudar. Leia o texto antes de abrir uma loja
e revise a cada seis meses.

No Brasil, a [Lei 15.211/2025](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/L15211.htm)
também veda caixas de recompensa em jogos direcionados a crianças e adolescentes ou de
acesso provável por eles, nos termos da classificação indicativa.

> Este capítulo é orientação técnica, não consultoria jurídica. Se o servidor tem
> receita ou muitos jogadores, consulte um advogado.

## Passo 9: modere com regras claras

- Publique as regras e a punição prevista para cada falta.
- Registre motivo, prova e responsável em toda punição, pelo txAdmin.
- Permita recurso, julgado por alguém que **não** aplicou a punição.
- Proíba a equipe de usar poder administrativo em benefício próprio.
- Revise todo mês os comandos de dinheiro, item e veículo usados pela equipe.

## Passo 10: prepare a resposta a incidentes

Se suspeitar de invasão, siga nesta ordem:

1. **Contenha.** Tire o jogo do ar com `fivem stop -y`. Se a VPS inteira for suspeita,
   isole-a pelo firewall do provedor. Não apague nem reinstale ainda.
2. **Preserve.** Faça um *snapshot* no painel do provedor e salve os logs:

   ```bash
   install -d -m 700 /root/incidente
   journalctl --since '7 days ago' --no-pager > /root/incidente/sistema.log
   last -F > /root/incidente/logins.txt
   find /opt/fivem/server-data -type f -mtime -7 -ls > /root/incidente/arquivos-alterados.txt
   ```

   Aumente os 7 dias se a suspeita for mais antiga.
3. **Troque os segredos** a partir de um computador limpo: license key, banco,
   webhooks, contas do txAdmin e chaves SSH.
4. **Recupere.** Se alguém teve acesso de root, crie uma VPS nova e restaure um backup
   anterior à invasão. Limpar a máquina antiga não é confiável.
5. **Comunique.** Se o incidente envolver dados pessoais e puder causar risco ou dano
   relevante, avise a ANPD e os jogadores afetados em até **3 dias úteis** após saber
   que os dados foram atingidos. Agentes de pequeno porte têm o prazo em dobro.
   Veja as [regras e o formulário da ANPD](https://www.gov.br/anpd/pt-br/canais_atendimento/agente-de-tratamento/comunicado-de-incidente-de-seguranca-cis).
6. **Registre.** Preencha `registro-incidente.md`. Incidente com dados pessoais deve
   ficar registrado por pelo menos 5 anos, mesmo quando não foi comunicado
   ([Resolução CD/ANPD nº 15/2024](https://www.in.gov.br/en/web/dou/-/resolucao-cd/anpd-n-15-de-24-de-abril-de-2024-556243024)).

## Calendário de revisão

| Quando | O que fazer |
|---|---|
| Todo dia | `fivem` mostra `NO AR`; backup da noite terminou com `ok` |
| Toda semana | revisar punições, logins SSH e erros do log |
| Todo mês | atualizar o sistema, testar a restauração, revisar comandos da equipe |
| A cada 3 meses | revisar todos os acessos e remover resources sem uso |
| A cada 6 meses | reler o contrato da plataforma, simular um incidente, revisar o aviso de privacidade |

## Confira antes de abrir ao público

- [ ] Cada pessoa tem conta própria, com duas etapas onde houver suporte
- [ ] Só o dono tem `all_permissions` e `manage.admins`
- [ ] Todos os resources têm origem conhecida e versão fixada
- [ ] A cópia externa do backup está criptografada e a restauração foi testada
- [ ] Regras, aviso de privacidade, e-mail de contato e aviso da Rockstar publicados
- [ ] A loja, se existir, não vende moeda do jogo nem itens aleatórios
- [ ] Duas pessoas sabem executar o passo 10

**Voltar ao início:** [Como começar](COMO-COMECAR.md)
