FROM registry.fedoraproject.org/fedora:45@sha256:c15d8d6067038f1d6b10d8e1b8440f787a474fe6dc641ef77a5c74b1bf01a05d
RUN --mount=type=cache,target=/var/cache/libdnf5 \
    dnf -y --setopt=install_weak_deps=False install \
      alsa-lib mesa-dri-drivers mesa-libgbm libxkbcommon libXdamage \
      liberation-sans-fonts dbus-daemon shadow-utils xdg-utils \
      git gh jq ripgrep python3 python3-pip nodejs npm && \
    useradd --create-home --uid 1000 bot && install -d -o bot -g bot /work /run/bot && \
    chmod 700 /run/bot
WORKDIR /work

RUN --mount=type=cache,target=/var/cache/libdnf5 \
    dnf -y --setopt=install_weak_deps=False install \
      poppler-utils qpdf pandoc-cli libreoffice-writer libreoffice-calc libreoffice-impress \
      ImageMagick ffmpeg-free

COPY tailscale.repo /etc/yum.repos.d/tailscale.repo
RUN --mount=type=cache,target=/var/cache/libdnf5 \
    dnf -y --setopt=install_weak_deps=False install tailscale && \
    install -d -o bot -g bot /var/lib/tailscale

# Pinned upstream Herdr release for Linux amd64.
RUN curl -fLsS --retry 3 https://github.com/herdrdev/herdr/releases/download/v0.9.5/herdr-linux-x86_64 -o /usr/local/bin/herdr && \
    echo '14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d  /usr/local/bin/herdr' | sha256sum -c - && \
    chmod 0755 /usr/local/bin/herdr

RUN curl -fLsS --retry 3 https://github.com/szabodanika/microbin/releases/download/v2.1.0/microbin-v2.1.0-x86_64-unknown-linux-musl.tar.gz -o /tmp/microbin.tar.gz && \
    echo '3d6285b4520340c0611875916a7b1dbfa880973541f044c3d18efce799725f45  /tmp/microbin.tar.gz' | sha256sum -c - && \
    tar -xzf /tmp/microbin.tar.gz -C /usr/local/bin microbin && \
    rm /tmp/microbin.tar.gz && install -d -m 0700 -o bot -g bot /microbin

RUN --mount=type=cache,target=/var/cache/libdnf5 \
    dnf -y --setopt=install_weak_deps=False install labwc wayvnc novnc python3-websockify

# Install both browsers together, immediately below the Grok Bot package.
RUN --mount=type=cache,target=/var/cache/libdnf5 \
    dnf -y --setopt=install_weak_deps=False install chromium firefox google-noto-color-emoji-fonts foot gtk-layer-shell python3-gobject-base gobject-introspection

# Keep the versioned Grok package above the browser binaries.
ARG GROK_VERSION=1.3.0-1
RUN --mount=type=cache,target=/var/cache/libdnf5 \
    --mount=type=bind,source=grok-bot.repo,target=/tmp/grok-bot.repo \
    install -m 0644 /tmp/grok-bot.repo /etc/yum.repos.d/grok-bot.repo && \
    dnf -y --setopt=install_weak_deps=False install "grok-bot-${GROK_VERSION}.x86_64"

# Local scripts and desktop policy are the final, independently cacheable layer.
RUN --mount=type=bind,target=/src \
    scripts=/usr/local/share/safrano9999-grokbot && \
    install -d "$scripts/config" && \
    install -m 0755 /src/run /src/config.sh /src/with-browser /src/bwrap /src/desktop-session /src/novnc-server /src/launcher-menu "$scripts/" && \
    install -m 0644 /src/config/keyboard.py "$scripts/config/" && \
    install -m 0755 /src/config/config.sh "$scripts/config/" && \
    install -m 0644 /src/microbin-logo.png /src/microbin-LICENSE /src/env.example /src/config.conf_example /src/container.example "$scripts/" && \
    grep -Fq "readSetting('controlbar_pos') === 'right'" /usr/share/novnc/app/ui.js && \
    sed -i "s/readSetting('controlbar_pos') === 'right'/readSetting('controlbar_pos', 'right') === 'right'/" /usr/share/novnc/app/ui.js && \
    install -m 0755 /src/grok-bot-launch /usr/local/bin/grok-bot-launch && \
    sed -i 's|^Exec=grok-bot -- %U$|Exec=/usr/local/bin/grok-bot-launch -- %U|' /usr/share/applications/grok-bot.desktop && \
    grep -Fxq 'Exec=/usr/local/bin/grok-bot-launch -- %U' /usr/share/applications/grok-bot.desktop && \
    ln -s "$scripts/bwrap" /usr/local/bin/bwrap && \
    ln -s "$scripts/with-browser" /usr/local/bin/with-browser && \
    desktop=$(rpm -ql firefox | sed -nE 's@^/usr/share/applications/((org\.mozilla\.)?firefox\.desktop)$@\1@p') && \
    test -f "/usr/share/applications/$desktop" && test -n "$desktop" && \
    install -d /etc/xdg && printf '%s\n' '[Default Applications]' \
      "x-scheme-handler/http=$desktop;" "x-scheme-handler/https=$desktop;" \
      "text/html=$desktop;" "application/xhtml+xml=$desktop;" > /etc/xdg/mimeapps.list

ENV HOME=/home/bot XDG_RUNTIME_DIR=/run/bot WAYLAND_DISPLAY=wayland-0 XDG_SESSION_TYPE=wayland
USER bot
ENTRYPOINT ["/usr/local/bin/with-browser","dbus-run-session","--","/usr/local/share/safrano9999-grokbot/desktop-session"]
