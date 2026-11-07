# Foto do npwd dá "timed out after 15000 ms" e a câmera fica travada

- Data: 2026-11-07
- Fase/resource: f4j / npwd + screenshot-basic
- Sintoma: ao tirar foto no celular (`F1` → Câmera) aparecia
  `Error: Unhandled promise failure: npwd:UploadPhoto has timed out after 15000 ms`
  e o jogador continuava preso no modo câmera (HUD/radar desligados, prancheta
  na mão). Antes disso, `No upload token found!`.
- Causa: duas, em sequência.
  1. `SCREENSHOT_BASIC_TOKEN` vazio → `photo.service` parava antes de capturar.
  2. Mesmo com token válido (Fivemanage responde 200), o upload falhava porque
     `/opt/fivem/server-data/resources` estava com dono `root`: o usuário
     `fivem` não conseguia criar `npwd/uploads` (`EACCES: permission denied,
     mkdir .../npwd/uploads`) nem `screenshot-basic/.tmp`
     (`ENOENT: ... .tmp/upload_<uuid>`). O `screenshot-basic` escreve o
     temporário em `os.tmpdir()`, que no FiveM é o diretório do resource.
  3. O timeout de 15 s não era só lentidão: sem `data`, o callback do npwd
     estourava em `data.replace(...)` **dentro de um callback async**, então
     `resp()` nunca era chamado, a promise do client estourava e o laço do modo
     câmera não fechava (por isso a câmera travava).

  O bundle ainda tem um typo não relacionado em `voiceMessage.url`
  (`api.fivemange/api/audio`); a mensagem de voz segue desligada.
- Correção:
  - `chown -R fivem:fivemadm /opt/fivem/server-data/resources`;
  - `npwd/uploads` e `screenshot-basic/.tmp` criados com dono `fivem`
    (testado com `sudo -u fivem touch`);
  - `set SCREENSHOT_BASIC_TOKEN "..."` em `secrets.cfg` (600, `exec`ado pelo
    `server.cfg`);
  - guarda em `dist/game/server/server.js` para devolver
    `{status:"error"}` quando `data` vem vazio —
    `patches/npwd-f4j2-camera-erro-limpo.patch`;
  - `/camfix` (em `dist/game/client/srv1_preload.lua`) desfaz o estado visual
    se algum dia a câmera travar de novo.
- Como evitar: todo resource que grava em disco (uploads, `.tmp`, cache) precisa
  de dono `fivem`; resource baixado como root deve levar
  `chown -R fivem:fivemadm` antes do primeiro start. E ao mexer no npwd,
  conferir o log do **servidor** (`journalctl -u fivem`) — o F8 do jogador só
  mostra o timeout, nunca a causa.
- Fonte: código em `dist/game/server/server.js` (`handleUploadPhoto`),
  `dist/server.js` do screenshot-basic (`os.tmpdir()`).
