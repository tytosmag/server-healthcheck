#!/usr/bin/env bash
#
# uninstall.sh — удаление server-healthcheck.
# Запускать от root:  sudo ./uninstall.sh
#
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "Запустите от root: sudo ./uninstall.sh" >&2; exit 1; }

echo "Останавливаю и отключаю таймер…"
systemctl disable --now server-healthcheck.timer 2>/dev/null || true

echo "Удаляю файлы…"
rm -f /etc/systemd/system/server-healthcheck.service
rm -f /etc/systemd/system/server-healthcheck.timer
rm -f /usr/local/sbin/server-healthcheck
rm -f /usr/local/share/man/man8/server-healthcheck.8
systemctl daemon-reload

if command -v mandb >/dev/null 2>&1; then mandb -q >/dev/null 2>&1 || true; fi

echo "Конфиги НЕ удалены (на случай переустановки):"
echo "  /etc/server-healthcheck.conf"
echo "  /etc/msmtprc"
echo "Удалить вручную при необходимости."
echo "Готово."
