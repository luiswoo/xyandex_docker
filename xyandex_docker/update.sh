#!/usr/bin/env bash
# Обновление браузера до актуальной версии из репо Яндекса.
# Зависимости берутся из кэша, пересобирается только слой с браузером.
set -euo pipefail
cd "$(dirname "$0")"
echo "Обновление Яндекс.Браузера..."
docker buildx build --load \
  --build-arg YANDEX_BROWSER_REFRESH="$(date +%s)" \
  -t yabro-browser .
echo "Готово. Запустите ./launch.sh"
