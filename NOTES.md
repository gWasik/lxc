# Анализ проекта gWasik/lxc

## Назначение репозитория
Личный набор DevOps-скриптов для автоматизации домашней инфраструктуры:
Proxmox VE (PVE), LXC-контейнеры, OpenWrt, Docker.
Скрипты скачиваются и выполняются напрямую на целевые машины (`wget -qO- | bash`).

## Инфраструктура (домен `lan`)
- `forgejo.lan:3000` — сервер git-бэкапов (Forgejo)
- `rsyslog.lan:514/udp` — приёмник логов (Loki)
- `apt-cacher-ng.lan:3142` — кэш apt-пакетов
- syslog-приёмник: `192.168.254.22:514`
- DNS: 1.1.1.1, 77.88.8.8; TZ: Europe/Moscow
- SSH: порт 11111, только ключи (password-аутентификация отключается)

## Скрипты верхнего уровня
| Файл                   | Назначение                                                                                                                                |
| ---------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `setup-system.sh`      | Интерактивная установка компонентов: SSH, Docker, WireGuard, Netdata, L2TP/IPsec, OpenVPN                                                 |
| `set-syslog.sh`        | Удалённый syslog (rsyslog → loki.lan:514/udp), утилиты, UFW, SSH-порт 11111, TZ MSK                                                       |
| `setup-backup.sh`      | Бэкап /etc и /opt через git на Forgejo: генерация ключа, создание приватных репозиториев через API, etckeeper, cron                       |
| `update-server.sh`     | Обновление/настройка VDS/VPS: пакеты, алиасы, MOTD, SSH-ключи, TZ MSK                                                                     |
| `update-container.sh`  | То же для одного LXC-контейнера (через `pct exec`)                                                                                        |
| `update-containers.sh` | Массовое обновление всех LXC через whiptail (исключения, автозапуск/остановка, проверка reboot-required)                                  |
| `update-owrt.sh`       | Bootstrap OpenWrt: dnsmasq → AdGuard Home (127.0.0.1:3053), удалённый syslog (rsyslog.lan:514/udp), пакеты, busybox ping, MOTD, SSH-ключи |

## Каталог PVE/
- `openwrt24.10-vm.sh` — создание VM OpenWrt 24.10.6 в PVE (по мотивам community-scripts tteck):
  скачивание образа, `qm create/importdisk`, настройка сети через `qm sendkey`
- `expand-root.sh` — расширение root-раздела в OpenWrt VM
- `passwall2.sh` — установщик Passwall2 (SourceForge feed или GitHub releases; режимы -c, -g, -l)
- `passwall.md` — документация к passwall2.sh

## Каталог etc/ (шаблонные конфиги, разворачиваемые на цели)
- `rsyslog.d/remote.conf` — отправка логов на loki.lan:514 (RFC5424)
- `docker/daemon.json` — лог-драйвер syslog → udp://192.168.254.22:514
- `apt/apt.conf.d/00aptproxy` + `usr/local/bin/apt-proxy-detect.sh` — автоопределение apt-cacher-ng
- `systemd/resolved.conf` — DNS: 1.1.1.1, 77.88.8.8, домен lan
- `resolvconf/resolv.conf.d/{base,head}` — то же для resolvconf
- `update-motd.d/99-mymotd-generator` — MOTD для Debian/Ubuntu (ASCII-лого «aWasik», статистика системы)
- `update-motd.d/welcome.sh` — POSIX-версия MOTD для OpenWrt (BusyBox-совместимая)

## Замечания и проблемы
1. Смешение `#!/bin/sh` и bash-синтаксиса (`[[ ]]`, `source`) — потенциальная
   непереносимость на чистых POSIX-системах.
2. В `openwrt24.10-vm.sh` версия OpenWrt захардкожена (`stableversion="24.10.6"`),
   перекрывая динамическое определение с сайта openwrt.org.
3. Скачивание и применение конфигов напрямую с GitHub main-ветки без проверки
   подписи/хеша.
4. В `update-containers.sh` `sudo timedatectl set-timezone` вызывается внутри
   контейнера, где sudo может отсутствовать.

## Стек и инструменты
- Proxmox VE (pct, qm, pvesh, pvesm), LXC, QEMU/KVM
- Debian/Ubuntu (apt), OpenWrt (opkg/apk)
- Docker, AdGuard Home, WireGuard, AmneziaWG, L2TP/IPsec, OpenVPN
- Forgejo (git-бэкапы), rsyslog/Loki, apt-cacher-ng
- Утилиты: htop, btop, iftop, mtr, ncdu, lsof, jq, sysbench, iperf3