# F5h — Arrancada: validação no servidor (v0.6.1)

## O que foi validado

Em 2026-11-08, com **0 jogadores**, o `fivem.service` foi reiniciado e os dois resources
subiram:

```text
Started resource srv1_arrancada_maps
Started resource srv1_arrancada
[srv1_arrancada_maps] v0.1.1 carregado — 2 pista(s), 2 pendente(s) de calibracao
[srv1_arrancada] v0.6.1 carregado — modos solo/duel/dupla/test, painel NUI
[SELFTEST] resumo: 89/89 ok, 0 falha(s)
```

- Sem `SCRIPT ERROR`, sem falha de dependência.
- Warning de `server/state.lua` ausente → corrigido com o arquivo + fxmanifest.
- Autoteste agora cobre:
  - recursos `srv1_arrancada` e `srv1_arrancada_maps`;
  - export `srv1_arrancada_maps:getTrack`;
  - tabelas `srv1_drag_events`, `entries`, `runs`, `points`, `records`, `bets`, `series`.
- Migrations 006–009 aplicadas no `qbox`.

## O que ainda não foi testado

- Client: árvore NUI, painel, NPCs, posto de controle, teleporte.
- Fluxo real: inscrição → chave → bateria → tempo → aposta → campeonato.
- Pista: presets seguem `calibrated = false`; precisa `/pista origem|rumo|salvar`.

## Como repetir

```bash
systemctl restart fivem
journalctl -u fivem -b | grep -E "srv1_arrancada|SELFTEST"
```

## Próximo

- Teste com 2 jogadores e pista calibrada.
- Ajustes de runtime que aparecerem.
