#!/usr/bin/env bash
# Быстрый запуск изолированного браузера.
# Предполагает, что образы уже собраны (./run.sh выполнен хотя бы раз).
set -euo pipefail
cd "$(dirname "$0")"

if [ -z "${DISPLAY:-}" ]; then
  echo "DISPLAY не задан (нужна X11/XWayland-сессия)" >&2; exit 1
fi
DISP_NUM="${DISPLAY#:}"; DISP_NUM="${DISP_NUM%%.*}"
XSOCK="/tmp/.X11-unix/X${DISP_NUM}"

# Сети (создать если нет)
docker network inspect yabro-net    >/dev/null 2>&1 || docker network create --internal yabro-net
docker network inspect yabro-egress >/dev/null 2>&1 || docker network create yabro-egress

# Прокси (запустить если не запущен)
if ! docker ps -q -f name=^yabro-squid$ | grep -q .; then
  docker run -d --name yabro-squid \
    --network yabro-net \
    --restart unless-stopped \
    --cap-drop=ALL --cap-add=SETUID --cap-add=SETGID \
    --security-opt no-new-privileges \
    yabro-squid >/dev/null
  docker network connect yabro-egress yabro-squid >/dev/null || true
fi

# Seccomp-профиль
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

# Доступ к X хоста
xhost +SI:localuser:"$(id -un)" >/dev/null
trap 'xhost -SI:localuser:"$(id -un)" >/dev/null 2>&1 || true' EXIT

mkdir -p "$HOME/yabrowser_profile"

# Браузер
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
