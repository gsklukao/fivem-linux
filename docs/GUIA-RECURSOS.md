# Teclas, comandos e como testar cada recurso

Use este guia depois do [capítulo 6](06-recursos.md): para cada recurso, ele diz para
que serve e o jeito mais curto de testar no jogo. Só vale o que você instalou e
ligou com `ensure` no `server.cfg`.

## Base (não se testa, só existe)

| Resource | Papel |
|---|---|
| `mapmanager`, `spawnmanager`, `baseevents`, `chat` | base do FXServer (mapas, spawn, eventos, chat) |
| `oxmysql` | conexão com o MariaDB (`qbox`) |
| `cfxlua-require` | `require` para Lua |
| `ox_lib` | libs compartilhadas (keybind, notificação, menu radial, callback) |
| `screenshot-basic` | fotos (usado pelo celular) |

## Núcleo do RP

| Resource | O que é | Como testar |
|---|---|---|
| `qbx_core` | framework: personagem, dinheiro, trabalho, permissões | entrar no servidor, `/id`, abrir inventário |
| `ox_target` | interação 3D (mirar no objeto/pessoa e apertar **E**) | mirar num carro/porta/balcão e ver o nome da ação |
| `ox_inventory` | inventário e itens | **TAB**; arrastar item; usar item |
| `ox_doorlock` | portas trancadas | ir numa porta da delegacia e ver "Trancado" |
| `illenium-appearance` | aparência/roupas | `/pedmenu` (admin), `/reloadskin` |
| `srv1_hud` | HUD (vida, fome, sede, veículo com ponteiro, cinto, voz, bússola) + menu | **I** abre o menu do HUD |
| `srv1_seatbelt` | cinto de segurança (statebag lido pelo HUD; ejecao em batida sem cinto) | **B** dentro do carro ou `/cinto` |
| `qbx_radialmenu` | menu radial de ações | **Z** |
| `qbx_medical` | morte, revive, hospital | `/aheal`, `/revive` (admin) |
| `srv1_drops` | bolsa de drop no chão como **prop**, alvo **[E] Abrir bolsa** (abre o inventário do drop) | morrer e voltar ao local; ou largar um item no chão |
| `srv1_deathscreen` | tela de morte em tela cheia (ECG + animação do IML): trava telefone, voz e interação; **E** = desistir/adiantar | morrer e conferir o relógio; segurar **E** 5 s |

## Veículos

| Resource | O que é | Como testar |
|---|---|---|
| `qbx_vehicles` | veículos do framework (spawn/dano) | `/car <modelo>` (admin) |
| `qbx_vehiclekeys` | chaves e tranca | **L** tranca/destranca perto do carro |
| `qbx_vehicleshop` | loja de veículos | ir na loja (blip) e comprar |
| `qbx_garages` | garagens | blip de garagem, guardar/retirar |
| `srv1_garagem` | dá um carro de teste para admin | `/darcarro` |

## Serviços / trabalhos

| Resource | O que é | Como testar |
|---|---|---|
| `qbx_police` | polícia: algemas, escolta, multa, prisão, radar | `/cuff`, `/escort`, `/fine`, `/jail`, `/spikestrip` (precisa estar de serviço) |
| `qbx_prison` | prisão e trabalhos | `/jail` e ir na prisão |
| `qbx_cityhall` | prefeitura e licenças | blip da prefeitura; `/grantlicense` (admin) |
| `qbx_properties` | casas | `/createproperty` (admin) |
| `srv1_jobblips` | blips dos trabalhos | abrir o mapa e ver os ícones |
| `srv1_ilegal` | mercado negro | `/ilegal` e ir nos pontos vermelhos |
| `srv1_documentos` | documentos do personagem | `/documentos` |
| `qbx_idcard` | identidade (RG) | usar o item de identidade |
| `MugShotBase64` | foto de ficha (polícia) | cadastrar alguém na delegacia |
| `Renewed-Banking` | banco | ir num caixa eletrônico e interagir |
| `qbx_spawn` | escolha de spawn | aparece ao entrar |

## Celular e voz

| Resource | O que é | Como testar |
|---|---|---|
| `npwd` | celular | **F1** ou `/phone` |
| `srv1_instagram` | Instagram **do servidor** (feed, post com foto, curtida, comentário) | **F1** → tile Instagram |
| `srv1_whatsapp` | WhatsApp **do servidor** (conversas, texto/foto, chamada de voz) | **F1** → tile WhatsApp; número do outro personagem em **Nova** |
| `pma-voice` | voz por proximidade e **canal de chamada** (usado pelo npwd e pelo WhatsApp) | falar no microfone; tecla de rádio configurada |

## Saúde do servidor

| Resource | O que é | Como testar |
|---|---|---|
| `srv1_selftest` | checagem no boot (`[SELFTEST] OK/FALHA`) | ver o log do servidor no boot; todas as linhas `OK` (ele confere o conjunto completo de recursos) |
| `srv1_duty` | força `onduty = false` ao deslogar/cair | entrar de serviço, deslogar, voltar e conferir que está fora de serviço |

## Teclas de atalho (padrão do projeto)

| Tecla | Ação |
|---|---|
| **TAB** | inventário |
| **F1** | celular |
| **I** | menu do HUD |
| **Z** | menu radial |
| **E** | interagir (alvo 3D / texto na tela) · **na morte: segurar = desistir/adiantar** |
| **L** | trancar/destrancar veículo |
| **M** | mapa (padrão GTA) |

> Se alguma tecla não responder, o primeiro lugar para olhar é o F8 (console do
> cliente) e depois o console do servidor (`journalctl -u fivem -f`).

## Comandos úteis de teste

```
/phone            abre o celular
/id               mostra o ID
/car <modelo>     spawna veículo (admin)
/darcarro         pega o carro da garagem
/documentos       abre os documentos
/ilegal           liga/desliga o mercado negro
/pedmenu          editor de aparência (admin)
/aheal /revive    médico (admin)
/jail <id> <min>  prende (polícia)
/cuff /escort     algema / escolta (polícia)
```

## Roteiro de teste (10 minutos)

1. **Entrar** — spawn, HUD (`I`), dinheiro e ID (`/id`).
2. **Inventário** (`TAB`) — pegar/guardar item, usar o `phone`.
3. **Celular** (`F1`) — abrir, ver número, contatos, SMS.
4. **Alvo 3D** — mirar num carro e ver as opções com **E**.
5. **Carro** — `/darcarro`, trancar (**L**), dirigir até a garagem e guardar.
6. **Radial** (`Z`) — ver as ações do trabalho.
7. **Polícia** — `/setjob <id> police 0`, ir na delegacia, pegar serviço, testar `/cuff`.
8. **Serviço** — sair de serviço e confirmar que a farda/serviço não fica preso.
9. **Banco** — caixa eletrônico: depositar/retirar.
10. **Deslogar em serviço** — voltar e conferir que está fora de serviço (`srv1_duty`).
