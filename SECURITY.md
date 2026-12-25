# Política de segurança

## Como reportar uma falha

**Não abra issue pública.** Use o canal privado do GitHub:

1. Abra <https://github.com/gsklukao/fivem-linux/security/advisories/new>
2. Descreva: o que é afetado, como reproduzir, impacto e versão do artefato.
3. Se puder, anexe um patch sugerido.

Se o botão de advisory não estiver disponível, abra uma issue **sem detalhes**
pedindo contato e a conversa continua em privado.

## O que está no escopo

| Item | Exemplo |
|---|---|
| Scripts de operação | `scripts/fivem`, `scripts/wan-check` |
| Unidades e configs | `templates/fivem.service`, `templates/nftables.conf` |
| Documentação que induza a erro perigoso | passo que exponha `40120` na WAN |
| Segredo publicado | chave, senha ou token no repositório |

## O que **não** está no escopo

- Vulnerabilidade no FXServer, txAdmin, Qbox ou em qualquer resource de terceiros
  → reporte ao projeto de origem.
- Configuração do seu servidor (você seguiu um passo pulando outro).
- Ataque de negação de serviço ao seu link — é infraestrutura, não código.

## O que já é esperado por design

- SSH e a porta do jogo (`30120` TCP e UDP) ficam abertas na internet; o resto é
  bloqueado. Ver [`docs/02-firewall-nftables.md`](docs/02-firewall-nftables.md).
- A license key vive só em `secrets.cfg` (modo `600`, fora do git).

## Boas práticas que o repositório cobra

- Nunca rode o FXServer como `root`.
- Nunca exponha o txAdmin (`40120`) na internet.
- Nunca use `flush ruleset` no `nftables.conf`: apaga regras de outros programas.
- Rotacione qualquer segredo que tenha aparecido em print, chat ou log.

## Prazo de resposta

Projeto mantido por uma pessoa: resposta em alguns dias, correção depende da
gravidade. Falha que exponha dado de usuário tem prioridade.
