# ADR-001 - Cliente x servidor

**Status:** Aceito  
**Data:** 31/10/2026  
**Contexto:** `docs/_lab/regra-cliente-servidor.md`

## Decisão

O **servidor** é a única fonte de verdade. O **cliente** só pede e desenha.

Qualquer dado com valor persistido (dinheiro, itens, identidade, permissões, multas, veículos, casas) deve nascer e ser validado no servidor.

## Regras

- **Servidor → cliente:** `TriggerClientEvent` para empurrar estado.
- **Cliente → servidor:** apenas intenção (`TriggerServerEvent('acao', 'id')`), nunca valores finais.
- **Callbacks:** usar `lib.callback.register` (server) + `lib.callback.await` (client). Sempre receber `source` como primeiro argumento e revalidar tudo.
- **Eventos server-only:** bloquear com `if GetInvokingResource() then return end`.
- **Nunca** aceitar `src`/`citizenid` do payload. Usar sempre `source`.
- **Dinheiro/itens:** nunca manipulados diretamente no cliente.

## Consequências

- Menor superfície de exploração (crítico para futuro na WAN/F3).
- Mais previsível, facilita debug e auditoria.
- Obrigatório em todo recurso novo/patchado.
- Falhas devem logar no servidor e notificar o cliente com `lib.notify`.

## Auditoria

Ver checklist em `docs/_lab/regra-cliente-servidor.md` §5 e comandos de auditoria §6.
