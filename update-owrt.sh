
#!/bin/sh

# ==========================================================
# OpenWrt bootstrap
# Supports: OpenWrt 23/24 (opkg), OpenWrt 25 (apk)
# ==========================================================

set -u

# --- Detect package manager ---

if command -v apk >/dev/null 2>&1; then
    PKG_MANAGER="apk"
elif command -v opkg >/dev/null 2>&1; then
    PKG_MANAGER="opkg"
else
    echo "ERROR: Neither apk nor opkg found!"
    exit 1
fi

echo "Detected package manager: $PKG_MANAGER"

# --- Package installation ---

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

install_packages() {
    echo "Updating package lists..."

    case "$PKG_MANAGER" in
        apk)
            apk update || echo "WARNING: apk update failed"
            ;;
        opkg)
            opkg update || echo "WARNING: opkg update failed"
            ;;
    esac

    echo "Installing packages..."

    for package in $PACKAGES; do
        echo "Installing: $package"

        case "$PKG_MANAGER" in
            apk)
                apk add "$package" || echo "WARNING: Failed to install $package"
                ;;
            opkg)
                opkg install "$package" || echo "WARNING: Failed to install $package"
                ;;
        esac
    done
}

install_packages

# --- Remove iputils-ping and use BusyBox ping ---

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
fi

# --- Custom MOTD ---

MOTD_URL="https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/update-motd.d/welcome.sh"

if wget -q "$MOTD_URL" -O /etc/welcome.sh; then
    chmod 755 /etc/welcome.sh

    if ! grep -qxF '/etc/welcome.sh' /etc/profile; then
        echo '/etc/welcome.sh' >> /etc/profile
    fi
else
    echo "WARNING: Failed to download MOTD"
fi

# --- Preserve original banner ---

if [ -f /etc/banner ] && [ ! -f /etc/banner.awasiksave ]; then
    mv /etc/banner /etc/banner.awasiksave
fi

# --- SSH authorized keys ---

SSH_DIR="/root/.ssh"
AUTH_KEYS="$SSH_DIR/authorized_keys"
SSH_KEYS_URL="https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/.ssh/authorized_keys"

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

touch "$AUTH_KEYS"

TMP_KEYS="$(mktemp)"

if wget -q "$SSH_KEYS_URL" -O "$TMP_KEYS"; then
    # Merge existing and downloaded keys, remove duplicates
    cat "$AUTH_KEYS" "$TMP_KEYS" |
        awk 'NF && !seen[$0]++' > "$AUTH_KEYS.tmp"

    mv "$AUTH_KEYS.tmp" "$AUTH_KEYS"
else
    echo "WARNING: Failed to download SSH keys"
fi

rm -f "$TMP_KEYS"

chmod 600 "$AUTH_KEYS"

echo ""
echo "=========================================="
echo "OpenWrt bootstrap completed!"
echo "Package manager: $PKG_MANAGER"
echo "=========================================="

# --- Optional SSH hardening ---
#
# sed -i 's/#PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
# sed -i 's/#ChallengeResponseAuthentication yes/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config
# /etc/init.d/sshd restart

