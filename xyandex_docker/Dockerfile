FROM cr.yandex/mirror/ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Зеркало Яндекса; цикл переживёт и переезд на 24.04 (deb822)
RUN for f in /etc/apt/sources.list /etc/apt/sources.list.d/ubuntu.sources; do \
      if [ -f "$f" ]; then \
        sed -i 's|archive.ubuntu.com|mirror.yandex.ru|g; s|security.ubuntu.com|mirror.yandex.ru|g' "$f"; \
      fi; \
    done

RUN apt-get update && apt-get install -y --no-install-recommends \
      wget gnupg ca-certificates gosu \
      libnss3 libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 \
      libxkbcommon0 libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
      libgbm1 libasound2 libpulse0 libgl1-mesa-dri libglx-mesa0 libegl1 \
      fonts-liberation fonts-noto-color-emoji xdg-utils \
    && rm -rf /var/lib/apt/lists/*

ARG YANDEX_BROWSER_REFRESH=0
RUN Y_HOST="repo.yandex.ru" \
    && wget -q -O - "https://${Y_HOST}/yandex-browser/YANDEX-BROWSER-KEY.GPG" \
       | gpg --dearmor -o /usr/share/keyrings/yandex-browser.gpg \
    && echo "deb [arch=amd64 signed-by=/usr/share/keyrings/yandex-browser.gpg] https://${Y_HOST}/yandex-browser/deb beta main" \
       > /etc/apt/sources.list.d/yandex-browser.list \
    && apt-get update && apt-get install -y --no-install-recommends yandex-browser-beta \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /etc/opt/yandex/browser/policies/managed
COPY policies.json /etc/opt/yandex/browser/policies/managed/policies.json
RUN chmod 0755 /etc/opt/yandex/browser/policies /etc/opt/yandex/browser/policies/managed \
    && chmod 0644 /etc/opt/yandex/browser/policies/managed/policies.json

RUN useradd -m -u 1000 -s /bin/bash yabrowser \
    && mkdir -p /home/yabrowser/.config/yandex-browser \
    && chown -R yabrowser:yabrowser /home/yabrowser

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod 0755 /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
