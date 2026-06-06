#!/usr/bin/env bash
#
# install.sh — пошаговая установка server-healthcheck.
# Запускать от root:  sudo ./install.sh
#
set -euo pipefail

# --- пути установки ---
BIN_DST="/usr/local/sbin/server-healthcheck"
CONF_DST="/etc/server-healthcheck.conf"
MSMTP_DST="/etc/msmtprc"
MAN_DST="/usr/local/share/man/man8/server-healthcheck.8"
UNIT_DIR="/etc/systemd/system"

# --- каталог репозитория (где лежит этот скрипт) ---
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- цвета ---
if [ -t 1 ]; then
  B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; C=$'\e[36m'; X=$'\e[0m'
else B=""; G=""; Y=""; R=""; C=""; X=""; fi

step() { echo; echo "${B}${C}==>${X} ${B}$1${X}"; }
ok()   { echo "    ${G}✓${X} $1"; }
warn() { echo "    ${Y}!${X} $1"; }
die()  { echo "${R}Ошибка:${X} $1" >&2; exit 1; }
ask()  { local p="$1" d="${2:-}" a; read -r -p "    $p${d:+ [$d]}: " a; echo "${a:-$d}"; }
yesno(){ local p="$1" a; read -r -p "    $p [y/N]: " a; [[ "$a" =~ ^[Yy]$ ]]; }

echo "${B}server-healthcheck — установка${X}"

# --- 0. root ---
[ "$(id -u)" -eq 0 ] || die "запустите от root:  sudo ./install.sh"
command -v systemctl >/dev/null 2>&1 || die "systemd не найден — этот установщик рассчитан на systemd-систему"

# --- 1. зависимости ---
step "Шаг 1/6: зависимости"
MISSING=()
for c in awk ss ps df free; do command -v "$c" >/dev/null 2>&1 || MISSING+=("$c"); done
if ! command -v msmtp >/dev/null 2>&1 && ! command -v sendmail >/dev/null 2>&1; then
  MISSING+=("msmtp")
fi
if [ "${#MISSING[@]}" -eq 0 ]; then
  ok "все зависимости на месте"
else
  warn "не хватает: ${MISSING[*]}"
  if command -v apt-get >/dev/null 2>&1 && yesno "Установить через apt?"; then
    apt-get update -qq
    apt-get install -y msmtp msmtp-mta ca-certificates iproute2 procps >/dev/null
    ok "пакеты установлены"
  else
    warn "поставьте недостающие пакеты вручную и перезапустите установщик"
  fi
fi

# --- 2. конфиг почты ---
step "Шаг 2/6: настройка почты"
if [ -f "$CONF_DST" ] && ! yesno "Конфиг $CONF_DST уже есть. Перезаписать?"; then
  ok "оставляю существующий $CONF_DST"
else
  MAIL_TO="$(ask 'E-mail получателя отчётов' 'admin@example.com')"
  if yesno "Настроить отправку через Gmail (msmtp) сейчас?"; then
    GMAIL="$(ask 'Ваш Gmail-аккаунт (он же отправитель)')"
    [ -n "$GMAIL" ] || die "Gmail-аккаунт не указан"
    echo "    ${Y}App Password${X} (16 симв., из Google → Security → App passwords):"
    read -r -s -p "    Пароль приложения: " APP_PW; echo
    [ -n "$APP_PW" ] || die "пароль не указан"
    umask 077
    cat > "$MSMTP_DST" <<MSMTP
defaults
auth           on
tls            on
tls_trust_file /etc/ssl/certs/ca-certificates.crt
logfile        /var/log/msmtp.log

account        gmail
host           smtp.gmail.com
port           587
from           ${GMAIL}
user           ${GMAIL}
password       ${APP_PW}

account default : gmail
MSMTP
    chmod 600 "$MSMTP_DST"; chown root:root "$MSMTP_DST"
    ok "записан $MSMTP_DST (chmod 600)"
    MAIL_FROM="$GMAIL"
  else
    MAIL_FROM="$(ask 'Адрес отправителя (From)' "healthcheck@$(hostname -f 2>/dev/null || hostname)")"
    warn "MTA настройте сами (например, $MSMTP_DST из config/msmtprc.example)"
  fi

  umask 077
  cat > "$CONF_DST" <<CONF
# /etc/server-healthcheck.conf — создан install.sh
MAIL_TO="${MAIL_TO}"
MAIL_FROM="${MAIL_FROM}"

WARN_DISK=80
CRIT_DISK=90
WARN_MEM=80
CRIT_MEM=90
WARN_INODE=80
CRIT_INODE=90
WARN_SWAP=20
CRIT_SWAP=60
WARN_LOAD=1.0
CRIT_LOAD=2.0
WARN_JOURNAL_ERR=25
CONF
  chmod 600 "$CONF_DST"; chown root:root "$CONF_DST"
  ok "записан $CONF_DST (chmod 600)"
fi

# --- 3. установка скрипта ---
step "Шаг 3/6: установка скрипта"
install -m 0755 "$SRC/bin/server-healthcheck" "$BIN_DST"
ok "$BIN_DST"

# --- 4. man-страница ---
step "Шаг 4/6: man-страница"
install -d "$(dirname "$MAN_DST")"
install -m 0644 "$SRC/man/server-healthcheck.8" "$MAN_DST"
if command -v mandb >/dev/null 2>&1; then mandb -q >/dev/null 2>&1 || true; fi
ok "man 8 server-healthcheck"

# --- 5. systemd ---
step "Шаг 5/6: systemd-юниты"
install -m 0644 "$SRC/systemd/server-healthcheck.service" "$UNIT_DIR/"
install -m 0644 "$SRC/systemd/server-healthcheck.timer"   "$UNIT_DIR/"
systemctl daemon-reload
systemctl enable --now server-healthcheck.timer >/dev/null 2>&1
ok "таймер включён и запущен"
systemctl list-timers server-healthcheck.timer --no-pager 2>/dev/null | sed -n '1,2p' | sed 's/^/    /' || true

# --- 6. проверка ---
step "Шаг 6/6: проверка"
echo "    Запускаю отчёт в терминал…"; echo
"$BIN_DST" --terminal || true
echo
if command -v msmtp >/dev/null 2>&1 && yesno "Отправить тестовое письмо сейчас (--force)?"; then
  "$BIN_DST" --force || warn "отправка не удалась — проверьте /var/log/msmtp.log и $MSMTP_DST"
fi

echo
echo "${G}${B}Готово.${X} Управление:"
echo "    server-healthcheck --terminal      # проверка вручную"
echo "    man 8 server-healthcheck           # документация"
echo "    systemctl status server-healthcheck.timer"
