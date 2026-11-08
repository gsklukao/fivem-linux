# F6k — Oficina: box físico e tempo de serviço (v0.10.0)

## O que foi feito

- `client/props.lua`: box em cada oficina com mesa, monitor, caixa de ferramentas, 4 cones,
  barreira e luz de pista. Spawna a < 120 m, remove a > 180 m.
- Serviços com **barra de progresso na NUI** e tempo:
  reparo 4 s · upgrade 7 s · ajuste fino 1,5 s · injeção 2 s · aplicar build 0,9 s.
- **Presença física**: servidor recusa reparo/upgrade/ajuste/injeção/build fora do raio da
  oficina ("va ate a oficina").
- Enquanto o serviço roda, o ped faz animação de solda quando está a pé; dentro do carro só a
  barra aparece.

## Verificação

- Boot v0.10.0 limpo; `[SELFTEST] 103/103 ok`.
- `luac -p` e `node --check` OK.
- Props inválidos são logados e ignorados (sem derrubar o resource).
- Sem jogador online, o box e a animação ainda não rodaram em jogo.

## Limitações

- O box é **a céu aberto**; não há MLO/interior privado por jogador ainda.
- Props são decorativos; o serviço não usa o elevador/ferramenta do box.
- Sem funcionários, fila de serviço ou tempo real de instalação por peça.

## Próximo

Interior/MLO por jogador e mercado de peças com estoque e limites.
