# Banco

**Fase:** F4e (planejado)  
**Status:** 📋 Planejado  
**ID:** IDEA-030

## Objetivo

Banco/ATM com extrato. Dinheiro sempre gerenciado pelo **qbx_core** (servidor).

## Regras

- Saldo só muda no servidor com validação.
- Extrato persistido em tabela própria (log imutável).
- Transferências com cooldown/rate-limit.
- Seguir [[ADR-001 - Cliente x servidor]].

## Ideias futuras

- Financiamento de veículo (IDEA-031) — depende do banco.
