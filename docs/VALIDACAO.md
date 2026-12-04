# Validação em jogo — o que só quem joga pode confirmar

Bancada prova que o servidor **sobe**: boot limpo, `selftest`, banco conectado,
nenhum `Access denied`. Não prova que a mecânica **funciona para o jogador** —
isso só um personagem em jogo confirma.

Este arquivo existe para acabar com o "concluído (falta teste em jogo)": cada
linha é um teste objetivo, com a tecla, o esperado e uma caixa para marcar.

**Regra:** nada é anunciado como funcionando sem a caixa marcada. Se o teste
falhar, abra uma issue `Erro em resource` com o log — não apague a linha.

## Como usar

1. Entre no servidor com **dois** personagens quando o teste pedir (celular,
   voz, WhatsApp).
2. Faça o teste, marque `[x]` no seu fork/PR e diga a versão do artefato.
3. Se o resultado for diferente do esperado, anexe `journalctl -u fivem -n 200`
   e o F8 do cliente.

## Núcleo e interface

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4 | Entrar e persistir | conectar, `/id`, abrir inventário | personagem carrega, inventário abre, nenhum erro no console | [ ] |
| F4h | HUD e radial | tecla **I** (menu do HUD) e **Z** (radial) | HUD desenha vida/fome/sede e o radial abre sem travar | [ ] |
| F4k | Alcance de interação | mirar em carro/porta/balcão | alvo aparece só até ~3 m | [ ] |
| F4p | Cinto e tela cheia | **B** dentro do carro | cinto liga/desliga; HUD mostra o estado; dinheiro nativo oculto | [ ] |
| F4r | Arremesso e sons | carro em movimento **sem** cinto | ped atravessa o para-brisa e voa; sons de cinto/mochila/baú tocam | [ ] |

## Identidade e documentos

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4c | RG/CNH na prefeitura | ir à prefeitura, pedir documento | foto acompanha o corte de cabelo; pedido aceita/recusa; persiste após reconectar | [ ] |
| F4c.1 | Personagem novo | criar personagem | nasce com RG/passaporte e **sem** CNH (`licences.driver = false`) | [ ] |

## Polícia, banco e imóveis

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4d | Ficha, multa, mandado, prisão | painel da polícia + portão (`ox_doorlock` + `qbx_prison`) | multa é registrada e cobrada; mandado aparece; prisão prende e solta | [ ] |
| F4e | Banco e ATM | abrir caixa/ATM | saldo lê e movimenta; conta `police` recebe repasse de multa | [ ] |
| F4f | Garagem e chaves | comprar → retirar → guardar | veículo sai e volta; **L** tranca/destranca; placa e nome corretos | [ ] |
| F4g | Casas e spawn | seletor de spawn, comprar casa, baú | spawn escolhido é respeitado; casa compra, entra e o baú guarda item | [ ] |

## Saúde e morte

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4i | Dano e última chance | levar dano, sangrar, cair | sangramento, `downed` e `laststand` funcionam | [ ] |
| F4m | Revive de médico | desmaiar → revive pelo painel/`/revive` | levanta **ferido**, mantendo o inventário | [ ] |
| F4n | Morte em dois estágios | morrer e esperar | 360 s de parada (E desiste); respawn final no cemitério; itens numa bolsa que some em 5 min | [ ] |
| F4o | Tela de morte | morrer | NUI trava telefone/voz/interação; **E** adianta o IML | [ ] |

## Celular e voz

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4j | Celular | **F1** | abre; foto e mensagem de voz funcionam (exige token de upload) | [ ] |
| F4j3 | Instagram local | abrir o app no celular | ícones de marca corretos, escala 70%, upload de foto sem travar 15 s | [ ] |
| F4j4 | WhatsApp local | 2 personagens, conversa e chamada | texto/foto entregam; chamada de voz sai pelo `pma-voice` | [ ] |
| F4q | Interação única | abrir celular com inventário aberto e vice-versa | só uma interface por vez; rádio de música do carro está desligado | [ ] |

## Staff

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F4l | Painel admin | `/adm` com cada nível (`Dono_Z5`…`Suporte_Z1`) | jogadores/veículos/itens/grupos/logs conforme o nível; nível menor não acessa | [ ] |

## Conteúdo (F5/F6)

| Fase | Teste | Como | Esperado | ✓ |
|---|---|---|---|---|
| F5p | Corrida rápida (dragclean) | marker + **E**, treino/duelo/registro | tempo medido no servidor; recorde na classe `quick` | [ ] |

## O que este arquivo **não** cobre

- Carga real (32 jogadores simultâneos): precisa de teste de estresse, não de
  um personagem.
- WAN: depende do provedor — ver [`03-wan-f3.md`](03-wan-f3.md).
- Backup/restauração: é ensaio de operação, não de jogo (F5).
