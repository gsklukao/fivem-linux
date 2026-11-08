# F6b — Oficina: ponto físico e aplicação do build (v0.2.0)

## O que foi feito

- **Ponto físico** da oficina em LSIA e Sandy (`config.shops`): NPC `s_m_m_autoshop_01` +
  blip (72), com `ox_target` "Abrir painel da oficina". Spawna a < 90 m, remove a > 150 m.
- **Aplicar build** no veículo em uso:
  - `srv1_oficina:apply` valida dono (placa + citizenid) e devolve níveis.
  - Cliente aplica `SetVehicleMod` (motor 11, freio 12, câmbio 13, suspensão 15),
    `ToggleVehicleMod` (turbo 18) e `SetVehicleEnginePowerMultiplier` conforme injeção.
  - Trocar o mapa de injeção também reaplica o multiplicador.
- Botão "Aplicar build no carro" no painel.

## Segurança

- O servidor decide o build; o cliente só aplica o que veio do callback.
- Ainda assim, mods de veículo são client-side no FiveM: isso é conveniência de RP, não
  anti-cheat.

## Verificação

- Boot v0.2.0 limpo, `[SELFTEST] 92/92 ok`.
- `luac -p` e `node --check` OK.
- Screenshot atualizado: `docs/img/panel-oficina.png`.

## Limitações

- Persistência do build depende de o Qbox salvar os mods na garagem; não temos tabela
  "build aplicada".
- Pneu é informativo (não muda grip no veículo).
- Sem peças, desgaste por corrida, dinheiro ou reparo.

## Próximo

Peças/desgaste por corrida, economia da oficina (dono, aluguel, funcionários), mercado e
aposta de carro.
