#!/usr/bin/env bash
# install-local.sh — instala os resources locais versionados neste repo.
#
# Fonte da verdade: $HOME/FIVEM/resources/local/<resource>/
# Destino:         /opt/fivem/server-data/resources/[local]/<resource>/
#
# Uso:
#   scripts/install-local.sh            # instala todos
#   scripts/install-local.sh srv1_selftest
#
# Depois de instalar, reinicie o servidor para o resource subir:
#   fivem restart -y

set -euo pipefail

SRC="$HOME/FIVEM/resources/local"
DEST="/opt/fivem/server-data/resources/[local]"

[ -d "$SRC" ] || { echo "sem $SRC" >&2; exit 1; }
install -d -o fivem -g fivemadm -m 750 "$DEST"

alvos=("$@")
if [ "${#alvos[@]}" -eq 0 ]; then
    mapfile -t alvos < <(find "$SRC" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
fi

for nome in "${alvos[@]}"; do
    if [ ! -d "$SRC/$nome" ]; then
        echo "resource nao encontrado no repo: $nome" >&2
        exit 1
    fi

    # Preserva o estado de runtime (data/*.json: NPCs, pontos, calibracao,
    # locais de interacao). Sem isso o rm -rf apaga o que o staff criou no jogo.
    preservar=""
    if [ -d "${DEST:?}/$nome/data" ]; then
        preservar="$(mktemp -d)"
        cp -a "$DEST/$nome/data/." "$preservar/" 2>/dev/null || true
    fi

    rm -rf "${DEST:?}/$nome"
    cp -a "$SRC/$nome" "$DEST/$nome"

    if [ -n "$preservar" ]; then
        install -d "$DEST/$nome/data"
        cp -an "$preservar/." "$DEST/$nome/data/" 2>/dev/null || true
        rm -rf "$preservar"
    fi

    chown -R fivem:fivemadm "$DEST/$nome"
    echo "instalado: $nome -> $DEST/$nome"
done

echo
echo "lembrete: fivem restart -y  (para os resources subirem)"
