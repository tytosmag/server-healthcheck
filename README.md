# server-healthcheck

[![CI](https://github.com/tytosmag/server-healthcheck/actions/workflows/ci.yml/badge.svg)](https://github.com/tytosmag/server-healthcheck/actions/workflows/ci.yml)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)
![Shell: Bash](https://img.shields.io/badge/Shell-Bash-blue.svg)
![Platform: Linux/systemd](https://img.shields.io/badge/Platform-Linux%20%2F%20systemd-lightgrey.svg)

Маленький healthcheck для Linux-серверов на чистом Bash. Раз в день и при
каждой перезагрузке проверяет состояние системы и присылает HTML-отчёт на
e-mail — **но только если что-то не так** (статус WARN или CRIT). Для ручной
проверки есть цветной вывод прямо в терминал.

Никаких агентов, демонов и внешних зависимостей кроме стандартных утилит и
MTA для отправки почты.

## Что проверяется

Uptime · load average · загрузка CPU · RAM · swap · занятость дисков и inode ·
упавшие systemd-юниты · требуется ли перезагрузка · доступные обновления apt
(в т.ч. security) · синхронизация времени (NTP) · зомби-процессы · критические
записи journald за 24 часа. Плюс информационно: слушающие порты и топ
процессов по CPU/RAM.

Каждому параметру присваивается статус **OK / WARN / CRIT** по настраиваемым
порогам; общий статус системы попадает в тему письма.

## Установка

```bash
git clone https://github.com/tytosmag/server-healthcheck.git
cd server-healthcheck
sudo ./install.sh
```

Установщик пошагово: проверит зависимости (предложит доустановить через apt),
поможет настроить отправку через Gmail, запишет конфиг, поставит скрипт,
man-страницу и юниты systemd, включит таймер и предложит сделать тестовый прогон.

> **Gmail:** нужен [App Password](https://support.google.com/accounts/answer/185833)
> (при включённом 2FA). Обычный пароль аккаунта SMTP-релей не примет. Адрес
> отправителя (`MAIL_FROM`) должен совпадать с Gmail-аккаунтом в `/etc/msmtprc`.

## Использование

```bash
server-healthcheck --terminal   # цветной отчёт в консоль, без письма (exit = статус)
server-healthcheck --force      # отправить письмо прямо сейчас
server-healthcheck              # режим таймера: письмо только при WARN/CRIT
man 8 server-healthcheck        # полная документация
```

В режиме `--terminal` код возврата равен статусу: `0` = OK, `1` = WARN,
`2` = CRIT — удобно дёргать из мониторинга.

## Конфигурация

Всё настраивается в `/etc/server-healthcheck.conf` (адреса почты и пороги
WARN/CRIT) — сам скрипт править не нужно. Пример — в
[`config/server-healthcheck.conf.example`](config/server-healthcheck.conf.example).

## Расписание

Таймер запускает проверку **ежедневно в 08:00** и **через 2 минуты после
каждой загрузки**. `Persistent=true` догонит пропущенный запуск, если сервер
был выключен. Изменить расписание — в
[`systemd/server-healthcheck.timer`](systemd/server-healthcheck.timer)
(`OnCalendar=`), затем `systemctl daemon-reload`.

## Зависимости

`bash`, `coreutils`, `procps`, `iproute2` (`ss`) и MTA — `msmtp`
(рекомендуется) или `sendmail`. На большинстве дистрибутивов уже стоит всё,
кроме msmtp.

## Удаление

```bash
sudo ./uninstall.sh
```

## Лицензия

[MIT](LICENSE)
