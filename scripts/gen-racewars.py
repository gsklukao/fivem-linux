#!/usr/bin/env python3
"""Gerador do mapa RaceWars + lista de carros permitidos.

Lê o XML do Map Editor (packages/racewars/Racewars/RaceWars.xml) e as bases
públicas do GTA V, e escreve:

  resources/local/srv1_racewars/config/props.lua     props do mapa
  resources/local/srv1_racewars/config/peds.lua      peds do mapa (com cenário)
  resources/local/srv1_racewars/config/vehicles.lua  veículos do mapa (car show)
  resources/local/srv1_racewars/config/venue.lua     centro/raio do evento
  resources/local/srv1_racewars/config/cars.lua      carros permitidos (muscle + potentes)
  resources/local/srv1_racewars/CARROS.md            tabela legível dos permitidos

Bases externas (baixadas em packages/gta-data/ e NÃO versionadas):
  ObjectList.ini          nomes de objetos -> hash (joaat)
  peds.json               nomes de peds -> hash
  vehicles.json           classe, nome de exibição, MaxSpeed, Acceleration...
  vehicleHandlings.json   Mass, InitialDriveForce, DriveBiasFront...

Uso:
  python3 scripts/gen-racewars.py            # usa o cache, baixa o que faltar
  python3 scripts/gen-racewars.py --refresh  # força baixar de novo
"""

from __future__ import annotations

import argparse
import json
import math
import os
import sys
import urllib.request
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PKG = os.path.join(ROOT, 'packages')
XML = os.path.join(PKG, 'racewars', 'Racewars', 'RaceWars.xml')
DATA = os.path.join(PKG, 'gta-data')

RAW = 'https://raw.githubusercontent.com/DurtyFree/gta-v-data-dumps/master/'

FILES = {
    'ObjectList.ini': RAW + 'ObjectList.ini',
    'peds.json': RAW + 'peds.json',
    'vehicles.json': RAW + 'vehicles.json',
    'vehicleHandlings.json': RAW + 'vehicleHandlings.json',
}

# Potência estimada: hp = InitialDriveForce * Mass * K.
# K calibrado por mínimos quadrados contra a tabela manual da oficina
# (12 carros, erro médio ~±15%). É estimativa para orientar o jogador.
HP_K = 0.67

# Carros que NÃO entram na homologação (armados/blindados/arena/foguete):
# não fazem sentido numa arrancada justa.
MUSCLE_BLOCK = {
    'dukes2',        # Duke O'Death (blindado)
    'ruiner2',       # Ruiner 2000 (mísseis)
    'ruiner3',       # Ruiner 2000 (variante)
    'tampa3',        # Weaponized Tampa
    'imperator', 'imperator2', 'imperator3',   # Arena War (armado)
    'dominator4', 'dominator5', 'dominator6',  # Arena War
    'impaler2', 'impaler3', 'impaler4',        # Arena War
    'slamvan4', 'slamvan5', 'slamvan6',        # Arena War
    'deathbike', 'deathbike2', 'deathbike3',
    'bruiser', 'bruiser2', 'bruiser3',
    'brutus', 'brutus2', 'brutus3',
    'cerberus', 'cerberus2', 'cerberus3',
    'scarab', 'scarab2', 'scarab3',
    'monster', 'monster2', 'monster3', 'monster4', 'monster5',
    'voltic2',        # Coil Rocket Voltic (foguete)
}

# Ações do Map Editor -> cenário do GTA. Ação desconhecida vira '' (ped parado).
SCENARIOS = {
    'Party': 'WORLD_HUMAN_PARTYING',
    'Smoke': 'WORLD_HUMAN_SMOKING',
    'Smoke 2': 'WORLD_HUMAN_SMOKING_POT',
    'Drink Coffee': 'WORLD_HUMAN_AA_COFFEE',
    'Drinking': 'WORLD_HUMAN_DRINKING',
    'Filming': 'WORLD_HUMAN_MOBILE_FILM_SHOCKING',
    'Paparazzi': 'WORLD_HUMAN_PAPARAZZI',
    'Clipboard': 'WORLD_HUMAN_CLIPBOARD',
    'Tourist': 'WORLD_HUMAN_TOURIST_MAP',
    'Mechanic': 'WORLD_HUMAN_WELDING',
    'Welding': 'WORLD_HUMAN_WELDING',
}

# "Potentes": super/sports com velocidade de fábrica >= este valor (m/s).
# 52 m/s ≈ 187 km/h.
POWERFUL_VMAX = 52.0


def joaat(text: str) -> int:
    h = 0
    for ch in text.lower():
        h = (h + ord(ch)) & 0xFFFFFFFF
        h = (h + (h << 10)) & 0xFFFFFFFF
        h ^= h >> 6
    h = (h + (h << 3)) & 0xFFFFFFFF
    h ^= h >> 11
    h = (h + (h << 15)) & 0xFFFFFFFF
    return h


def download(refresh: bool) -> None:
    os.makedirs(DATA, exist_ok=True)
    for name, url in FILES.items():
        path = os.path.join(DATA, name)
        if refresh or not os.path.exists(path) or os.path.getsize(path) == 0:
            print(f'baixando {name}...')
            urllib.request.urlretrieve(url, path)


def drive_of(bias: float | None) -> str:
    if bias is None:
        return 'RWD'
    if bias >= 0.65:
        return 'FWD'
    if bias >= 0.35:
        return 'AWD'
    return 'RWD'


def car_class(hp: int) -> str:
    # Regra do projeto: acima de 350 hp corre na Pro; o resto na Street.
    return 'pro' if hp > 350 else 'street'


def label_of(veh: dict) -> str:
    brand = (veh.get('ManufacturerDisplayName') or {}).get('English') or ''
    model = (veh.get('DisplayName') or {}).get('English') or veh['Name']
    return f'{brand} {model}'.strip()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument('--refresh', action='store_true')
    args = ap.parse_args()

    if not os.path.exists(XML):
        print(f'XML nao encontrado: {XML}', file=sys.stderr)
        print('baixe o .rar do gta5-mods em packages/racewars e extraia.', file=sys.stderr)
        return 1

    download(args.refresh)

    names = [l.strip() for l in open(os.path.join(DATA, 'ObjectList.ini'), encoding='utf8') if l.strip()]
    hash_to_name = {joaat(n): n for n in names}

    vehicles = {v['Name']: v for v in json.load(open(os.path.join(DATA, 'vehicles.json'), encoding='utf8'))}
    vehicles_by_hash = {(v.get('Hash') or 0) & 0xFFFFFFFF: v for v in vehicles.values()}
    ped_names = {}
    for p in json.load(open(os.path.join(DATA, 'peds.json'), encoding='utf8')):
        ped_names[(p.get('Hash') or 0) & 0xFFFFFFFF] = p['Name']

    handlings = {}
    for h in json.load(open(os.path.join(DATA, 'vehicleHandlings.json'), encoding='utf8')):
        for m in h.get('VehicleModels') or []:
            handlings[m.lower()] = h

    # ------------------------------------------------------------- objetos
    root = ET.parse(XML).getroot()
    buckets = {'Prop': [], 'Ped': [], 'Vehicle': []}
    unknown = set()

    for obj in root.find('Objects'):
        typ = obj.findtext('Type')
        if typ not in buckets:
            continue

        pos = obj.find('Position')
        quat = obj.find('Quaternion')
        rot = obj.find('Rotation')
        if pos is None or quat is None:
            continue

        x = float(pos.findtext('X'))
        y = float(pos.findtext('Y'))
        z = float(pos.findtext('Z'))
        qx = float(quat.findtext('X'))
        qy = float(quat.findtext('Y'))
        qz = float(quat.findtext('Z'))
        qw = float(quat.findtext('W'))
        heading = float(rot.findtext('Z')) if rot is not None else 0.0
        raw_hash = int(obj.findtext('Hash')) & 0xFFFFFFFF

        if typ == 'Prop':
            model = hash_to_name.get(raw_hash)
            if not model:
                unknown.add(raw_hash)
                model = f'hash_{raw_hash}'
            buckets['Prop'].append((model, x, y, z, qx, qy, qz, qw))
        elif typ == 'Ped':
            model = ped_names.get(raw_hash) or f'ped_{raw_hash}'
            action = obj.findtext('Action') or ''
            buckets['Ped'].append((model, x, y, z, heading, SCENARIOS.get(action, '')))
        else:
            veh = vehicles_by_hash.get(raw_hash)
            model = veh['Name'] if veh else f'veh_{raw_hash}'
            buckets['Vehicle'].append((model, x, y, z, heading, qx, qy, qz, qw))

    props = buckets['Prop']
    peds = buckets['Ped']
    cars_on_map = buckets['Vehicle']

    if not props:
        print('nenhum prop no XML', file=sys.stderr)
        return 1

    xs = [p[1] for p in props]
    ys = [p[2] for p in props]
    zs = [p[3] for p in props]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    cz = sorted(zs)[len(zs) // 2]

    # Raio que cobre TODO o mapa (props + peds + veiculos), nao so os props.
    all_x = [o[1] for typ in buckets for o in buckets[typ]]
    all_y = [o[2] for typ in buckets for o in buckets[typ]]
    max_dist = max(math.hypot(x - cx, y - cy) for x, y in zip(all_x, all_y))
    stream_radius = max(300.0, math.ceil(max_dist / 25.0) * 25.0)
    unload_radius = stream_radius + 60.0

    out_props = os.path.join(ROOT, 'resources/local/srv1_racewars/config/props.lua')
    os.makedirs(os.path.dirname(out_props), exist_ok=True)

    with open(out_props, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-racewars.py — nao editar a mao.\n')
        fh.write('-- Fonte: Ultimate RACEWARS [ALPHA] por pantyshot (gta5-mods.com),\n')
        fh.write('-- convertido do XML do Map Editor. Rotacao em quaternion (x,y,z,w).\n')
        fh.write('--\n')
        fh.write('-- props = { modelo, x, y, z, qx, qy, qz, qw }\n\n')
        fh.write('Racewars = Racewars or {}\n\n')
        fh.write('Racewars.props = {\n')
        for p in props:
            fh.write("    { '%s', %.3f, %.3f, %.3f, %.4f, %.4f, %.4f, %.4f },\n" % p)
        fh.write('}\n\n')
        fh.write('Racewars.count = %d\n' % len(props))
        fh.write('Racewars.models = %d\n' % len({p[0] for p in props}))

    out_peds = os.path.join(ROOT, 'resources/local/srv1_racewars/config/peds.lua')
    with open(out_peds, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-racewars.py — nao editar a mao.\n')
        fh.write('-- Peds do Map Editor. scenario vazio = ped parado (sem tarefa).\n')
        fh.write('--\n')
        fh.write('-- peds = { modelo, x, y, z, heading, scenario }\n\n')
        fh.write('Racewars = Racewars or {}\n\n')
        fh.write('Racewars.peds = {\n')
        for p in peds:
            fh.write("    { '%s', %.3f, %.3f, %.3f, %.2f, '%s' },\n" % p)
        fh.write('}\n\n')
        fh.write('Racewars.pedCount = %d\n' % len(peds))
        fh.write('Racewars.pedModels = %d\n' % len({p[0] for p in peds}))

    out_vehicles = os.path.join(ROOT, 'resources/local/srv1_racewars/config/vehicles.lua')
    with open(out_vehicles, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-racewars.py — nao editar a mao.\n')
        fh.write('-- Carros estaticos do car show. heading + quaternion (pitch/roll).\n')
        fh.write('--\n')
        fh.write('-- vehicles = { modelo, x, y, z, heading, qx, qy, qz, qw }\n\n')
        fh.write('Racewars = Racewars or {}\n\n')
        fh.write('Racewars.vehicles = {\n')
        for v in cars_on_map:
            fh.write("    { '%s', %.3f, %.3f, %.3f, %.2f, %.4f, %.4f, %.4f, %.4f },\n" % v)
        fh.write('}\n\n')
        fh.write('Racewars.vehicleCount = %d\n' % len(cars_on_map))

    out_venue = os.path.join(ROOT, 'resources/local/srv1_racewars/config/venue.lua')
    with open(out_venue, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-racewars.py — nao editar a mao.\n')
        fh.write('-- Centro do evento (bbox dos props) e raio que cobre todo o mapa.\n\n')
        fh.write('Racewars = Racewars or {}\n\n')
        fh.write('Racewars.venue = {\n')
        fh.write("    label = 'RaceWars — LSIA',\n")
        fh.write('    center = vec3(%.2f, %.2f, %.2f),\n' % (cx, cy, cz))
        fh.write('    heading = 0.0,\n')
        fh.write('    bounds = { minX = %.1f, maxX = %.1f, minY = %.1f, maxY = %.1f },\n'
                 % (min(all_x), max(all_x), min(all_y), max(all_y)))
        fh.write('    streamRadius = %.1f,   -- props/peds/carros nascem a esta distancia\n' % stream_radius)
        fh.write('    unloadRadius = %.1f,   -- e sao apagados acima disto (histerese)\n' % unload_radius)
        fh.write('    spawnBudget = 25,       -- entidades criadas por tick (evita hitch)\n')
        fh.write('}\n')

    # ------------------------------------------------------------- carros
    def stats(name: str):
        h = handlings.get(name.lower()) or {}
        mass = h.get('Mass') or 0
        force = h.get('InitialDriveForce') or 0
        hp = int(round(force * mass * HP_K / 5.0) * 5)
        return {
            'mass': int(mass),
            'vmax': h.get('InitialDriveMaxFlatVel') or 0,
            'bias': h.get('DriveBiasFront'),
            'hp': hp,
        }

    allowed = []
    seen = set()

    for veh in vehicles.values():
        if veh.get('Type') != 'CAR':
            continue
        name = veh['Name'].lower()
        cls = veh.get('Class')
        st = stats(name)

        # Blindado/armado nao corre: bloqueia lista manual + qualquer Weapons.
        weaponized = name in MUSCLE_BLOCK or bool(veh.get('Weapons'))
        muscle = cls == 'MUSCLE' and not weaponized
        powerful = cls in ('SUPER', 'SPORTS') and st['vmax'] >= POWERFUL_VMAX and not weaponized

        if not (muscle or powerful) or name in seen:
            continue
        seen.add(name)
        allowed.append({
            'model': name,
            'label': label_of(veh),
            'hp': st['hp'],
            'mass': st['mass'],
            'drive': drive_of(st['bias']),
            'class': car_class(st['hp']),
            'group': 'muscle' if muscle else 'potente',
            'vmax': st['vmax'],
        })

    allowed.sort(key=lambda c: (c['group'], -c['hp']))

    out_cars = os.path.join(ROOT, 'resources/local/srv1_racewars/config/cars.lua')
    with open(out_cars, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-racewars.py — nao editar a mao.\n')
        fh.write('-- Carros homologados para a arrancada: todos os muscle (menos os\n')
        fh.write('-- armados/blindados) + super/sports com velocidade de fabrica >= %.0f m/s.\n' % POWERFUL_VMAX)
        fh.write('--\n')
        fh.write('-- hp  = estimativa (InitialDriveForce * Mass * %.2f, arredondada)\n' % HP_K)
        fh.write('-- mass = Mass do handling (kg) · drive = DriveBiasFront · class = street/pro\n\n')
        fh.write('Cars = {\n')
        for c in allowed:
            fh.write("    %s = { label = '%s', power = %d, weight = %d, drive = '%s', class = '%s', group = '%s' },\n"
                     % (c['model'], c['label'].replace("'", ''), c['hp'], c['mass'], c['drive'], c['class'], c['group']))
        fh.write('}\n\n')
        fh.write('Cars.count = %d\n' % len(allowed))
        fh.write('Cars.muscle = %d\n' % sum(1 for c in allowed if c['group'] == 'muscle'))
        fh.write('Cars.powerful = %d\n' % sum(1 for c in allowed if c['group'] == 'potente'))

    out_md = os.path.join(ROOT, 'resources/local/srv1_racewars/CARROS.md')
    with open(out_md, 'w', encoding='utf8') as fh:
        fh.write('# Carros permitidos — RaceWars\n\n')
        fh.write('> GERADO por `scripts/gen-racewars.py`. Nao editar a mao.\n\n')
        fh.write('**%d carros**: %d muscle + %d potentes (super/sports com '
                 '`InitialDriveMaxFlatVel >= %.0f m/s`).\n\n'
                 % (len(allowed), sum(1 for c in allowed if c['group'] == 'muscle'),
                    sum(1 for c in allowed if c['group'] == 'potente'), POWERFUL_VMAX))
        fh.write('Fora da lista: armados/blindados/Arena War e qualquer carro com `Weapons`.\n\n')
        fh.write('| Modelo | Nome | Grupo | Classe | HP (est.) | Peso (kg) | Tração |\n')
        fh.write('|---|---|---|---|---:|---:|---|\n')
        for c in allowed:
            fh.write('| `%s` | %s | %s | %s | %d | %d | %s |\n'
                     % (c['model'], c['label'].replace('|', '/'), c['group'], c['class'],
                        c['hp'], c['mass'], c['drive']))

    print('props: %d (%d modelos, %d sem nome)' % (len(props), len({p[0] for p in props}), len(unknown)))
    print('peds: %d (%d modelos)' % (len(peds), len({p[0] for p in peds})))
    print('veiculos do mapa: %d' % len(cars_on_map))
    print('venue: centro %.1f, %.1f, %.1f · raio %.0f' % (cx, cy, cz, stream_radius))
    print('carros: %d (muscle %d, potentes %d)' % (len(allowed), sum(1 for c in allowed if c['group'] == 'muscle'),
                                                   sum(1 for c in allowed if c['group'] == 'potente')))
    print('escrito:', out_props)
    print('escrito:', out_peds)
    print('escrito:', out_vehicles)
    print('escrito:', out_venue)
    print('escrito:', out_cars)
    print('escrito:', out_md)
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
