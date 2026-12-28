#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# 0. Дисплей хоста (XWayland). Раскладку/буфер ведёт хост — Alt+Shift работает.
if [ -z "${DISPLAY:-}" ]; then
  echo "DISPLAY не задан (нужна X11/XWayland-сессия)" >&2; exit 1
fi
DISP_NUM="${DISPLAY#:}"; DISP_NUM="${DISP_NUM%%.*}"
XSOCK="/tmp/.X11-unix/X${DISP_NUM}"

# 1. Сборка (явный buildx: обход алиаса docker build на Fedora)
docker buildx build --load -t yabro-squid ./squid
docker buildx build --load -t yabro-browser .

# 2. Сети: internal — без выхода наружу; egress — только для прокси
docker network inspect yabro-net    >/dev/null 2>&1 || docker network create --internal yabro-net
docker network inspect yabro-egress >/dev/null 2>&1 || docker network create yabro-egress

# 3. Прокси (две сети)
docker rm -f yabro-squid >/dev/null 2>&1 || true
docker run -d --name yabro-squid \
  --network yabro-net \
  --restart unless-stopped \
  --cap-drop=ALL --cap-add=SETUID --cap-add=SETGID \
  --security-opt no-new-privileges \
  yabro-squid
docker network connect yabro-egress yabro-squid

# 4. Seccomp-профиль для песочницы Chromium
if [ ! -f chrome.json ]; then
  curl -fsSL -o chrome.json \
    https://raw.githubusercontent.com/jessfraz/dotfiles/master/etc/docker/seccomp/chrome.json
  python3 - <<'PY'
import json
p = json.load(open("chrome.json"))
p["defaultErrnoRet"] = 38
json.dump(p, open("chrome.json", "w"), indent=2)
PY
fi

# 5. Доступ к X хоста (вместо Xephyr). Грант только вашему UID, отзываем при выходе.
xhost +SI:localuser:"$(id -un)" >/dev/null
trap 'xhost -SI:localuser:"$(id -un)" >/dev/null 2>&1 || true' EXIT

# 6. Браузер: общий X хоста + ВАШ существующий профиль
mkdir -p "$HOME/yabrowser_profile"
docker run --rm --name yabro-browser \
  --network yabro-net \
  --init \
  --shm-size=1g \
  --cap-drop=ALL --cap-add=SETUID --cap-add=SETGID \
  --security-opt no-new-privileges \
  --security-opt seccomp="$PWD/chrome.json" \
  --security-opt label=disable \
  -e DISPLAY="$DISPLAY" \
  -v "$XSOCK:$XSOCK" \
  -v "$HOME/yabrowser_profile:/home/yabrowser/.config/yandex-browser" \
  yabro-browser "$@"
  # Опционально звук (PipeWire/Pulse хоста; микрофон запрещён политикой):
  # -e PULSE_SERVER=unix:/tmp/pulse/native \
  # -v "${XDG_RUNTIME_DIR}/pulse/native:/tmp/pulse/native" \
  # Опционально загрузки на хост (UID 1000 совпадает с вашим; mkdir заранее):
  # -v "$HOME/Downloads/yabro:/home/yabrowser/Downloads" \