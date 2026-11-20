FROM registry.fedoraproject.org/fedora:45@sha256:c15d8d6067038f1d6b10d8e1b8440f787a474fe6dc641ef77a5c74b1bf01a05d
COPY grok-bot.repo /etc/yum.repos.d/grok-bot.repo
COPY tailscale.repo /etc/yum.repos.d/tailscale.repo
ARG GROK_VERSION=1.2.3-1
RUN dnf -y --setopt=install_weak_deps=False install \
      "grok-bot-${GROK_VERSION}.x86_64" alsa-lib mesa-dri-drivers mesa-libgbm \
      libxkbcommon libXdamage liberation-sans-fonts dbus-daemon chromium firefox \
      shadow-utils xdg-utils git gh jq ripgrep python3 python3-pip nodejs npm \
      poppler-utils qpdf pandoc-cli libreoffice-writer libreoffice-calc libreoffice-impress \
      ImageMagick ffmpeg-free tailscale && dnf clean all && \
    useradd --create-home --uid 1000 bot && \
    install -d -o bot -g bot /work /run/bot /var/lib/tailscale && chmod 700 /run/bot
# System-wide defaults also apply to existing home volumes without a user override.
RUN desktop=$(rpm -ql firefox | sed -nE 's@^/usr/share/applications/((org\.mozilla\.)?firefox\.desktop)$@\1@p') && \
    test -f "/usr/share/applications/$desktop" && test -n "$desktop" && \
    install -d /etc/xdg && printf '%s\n' '[Default Applications]' \
      "x-scheme-handler/http=$desktop;" "x-scheme-handler/https=$desktop;" \
      "text/html=$desktop;" "application/xhtml+xml=$desktop;" > /etc/xdg/mimeapps.list
# Pinned upstream Herdr release for Linux amd64.
RUN curl -fLsS --retry 3 https://github.com/herdrdev/herdr/releases/download/v0.9.5/herdr-linux-x86_64 -o /usr/local/bin/herdr && \
    echo '14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d  /usr/local/bin/herdr' | sha256sum -c - && \
    chmod 0755 /usr/local/bin/herdr
ENV HOME=/home/bot XDG_RUNTIME_DIR=/run/bot WAYLAND_DISPLAY=wayland-0 XDG_SESSION_TYPE=wayland
USER bot
WORKDIR /work
ENTRYPOINT ["dbus-run-session","--","/usr/bin/grok-bot","--ozone-platform=wayland","--disable-gpu"]
