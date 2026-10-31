# RG - Identidade

**Fase:** F4c  
**Status:** ✅ Feito (IDEA-001)  
**Recurso:** `qbx_idcard`

## Objetivo

Garantir que **todo personagem nasça com RG**. O RG é o documento base para identificação e serve para mostrar nome, nascimento, sexo, nacionalidade, CID e foto (mugshot).

## Como funciona

- Criado na geração do personagem (via `qbx_core` + `qbx_idcard`).
- Foto gerada pelo `MugShotBase64` (pedheadshot em base64).
- Exibido na carteira (`qbx_idcard` NUI). Pode ser mostrado para outro jogador a ≤ 3m.
- Persistido no inventário (item `id_card`) e no `metadata` relacionado ao personagem.

## Regras

- **Só nasce com RG.** CNH **não** vem ao nascer (F4c.1).
- Foto reflete o visual atual do ped (corte de cabelo/rosto). Pode ser atualizada futuramente (IDEA-004).
- Sempre segue [[ADR-001 - Cliente x servidor]]: validações no servidor.

## Teste

Ver checklist F4c em `docs/_lab/pipeline-fases.md` §4.
