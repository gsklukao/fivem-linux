# F6q — Oficina: construída pelo dono (v0.16.0)

## O que foi feito

- `srv1_workshop_props` (migration 022): props do dono no terreno da oficina.
- Catálogo (`config.workshop`): cone, barreira, luz, bancada, monitor, caixa de ferramentas,
  placa; preço e limite por tipo.
- Compra no painel: o prop nasce **na posição do jogador**, validada no servidor (raio 35 m da
  oficina, limite total 40, limite por tipo, saldo no banco).
- Só o dono coloca/remove; remover devolve 50%.
- Props são spawnados por proximidade a partir do banco; a **placa** cria o blip da oficina.
- Ainda não há modo ghost/rotação: compra na posição atual e remove para reposicionar.

## Instalação

O deploy não foi aplicado nesta rodada (o sandbox recusou o acesso a `/opt`). Para instalar:

```bash
scripts/install-local.sh srv1_oficina srv1_selftest
systemctl restart fivem
```

Depois: `[SELFTEST] 106/106` esperado.

## Limitações

- Sem ghost de prévia, rotação ou “arrastar” prop.
- Sem NPC mecânico/salário ainda.
- Sem galpões separados; usa o terreno da oficina comprada.
- Performance: 40 props por oficina, spawn por proximidade.

## Próximo

Ghost de colocação/rotação, NPC mecânico com salário e galpões alugáveis.
