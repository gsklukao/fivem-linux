#!/usr/bin/env bash
# fase-check.sh — gate de fase do servidor FiveM.
#
# Uso:
#   scripts/fase-check.sh          # checa o estado atual (read-only)
#   scripts/fase-check.sh f4c      # mesma coisa, com o nome da fase no titulo
#
# Saida: blocos SERVIDOR / BOOT / SELFTEST / BANCO / GIT e um veredito.
# Codigo de saida: 0 = pode ir para o teste do jogador; 1 = tem bloqueio.
#
# Nao altera nada: so le systemd, journal, banco e git.

set -uo pipefail

FASE="${1:-atual}"
PROBLEMAS=0
AVISOS=0

titulo() { printf '\n== %s\n' "$1"; }
ok()     { printf '  [ok]    %s\n' "$1"; }
falha()  { printf '  [FALHA] %s\n' "$1"; PROBLEMAS=$((PROBLEMAS + 1)); }
aviso()  { printf '  [aviso] %s\n' "$1"; AVISOS=$((AVISOS + 1)); }

printf 'gate da fase: %s\n' "$FASE"

# ------------------------------------------------------------------ servidor
titulo 'SERVIDOR'

if systemctl is-active --quiet fivem; then
    ok 'servico fivem ativo'
else
    falha 'servico fivem parado'
fi

INICIO="$(systemctl show fivem -p ActiveEnterTimestamp --value)"
ONLINE="$(journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
    | grep -c 'Started resource' || true)"
printf '  resources iniciados no boot atual: %s\n' "$ONLINE"
printf '  uptime: %s\n' "$(systemctl show fivem -p ActiveEnterTimestamp --value)"
printf '  porta 30120: %s\n' "$(ss -lntu 2>/dev/null | grep -c ':30120')"

# ---------------------------------------------------------------------- boot
titulo 'BOOT (desde o ultimo start)'

ERROS="$(journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
    | grep -viE 'Server list query' \
    | grep -icE 'SCRIPT ERROR|Access denied' || true)"

if [ "${ERROS:-0}" -eq 0 ]; then
    ok 'nenhum SCRIPT ERROR / Access denied'
else
    falha "$ERROS linha(s) de SCRIPT ERROR / Access denied"
    journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
        | grep -viE 'Server list query' \
        | grep -iE 'SCRIPT ERROR|Access denied' | tail -5 | sed 's/^/          /'
fi

AVISOS_BOOT="$(journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
    | grep -viE 'Server list query' \
    | grep -icE 'Unable to determine|warning' || true)"
[ "${AVISOS_BOOT:-0}" -eq 0 ] || aviso "$AVISOS_BOOT aviso(s) no boot (ver fivem boot)"

ITENS="$(journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
    | grep -o 'Inventory has loaded [0-9]* items' | tail -1)"
[ -n "$ITENS" ] && printf '  %s\n' "$ITENS"

# ------------------------------------------------------------------ selftest
titulo 'SELFTEST (gate automatico do servidor)'

ST="$(journalctl -u fivem --since "$INICIO" --no-pager 2>/dev/null \
    | grep -o '\[SELFTEST\].*' | tail -40)"

if [ -z "$ST" ]; then
    falha 'selftest nao rodou (srv1_selftest fora do server.cfg?)'
else
    echo "$ST" | grep -E 'FALHA|resumo' | sed 's/^/  /'
    if echo "$ST" | grep -q 'FALHA'; then
        falha 'selftest com item(ns) em FALHA'
    else
        ok 'selftest sem falhas'
    fi
fi

# --------------------------------------------------------------------- banco
titulo 'BANCO (qbox)'

if mariadb qbox -e 'SELECT 1' >/dev/null 2>&1; then
    ok 'conexao mariadb'
    printf '  personagens: %s\n' "$(mariadb -N -B qbox -e 'SELECT COUNT(*) FROM players' 2>/dev/null)"
    printf '  veiculos:    %s\n' "$(mariadb -N -B qbox -e 'SELECT COUNT(*) FROM player_vehicles' 2>/dev/null)"
    printf '  skins:       %s\n' "$(mariadb -N -B qbox -e 'SELECT COUNT(*) FROM playerskins' 2>/dev/null)"
else
    falha 'mariadb qbox inacessivel'
fi

# ------------------------------------------------------- resources locais
titulo 'RESOURCES LOCAIS (repo x servidor)'

for d in $HOME/FIVEM/resources/local/*/; do
    [ -d "$d" ] || continue
    nome="$(basename "$d")"
    destino="/opt/fivem/server-data/resources/[local]/$nome"
    if [ ! -d "$destino" ]; then
        falha "$nome existe no repo mas nao no servidor (rode scripts/install-local.sh)"
    elif diff -rq "$d" "$destino" >/dev/null 2>&1; then
        ok "$nome sincronizado"
    else
        aviso "$nome com drift entre repo e servidor (rode scripts/install-local.sh)"
    fi
done

# ----------------------------------------------------------------------- git
titulo 'GIT (versionamento)'

cd $HOME/FIVEM || exit 1
if git rev-parse --git-dir >/dev/null 2>&1; then
    printf '  ultimo commit: %s\n' "$(git log --oneline -1)"
    SUJO="$(git status --short | wc -l)"
    if [ "$SUJO" -eq 0 ]; then
        ok 'arvore limpa (tudo commitado)'
    else
        aviso "$SUJO arquivo(s) sem commit"
        git status --short | head -10 | sed 's/^/          /'
    fi
else
    falha '$HOME/FIVEM nao e repositorio git'
fi

# ------------------------------------------------------------------ veredito
printf '\n== VEREDITO\n'
if [ "$PROBLEMAS" -eq 0 ]; then
    printf '  servidor pronto para o TESTE DO JOGADOR (%s falha(s), %s aviso(s))\n' \
        "$PROBLEMAS" "$AVISOS"
    exit 0
fi

printf '  BLOQUEADO: %s falha(s), %s aviso(s) — corrigir antes de chamar o jogador\n' \
    "$PROBLEMAS" "$AVISOS"
exit 1
