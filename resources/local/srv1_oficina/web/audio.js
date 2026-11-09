/* srv1_oficina — audio da NUI.
 *
 * Os .ogg ficam em assets/audio/ (gerados com ffmpeg, dominio publico — ver
 * assets/audio/LICENSE.md). Nada de CDN: o CEF carrega local, igual ao
 * srv1_hud/html/audio.js.
 *
 *   srv1Audio.play('dyno_beep', { volume: .6 });
 *   srv1Audio.play('dyno_roll', { loop: true, volume: .3 });
 *   const a = srv1Audio.get('dyno_roll'); a.playbackRate = 1.2;
 *   srv1Audio.stop('dyno_roll'); srv1Audio.stopAll();
 *
 * Audio de NUI nao obedece o slider de SFX do jogo: o volume vem do config
 * (Oficina.dyno.volume) e do proprio contexto do overlay.
 */
(function () {
  "use strict";

  var BASE = "assets/audio/";
  var NAMES = ["dyno_roll", "dyno_beep", "dyno_limit", "dyno_end"];
  var cache = {};

  function get(name) {
    if (!name) return null;

    if (!cache[name]) {
      var audio = new Audio(BASE + name + ".ogg");
      audio.preload = "auto";
      audio.volume = 1;
      cache[name] = audio;
    }

    return cache[name];
  }

  function play(name, opts) {
    var audio = get(name);
    if (!audio) return null;

    opts = opts || {};

    audio.loop = !!opts.loop;
    audio.volume = clamp(opts.volume == null ? 1 : opts.volume);
    audio.playbackRate = opts.rate == null ? 1 : Math.max(0.25, Math.min(4, opts.rate));

    try { audio.currentTime = 0; } catch (e) {}

    var promise = audio.play();
    if (promise && promise.catch) promise.catch(function () {});

    return audio;
  }

  function stop(name) {
    var audio = cache[name];
    if (!audio) return;

    try {
      audio.pause();
      audio.currentTime = 0;
    } catch (e) {}
  }

  function stopAll() {
    Object.keys(cache).forEach(stop);
  }

  function clamp(v) {
    var n = Number(v);
    if (!isFinite(n)) return 1;
    return Math.max(0, Math.min(1, n));
  }

  NAMES.forEach(get);

  window.srv1Audio = { play: play, stop: stop, stopAll: stopAll, get: get };
})();
