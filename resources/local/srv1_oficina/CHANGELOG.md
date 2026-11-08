# Changelog — srv1_oficina

## 0.15.0 — 2026-11-08

- Sala do dono com mesa, monitor, cadeira e barreira para não-donos.
- Alvo "Painel do dono" no monitor.
- `srv1_oficina:shopStatus` para o cliente saber se é dono.

## 0.14.0 — 2026-11-08

- Ofertas no mercado de carros (negociação abaixo do preço).
- Vendedor aceita/recusa; aceite executa a venda no valor da oferta.
- Ofertas pendentes contam no painel do vendedor.
- Migration 021.

## 0.13.0 — 2026-11-08

- Progressão da oficina: XP por serviço e níveis Bronze/Prata/Ouro/Platina.
- Nível aumenta estoque máximo e repasse; painel mostra XP e barra.
- Migration 020.

## 0.12.0 — 2026-11-08

- Estoque por peça e por oficina (`srv1_shop_stock`, migration 019).
- Upgrade consome estoque; sem estoque o botão desabilita e o servidor recusa.
- Limite diário de 3 upgrades por jogador.
- Dono repõe estoque no painel (+3 por R$ 1.500/unidade), com registro no extrato.

## 0.11.0 — 2026-11-08

- Showroom 3D: câmera orbitando o carro por 8 s, aberto pelo painel.
- Whitelist Pro ampliada com 10 carros potentes (Adder, Zentorno, T20, Osiris, Entity XF,
  Turismo R, Cheetah, Infernus, Vagner, XA-21).

## 0.10.0 — 2026-11-08

- Box com props em cada oficina.
- Serviços com barra de progresso e tempo (reparo, upgrade, ajuste, injeção, build).
- Presença física obrigatória para serviços.

## 0.9.0 — 2026-11-08

- Sessão de dinamômetro com animação (carro travado, RPM e curva na NUI).
- Custo de R$ 500, repasse para o caixa da oficina e resultado salvo (hp/rpm).
- Acesso pelo NPC e por `/oficina dyno`; badge de dyno no painel.
- Migration 018.

## 0.8.0 — 2026-11-08

- Whitelist de carros de arrancada por classe (Street/Pro); modelo fora da lista é recusado.
- Faixas de ET alvo por classe (`classTargets`).
- Ajuste fino: 10 atributos −3…+3 com orçamento de 8 pontos e efeito em potência/grip/ET/trap.
- `/oficina carros` lista os modelos homologados.
- Coluna `tune` na build (migration 017).

## 0.7.1 — 2026-11-08

- Compra de oficina: bloqueia quem já tem outra, estorna o valor se o registro falhar e
  valida presença antes de cobrar.
- Teste de carga dos scripts de client (`tests/oficina_load_spec.lua`).

## 0.7.0 — 2026-11-08

- Compra da oficina por jogador presente no local (banco).
- Caixa da oficina com 60% de cada reparo/upgrade; saque no local.
- Extrato em `srv1_shop_ledger`; painel mostra dono, caixa e ações.
- Migration 016.

## 0.6.0 — 2026-11-08

- Export `transferCar` para transferir dono/build/estatísticas com segurança.
- Bloqueio de transferência de carro anunciado no mercado.

## 0.5.0 — 2026-11-08

- Mercado de carros: anúncio, cancelamento e compra com transferência de dono.
- Taxa de 5% na venda; vendedor precisa estar online.
- Build e reputação acompanham a placa; histórico registra `sale`.
- Aba Mercado no painel.
- Migration 014.

## 0.4.0 — 2026-11-08

- Reputação de piloto e de carro (corridas, vitórias, recordes, melhor ET, score e faixa).
- Histórico do carro (vitórias/recordes).
- Export `addResult` chamado pela arrancada ao fim de cada bateria.
- Painel com cards de reputação e histórico.
- Migration 013.

## 0.3.0 — 2026-11-08

- Peças com desgaste por bateria (motor, turbo, câmbio, freio, suspensão, pneu).
- Reparo e upgrade pagos no banco, com registro em `srv1_shop_purchases`.
- Export `addWear(placa, runs)` chamado pela arrancada ao fim de cada corrida.
- Painel com tabela de peças, desgaste, custo de reparo/upgrade e saldo do banco.
- Migration 012 (`plate` em entries + purchases).

## 0.2.0 — 2026-11-08

- Ponto físico da oficina (NPC + blip) em LSIA e Sandy.
- Botão "Aplicar build no carro": motor, câmbio, freio, suspensão, turbo e multiplicador de
  potência da injeção.
- `srv1_oficina:apply` valida dono e devolve o build aplicável.

## 0.1.0 — 2026-11-08

- Painel `/oficina` com dados do veículo atual (potência/peso estimados, hp/t, ET, trap).
- Build, desgaste, combustível, curva de potência simulada e sugestões.
- Mapa de injeção (economia/normal/corrida) salvo em `srv1_shop_builds`.
- Migration 011.
