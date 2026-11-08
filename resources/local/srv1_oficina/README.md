# srv1_oficina

Painel da oficina para o veículo atual: potência/peso estimados, build, curva de potência
simulada, desgaste, mapa de injeção e sugestões. Versão **0.1.0**.

## Instalação

```bash
scripts/install-local.sh srv1_oficina
```

```cfg
ensure srv1_oficina
```

Depende de `ox_lib`, `oxmysql`, `qbx_core`.

## Uso

Entre em um veículo seu e rode **`/oficina`**. O painel abre com os dados do carro.

## O que mostra

- **Potência, peso, relação hp/t, ET estimado e trap** — calculados a partir da base do modelo
  (`config.vehicles`) + nível de motor/turbo + mapa de injeção + desgaste.
- **Build**: motor, turbo, câmbio, freio, suspensão, redução de peso.
- **Curva de potência** simulada (canvas).
- **Injeção**: economia, normal ou corrida; salva em `srv1_shop_builds`.
- **Sugestões** por regra (pneu, turbo, peso, desgaste, combustível, mapa).
- **Desgaste** de motor/lataria e combustível, lidos do estado do veículo.

## Dados

- `player_vehicles` (Qbox) — dono, modelo, placa, mods, saúde, combustível.
- `srv1_shop_builds` (migration 011) — build nossa: níveis, pneu, redução de peso, injeção, wear.

As potências/pesos base são **estimativas de config**, não dinamômetro real. Servem para
orientar o jogador e serão calibradas com dados de pista.

## Injeção

O mapa é validado e salvo no servidor. Nesta versão ele afeta o **cálculo** de potência e
desgaste; aplicar o efeito no veículo (mods/handling) entra na próxima fase.

## Limitações

- Sem aplicar mods no veículo ainda (só leitura + injeção no banco).
- Sem dinheiro, peças, desgaste real por corrida ou reparo.
- Sem ponto físico de oficina; abre por comando.
- Base de potência/peso cobre 11 modelos comuns; fallback genérico para o resto.

## Próximo

Ponto físico da oficina, aplicação dos mods, peças/desgaste, economia e mercado.
