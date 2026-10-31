#!/usr/bin/env bash
# f0-inbound-test.sh — teste TEMPORARIO de entrada WAN na 30120 (TCP)
#
# O que faz:
#   1. sobe um servidor HTTP estatico em 0.0.0.0:30120 (so um arquivo de teste)
#   2. adiciona UMA regra temporaria no nftables (runtime, nao edita o arquivo)
#   3. testa de nos externos via check-host.net
#   4. remove a regra e derruba o servidor no final (trap)
#
# Uso: bash scripts/f0-inbound-test.sh
# Saida: docs/_lab/f0-inbound-<timestamp>.txt

set -uo pipefail
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAB="$ROOT/docs/_lab"
mkdir -p "$LAB"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$LAB/f0-inbound-$STAMP.txt"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/f0in.XXXXXX")"
PORT=30120
HANDLE=""
HTTP_PID=""

cleanup() {
    if [ -n "$HANDLE" ]; then
        nft delete rule inet filter input handle "$HANDLE" 2>/dev/null \
            && echo "[cleanup] regra nft removida (handle $HANDLE)" \
            || echo "[cleanup] AVISO: falha ao remover regra handle $HANDLE"
    fi
    if [ -n "$HTTP_PID" ]; then
        kill "$HTTP_PID" 2>/dev/null || true
        wait "$HTTP_PID" 2>/dev/null || true
        echo "[cleanup] servidor HTTP parado"
    fi
    rm -rf "$TMP"
}
trap cleanup EXIT

exec > >(tee "$OUT") 2>&1

echo "===== F0 INBOUND TEST — $(date -Is) ====="
echo "porta=$PORT"
echo "tmp=$TMP"

PUBIP="$(curl -sS -m 10 https://api.ipify.org || true)"
echo "public_ip=$PUBIP"
if [ -z "$PUBIP" ]; then
    echo "[erro] nao consegui descobrir o IP publico"
    exit 1
fi

# 1. arquivo e servidor HTTP
TOKEN="f0-$(date +%s)-$RANDOM"
printf 'ok %s\n' "$TOKEN" > "$TMP/f0.txt"
python3 -m http.server "$PORT" --bind 0.0.0.0 --directory "$TMP" > "$TMP/http.log" 2>&1 &
HTTP_PID=$!
sleep 1

if ! kill -0 "$HTTP_PID" 2>/dev/null; then
    echo "[erro] servidor HTTP nao subiu; log:"
    cat "$TMP/http.log"
    exit 1
fi
echo "[ok] servidor HTTP pid=$HTTP_PID"

if ! curl -fsS -m 3 "http://127.0.0.1:$PORT/f0.txt" >/dev/null; then
    echo "[erro] servidor HTTP nao respondeu localmente"
    exit 1
fi
echo "[ok] resposta local"

# 2. regra temporaria no nftables (runtime)
nft add rule inet filter input iifname "wan0" tcp dport "$PORT" accept comment "f0-inbound-test" 2>"$TMP/nft.err"
if [ $? -ne 0 ]; then
    echo "[erro] falha ao adicionar regra nft:"
    cat "$TMP/nft.err"
    exit 1
fi
HANDLE="$(nft -a list chain inet filter input | awk '/f0-inbound-test/ {print $NF; exit}')"
echo "[ok] regra nft adicionada (handle=${HANDLE:-?})"

# 3. teste externo via check-host.net
echo
echo "--- check-host.net (TCP $PUBIP:$PORT) ---"
REQ="$(curl -sS -m 20 -H 'Accept: application/json' \
    "https://check-host.net/check-tcp?host=${PUBIP}:${PORT}&max_nodes=4" || true)"
echo "request: $REQ"
RID="$(printf '%s' "$REQ" | jq -r '.request_id // empty' 2>/dev/null || true)"
if [ -z "$RID" ]; then
    echo "[aviso] check-host nao retornou request_id; teste manual necessario"
else
    sleep 15
    RES="$(curl -sS -m 20 -H 'Accept: application/json' \
        "https://check-host.net/check-result/${RID}" || true)"
    echo "resultado bruto:"
    printf '%s\n' "$RES" | jq . 2>/dev/null || printf '%s\n' "$RES"
    echo
    echo "resumo:"
    printf '%s' "$RES" | jq -r '
      to_entries[] |
      if (.value[0] != null) and (.value[0].time != null)
      then "OK   \(.key)  \(.value[0].time)s"
      else "FAIL \(.key)  \(.value|tostring)" end
    ' 2>/dev/null || echo "(nao foi possivel resumir)"
fi

echo
echo "--- teste manual (recomendado) ---"
echo "No celular com 4G/5G (Wi-Fi desligado), abra:"
echo "  http://${PUBIP}:${PORT}/f0.txt"
echo "Se aparecer 'ok ${TOKEN}', a entrada WAN esta liberada."
echo
echo "[info] a regra sera removida automaticamente ao final deste script."
echo "===== FIM — $(date -Is) ====="
