#!/usr/bin/env bash
# Доставка статического ресурса на devops-vm
# Использование: scripts/deploy.sh [--dry-run]
set -euo pipefail

REMOTE="devops"                     # псевдоним из ~/.ssh/config (ПР № 5, шаг 1.6)
REMOTE_DIR="/var/www/devops-site"
SITE_URL="https://devops.local"
CA_CERT="${HOME}/devops.crt"
cd "$(git rev-parse --show-toplevel)"   # относительный путь: rsync на Windows трактует "C:/..." как удалённый узел
LOCAL_DIR="site/"

# 1. Разбор аргумента --dry-run
DRY_RUN=0
if [[ "${1:-}" == "--dry-run" ]]; then
    DRY_RUN=1
fi

# 2. Проверки по требованиям 4 и 5
if [[ ! -f "${LOCAL_DIR}index.html" ]]; then
    echo "ошибка: файл site/index.html отсутствует" >&2
    exit 1
fi

if [[ -n "$(git status --porcelain -- site)" ]]; then
    echo "ошибка: в каталоге site есть незафиксированные изменения" >&2
    exit 1
fi

RSYNC_OPTS=(-avz --delete --chmod=D755,F644 -e "ssh -o BatchMode=yes -o ConnectTimeout=5")

# 3. Синхронизация каталога ${LOCAL_DIR} на ${REMOTE}:${REMOTE_DIR}
if [[ $DRY_RUN -eq 1 ]]; then
    rsync "${RSYNC_OPTS[@]}" --dry-run "${LOCAL_DIR}" "${REMOTE}:${REMOTE_DIR}/"
    echo "план выведен (--dry-run), состояние сервера не изменялось"
    exit 0
fi

rsync "${RSYNC_OPTS[@]}" "${LOCAL_DIR}" "${REMOTE}:${REMOTE_DIR}/"

# 5. Проверка доступности ${SITE_URL} и завершение с корректным кодом возврата
if ! curl -fsS --cacert "${CA_CERT}" -o /dev/null "${SITE_URL}/"; then
    echo "ошибка: ресурс ${SITE_URL} недоступен после доставки" >&2
    exit 1
fi

COMMIT="$(git rev-parse --short HEAD)"
echo "доставка успешно завершена, коммит ${COMMIT}"
exit 0
