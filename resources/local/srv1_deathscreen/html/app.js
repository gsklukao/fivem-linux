(function () {
    'use strict';

    var resource = typeof GetParentResourceName === 'function'
        ? GetParentResourceName()
        : 'srv1_deathscreen';

    var $ = function (id) { return document.getElementById(id); };

    var root = $('death');
    var els = {
        badge: $('badge'),
        victim: $('victim'),
        title: $('title'),
        subtitle: $('subtitle'),
        clockBox: $('clock-box'),
        clock: $('clock'),
        clockLabel: $('clock-label'),
        transport: $('transport'),
        hold: $('hold'),
        holdFill: $('hold-fill'),
        holdTitle: $('hold-title'),
        holdHint: $('hold-hint'),
        holdTime: $('hold-time'),
        ems: $('ems'),
        emsLabel: $('ems-label'),
    };

    var HOLD_C = 2 * Math.PI * 44;

    var TEXT = {
        laststand: {
            badge: 'PARADA CARDÍACA',
            title: 'VOCÊ CAIU',
            subtitle: 'Um médico ainda pode te reanimar. Se ninguém chegar, segure E para desistir.',
            clockLabel: 'TEMPO ATÉ A MORTE DEFINITIVA',
            holdTitle: 'SEGURE PARA DESISTIR',
            action: 'giveUp',
        },
        dead: {
            badge: 'MORTE CONFIRMADA',
            title: 'VOCÊ MORREU',
            subtitle: 'O IML está transportando o corpo.',
            clockLabel: 'TRANSPORTE ATÉ O CEMITÉRIO',
            holdTitle: 'SEGURE PARA ADIANTAR',
            action: 'skipDeath',
        },
    };

    var state = {
        open: false,
        mode: null,
        total: 0,
        endAt: 0,
        holdMs: 5000,
        holdAction: 'giveUp',
        holding: false,
        holdStart: 0,
        holdDone: false,
        holdResetTimer: 0,
        clockDangerAt: 0,
        emsReadyAt: 0,
        emsTick: 0,
        lastClock: '',
    };

    els.holdFill.style.strokeDasharray = HOLD_C;
    els.holdFill.style.strokeDashoffset = HOLD_C;

    function post(name, data) {
        return fetch('https://' + resource + '/' + name, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(data || {}),
        }).then(function (res) { return res.json().catch(function () { return {}; }); })
          .catch(function () { return {}; });
    }

    function fmt(seconds) {
        var s = Math.max(0, Math.ceil(seconds));
        var m = Math.floor(s / 60);
        var r = s % 60;
        return (m < 10 ? '0' : '') + m + ':' + (r < 10 ? '0' : '') + r;
    }

    function setClockDanger(on) {
        if (state.clockDangerAt === (on ? 1 : 0)) return;
        state.clockDangerAt = on ? 1 : 0;
        els.clockBox.classList.toggle('is-danger', on);
    }

    function renderClock() {
        var left = (state.endAt - performance.now()) / 1000;
        var text = fmt(left);
        if (text !== state.lastClock) {
            els.clock.textContent = text;
            state.lastClock = text;
        }

        setClockDanger(left <= (state.mode === 'dead' ? 4 : 30));

        var emsLeft = state.emsReadyAt - performance.now();
        if (state.mode === 'laststand' && state.emsReadyAt > 0) {
            if (emsLeft > 0) {
                var secs = Math.ceil(emsLeft / 1000);
                if (state.emsTick !== secs) {
                    state.emsTick = secs;
                    els.emsLabel.textContent = 'SOCORRO EM ' + secs + 's';
                    els.ems.disabled = true;
                }
            } else {
                state.emsReadyAt = 0;
                state.emsTick = -1;
                els.ems.disabled = false;
                els.emsLabel.textContent = 'PEDIR SOCORRO';
            }
        }
    }

    var lastFrame = 0;
    function clockLoop(ts) {
        if (!state.open) return;
        if (!ts || ts - lastFrame >= 100) {
            lastFrame = ts || 0;
            renderClock();
        }
        requestAnimationFrame(clockLoop);
    }

    // ------------------------------------------------------- hold

    function setHold(progress) {
        var p = Math.max(0, Math.min(1, progress));
        els.holdFill.style.strokeDashoffset = HOLD_C * (1 - p);
        if (p <= 0) {
            els.holdTime.textContent = '';
        } else {
            var left = Math.max(0, state.holdMs * (1 - p)) / 1000;
            els.holdTime.textContent = left.toFixed(1) + 's';
        }
    }

    function beginHold() {
        if (!state.open || state.holding || state.holdDone) return;
        state.holding = true;
        state.holdStart = performance.now();
        els.hold.classList.add('is-holding');
        holdLoop();
    }

    function holdLoop() {
        if (!state.holding) return;
        var p = (performance.now() - state.holdStart) / state.holdMs;
        if (p >= 1) {
            finishHold();
            return;
        }
        setHold(p);
        requestAnimationFrame(holdLoop);
    }

    function cancelHold() {
        if (!state.holding) return;
        state.holding = false;
        els.hold.classList.remove('is-holding');
        setHold(0);
    }

    function finishHold() {
        state.holding = false;
        state.holdDone = true;
        els.hold.classList.remove('is-holding');
        els.hold.classList.add('is-done');
        setHold(1);
        els.holdTime.textContent = 'OK';
        els.holdTitle.textContent = 'PROCESSANDO...';
        els.holdHint.textContent = 'aguarde';
        post(state.holdAction);

        // Se o cliente nao fechar (patch ausente), devolve o botao.
        clearTimeout(state.holdResetTimer);
        state.holdResetTimer = setTimeout(function () {
            if (!state.open) return;
            state.holdDone = false;
            els.hold.classList.remove('is-done');
            els.holdTitle.textContent = TEXT[state.mode].holdTitle;
            els.holdHint.textContent = hintFor(state.mode);
            setHold(0);
        }, 6000);
    }

    function hintFor(mode) {
        var secs = Math.round(state.holdMs / 1000);
        return secs + ' segundo' + (secs > 1 ? 's' : '') + ' · ou clique e segure';
    }

    // ------------------------------------------------------- abrir

    function open(data) {
        state.mode = data.mode === 'dead' ? 'dead' : 'laststand';
        var t = TEXT[state.mode];

        state.total = Number(data.total) || (state.mode === 'dead' ? 10 : 360);
        var remaining = Number(data.remaining) || state.total;
        state.endAt = performance.now() + remaining * 1000;
        state.holdMs = Math.max(300, Number(data.hold) || (state.mode === 'dead' ? 1200 : 5000));
        state.holdAction = t.action;
        state.holdDone = false;
        state.holding = false;
        state.lastClock = '';
        state.clockDangerAt = -1;

        els.badge.textContent = t.badge;
        els.title.textContent = t.title;
        els.subtitle.textContent = t.subtitle;
        els.clockLabel.textContent = t.clockLabel;
        els.holdTitle.textContent = t.holdTitle;
        els.holdHint.textContent = hintFor(state.mode);
        els.hold.classList.remove('is-done', 'is-holding');
        setHold(0);

        if (data.killer) {
            els.victim.hidden = false;
            els.victim.textContent = 'Morto por ' + data.killer + (data.weapon ? ' · ' + data.weapon : '');
        } else {
            els.victim.hidden = true;
        }

        var cooldown = Number(data.emsCooldown) || 45000;
        if (data.ems && state.mode === 'laststand') {
            els.ems.hidden = false;
            state.emsReadyAt = 0;
            state.emsTick = -1;
            els.emsLabel.textContent = 'PEDIR SOCORRO';
            els.ems.disabled = false;
        } else {
            els.ems.hidden = true;
        }

        var dead = state.mode === 'dead';
        els.transport.hidden = !dead;
        els.transport.setAttribute('aria-hidden', dead ? 'false' : 'true');
        root.classList.toggle('is-dead', dead);

        root.classList.add('is-open');
        root.setAttribute('aria-hidden', 'false');

        if (!state.open) {
            state.open = true;
            renderClock();
            requestAnimationFrame(clockLoop);
        }
    }

    function close() {
        state.open = false;
        state.holding = false;
        state.holdDone = false;
        clearTimeout(state.holdResetTimer);
        root.classList.remove('is-open');
        root.classList.remove('is-dead');
        root.setAttribute('aria-hidden', 'true');
        els.transport.hidden = true;
        els.hold.classList.remove('is-holding', 'is-done');
        setHold(0);
    }

    // ------------------------------------------------------ eventos

    window.addEventListener('message', function (event) {
        var msg = event.data;
        if (!msg || !msg.action) return;
        if (msg.action === 'open') open(msg.data || {});
        else if (msg.action === 'close') close();
    });

    document.addEventListener('keydown', function (event) {
        if (!state.open) return;
        var isE = event.code === 'KeyE' || (event.key && event.key.toLowerCase() === 'e');
        if (!isE) return;
        event.preventDefault();
        if (!event.repeat) beginHold();
    });

    document.addEventListener('keyup', function (event) {
        if (!state.open) return;
        var isE = event.code === 'KeyE' || (event.key && event.key.toLowerCase() === 'e');
        if (!isE) return;
        event.preventDefault();
        cancelHold();
    });

    els.hold.addEventListener('pointerdown', function (event) {
        event.preventDefault();
        try { els.hold.setPointerCapture(event.pointerId); } catch (e) { /* ignore */ }
        beginHold();
    });

    ['pointerup', 'pointercancel'].forEach(function (name) {
        els.hold.addEventListener(name, function () { cancelHold(); });
    });

    els.hold.addEventListener('contextmenu', function (event) { event.preventDefault(); });

    els.ems.addEventListener('click', function () {
        if (!state.open || state.mode !== 'laststand' || els.ems.disabled) return;

        els.ems.disabled = true;
        els.emsLabel.textContent = 'CHAMANDO...';

        post('callEms').then(function (res) {
            var wait = Number(res && res.wait) || 0;
            if (res && res.ok) {
                state.emsReadyAt = performance.now() + wait;
                state.emsTick = -1;
                els.emsLabel.textContent = 'SOCORRO EM ' + Math.ceil(wait / 1000) + 's';
            } else if (wait > 0) {
                state.emsReadyAt = performance.now() + wait;
                state.emsTick = -1;
                els.emsLabel.textContent = 'SOCORRO EM ' + Math.ceil(wait / 1000) + 's';
            } else {
                els.emsLabel.textContent = 'PEDIR SOCORRO';
                els.ems.disabled = false;
            }
        });
    });

    window.addEventListener('contextmenu', function (event) { event.preventDefault(); });
    document.addEventListener('dragstart', function (event) { event.preventDefault(); });
    document.addEventListener('selectstart', function (event) { event.preventDefault(); });

    document.addEventListener('DOMContentLoaded', function () { post('loaded'); });

    // O script roda no fim do body; avisa mesmo sem DOMContentLoaded.
    if (document.readyState !== 'loading') post('loaded');
})();
