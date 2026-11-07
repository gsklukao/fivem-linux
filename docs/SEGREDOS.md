# Segredos e configuração de ambiente

Este repositório é público. A regra é simples: **o que é segredo não entra no
git** — nem no `main`, nem em branch, nem em commit "temporário". O histórico
do git é público para sempre.

## 1. O que é segredo no servidor

| O quê | Onde fica de verdade | Como o código lê |
|---|---|---|
| `sv_licenseKey` (Cfx.re) | `/opt/fivem/server-data/secrets.cfg` (modo `600`) | `sv_licenseKey` no boot |
| Senha do MariaDB / usuário `qbox` | `secrets.cfg` | `mysql_connection_string` |
| `SCREENSHOT_BASIC_TOKEN` (Fivemanage) | `secrets.cfg` | `GetConvar('SCREENSHOT_BASIC_TOKEN', '')` |
| Webhook de Discord / log | `secrets.cfg` | convar própria do resource |
| `NPWD_AUDIO_TOKEN` (mensagem de voz, desligado) | `secrets.cfg` | convar do npwd |
| Hash de admin do txAdmin | `txData/admins.json` (fora do repo) | txAdmin |

Nenhum desses arquivos é versionado: `secrets.cfg`, `txData/`, `info.json`,
`.env*`, chaves e backups estão no `.gitignore`.

## 2. Como passar segredo para o código

**Sempre por convar**, nunca hardcoded:

```lua
-- certo: o valor só existe no servidor, em secrets.cfg
local token = GetConvar('SCREENSHOT_BASIC_TOKEN', '')
if token == '' then return cb(nil, 'foto desligada: falta SCREENSHOT_BASIC_TOKEN') end
```

```lua
-- errado: o token fica no histórico do git
local token = 'cfxk_xxxxxxxxxxxxxxxx'
```

O `secrets.cfg` é carregado pelo `server.cfg` com `exec secrets.cfg` **antes**
dos `ensure`. No repositório fica só o exemplo, com valor vazio:

```cfg
# secrets.cfg.example (versionado)
set sv_licenseKey ""
set mysql_connection_string "mysql://qbox:SENHA@localhost/qbox?charset=utf8mb4"
set SCREENSHOT_BASIC_TOKEN ""
```

Ao documentar, use placeholder (`<IP-publico>`, `<token>`, `<senha>`), nunca o
valor real. Screenshot/foto de tela também é vazamento: o `info.json` do
servidor expõe `sv_licenseKeyToken`.

## 3. Se um segredo já entrou no git

1. **Troque o segredo no provedor** — remover do commit não basta, o objeto
   antigo continua acessível.
2. Só depois limpe o histórico (`git filter-repo`), se o repo já foi público.
3. Registre a rotação no `README.md` (houve uma: license key apareceu numa
   saída de terminal durante o diagnóstico da F4).

## 4. Antes de cada push

```bash
# roda na raiz do repo
git ls-files -co --exclude-standard \
  | xargs -r grep -InE 'cfxk_|sv_licenseKey[[:space:]]*"[^"]\+"|password[[:space:]]*=|Bearer [A-Za-z0-9]' \
  | grep -vE '\.example$|SEGREDOS\.md|\.patch$'
```

Saída vazia = ok. Qualquer linha merece olhada antes do `git add`.
