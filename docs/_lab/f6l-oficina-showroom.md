# F6l — Oficina: showroom 3D e lista Pro (v0.11.0)

## O que foi feito

- **Showroom 3D**: botão "Ver em 3D" no painel fecha a NUI e abre uma câmera orbitando o carro
  por 8 s (ESC sai antes). O carro fica travado; HUD/radar somem; ao terminar o painel volta.
- **Lista Pro ampliada** com 10 carros potentes: Adder, Zentorno, T20, Osiris, Entity XF,
  Turismo R, Cheetah, Infernus, Vagner e XA-21 — whitelist e ficha estimada.
- `/oficina carros` passa a listar todos por classe.

## Verificação

- Boot v0.11.0 limpo; `[SELFTEST] 103/103 ok`.
- `luac -p` e `node --check` OK.
- `tests/oficina_load_spec.lua` carrega também dyno, props e showcase.
- Sem jogador online, a câmera/showroom ainda não rodou em jogo.

## Limitações

- O showroom é uma câmera em tela cheia, não um modelo 3D dentro do painel.
- A câmera orbita o carro no mundo (fundo do aeroporto), não num estúdio.
- Potência/peso dos Pro são estimativas; calibrar com tempos de pista.

## Próximo

Interior/MLO privado por jogador e mercado de peças com estoque/limites.
