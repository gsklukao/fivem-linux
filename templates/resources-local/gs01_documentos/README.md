# srv1_documentos

Recurso próprio do servidor **servidor-de-teste** (Recon-D_Virus). 

- **RG:** nasce com o personagem (mantido pelo fluxo atual). 
- **CNH:** emitida **apenas na Prefeitura**. Categoria **AB unificada** (carro + moto). 
- **Não bloqueia dirigir.** Sem CNH = multa na abordagem/compra (F4c.2/F4d).
- **Veículo:** por enquanto só **placa**. Chassi/Renavam/CRLV futuro.

## Armazenamento

Dados em `PlayerData.metadata.cnh`:

```lua
{
  number = "CNH-XXXXXXX",
  categories = { AB = true },
  points = 0,
  suspended = false,
  issued = 1234567890,
  expires = 1234567890 + 31536000*5
}
```

## Exports (server)

- `exports.srv1_documentos:GetCNH(sourceOrCitizenid)`
- `exports.srv1_documentos:EnsureCNH(sourceOrCitizenid, categories)`
- `exports.srv1_documentos:GrantCategory(sourceOrCitizenid, category)`
- `exports.srv1_documentos:HasCategory(sourceOrCitizenid, category)`

## Créditos

Feito para o projeto **FiveM no Linux: do zero ao servidor em produção — by XxKingxX**  
Licença: MIT
