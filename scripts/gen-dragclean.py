#!/usr/bin/env python3
"""Gera os configs do Drag Clean (Menyoo XML) para o servidor.

Fonte: packages/paleto-drag/Drag_Peds-Vehicle.xml (Menyoo) + ymap
Drag_Clean_v1.0.ymap. O ymap é streamado; aqui só peds e veículos.

Saídas:
  resources/local/srv1_arrancada/config/dragclean_npcs.lua
  resources/local/srv1_dragclean/config/vehicles.lua
"""
from __future__ import annotations

import json
import os
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
XML = os.path.join(ROOT, 'packages/paleto-drag/Drag_Peds-Vehicle.xml')
DATA = os.path.join(ROOT, 'packages/gta-data')
PEDS_OUT = os.path.join(ROOT, 'resources/local/srv1_arrancada/config/dragclean_npcs.lua')
VEH_OUT = os.path.join(ROOT, 'resources/local/srv1_dragclean/config/vehicles.lua')


def num(parent, key, default=0.0):
    node = parent.find(key) if parent is not None else None
    try:
        return float(node.text)
    except (AttributeError, TypeError, ValueError):
        return default


def clean(value):
    return str(value or '').replace('\\', '').replace("'", '').replace('\n', ' ').strip()


def main():
    peds = json.load(open(os.path.join(DATA, 'peds.json'), encoding='utf8'))
    vehicles = json.load(open(os.path.join(DATA, 'vehicles.json'), encoding='utf8'))
    ped_by_hash = {(p.get('Hash') or 0) & 0xFFFFFFFF: p['Name'] for p in peds}
    veh_by_hash = {(v.get('Hash') or 0) & 0xFFFFFFFF: v['Name'] for v in vehicles}

    root = ET.parse(XML).getroot()
    out_peds = []
    out_vehicles = []
    unknown = {'peds': set(), 'vehicles': set()}

    for placement in root.findall('Placement'):
        kind = placement.findtext('Type')
        if kind not in ('1', '2'):
            continue
        try:
            raw_hash = int(placement.findtext('ModelHash'), 16) & 0xFFFFFFFF
        except (TypeError, ValueError):
            continue

        pos = placement.find('PositionRotation')
        if pos is None:
            continue
        x, y, z = num(pos, 'X'), num(pos, 'Y'), num(pos, 'Z')
        heading = num(pos, 'Yaw') % 360.0

        if kind == '1':
            model = ped_by_hash.get(raw_hash)
            if not model:
                unknown['peds'].add(raw_hash)
                continue
            scenario = clean(placement.findtext('PedProperties/ScenarioName'))
            out_peds.append((model, clean(placement.findtext('HashName')) or 'Torcida', x, y, z, heading, scenario))
        else:
            model = veh_by_hash.get(raw_hash)
            if not model:
                unknown['vehicles'].add(raw_hash)
                continue
            out_vehicles.append((model, x, y, z, heading))

    os.makedirs(os.path.dirname(PEDS_OUT), exist_ok=True)
    os.makedirs(os.path.dirname(VEH_OUT), exist_ok=True)

    with open(PEDS_OUT, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-dragclean.py — nao editar a mao.\n')
        fh.write('-- Peds do Drag Clean (Menyoo) na base de NPCs da arrancada.\n\n')
        fh.write('local dragcleanPeds = {\n')
        for i, (model, label, x, y, z, heading, scenario) in enumerate(out_peds, 1):
            fh.write("  { id = 'dragclean_ped_%03d', model = '%s', label = '%s', role = 'crowd', "
                     "x = %.3f, y = %.3f, z = %.3f, heading = %.2f, scenario = '%s' },\n"
                     % (i, model, label, x, y, z, heading, scenario))
        fh.write('}\n\n')
        fh.write('for _, npc in ipairs(dragcleanPeds) do\n')
        fh.write('  Arrancada.npcs[#Arrancada.npcs + 1] = npc\n')
        fh.write('end\n')

    with open(VEH_OUT, 'w', encoding='utf8') as fh:
        fh.write('-- GERADO por scripts/gen-dragclean.py — nao editar a mao.\n')
        fh.write('-- Carros do show do Drag Clean (Menyoo), spawn local.\n\n')
        fh.write('DragClean = DragClean or {}\n\n')
        fh.write('DragClean.vehicles = {\n')
        for model, x, y, z, heading in out_vehicles:
            fh.write("  { '%s', %.3f, %.3f, %.3f, %.2f },\n" % (model, x, y, z, heading))
        fh.write('}\n\n')
        fh.write('DragClean.count = %d\n' % len(out_vehicles))

    print('peds: %d | veiculos: %d | desconhecidos: %s' % (
        len(out_peds), len(out_vehicles),
        {k: len(v) for k, v in unknown.items()},
    ))
    print('escrito:', PEDS_OUT)
    print('escrito:', VEH_OUT)


if __name__ == '__main__':
    main()
