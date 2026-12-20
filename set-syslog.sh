#!/bin/sh
set -eu

export DEBIAN_FRONTEND=noninteractive

# add packets
sudo apt update && sudo apt upgrade -y && sudo apt install -y bat htop btop net-tools ufw iperf3 iftop jq lsof ncdu bind9-dnsutils inetutils-traceroute mtr-tiny bc netcat-openbsd netcat-traditional curl wget logrotate systemd-resolved rsyslog
sudo apt autoremove -y

# Aliases (idempotent)
add_alias() {
  line="$1"
  grep -qxF "$line" ~/.bashrc || echo "$line" >> ~/.bashrc
}
add_alias 'alias bat="batcat"'
add_alias "alias tracert='traceroute'"
add_alias "alias ipconfig='ip a'"
add_alias "alias cls='clear'"
add_alias "alias dir='ls -la'"

# Disable exim4 if present
if systemctl list-unit-files | grep -q '^exim4\.service'; then
  sudo systemctl stop exim4 || true
  sudo systemctl disable exim4 || true
fi

# UFW (allow SSH port before enabling firewall)
sudo ufw logging off
sudo ufw allow 11111/tcp
#sudo ufw allow 22/tcp
#sudo ufw --force enable

# journalctl limits
sudo journalctl --vacuum-time=2d
sudo sed -i -E 's/^#?SystemMaxUse=.?*$/SystemMaxUse=50M/' /etc/systemd/journald.conf
sudo systemctl restart systemd-journald

# logrotate for remnanode (overwrite cleanly)
sudo mkdir -p /etc/logrotate.d
cat <<'EOF' | sudo tee /etc/logrotate.d/remnanode >/dev/null
/var/log/remnanode/*.log {
    size 50M
    rotate 5
    compress
    missingok
    notifempty
    copytruncate
}
EOF
sudo logrotate -vf /etc/logrotate.d/remnanode

# rsyslog remote config
"wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/rsyslog.d/remote.conf" "-O" "/etc/rsyslog.d/remote.conf"
rsyslogd -N1
sudo systemctl restart rsyslog
logger "message"
#https://grafana.lan.wasik.ru/a/grafana-lokiexplore-app/explore/service/root/logs?patterns=%5B%5D&from=now-15m&to=now&var-ds=dfmv4titn0n40a&var-filters=service_name%7C%3D%7Croot&var-fields=&var-levels=&var-metadata=&var-patterns=&var-lineFilterV2=&var-lineFilters=&timezone=browser&var-lineFormat=&var-jsonFields=&var-all-fields=&urlColumns=%5B%5D&visualizationType=%22logs%22&displayedFields=%5B%5D&userDisplayedFields=false&sortOrder=%22Descending%22&wrapLogMessage=false&prettifyLogMessage=false

# Docker logging daemon config
sudo mkdir -p /etc/docker
"wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/docker/daemon.json" "-O" "/etc/docker/daemon.json"
if systemctl list-unit-files | grep -q '^docker\.service'; then
  sudo systemctl stop docker.service || true
  sudo systemctl reset-failed docker.service docker.socket || true
  sudo systemctl start docker.service
fi

#установка временной зоны MSK
sudo timedatectl set-timezone Europe/Moscow

#ssh
sudo sed -i -E 's/^#?Port [0-9]+/Port 11111/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?PasswordAuthentication .*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?KbdInteractiveAuthentication .*/KbdInteractiveAuthentication no/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?ChallengeResponseAuthentication .*/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config
if sshd -t; then
  sudo systemctl restart sshd || sudo systemctl restart ssh
  echo "SSH успешно перезапущен на порту 11111."
else
    echo "Ошибка: конфигурация некорректна. Перезапуск отменен."
    # Можно добавить команду для детального просмотра ошибки:
    sshd -t
    exit 1
fi

# Prevent cloud-init from overwriting /etc/resolv.conf
sudo mkdir -p /etc/cloud/cloud.cfg.d
cat <<'EOF' | sudo tee /etc/cloud/cloud.cfg.d/99-disable-resolv-conf.cfg >/dev/null
manage_resolv_conf: false
EOF

#resolvconf
[ -d "/etc/resolvconf" ] || mkdir -p "/etc/resolvconf"
[ -d "/etc/resolvconf/resolv.conf.d" ] || mkdir -p "/etc/resolvconf/resolv.conf.d"
sudo "wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/resolvconf/resolv.conf.d/head" "-O" "/etc/resolvconf/resolv.conf.d/head"
sudo "wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/resolvconf/resolv.conf.d/base" "-O" "/etc/resolvconf/resolv.conf.d/base"
[ -d "/etc/systemd" ] || mkdir -p "/etc/systemd"
sudo "wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/systemd/resolved.conf" "-O" "/etc/systemd/resolved.conf"
# resolvconf & systemd-resolved configs

sudo mkdir -p /etc/resolvconf /etc/systemd/resolved.conf.d
wget -q "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/resolvconf/resolv.conf.d/head" -O /etc/resolvconf/resolv.conf.d/head
wget -q "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/resolvconf/resolv.conf.d/base" -O /etc/resolvconf/resolv.conf.d/base
wget -q "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/etc/systemd/resolved.conf" -O /etc/systemd/resolved.conf

cat <<'EOF' | sudo tee /etc/systemd/resolved.conf.d/local-lan.conf >/dev/null
[Resolve]
ResolveUnicastSingleLabel=yes
EOF

sudo rm -f /etc/resolv.conf
sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

sudo systemctl enable --now systemd-resolved
sudo systemctl restart systemd-resolved

[ -d "/etc/wireguard" ] || mkdir -p "/etc/wireguard"
sudo tee -a /etc/wireguard/wg0.conf <<'EOF'
PostUp = resolvectl dns %i 10.11.0.1 && resolvectl domain %i 'lan' '~.' '~lan' '~lan.wasik.ru' '~168.192.in-addr.arpa' '~10.in-addr.arpa' && resolvectl dns eth0 1.1.1.1 77.88.8.8 && resolvectl domain eth0 '~wasik.ru' && resolvectl default-route %i yes
PreDown = resolvectl revert %i && resolvectl revert eth0
EOF

# Insert PostUp/PreDown inside [Interface] in wg0.conf if not present
if [ -f /etc/wireguard/wg0.conf ] && ! grep -q 'resolvectl dns %i 10.11.0.1' /etc/wireguard/wg0.conf; then
  tmp_wg="$(mktemp)"
  awk '
    /^\[Interface\]/ && !done {
      print
      print "PostUp = resolvectl dns %i 10.11.0.1 && resolvectl domain %i '\''lan'\'' '\''~.'\'' '\''~lan'\'' '\''~lan.wasik.ru'\'' '\''~168.192.in-addr.arpa'\'' '\''~10.in-addr.arpa'\'' && resolvectl dns eth0 1.1.1.1 77.88.8.8 && resolvectl domain eth0 '\''~wasik.ru'\'' && resolvectl default-route %i yes"
      print "PreDown = resolvectl revert %i && resolvectl revert eth0"
      done = 1
      next
    }
    { print }
  ' /etc/wireguard/wg0.conf > "$tmp_wg"
  sudo mv "$tmp_wg" /etc/wireguard/wg0.conf
fi
