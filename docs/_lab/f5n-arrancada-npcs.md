# F5n — Arrancada: NPCs editáveis pelo painel

Data: 08/11/2026. Resource: `srv1_arrancada` 0.10.0.

## Pedido

Adicionar/remover NPCs com a mesma facilidade dos props, dentro da gestão do
painel da arrancada.

## Solução

- `server/npcs.lua` mantém a lista efetiva: `config.lua` é a base, com
  `overrides`, `removed` e `added` em `data/npcs.json` (runtime, ignorado pelo
  git). O servidor resolve `track/d/l/face` para `x/y/z/heading` usando os
  exports de `srv1_arrancada_maps`.
- Aba **NPCs** (staff) no painel:
  - lista por pista, função, modelo, posição e status (config/adicionado/removido);
  - **Adicionar NPC** na posição do staff (modelo/label/função);
  - **Editar** modelo/label/função;
  - **Mover aqui** regrava posição/heading;
  - **TP**, **Remover/Restaurar** e **Excluir** adicionados;
  - **Restaurar padrão** volta ao `config.lua`.
- `client/npc.lua` deixou de ler `Arrancada.npcs` direto: pede a lista efetiva
  ao servidor, escuta `srv1_arrancada:npcs` e recarrega quando a pista é
  recalibrada (`srv1_arrancada_maps:calibrationChanged`).
- Funções válidas: `ticket`, `bookie`, `cashier`, `inspector`, `crowd`.
  `crowd` é decorativo (sem `ox_target`); as demais mantêm as ações atuais.

## Estado

`data/npcs.json`:

```json
{
  "version": 1,
  "overrides": { "lsia_ticket": { "x": -1071.0, "y": -2950.0, "z": 13.0, "heading": 90.0 } },
  "removed": { "sandy_bookie": true },
  "added": [ { "id": "npc_1", "model": "a_m_y_business_01", "label": "Caixa 2", "role": "cashier", "x": -1000.0, "y": -3000.0, "z": 13.0, "heading": 0.0 } ],
  "nextId": 2
}
```

## Teste

1. `/arr painel` → **NPCs**.
2. **Adicionar NPC** na frente da bilheteria; conferir o ped no mundo e a linha
   na lista.
3. **Mover aqui**, mudar o heading e confirmar que outro jogador vê.
4. **Remover** um NPC de config, restartar o resource e conferir que continua
   removido; **Restaurar**.
5. Recalibrar a pista em **Mapa**; os NPCs de config devem se reposicionar.

## Paleto / Drag Clean

O asset encontrado depois (`DragClean.rar`) **não é Paleto**: as coordenadas
são Sandy Shores. Ele foi instalado como `srv1_dragclean` (ymap + 77 peds + 39
carros) e cadastrado como pista `dragclean`; ver `docs/_lab/f5o-dragclean.md`.
O editor de NPCs já está pronto e lista os 77 peds como `crowd`.
