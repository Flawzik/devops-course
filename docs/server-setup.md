# Конфигурация виртуальной машины devops-vm

## 1. Параметры машины
Объём оперативной памяти: 2048 МБ.
Количество ядер процессора: 2.
Объём диска: 25 ГБ, динамически расширяемый (VDI).

## 2. Сетевые интерфейсы
Адаптер 1 — NAT: адрес 10.0.2.15, используется для доступа к репозиториям пакетов.
Адаптер 2 — Host-only (VirtualBox Host-Only Ethernet Adapter): адрес 192.168.56.101, используется для доступа к серверу с хостовой системы (SSH, HTTP/HTTPS).

## 3. Правило проброса портов
Порт хостовой системы: 2222 (адаптер NAT, протокол TCP).
Порт гостевой системы: 2222 (после задания 2 практической работы № 5; изначально 22).

## 4. Учётные записи
student — создана при установке системы, член группы sudo (создаётся инсталлятором), используется только для первичной настройки.
devops — создана вручную, включена в группу sudo, аутентификация только по ключу ed25519 (~/.ssh/devops_vm на хостовой системе, ~/.ssh/authorized_keys на сервере), права ~/.ssh — 700, authorized_keys — 600.

## 5. Служба SSH
Порт: 2222 (сокет ssh.socket отключён, активирована служба ssh.service).
Изменённые директивы (файл /etc/ssh/sshd_config.d/99-hardening.conf):
Port 2222
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
AllowUsers devops
X11Forwarding no
ClientAliveInterval 300
ClientAliveCountMax 2
Основной файл /etc/ssh/sshd_config не изменялся; эталонная копия сохранена в /etc/ssh/sshd_config.backup.
В файле /etc/ssh/sshd_config.d/50-cloud-init.conf закомментирована строка PasswordAuthentication yes во избежание конфликта директив.

## 6. Правила межсетевого экрана
Политики по умолчанию: default deny incoming, default allow outgoing.
Правила:
- 2222/tcp LIMIT (SSH rate-limited)
- 80/tcp ALLOW (HTTP)
- 443/tcp ALLOW (HTTPS)
Журналирование: ufw logging medium.

## 7. Снимки состояния
01-clean-install — после установки системы и обновления пакетов.
02-keys-configured — после настройки ключевой аутентификации (задание 1).
03-ssh-hardened — после усиления защиты SSH (задание 2).
04-nginx-https (создаётся в ПР № 6) — после перевода веб-сервера на HTTPS.
05-docker-compose (создаётся в ПР № 7) — после развёртывания приложения в контейнерах.
