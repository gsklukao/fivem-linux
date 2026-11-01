# F4d - Policia, ficha, multas, mandados, pontos na CNH

**Status:** 🔨 Em andamento  
**Recurso:** `qbx_police`  
**Data inicio:** 31/10/2026  
**Objetivo:** Ter abordagem coerente com nosso sistema de documentos + ficha criminal + multas + integração com CNH/`srv1_documentos`.

## 1) Estado atual

| Item | Status | Obs |
|---|---|---|
| `qbx_police` instalado em `[qbox]/qbx_police` | ✅ | Subiu limpo no boot (19 resources) |
| Adicionado ao `server.cfg` + `templates/server.cfg` | ✅ | Após `qbx_idcard` |
| `srv1_selftest` | ✅ 30/30 | Sem erros |
| Integração com `qbx_idcard` (pedido de documentos) | ✅ | Feito em F4c.1 |

## 2) O que precisamos mapear

| Funcionalidade | Esperado | Testado | Funciona? | Falhas/Ajustes | Obs |
|---|---|---|---|---|---|
| **Setjob Police** | Conseguir virar policial | [ ] | ? | | Verificar permissões/grades |
| **Pedir documentos** | Via menu/target ao abordar | [ ] | ? | | Nosso `qbx_idcard` já tem "Pedir documentos" via `ox_target`. Ver se conflita |
| **Ver documentos do abordado** | Ao aceitar o pedido, abrir carteira | [ ] | ? | | Deve vir RG e/ou CNH |
| **Ficha criminal** | Abrir ficha do cidadão | [ ] | ? | | `qbx_police` costuma ter MDT/Menu Police |
| **Multas** | Aplicar multa com descrição | [ ] | ? | | **Prioridade:** descrição tem que ser MANUAL (não automática) |
| **Mandados** | Criar/visualizar/remover | [ ] | ? | | |
| **Algemas/Prisão** | Fluxo padrão | [ ] | ? | | |
| **Pontos na CNH** | Vincular pontos ao `metadata.cnh.points` | [ ] | ? | | Já temos no `srv1_documentos`. Precisa integração |
| **"Sem CNH" alerta** | Alertar ao ver documento/consultar | [ ] | ? | | Mostrar "Não possui CNH" quando não tiver `driver_license` ou `cnh` |
| **Porte de arma / grantlicense** | `grantlicense` funcional | [ ] | ? | | Vai ligar com IDEA-010 futuramente |
| **Veículo/Revistar** | Revistar, apreender itens | [ ] | ? | | |

## 3) Ideias pra deixar coerente com o servidor

- **Multa com descrição livre:** Quando aplicar multa, o campo "motivo/razão" deve ser editável pelo policial. Nada de mensagem fixa automática só por "não tem CNH". A multa sai da **abordagem + contexto**.
- **Pontos na CNH:** Ao multar por infração de trânsito (ex: excesso, dirigir irregular), permitir adicionar pontos. Somar em `metadata.cnh.points` via nosso `srv1_documentos`. Suspensão entra depois quando fizer sentido.
- **Alerta sem CNH:** Ao pedir/ver documentos, exibir claramente: `CNH: Não possui` ou `CNH: AB - Pontos: X - Suspenso: Não`. Isso já fica fácil pois nosso `qbx_idcard` já puxa do `srv1_documentos`.
- **Não forçar "mostrar" ao pedir:** Continuar com o sistema que criamos. O cidadão **decide** aceitar/recusar. Perfeito pro RP.
- **Ficha limpa x ficha suja:** Deixar visível pro policial sem virar metagaming pra civil.

## 4) Plano F4d

| Ordem | Ação | Status |
|---|---|---|
| **1.** | **Mapeamento**: Logar com job police, abrir menu, ver todas as opções | 🔨 Em andamento |
| **2.** | **Documentos**: Testar "Pedir documentos" (nosso) x fluxo do `qbx_police`. Ver se duplicam ou funcionam juntos | [ ] |
| **3.** | **Multas**: Ver tela de multa. Testar descrição manual vs automática. Ajustar se necessário | [ ] |
| **4.** | **Ficha/mandados**: Testar criar ficha, aplicar mandato, consultar | [ ] |
| **5.** | **Integração CNH**: Ligar pontos na CNH via `srv1_documentos`. Alertar "sem CNH" na abordagem | [ ] |
| **6.** | **grantlicense**: Testar comando/ação pra liberar licenças | [ ] |
| **7.** | **Auditoria cliente/servidor**: Seguir [[ADR-001 - Cliente x servidor]] em qualquer ajuste | [ ] |
| **8.** | **Fechar F4d**: Após testes e ajustes, marcar como ✅ com commit | [ ] |

## 5) Arquivos importantes

- `server-data/resources/[qbox]/qbx_police/fxmanifest.lua`
- `server-data/resources/[qbox]/qbx_police/config/shared.lua`
- `server-data/resources/[qbox]/qbx_police/config/client.lua`
- `server-data/resources/[qbox]/qbx_police/client/`
- `server-data/resources/[qbox]/qbx_police/server/`
- `server-data/resources/[qbox]/qbx_police/html/` (MDT/UI)
- Nosso: `resources/local/srv1_documentos/` (CNH/pontos)

## 6) Notas

- Detran/Autoescola fica **para futuro** conforme combinado.
- Foco: deixar funcional e coerente com o sistema de documentos já criado.
- Qualquer coisa que for "forçado" pelo cliente será corrigida seguindo ADR-001.
