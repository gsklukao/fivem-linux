#!/usr/bin/env bash
# f0-baseline.sh — coleta SOMENTE LEITURA do estado do host (Fase F0)
#
# Uso:   bash scripts/f0-baseline.sh
# Saida: docs/_lab/f0-baseline-<timestamp>.txt
#
# Nao instala, nao altera firewall, nao abre porta. Apenas le e mede.
# Pode ser rodado de novo a qualquer momento (idempotente).

set -uo pipefail
export LC_ALL=C

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LAB="$ROOT/docs/_lab"
mkdir -p "$LAB"
STAMP="$(date +%Y%m%d-%H%M%S)"
OUT="$LAB/f0-baseline-$STAMP.txt"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/f0.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

section() { printf '\n\n===== %s =====\n' "$*"; }
run()     { section "$*"; "$@" 2>&1 || printf '[exit=%s]\n' "$?"; }
shcmd()   { section "$*"; bash -c "$*" 2>&1 || printf '[exit=%s]\n' "$?"; }

pkgcheck() {
    section "pacotes relevantes (dpkg)"
    local p
    for p in xz-utils git curl jq restic mariadb-server fail2ban \
             unattended-upgrades tmux screen htop iotop sysstat lsof \
             tcpdump mtr-tiny netcat-openbsd rsync; do
        if dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q 'install ok installed'; then
            printf '%-24s %s\n' "$p" "$(dpkg-query -W -f='${Version}' "$p" 2>/dev/null)"
        else
            printf '%-24s NOT INSTALLED\n' "$p"
        fi
    done
}

sysctlcheck() {
    section "sysctl (rede, conntrack, memoria)"
    local k
    for k in \
        net.netfilter.nf_conntrack_count \
        net.netfilter.nf_conntrack_max \
        net.netfilter.nf_conntrack_tcp_timeout_established \
        net.netfilter.nf_conntrack_udp_timeout \
        net.netfilter.nf_conntrack_udp_timeout_stream \
        net.core.somaxconn \
        net.core.netdev_max_backlog \
        net.core.rmem_max \
        net.core.wmem_max \
        net.ipv4.ip_local_port_range \
        net.ipv4.tcp_congestion_control \
        net.core.default_qdisc \
        net.ipv4.tcp_syncookies \
        net.ipv4.conf.all.rp_filter \
        kernel.yama.ptrace_scope \
        fs.file-max \
        vm.swappiness; do
        printf '%-48s = ' "$k"
        sysctl -n "$k" 2>/dev/null || echo '?'
    done
}

speedtest() {
    section "speedtest Cloudflare (download 50 MB / upload 20 MB)"
    local f="$TMP/upload.bin"
    dd if=/dev/zero of="$f" bs=1M count=20 status=none
    printf 'download: '
    curl -sS -L -o /dev/null \
        -w 'bytes=%{size_download} speed_Bps=%{speed_download} time_s=%{time_total}\n' \
        --max-time 60 'https://speed.cloudflare.com/__down?bytes=50000000' \
        || echo '[download falhou]'
    printf 'upload:   '
    curl -sS -L -o /dev/null \
        -w 'bytes=%{size_upload} speed_Bps=%{speed_upload} time_s=%{time_total}\n' \
        --max-time 90 -X POST --data-binary "@$f" 'https://speed.cloudflare.com/__up' \
        || echo '[upload falhou]'
}

{
    section "F0 BASELINE — $(date -Is)"
    printf 'script=%s\n' "$0"
    printf 'root=%s\n' "$ROOT"
    printf 'out=%s\n' "$OUT"

    # ---------- sistema ----------
    run hostname
    run uname -a
    run cat /etc/os-release
    run hostnamectl
    run timedatectl
    run nproc
    run lscpu
    shcmd "grep -m1 '^flags' /proc/cpuinfo | tr ' ' '\n' | grep -E '^(sse4_2|avx|avx2|aes|vmx)$' | sort | tr '\n' ' '; echo"
    run uptime
    run cat /proc/loadavg
    run free -h
    run swapon --show
    run df -hT
    run df -i
    run lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT,MODEL
    shcmd 'dmidecode -t system -t baseboard 2>/dev/null | grep -E "Manufacturer|Product Name" | head -10 || true'

    # ---------- rede ----------
    run ip -brief addr
    run ip route
    run ip -s link show wan0
    run ip -d link show wan0
    shcmd 'curl -sS --max-time 10 https://ipinfo.io/json || echo "[ipinfo falhou]"'
    shcmd 'getent hosts 203.0.113.10 || echo "sem PTR publico"'
    shcmd 'tailscale ip -4 2>/dev/null || echo "tailscale indisponivel"'
    shcmd 'ss -lntup'
    shcmd 'ss -s'
    shcmd 'ss -lntu | grep -E ":(30120|40120)\b" || echo "30120/40120 livres"'
    shcmd 'ulimit -n; ulimit -u'
    sysctlcheck

    # ---------- firewall e servicos ----------
    run nft list ruleset
    shcmd 'systemctl --failed --no-legend --no-pager || true'
    shcmd 'systemctl list-units --type=service --state=running --no-pager --no-legend | head -60'
    shcmd 'fail2ban-client status 2>/dev/null || echo "fail2ban indisponivel"'
    shcmd 'fail2ban-client status sshd 2>/dev/null || true'
    shcmd 'unbound -V 2>/dev/null | head -3 || true'
    shcmd 'kea-dhcp4 -V 2>/dev/null | head -3 || true'
    shcmd 'chronyc tracking 2>/dev/null | head -12 || echo "chronyc indisponivel"'

    # ---------- pacotes e updates ----------
    pkgcheck
    shcmd 'apt list --upgradable 2>/dev/null | head -80'

    # ---------- logs ----------
    shcmd 'journalctl -p err -b --no-pager | tail -40'
    shcmd 'dmesg --level=err,warn 2>/dev/null | tail -30 || true'

    # ---------- latencia e throughput ----------
    run ping -c 5 -W 2 1.1.1.1
    shcmd 'command -v mtr >/dev/null && mtr -rwc 10 1.1.1.1 || echo "mtr nao instalado"'
    speedtest

    section "FIM — $(date -Is)"
} | tee "$OUT"

printf '\nLog salvo em: %s\n' "$OUT"
