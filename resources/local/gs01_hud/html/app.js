(function () {
    'use strict';

    const resource = typeof GetParentResourceName === 'function'
        ? GetParentResourceName()
        : 'srv1_hud';

    const settings = {
        status: true,
        vehicle: true,
        voice: true,
        compass: true,
        unit: 'kmh',
        accent: '#00E5FF',
        minimap: 'square',
        lowThreshold: 20,
        maxSpeed: 240,
    };

    let presets = ['#00E5FF', '#6EE7B7', '#FFB020', '#FF4D6D', '#A78BFA'];

    const $ = (id) => document.getElementById(id);

    const els = {
        hud: $('hud'),
        status: $('status'),
        vehicle: $('vehicle'),
        voice: $('voice'),
        compass: $('compass'),
        strip: $('compass-strip'),
        street: $('street'),
        zone: $('zone'),
        speed: $('speed-value'),
        speedUnit: $('speed-unit'),
        gear: $('gear'),
        belt: $('belt'),
        gaugeFill: $('gauge-fill'),
        needle: $('gauge-needle'),
        fuelBar: $('fuel-bar'),
        engineBar: $('engine-bar'),
        engineBarRow: $('engine-bar') ? $('engine-bar').closest('.vbar') : null,
        menu: $('menu'),
        swatches: $('swatches'),
        pills: {
            health: { pill: $('pill-health'), bar: $('health-bar'), value: $('health-value'), name: null },
            armor: { pill: $('pill-armor'), bar: $('armor-bar'), value: $('armor-value'), name: null },
            hunger: { pill: $('pill-hunger'), bar: $('hunger-bar'), value: $('hunger-value'), name: null },
            thirst: { pill: $('pill-thirst'), bar: $('thirst-bar'), value: $('thirst-value'), name: null },
        },
    };

    const cache = new Map();

    // Perimetro do arco do velocimetro (semicirculo de raio 50).
    const GAUGE_C = 158;

    /* ---------------------------------------------------- helpers */
    function text(el, value) {
        if (!el) return;
        if (cache.get(el) === value) return;
        cache.set(el, value);
        el.textContent = value;
    }

    function width(el, percent) {
        if (!el) return;
        const value = Math.max(0, Math.min(100, percent)) + '%';
        if (cache.get(el) === value) return;
        cache.set(el, value);
        el.style.width = value;
    }

    function classOn(el, name, on) {
        if (!el) return;
        el.classList.toggle(name, !!on);
    }

    /* --------------------------------------------------- bussola */
    const PPD = 2.6;
    const CARDINALS = {
        0: 'N', 45: 'NE', 90: 'L', 135: 'SE',
        180: 'S', 225: 'SO', 270: 'O', 315: 'NO',
    };

    function buildCompass() {
        const fragment = document.createDocumentFragment();

        for (let deg = -360; deg < 720; deg += 15) {
            const pos = (deg + 360) * PPD;
            const norm = ((deg % 360) + 360) % 360;

            const tick = document.createElement('div');
            tick.className = 'compass__tick' + (norm % 45 === 0 ? ' compass__tick--mid' : '');
            tick.style.left = pos + 'px';
            fragment.appendChild(tick);

            if (norm % 45 !== 0) continue;

            const label = document.createElement('div');
            let className = 'compass__label';
            if (norm % 90 === 0) className += ' compass__label--cardinal';
            if (norm === 0) className += ' compass__label--north';
            label.className = className;
            label.textContent = CARDINALS[norm] || String(norm);
            label.style.left = pos + 'px';
            fragment.appendChild(label);
        }

        els.strip.appendChild(fragment);
    }

    // O rumo chega inteiro (0..359). Guardamos um acumulado em [0, 360) para
    // a fita andar sempre pelo caminho mais curto; ao cruzar a emenda o salto
    // de 360 graus e invisivel (o padrao de ticks se repete), entao ele e
    // aplicado sem transicao para nao "chicotear" a barra.
    let compassOffset = null;

    function setBearing(bearing) {
        if (compassOffset === null) {
            compassOffset = bearing;
        } else {
            let delta = bearing - compassOffset;
            if (delta > 180) delta -= 360;
            if (delta < -180) delta += 360;
            compassOffset += delta;
        }

        const wrapped = ((compassOffset % 360) + 360) % 360;
        const jumped = Math.abs(wrapped - compassOffset) > 180;
        compassOffset = wrapped;

        if (jumped) els.strip.style.transition = 'none';
        els.strip.style.transform = 'translate3d(' + (-(compassOffset + 360) * PPD) + 'px, 0, 0)';

        if (jumped) {
            void els.strip.offsetWidth; // aplica o salto sem animar
            els.strip.style.transition = '';
        }
    }

    /* ---------------------------------------------------- status */
    function setPill(kind, value, critical) {
        const item = els.pills[kind];
        if (!item) return;

        const rounded = Math.round(Math.max(0, Math.min(100, value)));
        width(item.bar, rounded);
        text(item.value, String(rounded));

        classOn(item.pill, 'is-low', rounded > 0 && rounded <= settings.lowThreshold);
        classOn(item.pill, 'is-critical', critical || rounded <= 0);
    }

    function updateStatus(status) {
        if (!status) return;

        setPill('health', status.health, status.health <= 15);
        setPill('armor', status.armor, false);
        setPill('hunger', status.hunger, status.hunger <= 0);
        setPill('thirst', status.thirst, status.thirst <= 0);
    }

    /* --------------------------------------------------- veiculo */
    function updateVehicle(vehicle) {
        if (!vehicle) {
            classOn(els.vehicle, 'is-on', false);
            return;
        }

        classOn(els.vehicle, 'is-on', true);
        text(els.speed, String(vehicle.speed));
        text(els.gear, vehicle.gear);
        width(els.fuelBar, vehicle.fuel);
        width(els.engineBar, vehicle.engine);
        classOn(els.engineBarRow, 'is-bad', vehicle.engine < 30);

        const max = settings.unit === 'mph'
            ? Math.max(20, Math.round(settings.maxSpeed / 1.60934))
            : settings.maxSpeed;
        const ratio = Math.max(0, Math.min(1, vehicle.speed / max));

        els.needle.style.transform = 'rotate(' + (ratio * 180 - 90).toFixed(1) + 'deg)';
        els.gaugeFill.style.strokeDashoffset = (GAUGE_C * (1 - ratio)).toFixed(1);

        const belted = !!vehicle.belt;
        classOn(els.belt, 'is-on', belted);
        classOn(els.belt, 'is-off', !belted);
        if (els.belt) els.belt.title = belted ? 'Cinto afivelado' : 'Cinto solto';
    }

    /* ------------------------------------------------------ voz */
    function updateVoice(voice) {
        if (!voice) return;

        els.voice.className = 'voice is-' + voice.index
            + (settings.voice ? '' : ' is-off')
            + (voice.talking ? ' is-talking' : '')
            + (voice.radio ? ' is-radio' : '');
    }

    /* -------------------------------------------------- bussola */
    function updateCompass(compass) {
        if (!compass) return;

        setBearing(compass.bearing);
        text(els.street, compass.street || '—');
        text(els.zone, compass.zone || '');
    }

    /* -------------------------------------------------- settings */
    function applySettings() {
        document.documentElement.style.setProperty('--accent', settings.accent);

        classOn(els.status, 'is-off', !settings.status);
        classOn(els.vehicle, 'is-off', !settings.vehicle);
        classOn(els.voice, 'is-off', !settings.voice);
        classOn(els.compass, 'is-off', !settings.compass);

        text(els.speedUnit, settings.unit === 'mph' ? 'mph' : 'km/h');

        syncMenu();
    }

    function mergeSettings(incoming) {
        if (!incoming) return;
        for (const key of ['status', 'vehicle', 'voice', 'compass', 'unit', 'accent', 'minimap', 'maxSpeed']) {
            if (incoming[key] !== undefined) settings[key] = incoming[key];
        }
        applySettings();
    }

    /* ------------------------------------------------------ menu */
    function post(endpoint, payload) {
        fetch('https://' + resource + '/' + endpoint, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(payload || {}),
        }).catch(function () { /* resource parado */ });
    }

    function buildSwatches() {
        els.swatches.innerHTML = '';
        presets.forEach(function (color) {
            const button = document.createElement('button');
            button.type = 'button';
            button.className = 'swatch';
            button.style.background = color;
            button.dataset.color = color;
            button.addEventListener('click', function () {
                settings.accent = color;
                applySettings();
                save();
            });
            els.swatches.appendChild(button);
        });
    }

    function syncMenu() {
        document.querySelectorAll('.switch[data-key]').forEach(function (input) {
            input.checked = !!settings[input.dataset.key];
        });

        document.querySelectorAll('.seg[data-key]').forEach(function (group) {
            const key = group.dataset.key;
            group.querySelectorAll('button').forEach(function (button) {
                button.classList.toggle('is-active', button.dataset.value === settings[key]);
            });
        });

        if (els.swatches.children.length === 0) buildSwatches();
        els.swatches.querySelectorAll('.swatch').forEach(function (button) {
            button.classList.toggle('is-active', button.dataset.color === settings.accent);
        });
    }

    function save() {
        post('saveSettings', { settings: settings });
    }

    function bindMenu() {
        document.querySelectorAll('.switch[data-key]').forEach(function (input) {
            input.addEventListener('change', function () {
                settings[input.dataset.key] = input.checked;
                applySettings();
                save();
            });
        });

        document.querySelectorAll('.seg[data-key]').forEach(function (group) {
            const key = group.dataset.key;
            group.querySelectorAll('button').forEach(function (button) {
                button.addEventListener('click', function () {
                    settings[key] = button.dataset.value;
                    applySettings();
                    save();
                });
            });
        });

        $('menu-close').addEventListener('click', function () {
            post('closeMenu');
        });

        $('menu-reset').addEventListener('click', function () {
            fetch('https://' + resource + '/resetSettings', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json; charset=UTF-8' },
                body: '{}',
            })
                .then(function (response) { return response.json(); })
                .then(function (data) { mergeSettings(data && data.settings); })
                .catch(function () { /* resource parado */ });
        });

        els.menu.addEventListener('mousedown', function (event) {
            if (event.target === els.menu) post('closeMenu');
        });

        document.addEventListener('keydown', function (event) {
            if (event.key === 'Escape' && !els.menu.hidden) post('closeMenu');
        });
    }

    function toggleMenu(open) {
        els.menu.hidden = !open;
        if (open) syncMenu();
    }

    /* -------------------------------------------------- mensagens */
    window.addEventListener('message', function (event) {
        const payload = event.data || {};

        switch (payload.action) {
            case 'hud': {
                const data = payload.data || {};
                classOn(els.hud, 'is-ready', true);
                classOn(els.hud, 'is-hidden', !!data.hidden);
                if (data.status) updateStatus(data.status);
                if (data.vehicle !== undefined) updateVehicle(data.vehicle);
                if (data.voice) updateVoice(data.voice);
                if (data.compass) updateCompass(data.compass);
                break;
            }

            case 'settings':
                if (Array.isArray(payload.presets) && payload.presets.length) {
                    presets = payload.presets;
                    buildSwatches();
                }
                if (typeof payload.lowThreshold === 'number') settings.lowThreshold = payload.lowThreshold;
                if (typeof payload.maxSpeed === 'number') settings.maxSpeed = payload.maxSpeed;
                mergeSettings(payload.settings);
                break;

            case 'menu':
                toggleMenu(!!payload.open);
                if (payload.settings) mergeSettings(payload.settings);
                break;

            case 'sound':
                if (window.srv1Audio) window.srv1Audio.play(payload.name, payload.volume);
                break;
        }
    });

    buildCompass();
    bindMenu();
    applySettings();

    fetch('https://' + resource + '/ready', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: '{}',
    })
        .then(function (response) { return response.json(); })
        .then(function (data) {
            if (Array.isArray(data.presets) && data.presets.length) {
                presets = data.presets;
                buildSwatches();
            }
            if (typeof data.lowThreshold === 'number') settings.lowThreshold = data.lowThreshold;
            if (typeof data.maxSpeed === 'number') settings.maxSpeed = data.maxSpeed;
            mergeSettings(data.settings);
        })
        .catch(function () { /* resource parado */ });
})();
