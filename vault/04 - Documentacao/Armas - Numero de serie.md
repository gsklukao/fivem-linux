# Armas - Número de série

**Fase:** F4i (planejado)  
**Status:** 📋 Planejado  
**IDs:** IDEA-010, IDEA-011, IDEA-012, IDEA-014

## Ideia

Controlar rastreabilidade de armas.

- **Arma legal:** número de série gerado pelo servidor, ligado ao **CID/citizenid** do dono legítimo.
- **Arma raspada:** sem número de série → considerada contrabando.
- **Consulta policial:** série → dono, data de aquisição/registro, modelo.
- **Apreensão:** arma vai para evidência com a série.

## Regras

- Geração da série **obrigatoriamente no servidor**.
- Nunca confiar em serial vindo do cliente.
- Histórico de transferência (futuro IDEA-013) se viável sem poluir inventário.

## Observação

Faz parte do escopo polícia/ficha da **F4d/F4i**. Não entra em F4c.1.
