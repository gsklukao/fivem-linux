# F6m — Oficina: estoque e limites (v0.12.0)

## O que foi feito

- `srv1_shop_stock` (migration 019): estoque por peça e por oficina.
- Config: começa com 5, máximo 12, reposição +3 a R$ 1.500/unidade, limite de **3 upgrades
  por jogador por dia**.
- **Upgrade consome 1 unidade**; sem estoque o botão desabilita e o servidor recusa.
- **Dono repõe** no painel (aba Oficina → Estoque), pagando do banco; entra no extrato como
  `restock`.
- Estoque é criado automaticamente na primeira consulta (`INSERT IGNORE`).

## Verificação

- Boot v0.12.0 limpo; `[SELFTEST] 104/104 ok`.
- `luac -p` e `node --check` OK.
- Sem jogador online, compra/reposição reais ainda não rodaram.

## Limitações

- Sem mercado de peças entre jogadores ainda.
- Estoque é por oficina, não por funcionário.
- Reposição instantânea (não tem entrega/tempo).

## Próximo

Mercado de peças entre jogadores e interior/MLO privado por jogador.
