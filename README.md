# Grok Bot auf Fedora 45

GitHub Actions baut das private x86-64-Image `ghcr.io/safrano9999/safrano9999-grokbot:latest`. Jeder erfolgreiche Image-Build erhält einen festen Tag nach `YYYY.MM.N`. Der Zähler beginnt jeden UTC-Kalendermonat bei 1. `latest` verweist zusätzlich auf dasselbe Image und ist das Preset für neue Konfigurationen. Der Container verwendet dieselbe digestgebundene Fedora-Basis wie `fedora45-ai-safrano9999`. Grok Bot 1.2.3-1 stammt aus dem signierten RPM-Repository des Herstellers.

Die versionierten Startskripte und Konfigurationsvorlagen liegen zusammen im letzten Image-Layer unter `/usr/local/share/safrano9999-grokbot/`. Darunter liegen Grok Bot und darunter die Browser. `./config.sh` und `./run` werden aus dem Checkout auf dem Host aufgerufen.

## Werkzeuge

Für Code und Daten enthält das Image Git, GitHub CLI (`gh`), jq, ripgrep, Python 3 mit pip und Node.js mit npm, Herdr 0.9.5 sowie Chromium und Firefox. Firefox ist die Vorgabe für Weblinks und HTML-Dateien. Für Dokumente und Medien sind Poppler, qpdf, Pandoc, LibreOffice (Writer, Calc und Impress mit `--headless`), ImageMagick und Fedoras `ffmpeg-free` enthalten. Die verfügbaren FFmpeg-Codecs folgen dem Fedora-Paket.

## Desktop starten

Auf einem Linux-Desktop mit Rootless Podman, pasta, KWin Wayland, nftables, iproute2, util-linux und Python 3:

```bash
podman login ghcr.io
podman pull ghcr.io/safrano9999/safrano9999-grokbot:latest
./config.sh
./run
```

`./config.sh` verarbeitet die drei üblichen Vorlagen. Die generierten Dateien bleiben lokal und haben beim Anlegen Modus 0600.

| Vorlage | Lokale Datei | Inhalt |
| --- | --- | --- |
| `env.example` | `.env` | Tailscale-Schalter und optionaler, verdeckt abgefragter `TS_AUTHKEY` |
| `config.conf_example` | `config.conf` | Host-Arbeitsordner, Standardbrowser, Zeitzone, Rootmode, MicroBin und Anzeige |
| `container.example` | `container.conf` | Image, Containername, Named Volumes, `ADDITIONAL_LINE` und optionale `SHARED_FOLDER` |

Wähle den Browser mit `./config.sh` oder setze in `config.conf` die Zeile `GROKBOT_DEFAULT_BROWSER=firefox` bzw. `GROKBOT_DEFAULT_BROWSER=chromium`. Beim nächsten `./run` wird die Auswahl im vorhandenen Bot-Profil angewendet. Ältere Konfigurationen ohne diese Zeile behalten ihre bisherige Browserzuordnung.

Für die Zeitzone bietet `./config.sh` drei Möglichkeiten. `UTC` ist die Vorgabe, `CE(S)T` folgt der Sommer- und Winterzeit in Wien, und `UTC+X` fragt nach einem festen UTC-Abstand in ganzen Stunden von −12 bis +14 (z. B. `+3`). Die Auswahl gilt ab dem nächsten Start. Eine explizite `ADDITIONAL_LINE=Timezone=…` hat weiterhin Vorrang.

`./run "/pfad/zum/arbeitsordner"` überschreibt den konfigurierten Bind-Mount für einen Start. Der Desktop-Starter verarbeitet `ADDITIONAL_LINE`, `ADDITIONAL_LINE_02` usw. in Dateireihenfolge. Unterstützt sind `ShmSize`, `PidsLimit`, `Memory`, `Ulimit`, `Label`, `Pull`, `Environment=NAME=WERT`, `Annotation`, `HostName`, `Timezone`, `StopTimeout`, `LogDriver` und `LogOpt`, zum Beispiel `ADDITIONAL_LINE_02=PidsLimit=1024`. Unbekannte Direktiven führen vor dem Start zu einer Fehlermeldung. Der Konfigurator verwendet für diesen Desktop den Modus `--settings-only`. Das Netzwerk und der Wayland-Compositor werden bei jedem Start durch `./run` eingerichtet.

Zusätzliche Host-Ordner kannst du in `./config.sh` unter `SHARED_FOLDER` freigeben. Beim ersten Eintrag übernimmt Enter den Vorschlag `~/grokbot-share:/share:rw`. Für eine leere Freigabe lösche die Vorgabe mit Strg+U und drücke Enter. Bei einer vorhandenen Freigabe legt `new` beim nächsten Aufruf `SHARED_FOLDER_02` an, `skip` behält die Liste bei. Die Ordner müssen auf dem Host bereits existieren. Ein einzelner Hostpfad erscheint unter `/share/<Ordnername>` mit Schreibzugriff. Ein explizites Ziel kann `/share` selbst oder ein Pfad darunter sein. Für mehrere Freigaben wähle für jede ein eigenes Ziel unter `/share`, wie im Beispiel unten.

Beispiele für die lokale `container.conf`:

```ini
SHARED_FOLDER=~/grokbot-share:/share/austausch:rw
SHARED_FOLDER_02=~/Dokumente:/share/dokumente:ro
```

Der Login für die private Registry braucht Leserechte auf das Paket. Das Grok-Login erfolgt separat im Container. Der Starter öffnet einen eigenen Wayland-Desktop in einem Fenster. Die Anwendung erhält den Socket dieses Desktops. KWin kann das Fenster auch auf einer über X11 erreichbaren Sitzung anzeigen.

Die Lasche am linken Rand des Bot-Fensters öffnet ein Menü mit Icons für Grok Bot, Firefox, Chromium und das Terminal `foot`. Der Name erscheint beim Überfahren mit der Maus. Ein Klick startet das Programm und klappt das Menü ein. Das Terminal startet in `/work`, dort kannst du z. B. `herdr` aufrufen.

Für einen Bild-Upload kopiere die Datei auf dem Host in einen freigegebenen Ordner. Bei der Vorgabe `~/grokbot-share:/share:rw` öffnest du im Firefox-Dateidialog mit `Strg+L` den Pfad `/share/` und wählst das Bild aus.

Verdeckt Firefox den Bot, doppelklicke bei maximiertem Firefox auf eine freie Stelle seiner Titelleiste. Ziehe Firefox zur Seite und klicke ins Grok-Fenster. Die äußere Titelleiste gehört dem gesamten verschachtelten Desktop. Im Firefox-Vollbild blendet `F11` die Titelleiste wieder ein.

Der Starter bindet standardmäßig den gesamten vorhandenen Ordner `~/.grokbot` des startenden Benutzers schreibbar unter `/work` ein. Damit sind dort auch die Einstellungen und die Datei `local-exec-daemon-credential.json` der nativen Installation für den Bot zugänglich. Ein eigenes Podman-Volume namens `safrano9999-grokbot-home` speichert das Bot-Profil. Wähle einen Arbeitsordner, dessen Inhalt der Bot lesen, verändern und über das Internet übertragen darf. Der Starter reicht das Host-Home, den Sitzungsbus, SSH-Agent, X11- und Tailscale-Sockets nicht durch.

## Lokales Fenster und noVNC

| `GROKBOT_LOCAL_WINDOW` | `GROKBOT_NOVNC_ENABLED` | Anzeige |
| --- | --- | --- |
| 1 | 0 | Lokales KWin-Fenster (Vorgabe) |
| 1 | 1 | Dieselbe Sitzung im Fenster und im Browser |
| 0 | 1 | Sitzung im Browser, auch auf einem Host ohne grafische Anmeldung |

Bei aktiviertem noVNC fragt `./config.sh` nach `GROKBOT_NOVNC_PUBLISH_PORT`. Leer bleibt der Dienst auf dem Loopback des Containers unter Port 6080. Für den Host-Browser gib z. B. `16080` ein und öffne `http://127.0.0.1:16080/`. Klicke auf **Verbinden**. MicroBin und noVNC benötigen bei gleichzeitiger Veröffentlichung unterschiedliche Host-Ports. Beide Anzeigemodi auszuschalten beendet den Starter mit einer Fehlermeldung.

Bei noVNC verwaltet labwc den Grok-Desktop im Container. wayvnc erfasst seinen Bildschirminhalt und empfängt Eingaben über einen privaten Unix-Socket. Links öffnet die Grok-Lasche Grok Bot, Firefox, Chromium und foot. Rechts sitzt im Browser die verschiebbare noVNC-Steuerung. Das Schließen des Browser-Tabs trennt die Verbindung. Beim Beenden von Grok Bot bleibt der Desktop offen. Über das Grok-Icon startet die App erneut. Das Schließen des äußeren lokalen Fensters oder Strg+C im Starter beendet die Sitzung.

Der lokale noVNC-Port erlaubt die Bedienung ohne Passwort. Für einen Reverse Proxy mit externer Domain gehört eine Zugangskontrolle vor den Dienst. Das Backend erwartet den Host-Header des Loopback-Upstreams und beim Zugriff über einen Proxy die ursprüngliche Domain in `X-Forwarded-Host`. Bei Caddy setzt `header_up Host {upstream_hostport}` im `reverse_proxy`-Block den Upstream-Host.

## Browserprofile

Beide Browser verwenden `/home/bot`. Firefox legt neue Profile unter `~/.config/mozilla/firefox/` an und verwendet ein bestehendes `~/.mozilla/firefox/` weiter. Den konkreten Profilordner zeigt `about:profiles`. Chromium verwendet `~/.config/chromium/`, üblicherweise mit dem Unterordner `Default`. Unter `chrome://version` steht der aktive Profilpfad.

In `./config.sh` wählst du für Firefox und Chromium getrennt zwischen `tmpfs` und `1`. Die Auswahl gilt ab dem nächsten `./run`.

| Wert | Verhalten |
| --- | --- |
| `tmpfs` (Vorgabe) | Profil und Browser-Cache starten leer und verfallen beim Beenden des Containers. Ein Browser-Neustart im selben Desktop behält die Daten. |
| `1` | Das Profil bleibt im eigenen Podman-Volume `${CONTAINER_NAME}-firefox` bzw. `${CONTAINER_NAME}-chromium` erhalten. |

Beispiel für ein dauerhaftes Firefox-Profil und ein flüchtiges Chromium-Profil:

```ini
GROKBOT_FIREFOX_STORAGE=1
GROKBOT_CHROMIUM_STORAGE=tmpfs
```

Ein neues leeres Profil-Volume übernimmt einmalig den bisherigen Browserordner aus dem Bot-Home. Ein vorhandenes Volume behält seine Daten beim Wechsel zwischen den Modi. Frühere explizite Volumenamen aus `GROKBOT_FIREFOX_VOLUME` und `GROKBOT_CHROMIUM_VOLUME` verwendet der Starter weiterhin im dauerhaften Modus. Ohne neue Speicherauswahl bleiben diese Volumes aktiv.

## Rootmode und Dateirechte

Bei der ersten Abfrage übernimmt Enter `GROKBOT_ROOTMODE=false`. Weitere Aufrufe von `./config.sh` behalten die gespeicherte Auswahl. Zum Umstellen ändere `GROKBOT_ROOTMODE` in der lokalen `config.conf`. Mit `true` laufen Grok und das Terminal als UID 0 im rootlosen Container. Die beschreibbare Systemschicht erlaubt Paketinstallationen per `dnf` und wird am Sitzungsende entfernt. Podman bildet in beiden Modi den aktiven Benutzer (UID 1000 bzw. 0) auf denselben Host-Benutzer ab. Dadurch bleiben auch regulär angelegte Dateien mit Modus 0600 auf einer schreibbaren Freigabe nach dem Wechsel bearbeitbar. Explizites Ändern von Eigentümer, ACL oder Modus gilt weiterhin. Ein `:ro`-Mount bleibt schreibgeschützt.

Rootmode schaltet die innere Chromium-Sandbox für Grok/Electron und Chromium ab, da beide als UID 0 starten. Die rootlose Podman-Isolation, der Netzwerkfilter und NoNewPrivs gelten weiterhin. Gemountete Profile und Freigaben überleben den Neustart.

## MicroBin

`./config.sh` fragt nach `GROKBOT_MICROBIN_ENABLED` (Vorgabe `false`). Bei `true` läuft MicroBin 2.1.0 während der Grok-Sitzung im selben Container unter `http://127.0.0.1:8080`. Bei aktiviertem MicroBin öffnet dessen Icon die Startseite im eingestellten Standardbrowser. Die Grafik stammt aus [MicroBin 2.1.0](https://github.com/szabodanika/microbin/blob/v2.1.0/templates/assets/logo-square.png). Die Paste-Liste ist unter `/pastalist` erreichbar. Für einen veränderbaren Paste wähle beim Anlegen die Bearbeitungsoption.

- `GROKBOT_MICROBIN_PUBLISH_PORT` hat keinen Vorgabewert. Nur eine explizite Portnummer richtet am Host eine TCP-Freigabe auf `127.0.0.1` ein. Bei `18080` verwende im Host-Browser `http://127.0.0.1:18080/pastalist`. Im Grok-Browser bleibt es bei Port 8080. Ein bereits belegter Host-Port muss vor dem Start freigegeben oder geändert werden.
- `GROKBOT_MICROBIN_STORAGE=tmpfs` (auch bei leerem Feld) speichert Pastes und Anhänge unter `/tmp/microbin` auf einem eigenen tmpfs. Nach dem Containerstopp ist es leer.
- `GROKBOT_MICROBIN_STORAGE=volume` verwendet das Named Volume `grok-bot-microbin` unter `/microbin`. Beim Wechsel auf tmpfs bleibt der Inhalt des Volumes erhalten.

## Eigener Tailscale-Knoten

`GROKBOT_TAILSCALE=1` startet einen rootlosen Userspace-Daemon in einem eigenen Container namens `${CONTAINER_NAME}-tailscale`. Voreingestellt ist `0`. Beim ersten Start übergibt der Starter den konfigurierten Auth-Key per Standardeingabe an die Tailscale-CLI. Die Geräteidentität liegt im separaten Named Volume `${CONTAINER_NAME}-tailscale` unter `/var/lib/tailscale`. Der Bot erhält nur den lokalen SOCKS5-Zugang. Seine Umgebung, sein Dateisystem und sein Profil enthalten den Key und das State-Volume nicht. Nach erfolgreicher Anmeldung kann der einmalige Auth-Key aus der lokalen `.env` entfernt werden.

Der Knoten behält seine Identität zwischen Starts. Die manuelle Anmeldung ohne gespeicherten Key ist ebenfalls möglich:

```bash
podman exec -it safrano9999-grokbot-tailscale tailscale --socket=/tmp/tailscaled.sock up --hostname=safrano9999-grokbot --accept-routes=false --accept-dns=false --shields-up
```

Nach Freigabe kann der Bot über SOCKS5 auf `127.0.0.1:1055` die für sein Gerät erlaubten Tailnet-Ziele erreichen. Das schließt Hosts mit SSH-Zugang ein, falls deine Tailnet-Regeln das erlauben. Weise dem Bot eine eigene, entsprechend eingeschränkte Gerätefreigabe zu. Der Daemon benötigt weder ein TUN-Gerät noch Netzwerk-Adminrechte. Zum dauerhaft wirksamen Entzug den Container-Knoten in der Tailscale-Administration entfernen.

## Netzwerk

Ein separater, rootloser Netzwerk-Namespace verwendet den physischen IPv4-Uplink. Der Starter richtet darin die Firewall ein, bevor er den Bot startet. Freigegeben sind öffentliches HTTP, HTTPS und HTTP/3 sowie DNS zu 1.1.1.1 und 9.9.9.9. Private Adressen, der Tailscale-Adressbereich, Link-Local, lokale Routen und ausgehendes SSH sind gesperrt. IPv6 ist auf den containerinternen Loopback beschränkt. MicroBin und noVNC werden jeweils nur bei aktiviertem Dienst und ausdrücklich konfiguriertem Host-Port auf dem IPv4-Loopback veröffentlicht.

Der Starter setzt standardmäßig kein RAM-Limit. Mit `ShmSize=0` kann der gemeinsam genutzte Speicher unter `/dev/shm` nach Bedarf wachsen.

Standardmäßig läuft der Bot als UID 1000 mit aktivem seccomp und NoNewPrivs. Chromium verwendet für seine eigene Sandbox die Capability SYS_CHROOT im Container.

Die Beschränkungen gelten für den Start mit `./run`. Die bereits auf dem Host installierte Anwendung hat weiterhin die Rechte ihres Host-Benutzers.
