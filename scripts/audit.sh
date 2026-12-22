#!/usr/bin/env bash
set -uo pipefail
PASS=0; FAIL=0
check() {
    local desc="$1" expected="$2" actual="$3"
    if [[ "$actual" == "$expected" ]]; then
        echo "  [OK]   $desc"; ((PASS++))
    else
        echo "  [FAIL] $desc (ожидалось: '$expected', получено: '$actual')"; ((FAIL++))
    fi
}
echo "Аудит конфигурации: $(hostname -f), $(date '+%Y-%m-%d %H:%M')"
echo "[1] Служба SSH"
check "Вход от имени root запрещён"        "no"  "$(sudo sshd -T | awk '/^permitrootlogin/{print $2}')"
check "Парольная аутентификация отключена" "no"  "$(sudo sshd -T | awk '/^passwordauthentication/{print $2}')"
PORT_VAL="$(sudo sshd -T | awk '/^port/{print $2}')"
if [[ "$PORT_VAL" != "22" ]]; then
    echo "  [OK]   Порт SSH отличен от 22 (port=$PORT_VAL)"; ((PASS++))
else
    echo "  [FAIL] Порт SSH равен 22"; ((FAIL++))
fi
check "MaxAuthTries равен 3" "3" "$(sudo sshd -T | awk '/^maxauthtries/{print $2}')"
echo "[2] Межсетевой экран"
check "Межсетевой экран активен" "active" "$(sudo ufw status | awk '/^Status:/{print $2}')"
check "Политика по умолчанию для входящего трафика: deny" "deny" "$(sudo ufw status verbose | awk '/^Default:/{print $2}')"
echo "[3] Учётные записи"
awk -F: '$3>=1000 && $3<65534 {printf "    %s (uid=%s)\n",$1,$3}' /etc/passwd
echo "[4] Веб-сервер"
check "Служба nginx активна" "active" "$(systemctl is-active nginx)"
sudo nginx -t >/dev/null 2>&1
check "Конфигурация nginx синтаксически корректна" "0" "$?"
sudo openssl x509 -in /etc/ssl/certs/devops.crt -checkend 2592000 >/dev/null 2>&1
check "Сертификат действителен ещё 30 дней" "0" "$?"
WORLD_WRITABLE="$(find /var/www/devops-site -perm -o+w | wc -l)"
KEY_PERMS="$(sudo stat -c '%a' /etc/ssl/private/devops.key)"
if [[ "$WORLD_WRITABLE" == "0" && "$KEY_PERMS" == "600" ]]; then
    echo "  [OK]   Нет файлов, доступных для записи всем, права ключа 600"; ((PASS++))
else
    echo "  [FAIL] Обнаружены файлы с избыточными правами (world_writable=$WORLD_WRITABLE, key_perms=$KEY_PERMS)"; ((FAIL++))
fi
echo "Пройдено: $PASS, не пройдено: $FAIL"
[[ $FAIL -eq 0 ]] && exit 0 || exit 1
