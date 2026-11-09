# srv1_oficina

Painel da oficina para o veículo atual: potência/peso estimados, build, curva de potência
simulada, desgaste, mapa de injeção e sugestões. Versão **0.15.0**.

## Instalação

```bash
scripts/install-local.sh srv1_oficina
```

```cfg
ensure srv1_oficina
```

Depende de `ox_lib`, `oxmysql`, `qbx_core`.

## Uso

- **Ponto físico**: NPC + blip em LSIA e Sandy (`config.shops`). Chegue de carro e use
  "Abrir painel da oficina".
- **Comando**: `/oficina` (útil para teste).
- **Aplicar build**: o botão aplica motor, câmbio, freio, suspensão e turbo no veículo atual e
  ajusta o multiplicador de potência conforme o mapa de injeção.

## Carros homologados

Só estes modelos abrem o painel (whitelist); os demais são recusados com "modelo não
homologado". `/oficina carros` mostra a lista no jogo.

**Street**: Karin Sultan (sultan), Annis Elegy RH8 (elegy2), Bravado Banshee (banshee),
Dinka Jester (jester), Pfister Comet (comet2), Karin Futo (futo), Vapid Dominator (dominator),
Bravado Buffalo (buffalo), Obey Tailgater (tailgater).

**Pro**: Sultan RS (sultanrs), Jester RR (jester3), Truffade Adder (adder), Pegassi Zentorno
(zentorno), Progen T20 (t20), Pegassi Osiris (osiris), Overflod Entity XF (entityxf),
Grotti Turismo R (turismor), Grotti Cheetah (cheetah), Pegassi Infernus (infernus),
Dewbauchee Vagner (vagner), Ocelot XA-21 (xa21).

As potências/pesos dos Pro são estimativas de config; a ideia é calibrar com os tempos de
pista.

Cada classe tem uma faixa de ET alvo (`config.classTargets`) para orientar o balanceamento.

## O que mostra

- **Potência, peso, relação hp/t, ET estimado e trap** — calculados a partir da base do modelo
  (`config.vehicles`) + nível de motor/turbo + mapa de injeção + desgaste.
- **Build**: motor, turbo, câmbio, freio, suspensão, redução de peso.
- **Curva de potência** simulada (canvas).
- **Injeção**: economia, normal ou corrida; salva em `srv1_shop_builds`.
- **Sugestões** por regra (pneu, turbo, peso, desgaste, combustível, mapa).
- **Desgaste** de motor/lataria e combustível, lidos do estado do veículo.

## Ajuste fino

Dez atributos com faixa **−3…+3** e **orçamento de 8 pontos** por carro:

ignição, mistura, boost (exige turbo), aero dianteira, aero traseira, altura, cambagem,
pressão de pneu, relação de câmbio e diferencial.

Cada ponto altera potência, grip, arrasto, ET e trap no cálculo. O servidor valida faixa,
orçamento e turbo; o painel mostra o orçamento usado e desabilita o que estouraria.

## Showroom 3D

- Botão **"Ver em 3D"** no painel: fecha a NUI e abre uma câmera orbitando o carro por 8 s
  (ESC sai antes). Ao terminar, o painel volta.
- O carro fica travado durante o showroom.

## Sala do dono

- Cada oficina ganha uma área do dono com mesa, monitor e cadeira; quem **não é dono** vê uma
  barreira no acesso.
- Dono tem alvo **"Painel do dono"** no monitor.
- **Não é um MLO**: é uma área privada com props, não um cômodo fechado. Um interior de verdade
  exige MLO de arte.

## Box físico e tempo de serviço

- Cada oficina tem um **box com props** (mesa, monitor, caixa de ferramentas, cones, barreira,
  luz de pista), spawnado a < 120 m e removido a > 180 m.
- Serviços exigem presença no local e mostram **barra de progresso** na NUI:
  reparo 4 s, upgrade 7 s, ajuste fino 1,5 s, injeção 2 s, aplicar build 0,9 s.
- Fora do local o servidor recusa ("va ate a oficina").

## Dinamômetro

- NPC da oficina → **"Rodar dinamometro"** (ou `/oficina dyno`), com o carro no local.
- Custa R$ 500 (50% vai para o caixa da oficina) e leva de 5,8 s a 11 s, conforme a potência.
- O carro fica travado; câmera scripted acompanha o pull, RPM sobe até o pico e bate no limitador.
- Overlay: ponteiro analógico, RPM/hp ao vivo, curva preenchida durante a varredura e
  cartão de resultado com delta vs. última medição. Áudio próprio (rolo, bipe, limitador,
  resultado) em `web/assets/audio/` — volume em `Oficina.dyno.volume`.
- O resultado (hp e rpm de pico) fica salvo na build e aparece no painel.
- A potência medida usa o build + ajuste fino + desgaste, com pequena variação de medição;
  o pico de rpm depende de motor, turbo e mapa de injeção.

## Progressão da oficina

- XP sobe com serviço: reparo +5, upgrade +25, dyno +10, reposição +5.
- Níveis: Bronze (0), Prata (300), Ouro (1.000), Platina (2.500).
- Cada nível aumenta o **estoque máximo** (12 → 16 → 20 → 24) e o **repasse** ao dono
  (60% → 65% → 70% → 75%).
- O painel mostra nível, XP e barra de progresso.

## Estoque e limites

- Cada oficina tem estoque por peça (`srv1_shop_stock`): começa com 5, máximo 12.
- **Upgrade consome 1 unidade**; sem estoque, o botão desabilita e o servidor recusa.
- **Limite diário**: 3 upgrades por jogador (`stock.dailyUpgrades`).
- Dono repõe no painel: +3 unidades por R$ 1.500 cada, até o máximo; entra no extrato
  (`restock`).

## Peças, desgaste e reparo

- Seis peças: motor, turbo, câmbio, freio, suspensão e pneu.
- Cada bateria na arrancada chama `addWear(placa, 1)`; o desgaste por peça está em
  `config.wearPerRun` e é multiplicado pelo mapa de injeção.
- **Reparar**: cobra `desgaste% × repair` no banco e zera a peça.
- **Upgrade**: cobra `base + step × nível` e sobe um nível (motor 4, turbo 1, câmbio 3,
  freio 3, suspensão 3). Pneu só repara.
- Compras ficam registradas em `srv1_shop_purchases`.

## Reputação

- **Piloto** (`srv1_driver_stats`): corridas, vitórias, recordes, melhor ET e score
  (`corridas + 10×vitórias + 25×recordes`), com faixas Novato/Piloto/Veterano/Lenda.
- **Carro** (`srv1_car_stats`): mesmas métricas por placa, mais número de donos.
- **Histórico** (`srv1_car_history`): vitórias e recordes do carro.
- A arrancada chama `addResult(placa, citizenid, venceu, et, veiculo)` ao fim de cada bateria;
  test & tune não conta.

## Mercado de carros

- Aba **Mercado** no painel: anúncios ativos, "Anunciar carro atual" (preço + descrição) e
  "Meus anúncios" com cancelamento.
- **Negociação**: o comprador envia uma oferta (abaixo do preço) e o vendedor aceita ou
  recusa; aceitar executa a venda no valor da oferta.
- **Compra**: valida vendedor online, saldo no banco e dono da placa; transfere
  `player_vehicles.citizenid`, o build e incrementa donos; cobra 5% de taxa.
- Histórico ganha a entrada `sale`.
- A reputação do carro (vitórias/recordes) acompanha a placa.

## Transferência de carro

- Export `transferCar(placa, novoCitizenid, motivo)` transfere o dono, o build e incrementa
  `owners`; registra `transfer` no histórico.
- Usado pela **aposta de carro** da arrancada (pink slip) e disponível para outros sistemas.
- Bloqueia carro com anúncio ativo no mercado.

## Economia da oficina

- Cada oficina tem preço (`config.shops`) e pode ser comprada por um jogador **presente no
  local**, pagando do banco.
- O dono recebe **60%** de cada reparo/upgrade no caixa da oficina.
- O caixa acumula e o dono saca no local (`Sacar`); tudo fica em `srv1_shop_ledger`.
- Painel mostra dono, caixa, "Sua oficina" e "Comprar oficina" quando está à venda.

## Dados

- `player_vehicles` (Qbox) — dono, modelo, placa, mods, saúde, combustível.
- `srv1_shop_builds` (migration 011) — build nossa: níveis, pneu, redução de peso, injeção, wear.

As potências/pesos base são **estimativas de config**, não dinamômetro real. Servem para
orientar o jogador e serão calibradas com dados de pista.

## Injeção

O mapa é validado e salvo no servidor. Nesta versão ele afeta o **cálculo** de potência e
desgaste; aplicar o efeito no veículo (mods/handling) entra na próxima fase.

## Limitações

- O build é aplicado no veículo em uso; a persistência depende do Qbox salvar os mods na
  garagem (não há tabela nossa de "build aplicada").
- Pneu é só informativo: não altera grip no veículo ainda.
- Sem dinheiro, peças, desgaste real por corrida ou reparo.
- Sem ponto físico de oficina; abre por comando.
- Base de potência/peso cobre 11 modelos comuns; fallback genérico para o resto.

## Próximo

Peças/desgaste por corrida, economia da oficina, mercado de carros e aposta de carro.
