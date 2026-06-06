# Changelog

Формат основан на [Keep a Changelog](https://keepachangelog.com/),
проект придерживается [SemVer](https://semver.org/).

## [1.0.0] — 2026-06-06
### Added
- Проверки: uptime, load average, CPU, RAM, swap, диски, inodes, упавшие
  systemd-юниты, необходимость перезагрузки, обновления apt (вкл. security),
  синхронизация времени (NTP), зомби-процессы, ошибки journald за 24ч.
- Информационные блоки: слушающие порты, топ процессов по CPU/RAM,
  последние ошибки journald.
- Режимы: `--terminal` (вывод в консоль), `--force` (отправка всегда),
  режим таймера (письмо только при WARN/CRIT).
- HTML-отчёт с цветовыми статусами; цветной вывод в терминал.
- Конфигурация через `/etc/server-healthcheck.conf`.
- systemd service + timer (ежедневно 08:00 и при загрузке).
- Пошаговый `install.sh`, `uninstall.sh`, man-страница (раздел 8).

## [1.0.1] — 2026-06-06
### Added
- Логирование msmtp переведено с файла на syslog во избежание отказов из-за AppArmor»
