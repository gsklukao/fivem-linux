/* ============================================================================
 * servidor-de-teste — áudio do HUD (NUI)
 *
 * O client manda { action = 'sound', name, volume } em client/sound.lua.
 * Aqui cada nome vira um <audio> pré-carregado em html/audio/<nome>.ogg.
 *
 * Regras:
 *   - nada de CDN: os .ogg são locais (ver html/audio/LICENSE.md);
 *   - se o arquivo faltar, falha em silêncio (sem erro no console do jogador);
 *   - `volume` final = volume do arquivo * volume do jogador (Config.Sound).
 * ========================================================================== */

(function () {
    'use strict';

    var BASE = 'audio/';
    var MAX_SLOTS = 3; // quantas vezes o mesmo som pode sobrepor (clique duplo)
    var cache = {};

    function pool(name) {
        if (cache[name]) return cache[name];

        var slots = [];
        for (var i = 0; i < MAX_SLOTS; i++) {
            var audio = new Audio(BASE + name + '.ogg');
            audio.preload = 'auto';
            audio.volume = 1;
            audio.addEventListener('error', function () {
                /* arquivo ausente: ignora */
            });
            slots.push(audio);
        }

        var entry = { slots: slots, next: 0 };
        cache[name] = entry;
        return entry;
    }

    function play(name, volume) {
        if (typeof name !== 'string' || !name) return;

        var level = typeof volume === 'number' ? volume : 1;
        if (level <= 0) return;
        level = Math.min(level, 1);

        var entry = pool(name);
        var audio = entry.slots[entry.next];
        entry.next = (entry.next + 1) % entry.slots.length;

        try {
            audio.pause();
            audio.currentTime = 0;
            audio.volume = level;
            var promise = audio.play();
            if (promise && promise.catch) promise.catch(function () { /* autoplay/arquivo */ });
        } catch (e) {
            /* nunca derruba o HUD por causa de som */
        }
    }

    // Pré-carrega os sons conhecidos assim que a NUI sobe.
    [
        'buckle_on', 'buckle_off',
        'zipper_open', 'zipper_close',
        'chest_open', 'chest_close',
        'trunk_open', 'trunk_close',
        'glovebox_open', 'glovebox_close',
        'click_open', 'click_close',
    ].forEach(pool);

    window.srv1Audio = { play: play };
})();
