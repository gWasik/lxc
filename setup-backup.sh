#!/bin/bash
set -e

# === НАСТРОЙКИ (ЗАПОЛНИТЕ ПЕРЕД ЗАПУСКОМ) ===
FORGEJO_URL="http://forgejo.lan:3000"     # Адрес веб-интерфейса Forgejo (без слэша в конце)
FORGEJO_HOST="forgejo.lan"                # IP или домен Forgejo для SSH
FORGEJO_SSH_PORT="22"                     # SSH-порт Forgejo
FORGEJO_USER="awasik"                     # Ваш логин в Forgejo
FORGEJO_TOKEN="TOKEN_FORGEJO_FOR_REPLACE" # Токен, созданный на Шаге 1
# ============================================

SERVER_NAME=$(hostname -s)
HOME_ETC="etc"
REPO_ETC="${SERVER_NAME}"
HOME_OPT="opt"
REPO_OPT="${SERVER_NAME}"

echo "0. проверим хост"
# Получаем IPv4 адрес хоста (берем первый, если их несколько)
IP=$(getent ahostsv4 "$FORGEJO_HOST" | awk '{print $1; exit}')

# Проверяем, удалось ли вообще разрешить имя
if [ -z "$IP" ]; then
    echo "Ошибка: не удалось отрезолвить хост $FORGEJO_HOST" >&2
    exit 1
fi

# Проверяем, принадлежит ли IP к локальным диапазонам (RFC 1918 + loopback + link-local):
# 127.0.0.0/8, 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 169.254.0.0/16
if [[ ! "$IP" =~ ^(127\.|10\.|192\.168\.|169\.254\.|172\.(1[6-9]|2[0-9]|3[0-1])\.) ]]; then
    echo "Ошибка: $FORGEJO_HOST резолвится во внешний IP ($IP). Остановка." >&2
    exit 1
fi

echo "ОК: $FORGEJO_HOST -> $IP (локальный адрес). Продолжаем работу..."

# --- Далее идет основной код вашего скрипта ---
echo "1. Установка зависимостей..."
apt-get update -qq
apt-get install -y -qq git etckeeper curl

echo "2. Настройка SSH-ключа и конфига..."
mkdir -p /root/.ssh
chmod 700 /root/.ssh

if [ ! -f /root/.ssh/forgejo_key ]; then
    ssh-keygen -t ed25519 -f /root/.ssh/forgejo_key -N "" -q
fi

if ! grep -q "Host forgejo-home" /root/.ssh/config 2>/dev/null; then
    cat << EOF >> /root/.ssh/config
Host forgejo-home
    HostName ${FORGEJO_HOST}
    Port ${FORGEJO_SSH_PORT}
    User git
    IdentityFile /root/.ssh/forgejo_key
    StrictHostKeyChecking accept-new
EOF
    chmod 600 /root/.ssh/config
fi

echo "3. Отправка публичного SSH-ключа в Forgejo через API..."
PUB_KEY=$(cat /root/.ssh/forgejo_key.pub)
curl -s -X POST "${FORGEJO_URL}/api/v1/user/keys" \
     -H "Authorization: token ${FORGEJO_TOKEN}" \
     -H "Content-Type: application/json" \
     -d "{\"title\": \"${SERVER_NAME}-root\", \"key\": \"${PUB_KEY}\", \"read_only\": false}" > /dev/null

echo "4. Создание приватных репозиториев ${HOME_ETC}/${REPO_ETC} и ${HOME_OPT}/${REPO_OPT}..."
curl -s -X POST "${FORGEJO_URL}/api/v1/orgs/${HOME_ETC}/repos" \
         -H "Authorization: token ${FORGEJO_TOKEN}" \
         -H "Content-Type: application/json" \
         -d "{\"name\": \"${REPO_ETC}\", \"private\": true, \"auto_init\": false}" > /dev/null
curl -s -X POST "${FORGEJO_URL}/api/v1/orgs/${HOME_OPT}/repos" \
         -H "Authorization: token ${FORGEJO_TOKEN}" \
         -H "Content-Type: application/json" \
         -d "{\"name\": \"${REPO_OPT}\", \"private\": true, \"auto_init\": false}" > /dev/null

echo "5. Настройка etckeeper (/etc)..."
cd /etc
git config user.name "${SERVER_NAME}"
git config user.email "root@${SERVER_NAME}.local"

# Исключаем чувствительные ключи хоста и хеши паролей
cat << 'EOF' >> /etc/.gitignore
#shadow*
#gshadow*
#ssh/ssh_host_*_key
#ssl/private/*
EOF

git add .gitignore
git commit -m "Update .gitignore" || true
git branch -M main
git remote remove origin 2>/dev/null || true
# ИСПРАВЛЕНО: используем ${HOME_ETC} вместо ${FORGEJO_USER}
git remote add origin "forgejo-home:${HOME_ETC}/${REPO_ETC}.git"
git push -u origin main

if grep -q '^PUSH_REMOTE=' /etc/etckeeper/etckeeper.conf; then
    sed -i 's/^PUSH_REMOTE=.*/PUSH_REMOTE="origin"/' /etc/etckeeper/etckeeper.conf
else
    echo 'PUSH_REMOTE="origin"' >> /etc/etckeeper/etckeeper.conf
fi

echo "6. Настройка бекапа /opt..."
mkdir -p /opt
cd /opt
if [ ! -d /opt/.git ]; then
    git init -b main
fi
git config user.name "${SERVER_NAME}"
git config user.email "root@${SERVER_NAME}.local"


cat << 'EOF' > /opt/.gitignore
# ==========================================
# Default: ignore everything
# ==========================================
*
!*/

!.gitignore

# ==========================================
# Configuration files
# ==========================================
!*.conf
!*.cfg
!*.ini
!*.yaml
!*.yml
!*.json
!*.toml
!*.xml
!*.properties
!*.service
!*.timer
!*.socket
!*.rules
!*.list
!*.repo
!*.sources
!*.desktop
!*.env
!*.pem
!*.key
!*.p12
!*.pfx
!*.crt
!*.cer
!*.der
!*.kdb
!*.jks
!*.pub
!*.secret
!*.token
!*.sql
!*.sh
!*.bash
!*.py
!*.pl
!*.rb
!*.js
!*.ts
!*.txt
!*.md
!*.rst
!Dockerfile
!Makefile
!docker-compose*
!compose.*

# ==========================================
# Logs and temporary files
# ==========================================
*.log
*.log.*
*.tmp
*.temp
*.swp
*.swo
*.pid
*.cache
*.core
*.gz
*.zip
*.tar
*.tgz
*.7z

# ==========================================
# Runtime databases
# ==========================================
*.sqlite
*.sqlite3
*.db
*.db-*
*.dump

# ==========================================
# AdGuard Home runtime data
# ==========================================
AdGuardHome/data/querylog.json*
AdGuardHome/data/stats.db*
AdGuardHome/data/sessions.db*

# ==========================================
# WGDashboard runtime
# ==========================================
wgdashboard/WGDashboard/
wg/WGDashboard/

# ==========================================
# Docker runtime data
# ==========================================
*/volumes/
*/data/
*/logs/
*/cache/

# ==========================================
# Python runtime
# ==========================================
__pycache__/
*.py[cod]
venv/
.venv/

# ==========================================
# Node.js runtime
# ==========================================
node_modules/
npm-debug.log*
yarn-debug.log*

# ==========================================
# Remnawave GeoIP / GeoSite binary databases
# ==========================================
remnawave/geo/*.dat
remnawave/geo/bak/

EOF

git add .
git commit -m "Initial opt configs for ${SERVER_NAME}" || true
git remote remove origin 2>/dev/null || true
# ИСПРАВЛЕНО: используем ${HOME_OPT} вместо ${FORGEJO_USER}
git remote add origin "forgejo-home:${HOME_OPT}/${REPO_OPT}.git"
git push -u origin main

echo "7. Добавление задачи в cron для /opt..."
CRON_JOB='15 * * * * cd /opt && git add -A && (git diff --cached --quiet || git commit -m "Auto-backup opt $(date +\%F_\%H:\%M)") && git push origin main >> /var/log/opt-git-backup.log 2>&1'
( crontab -l 2>/dev/null | grep -vE 'cd /opt && git add (\.|-A)' ; echo "$CRON_JOB" ) | crontab -

cd /opt && git add -A && (git diff --cached --quiet || git commit -m "Auto-backup opt $(date +%F_%H:%M)") && git push origin main >> /var/log/opt-git-backup.log 2>&1

wget -q "https://raw.githubusercontent.com/gWasik/lxc/refs/heads/main/backup.sh" -O ~/backup.sh
chmod +x ~/backup.sh

echo "Готово! Репозитории ${HOME_ETC}/${REPO_ETC} и ${HOME_OPT}/${REPO_OPT} созданы и синхронизированы."s