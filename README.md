# Grok Bot auf Fedora 45

GitHub Actions baut das private x86-64-Image `ghcr.io/safrano9999/safrano9999-grokbot:1.0.3`. Der Container verwendet dieselbe digestgebundene Fedora-Basis wie `fedora45-ai-safrano9999`. Grok Bot 1.0.3 stammt aus dem signierten RPM-Repository des Herstellers.

## Werkzeuge

Für Code und Daten enthält das Image Git, GitHub CLI (`gh`), jq, ripgrep, Python 3 mit pip und Node.js mit npm, Herdr 0.9.5 und den Chromium-Browser. Für Dokumente und Medien sind Poppler, qpdf, Pandoc, LibreOffice (Writer, Calc und Impress mit `--headless`), ImageMagick und Fedoras `ffmpeg-free` enthalten. Die verfügbaren FFmpeg-Codecs folgen dem Fedora-Paket.

## Desktop starten

Auf einem Linux-Desktop mit Rootless Podman, pasta, KWin Wayland, nftables, iproute2, util-linux und Python 3:

```bash
podman login ghcr.io
podman pull ghcr.io/safrano9999/safrano9999-grokbot:1.0.3
./config.sh
./run
```

`config.sh` verwendet die gemeinsame Konfigurationslogik mit `env.example` und speichert den Arbeitsordner in der lokalen `.env`. Mit `./run "/pfad/zum/arbeitsordner"` lässt er sich einmalig überschreiben. Die Container-Netzwerkregeln sind fest im Starter hinterlegt.

Der Login für die private Registry braucht Leserechte auf das Paket. Das Grok-Login erfolgt separat im Container. Der Starter öffnet einen eigenen Wayland-Desktop in einem Fenster. Die Anwendung erhält den Socket dieses Desktops. KWin kann das Fenster auch auf einer über X11 erreichbaren Sitzung anzeigen.

Der angegebene Ordner ist unter `/work` schreibbar. Ein eigenes Podman-Volume namens `safrano9999-grokbot-home` speichert das Bot-Profil. Wähle einen Arbeitsordner, dessen Inhalt der Bot lesen, verändern und über das Internet übertragen darf. Der Starter reicht das Host-Home, den Sitzungsbus, SSH-Agent, X11- und Tailscale-Sockets nicht durch.

## Eigener Tailscale-Knoten

`GROKBOT_TAILSCALE=1` in der lokalen `.env` startet beim nächsten `./run` einen Userspace-Daemon. Die Voreinstellung ist `0`. Benutzername, SSH-Agent und Tailscale-Anmeldung des Hosts werden nicht übernommen. Die Geräteidentität bleibt im Bot-Profil erhalten. Zum Anmelden während des Betriebs:

```bash
podman exec -it safrano9999-grokbot tailscale --socket=/run/bot/tailscaled.sock up --hostname=safrano9999-grokbot --accept-routes=false --accept-dns=false --shields-up
```

Nach Freigabe kann der Bot über SOCKS5 auf `127.0.0.1:1055` die für sein Gerät erlaubten Tailnet-Ziele erreichen. Das schließt Hosts mit SSH-Zugang ein, falls deine Tailnet-Regeln das erlauben. Weise dem Bot eine eigene, entsprechend eingeschränkte Gerätefreigabe zu. Der Daemon benötigt weder ein TUN-Gerät noch Netzwerk-Adminrechte. Zum dauerhaft wirksamen Entzug den Container-Knoten in der Tailscale-Administration entfernen.

## Netzwerk

Ein separater, rootloser Netzwerk-Namespace verwendet den physischen IPv4-Uplink. Der Starter richtet darin die Firewall ein, bevor er den Bot startet. Freigegeben sind öffentliches HTTP, HTTPS und HTTP/3 sowie DNS zu 1.1.1.1 und 9.9.9.9. Private Adressen, der Tailscale-Adressbereich, Link-Local, lokale Routen und ausgehendes SSH sind gesperrt. IPv6 ist auf den containerinternen Loopback beschränkt. Es werden keine Ports auf dem Host veröffentlicht.

Der Bot läuft als UID 1000 mit aktivem seccomp und NoNewPrivs. Chromium verwendet für seine eigene Sandbox die Capability SYS_CHROOT im Container.

Die Beschränkungen gelten für den Start mit `./run`. Die bereits auf dem Host installierte Anwendung hat weiterhin die Rechte ihres Host-Benutzers.
