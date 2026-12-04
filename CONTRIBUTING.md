# Como contribuir

Obrigado pelo interesse. Este repositório é um **registro de laboratório**: o
valor está em documentar o que funcionou, o que falhou e por quê — não em ter o
"pack definitivo".

## Antes de abrir qualquer coisa

1. Leia [`docs/COMO-COMECAR.md`](docs/COMO-COMECAR.md) e confira se o seu caso já
   está em [`docs/VALIDACAO.md`](docs/VALIDACAO.md) (pode ser algo que ninguém
   testou em jogo ainda).
2. Procure nas issues existentes.
3. Se for **falha de segurança**, **não** abra issue pública: siga
   [`SECURITY.md`](SECURITY.md).

## Regra de ouro: segredo não entra

Nunca cole em issue, PR, print ou commit:

- `sv_licenseKey` e qualquer token do portal Cfx.re;
- senha do MariaDB ou string `mysql://usuario:senha@...`;
- webhook do Discord, token de bot, chave de API;
- IP público real, hostname interno, Machine ID ou UUID da sua máquina.

Use valores de exemplo: IP `203.0.113.10`, LAN `192.168.1.10`. Se um segredo já
entrou, **rotacione primeiro** e depois abra o PR.

## Abrindo uma issue

Use um dos modelos:

| Modelo | Quando |
|---|---|
| Erro na instalação | falha antes do servidor subir (pacote, artefato, systemd) |
| Erro em resource | servidor sobe, mas um recurso não funciona |
| Sugestão de documentação | nota confusa, link quebrado, passo faltando |

Inclua sempre:

```text
Build do artefato: 38055
Distribuição: Ubuntu 24.04
Resource: qbx_police (ou "instalação")
O que fiz: ...
O que esperava: ...
O que aconteceu: ...
Log: journalctl -u fivem -n 100 --no-pager
```

Log sem contexto não ajuda; log com contexto resolve em minutos.

## Pull request

- Um assunto por PR (correção de doc e mudança de script não vão juntos).
- Rode o CI local antes de abrir:

```bash
bash -n scripts/fivem templates/fivem
shellcheck -S warning scripts/fivem templates/fivem scripts/wan-check
gitleaks git --redact --no-banner
```

- Mensagem de commit no estilo do projeto:

```text
tipo(escopo): resumo no imperativo

- o que mudou e por quê
- o que foi testado (e como)
```

Tipos usados: `feat`, `fix`, `docs`, `chore`, `security`, `refactor`, `test`.

## Estilo das notas de bancada

Toda nota em `docs/_lab/` segue a mesma forma:

1. **Sintoma** — o que aparece na tela/log (texto literal).
2. **Causa** — o porquê, com evidência.
3. **Correção** — comandos, em ordem.
4. **Como evitar** — a regra que impede a volta.

Se você descobriu um erro novo, prefira adicionar a nota em vez de reescrever a
existente: o histórico do erro tem valor.

## O que não aceitamos

- Conteúdo copiado sem crédito.
- "Funciona na minha máquina" sem versão de artefato e distribuição.
- Mudança que remove aviso de segurança para "ficar mais simples".
- Segredo, dado pessoal ou IP real.
