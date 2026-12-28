#!/bin/bash
set -e
# Правильное имя бинарника из пакета yandex-browser-beta.
# Профиль — в named volume (наследует владельца из образа), chown -R не нужен.
exec gosu yabrowser yandex-browser-beta \
    --user-data-dir=/home/yabrowser/.config/yandex-browser \
    --no-first-run \
    --disable-blink-features=AutomationControlled \
    --disable-features=SiteIsolationForPasswordSites \
    "$@"