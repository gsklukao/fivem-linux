# 01 — Roadmap (fases e gate)

Cada fase só começa com o **OK do jogador** na anterior. Detalhe do processo em
[[ADR-002 - Gate das fases]] e `docs/_lab/pipeline-fases.md`.

## Fila

| Fase | Entrega | Status |
|---|---|---|
| F4 | Qbox + MariaDB + ox_inventory + spawn | ✅ aceita |
| F4b | Aparência/roupas (`illenium-appearance`) | ✅ aceita |
| F4c | RG/CNH na prefeitura (`qbx_idcard` + `qbx_cityhall`) | ✅ aceita |
| **F4c.1** | RG só ao nascer + CNH com categoria **AB unificada** + card mostrando categoria + sistema de pedido com aceite/recusa + RG/CNH distintos | ✅ concluído |
| F4c.2 | Fiscalização: sem CNH não dirige? **Não** — multa na abordagem/compra (depende da F4d) | 📋 planejado |
| **F4d** | Polícia, ficha, multas, mandados, pontos na CNH, `grantlicense` | 🔨 em andamento |
| F4e | Banco/ATM | 📋 planejado |
| F4f | Veículos: garagem, loja, chave, placa (Mercosul) e CRLV | 🔨 garagem + loja + chaves instaladas (falta teste do jogador e CRLV) |
| F4i | Registro de armas (série → dono) + armas raspadas | 📋 planejado |
| F4g | Casas (`qbx_properties` + `qbx_spawn`) | 📋 planejado |
| F4h | HUD + radial | 📋 planejado |

## Decisões de escopo que já valem

- **CNH não bloqueia dirigir.** Carro liga normal. Sem habilitação = **multa**
  quando a polícia aborda ou quando tenta comprar veículo (F4c.2/F4d).
- **Categoria carro e moto é unificada**: `AB`. As demais (C caminhão,
  D ônibus, E carreta, N náutico, P aeronave) existem no modelo, mas ficam
  desligadas até precisarmos.
- **Documento de veículo = só a placa por enquanto.** Chassi/Renavam/CRLV ficam
  como agravantes futuros ([[Veiculos - Placa e CRLV]]).
- **RG nasce com o personagem; CNH não.** CNH é emitida na prefeitura.
- **Imagem do player**: a foto do documento é o mugshot do ped (já funciona);
  melhorar o enquadramento/iluminação é polimento, não bloqueia.

## Gate em uma linha

```bash
cd $HOME/FIVEM && ./scripts/fase-check.sh f4c1
```

Veredito "pronto para o teste do jogador" = pode chamar o jogador. Depois do OK
dele: commit `feat(f4x): ... aceito no teste` e próxima fase.
