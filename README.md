# GitHUB

https://github.com/gWasik/lxc

https://github.com/gWasik/notes

# lxc

https://community-scripts.github.io/ProxmoxVE/scripts

## ASCII ART

https://patorjk.com/software/taag/#p=display&f=Graffiti&t=PVE1

## manual

```bash
sudo apt update && sudo apt upgrade -y && sudo apt autoremove -y
```

```bash
apt update && apt install -y sysstat sysbench
sysbench cpu --threads=2 --time=60 run & mpstat -P ALL 1 60
```
Проверка IP сервера на блокировки зарубежными сервисами
    bash <(curl -Ls IP.Check.Place) -l en
Параметры сервера и проверка скорости к российским провайдерам:
    wget -qO- speedtest.artydev.ru | bash
Параметры сервера и проверка скорости к зарубежным провайдерам:
    wget -qO- bench.sh | bash
Проверка блокировки аудио в Instagram:
    bash <(curl -L -s https://bench.openode.xyz/checker_inst.sh)
проверка на блокировки
    wget -qO- https://raw.githubusercontent.com/Nokola-Tesla/censorcheck/main/censorcheck.sh | bash

https://cheburcheck.ru/check?target=

### exec on my OpenWRT

```bash
ash -c "$(curl -fsSL https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-owrt.sh)"

[ -f ~/.bash_history ] && sed -i -e '/_termius_/d' -e '/builtin printf.*?1049/d' ~/.bash_history; [ -f /etc/openwrt_release ] && [ -z "$(ls -A /var/opkg-lists 2>/dev/null)" ] && ash -c "$(wget -qO- https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-owrt.sh)"; sudo mc
```

### exec on my VDS/PVE

```bash
mkdir -p /opt/setup-backup && cd /opt/setup-backup && wget https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/setup-backup.sh && chmod +x setup-backup.sh
sed -i 's/TOKEN_FORGEJO_FOR_REPLACE/TOKEN_FORGEJO_FOR_REPLACE/' /opt/setup-backup/setup-backup.sh

bash -c "$(wget -qLO - https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-server.sh)"
```

### exec on my LXC

```bash
bash -c "$(wget -qLO - https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-container.sh)"
```

### syslog

```bash
bash -c "$(wget -qLO - https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/set-syslog.sh)"
```

```bash

sudo bash -c 'USER_NAME="awasik"; USER_PASS="awasik"; if id "$USER_NAME" &>/dev/null; then echo "Пользователь $USER_NAME уже существует"; passwd "$USER_NAME"; else useradd -m -s /bin/bash "$USER_NAME"; echo "$USER_NAME:$USER_PASS" | chpasswd; usermod -aG sudo "$USER_NAME"; echo "Пользователь $USER_NAME успешно создан"; passwd "$USER_NAME"; fi'

hostnamectl set-hostname *node*.wasik.ru
mcedit /etc/hosts

"wget" "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/.ssh/config" "-O" "/root/.ssh/config"

[ -s /root/.ssh/authorized_keys ] && [ -n "$(tail -n1 /root/.ssh/authorized_keys | tr -d '\r\n')" ] && echo "" >> /root/.ssh/authorized_keys; wget -qO- "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/.ssh/authorized_keys" >> /root/.ssh/authorized_keys && awk '!seen[$0]++' /root/.ssh/authorized_keys > /root/.ssh/authorized_keys.tmp && mv /root/.ssh/authorized_keys.tmp /root/.ssh/authorized_keys

chmod 700 /root/.ssh && chmod 600 /root/.ssh/authorized_keys

sudo sed -i -E 's/^#?Port 22/Port 11111/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?PasswordAuthentication yes/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo sed -i -E 's/^#?ChallengeResponseAuthentication yes/ChallengeResponseAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart ssh

sudo apt update && sudo apt install wireguard wireguard-tools resolvconf -y
sudo systemctl daemon-reload
sudo mcedit /etc/wireguard/wg0.conf
sudo systemctl start wg-quick@wg0
sudo systemctl status wg-quick@wg0
sudo systemctl enable wg-quick@wg0
sudo ufw allow in on wg0 to any

resolvconf -u
```

## полезное

```bash
sudo timedatectl set-timezone Europe/Moscow

cat docker-compose.yml
...
    volumes:
...
      - /etc/localtime:/etc/localtime:ro
      - /etc/timezone:/etc/timezone:ro
...
docker compose down && docker compose up -d && docker compose logs -f -t
```

## for all containers

# timezone manual correction debian

```bash
bash -c "$(wget -qLO - https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-containers.sh)"
```

# openwrt scripts

```bash
bash -c "$(wget -qLO - https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/PVE/openwrt24.10-vm.sh)"

wget --no-check-certificate -qO- https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/PVE/expand-root.sh | ash

wget --no-check-certificate -qO- https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/update-owrt.sh | ash

opkg update && opkg install htop sudo mc iperf3 curl wget sudo iputils-ping tcpdump iftop adguardhome luci-app-chrony luci-app-dockerman luci-app-filemanager luci-app-nut luci-app-p910nd luci-app-sshtunnel luci-lib-docker luci-proto-wireguard qemu-ga

opkg update && opkg list-upgradable | awk '{print $1}' | xargs opkg upgrade

cd /tmp && rm -f passwall2.sh && wget -O passwall2.sh https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/PVE/passwall2.sh && sh passwall2.sh

```

# NODE

## WARP native

```bash
https://github.com/distillium/warp-native/tree/main

https://wiki.egam.es/ru/configuration/warp-native/

bash <(curl -fsSL https://raw.githubusercontent.com/distillium/warp-native/main/install.sh)
```

## remnawave

```bash
bash <(curl -Ls https://raw.githubusercontent.com/eGamesAPI/remnawave-reverse-proxy/refs/heads/main/install_remnawave.sh)
remnawave_reverse
```

### логи

```bash
curl -L -o /root/remnanode_analyzer.sh https://raw.githubusercontent.com/OMchik33/Remnawave-scripts/refs/heads/main/remnanode_analyzer.sh && chmod +x /root/remnanode_analyzer.sh && bash /root/remnanode_analyzer.sh
```

## AmneziaWG

# deb 13

https://github.com/amnezia-vpn/amneziawg-linux-kernel-module#debian

```bash
apt install -y linux-headers-$(uname -r) build-essential dkms
wget -O install_amneziawg.sh https://raw.githubusercontent.com/bivlked/amneziawg-installer/main/install_amneziawg_en.sh
chmod +x install_amneziawg.sh
./install_amneziawg.sh

sudo ufw allow in on awg0 to any

sudo mcedit /etc/amnezia/amneziawg/awg0.conf
```

Учти, что в процессе сборки модуля ядра скрипт дважды попросит перезагрузить систему — после каждой перезагрузки нужно просто запустить его заново той же командой ./install_amneziawg.sh, и он продолжит с места остановки.

## проверки VPS

https://github.com/vernette/ipregion/blob/master/README.md

```bash
bash <(wget -qO- https://ipregion.vrnt.xyz)
bash <(wget -qO- https://ipregion.vrnt.xyz) --interface warp
bash <(wget -qO- https://ipregion.vrnt.xyz) --proxy 127.0.0.1:1080 # Use SOCKS5 proxy

Проверка IP сервера на блокировки зарубежными сервисами: 
bash <(curl -Ls IP.Check.Place) -l en

Параметры сервера и проверка скорости к российским провайдерам:
wget -qO- speedtest.artydev.ru | bash

Параметры сервера и проверка скорости к зарубежным провайдерам:
wget -qO- bench.sh | bash

Проверка блокировки аудио в Instagram:
bash <(curl -L -s https://bench.openode.xyz/checker_inst.sh)
```

# node must have

1. AdGuardHome
   
```bash
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v
```

2. MTProxyL

```bash
wget -qO /tmp/mtproxyl-install.sh https://raw.githubusercontent.com/Liafanx/MTProxyL/main/install.sh && sudo bash /tmp/mtproxyl-install.sh && source ~/.bashrc
```

3. RemnaNode

```bash
bash <(curl -Ls https://raw.githubusercontent.com/eGamesAPI/remnawave-reverse-proxy/refs/heads/main/install_remnawave.sh)
```

4. WGDashBoard

```bash
sudo apt-get update -y && \
sudo apt install wireguard-tools net-tools --no-install-recommends -y && \
git clone https://github.com/WGDashboard/WGDashboard.git && \
cd ./WGDashboard/src && \
chmod +x ./wgd.sh && \
./wgd.sh install && \
sudo echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf && \
sudo sysctl -p /etc/sysctl.conf
```