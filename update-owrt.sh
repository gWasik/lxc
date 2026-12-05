#!/bin/sh

# ==========================================================
# OpenWrt Bootstrap
# Supports:
#   OpenWrt 23/24 - opkg
#   OpenWrt 25     - apk
#
# DNS:
#   AdGuard Home: 127.0.0.1:3053
#   dnsmasq:      127.0.0.1:53
#
# Remote Syslog:
#   rsyslog.lan:514/UDP
# ==========================================================

set -u

# ==========================================================
# CONFIGURATION
# ==========================================================

SYSLOG_HOST="rsyslog.lan"
SYSLOG_PORT="514"
SYSLOG_PROTO="udp"

ADGUARD_DNS="127.0.0.1"
ADGUARD_PORT="3053"

MOTD_URL="https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/update-motd.d/welcome.sh"
SSH_KEYS_URL="https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/.ssh/authorized_keys"

# ==========================================================
# HELPERS
# ==========================================================

info() {
    echo "[INFO] $*"
}

warn() {
    echo "[WARNING] $*"
}

error() {
    echo "[ERROR] $*"
}

# DNS check:
# nslookup must return a Name record and no DNS error.

check_dns() {
    HOST="$1"
    SERVER="${2:-}"

    TMP_DNS="$(mktemp)" || return 1

    if [ -n "$SERVER" ]; then
        nslookup "$HOST" "$SERVER" > "$TMP_DNS" 2>&1
    else
        nslookup "$HOST" > "$TMP_DNS" 2>&1
    fi

    RESULT=1

    if grep -q "Name:" "$TMP_DNS" &&
       ! grep -Eqi 'NXDOMAIN|SERVFAIL|cant find|timed out|no servers could be reached' "$TMP_DNS"; then
        RESULT=0
    fi

    if [ "$RESULT" -eq 0 ]; then
        cat "$TMP_DNS"
    fi

    rm -f "$TMP_DNS"
    return "$RESULT"
}

# ==========================================================
# 1. DETECT PACKAGE MANAGER
# ==========================================================

echo ""
echo "=========================================="
echo " OpenWrt Bootstrap"
echo "=========================================="

if command -v apk >/dev/null 2>&1; then
    PKG_MANAGER="apk"
elif command -v opkg >/dev/null 2>&1; then
    PKG_MANAGER="opkg"
else
    error "Neither apk nor opkg found!"
    exit 1
fi

info "Package manager: $PKG_MANAGER"

# ==========================================================
# 2. CONFIGURE DNSMASQ / ADGUARD HOME
# ==========================================================

echo ""
info "[1/7] Checking AdGuard Home..."

DNS_READY=0

if ! command -v nslookup >/dev/null 2>&1; then
    warn "nslookup not found. DNS configuration skipped."
else
    if check_dns "$SYSLOG_HOST" "${ADGUARD_DNS}#${ADGUARD_PORT}"; then

        info "AdGuard Home is working."

        DNSMASQ="$(uci show dhcp | sed -n 's/^\(dhcp\.[^=]*\)=dnsmasq$/\1/p' | head -n1)"

        if [ -n "$DNSMASQ" ]; then

            info "Configuring dnsmasq..."

            uci set "${DNSMASQ}.noresolv=1"
            uci set "${DNSMASQ}.localuse=1"
            uci set "${DNSMASQ}.server=127.0.0.1#${ADGUARD_PORT}"
            uci -q delete "${DNSMASQ}.local"

            if uci commit dhcp; then
                /etc/init.d/dnsmasq restart
                info "dnsmasq configured."
            else
                error "Failed to save dnsmasq configuration."
            fi

        else
            warn "dnsmasq UCI section not found."
        fi

        # Check system resolver after dnsmasq restart.

        info "Checking system DNS..."

        if check_dns "$SYSLOG_HOST"; then
            info "System DNS works correctly."
            DNS_READY=1
        else
            warn "System DNS cannot resolve $SYSLOG_HOST."
        fi

    else
        warn "AdGuard Home cannot resolve $SYSLOG_HOST."
        warn "DNS configuration will not be changed."
    fi
fi

# ==========================================================
# 3. CONFIGURE REMOTE SYSLOG
# ==========================================================

echo ""
info "[2/7] Checking Remote Syslog..."

if [ "$DNS_READY" -eq 1 ]; then

    CURRENT_HOST="$(uci -q get system.@system[0].log_ip || true)"
    CURRENT_PORT="$(uci -q get system.@system[0].log_port || true)"
    CURRENT_PROTO="$(uci -q get system.@system[0].log_proto || true)"

    info "Current host:  ${CURRENT_HOST:-not configured}"
    info "Current port:  ${CURRENT_PORT:-default}"
    info "Current proto: ${CURRENT_PROTO:-default}"

    if [ "$CURRENT_HOST" = "$SYSLOG_HOST" ] &&
       [ "$CURRENT_PORT" = "$SYSLOG_PORT" ] &&
       [ "$CURRENT_PROTO" = "$SYSLOG_PROTO" ]; then

        info "Remote Syslog already configured. No changes."

    else

        info "Configuring Remote Syslog..."

        uci set system.@system[0].log_ip="$SYSLOG_HOST"
        uci set system.@system[0].log_port="$SYSLOG_PORT"
        uci set system.@system[0].log_proto="$SYSLOG_PROTO"

        if uci commit system; then
            /etc/init.d/log restart
            info "Remote Syslog configured."
        else
            error "Failed to save Syslog configuration."
        fi

    fi

else
    warn "DNS is not ready. Remote Syslog configuration skipped."
fi

# ==========================================================
# 4. UPDATE AND INSTALL PACKAGES
# ==========================================================

echo ""
info "[3/7] Updating package lists..."

case "$PKG_MANAGER" in
    apk)
        apk update || warn "apk update failed."
        ;;
    opkg)
        opkg update || warn "opkg update failed."
        ;;
esac

PACKAGES="
htop
sudo
mc
iperf3
curl
wget
tcpdump
iftop
mtr
atop
autossh
openssh-sftp-server
openssh-client
ca-bundle
"

info "Installing packages..."

for package in $PACKAGES; do

    echo "Installing: $package"

    case "$PKG_MANAGER" in
        apk)
            apk add "$package" || warn "Failed to install $package"
            ;;
        opkg)
            opkg install "$package" || warn "Failed to install $package"
            ;;
    esac

done

# ==========================================================
# 5. BUSYBOX PING
# ==========================================================

echo ""
info "[4/7] Configuring ping..."

case "$PKG_MANAGER" in
    apk)
        apk del iputils-ping 2>/dev/null || true
        ;;
    opkg)
        opkg remove iputils-ping 2>/dev/null || true
        ;;
esac

if [ -x /bin/busybox ]; then
    mkdir -p /usr/bin
    ln -sf /bin/busybox /usr/bin/ping
    info "BusyBox ping configured."
fi

# ==========================================================
# 6. CUSTOM MOTD
# ==========================================================

echo ""
info "[5/7] Configuring MOTD..."

if wget -q "$MOTD_URL" -O /etc/welcome.sh; then

    chmod 755 /etc/welcome.sh

    if ! grep -qxF '/etc/welcome.sh' /etc/profile; then
        echo '/etc/welcome.sh' >> /etc/profile
    fi

    info "MOTD installed."

else
    warn "Failed to download MOTD."
fi

# ==========================================================
# 7. PRESERVE ORIGINAL BANNER
# ==========================================================

echo ""
info "[6/7] Checking original banner..."

if [ -f /etc/banner ] && [ ! -f /etc/banner.awasiksave ]; then
    mv /etc/banner /etc/banner.awasiksave
    info "Original banner saved."
else
    info "No banner changes required."
fi

# ==========================================================
# 8. SSH AUTHORIZED KEYS
# ==========================================================

echo ""
info "[7/7] Configuring SSH authorized keys..."

SSH_DIR="/root/.ssh"
AUTH_KEYS="$SSH_DIR/authorized_keys"

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

touch "$AUTH_KEYS"

TMP_KEYS="$(mktemp)"

if wget -q "$SSH_KEYS_URL" -O "$TMP_KEYS"; then

    cat "$AUTH_KEYS" "$TMP_KEYS" |
        awk 'NF && !seen[$0]++' > "$AUTH_KEYS.tmp"

    if mv "$AUTH_KEYS.tmp" "$AUTH_KEYS"; then
        info "SSH keys updated."
    else
        error "Failed to update authorized_keys."
        rm -f "$AUTH_KEYS.tmp"
    fi

else
    warn "Failed to download SSH keys."
fi

rm -f "$TMP_KEYS"

chmod 600 "$AUTH_KEYS"

# ==========================================================
# FINAL STATUS
# ==========================================================

echo ""
echo "=========================================="
echo " OpenWrt Bootstrap completed!"
echo "=========================================="

info "Package manager: $PKG_MANAGER"

echo ""
echo "DNS configuration:"
cat /tmp/resolv.conf 2>/dev/null || true

echo ""
echo "Remote Syslog configuration:"
uci show system | grep -E 'log_(ip|port|proto)' || true

echo ""
echo "Recent local logs:"
logread | tail -n 10

echo ""
echo "=========================================="

# ==========================================================
# OPTIONAL SSH HARDENING
# ==========================================================
#
# sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
# sed -i 's/#ChallengeResponseAuthentication yes/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config
# /etc/init.d/sshd restart
#
