# AGENTS.md — <nome do resource>

## O que é
- Tipo: <client/server, framework: qbx/ox, NUI: sim/não>
- Versão instalada: <x.y.z> · instalado em `/opt/fivem/server-data/resources/<pasta>`
- Patch nosso: `patches/<arquivo>.patch` (ou "nenhum")

## Mapa (só o que importa)
```text
<resource>/
├── fxmanifest.lua       deps, escopo, NUI
├── client/  server/     lógica (NUNCA confie no client para validar)
├── config.lua           o que é nosso ≠ o que é padrão do resource
└── web/                 NUI: build é ruído, mexa no src
```

## Regras locais
- Ler só o arquivo citado; NUI: nunca abrir `web/build/*`.
- Não editar `config.lua` padrão sem registrar em `docs/DECISOES/`.
- Regra de ouro do projeto: dinheiro, item, permissão e posição são
  decididos no server; o client só pede e desenha.
- Ao fechar mudança: `fivemkb ingest resources` e nota em `docs/BUGS/` se foi bug.

## Onde mais olhar
- `docs/INDICE.md` (raiz do projeto) → notas da fase correspondente.
- Este resource aparece em: `<nota de fase>`.
