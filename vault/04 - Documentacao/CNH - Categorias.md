# CNH - Categorias

**Fase:** F4c.1 (em andamento)  
**Status:** 🔨 Em andamento (IDEA-002)  
**Recurso:** `srv1_documentos` (nosso) + `qbx_idcard` (patch)

## Objetivo

Emitir CNH **apenas na Prefeitura**. Categoria carro+moto unificada como **AB**. CNH **não bloqueia dirigir** — infração/multa na abordagem ou ao comprar veículo (F4c.2/F4d).

## Modelo

Armazenado em `metadata.cnh` do jogador (gerido pelo `srv1_documentos`):

```lua
metadata.cnh = {
  number = "CNH-XXXXXXX",  -- gerado no servidor
  categories = { AB = true }, -- C/D/E/N/P reservados mas desativados
  points = 0,
  suspended = false,
  issued = os.time(),
  expires = issued + (anos * 365*24*3600) -- a definir
}
```

## Regras

- **Nascimento:** sem CNH. Só RG.
- **Emissão:** Prefeitura (`qbx_cityhall` ou fluxo dedicado). Custo 0 por enquanto.
- **Unificação:** `AB` cobre carro e moto.
- **Não bloqueante:** dirigir sem CNH é permitido. Multa aplicada pela polícia na abordagem/compra (F4c.2/F4d).
- **Documentação veicular:** por enquanto **apenas placa**. Chassi/Renavam/CRLV são futuro ([[Veiculos - Placa e CRLV]]).
- **Migração:** personagens com `driver_license` antigo ganham `categories.AB = true` ao primeiro uso/boot.

## Exports (planejados)

- `exports.srv1_documentos:GetCNH(citizenid)` 
- `exports.srv1_documentos:EnsureCNH(source, categories)`
- `exports.srv1_documentos:GrantCategory(source, category)`

## Teste F4c.1

1. Novo personagem → só RG no inventário
2. Ir à Prefeitura → emitir CNH AB
3. Abrir carteira → exibir `Categorias: AB`, `Pontos: 0`, `Validade`
4. Personagem antigo com CNH → migrado para AB
