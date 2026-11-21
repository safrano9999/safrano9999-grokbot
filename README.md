# Grok Bot on Fedora 45

Run Grok Bot on an isolated Wayland desktop using rootless Podman. GitHub Actions publishes the private x86-64 image `ghcr.io/safrano9999/safrano9999-grokbot:latest`. Each successful build also gets a fixed `YYYY.MM.N` tag. The counter starts at 1 each UTC calendar month. Both tags point to the same image, and new configurations use `latest`.

The image uses the same digest-pinned Fedora base as `fedora45-ai-safrano9999`. Grok Bot 1.2.3-1 comes from the vendor's signed RPM repository. The browsers are installed first, followed by Grok Bot. The final layer contains the project scripts and configuration templates under `/usr/local/share/safrano9999-grokbot/`. Run `./config.sh` and `./run` from the host checkout.

Use English for repository documentation, identifiers, metadata, comments and user-facing messages.

## Included tools

The image includes Git, GitHub CLI (`gh`), jq, ripgrep, Python 3 with pip, Node.js with npm, Herdr 0.9.5, Chromium and Firefox. Firefox is the default for web links and HTML files. Document and media tools include Poppler, qpdf, Pandoc, LibreOffice Writer, Calc and Impress with headless support, ImageMagick and Fedora's `ffmpeg-free`. The Fedora package determines which FFmpeg codecs are available.

## Start the desktop

The Linux host needs rootless Podman, pasta, nftables, iproute2, util-linux and Python 3. The local window also requires KWin Wayland. Log in to the private registry with package read access. Grok has its own login inside the container.

```bash
podman login ghcr.io
podman pull ghcr.io/safrano9999/safrano9999-grokbot:latest
./config.sh
./run
```

The wizard creates local configuration files with mode 0600.

| Template | Local file | Settings |
| --- | --- | --- |
| `env.example` | `.env` | Tailscale switch and optional `TS_AUTHKEY`, entered at a hidden prompt |
| `config.conf_example` | `config.conf` | Work directory, default browser, time zone, root mode, MicroBin and display settings |
| `container.example` | `container.conf` | Image, container name, named volumes, browser profile storage, `ADDITIONAL_LINE` and optional `SHARED_FOLDER` entries |

Choose the default browser in `./config.sh` or set `GROKBOT_DEFAULT_BROWSER=firefox` or `GROKBOT_DEFAULT_BROWSER=chromium` in `config.conf`. The next launch applies the choice to the existing bot profile. Older configurations without this setting keep their browser association.

For the time zone, choose `UTC` (default), `CE(S)T` for Vienna with automatic daylight saving time, or `UTC+X` for a fixed offset in whole hours from -12 to +14, such as `+3`. The choice takes effect at the next start. An explicit `ADDITIONAL_LINE=Timezone=…` takes precedence.

### Work directory and shared folders

By default the launcher mounts the current user's entire `~/.grokbot` directory read-write at `/work`. This gives the bot access to native installation settings and `local-exec-daemon-credential.json`. Choose a directory whose contents the bot may read, change and send over the internet. To override it for one session, use `./run "/path/to/work directory"`. The bot profile lives in the separate `safrano9999-grokbot-home` volume. The launcher does not share the host home directory, session bus, SSH agent, X11 socket or Tailscale socket.

To share an additional host directory, configure `SHARED_FOLDER`. Press Enter to accept the initial suggestion `~/grokbot-share:/share:rw`, or press Ctrl+U followed by Enter to leave it empty. On subsequent runs, `new` adds `SHARED_FOLDER_02` and `skip` keeps the current list. The source directories must already exist. A host path on its own gets a writable mount at `/share/<directory-name>`. For an explicit target, use `/share` or a path below it. Give each share a separate target.

Example entries in `container.conf`:

```ini
SHARED_FOLDER=~/grokbot-share:/share/exchange:rw
SHARED_FOLDER_02=~/Documents:/share/documents:ro
```

The wizard runs in `--settings-only` mode. The launcher sets up the network and compositor at each start. It reads `ADDITIONAL_LINE`, `ADDITIONAL_LINE_02` and subsequent entries in file order. Supported directives are `ShmSize`, `PidsLimit`, `Memory`, `Ulimit`, `Label`, `Pull`, `Environment=NAME=VALUE`, `Annotation`, `HostName`, `Timezone`, `StopTimeout`, `LogDriver` and `LogOpt`. For example, `ADDITIONAL_LINE_02=PidsLimit=1024` sets the process limit. An unknown directive stops the launcher before the desktop starts.

### Desktop controls

The local window contains a separate Wayland desktop. Applications connect to its private display socket. KWin can also show the window on an X11 host session. In the combined local and noVNC mode, the shared desktop fills the local window and follows its size. Grok, browsers and terminals are separate windows on that desktop. Resize or maximize the outer window to change the visible area. Opening web links uses the configured default browser and its usual tab behavior. The browser icons explicitly open new windows.

At startup the launcher forwards the exported XKB keyboard settings when the calling environment supplies `XKB_DEFAULT_LAYOUT`. Otherwise it reads the active KDE or X11 keyboard layout and falls back to the system keyboard settings. The launcher prints the selected layout and its source. Both the private compositor and the container receive the selected settings. Restart the session to pick up a subsequent host layout change. To choose a layout for one session, start with `GROKBOT_KEYBOARD_LAYOUT=de ./run`. To keep it across launches, set `GROKBOT_KEYBOARD_LAYOUT=de` in `config.conf`. The command-line environment takes precedence.

The tab on the left opens an icon menu for Grok Bot, Firefox, Chromium and the foot terminal. Hover over an icon to see its name. Clicking an icon starts the application and closes the menu. The terminal opens in `/work`, where you can run tools such as `herdr`.

To upload an image, put it in a shared host directory. With the suggested `~/grokbot-share:/share:rw` mount, press Ctrl+L in the Firefox file dialog, enter `/share/` and select the image.

If Firefox covers Grok, double-click an empty part of Firefox's title bar to unmaximize it, drag it aside and click the Grok window. The outer title bar belongs to the whole desktop. Press F11 to leave Firefox full-screen mode.

## Local window and noVNC

| `GROKBOT_LOCAL_WINDOW` | `GROKBOT_NOVNC_ENABLED` | Display |
| --- | --- | --- |
| 1 | 0 | Local KWin window (default) |
| 1 | 1 | The same session in the local window and the browser |
| 0 | 1 | Browser session, including on a host without a graphical login |

When noVNC is enabled, the wizard asks for `GROKBOT_NOVNC_PUBLISH_PORT`. Leave it empty to keep noVNC on port 6080 inside the container. To connect from the host browser, enter a port such as `16080`, open `http://127.0.0.1:16080/` and click **Connect**. Choose separate host ports when publishing both noVNC and MicroBin. The launcher requires at least one display mode.

With noVNC enabled, labwc manages the Grok desktop inside the container. wayvnc captures its display and accepts input over a private Unix socket. The Grok launcher sits on the left. The browser also shows the movable noVNC controls on the right. Closing the browser tab disconnects the viewer. Quitting Grok Bot leaves the desktop open, and the Grok icon starts the app again. Close the outer local window or press Ctrl+C in the launcher to end the session.

The local noVNC port allows control without a password. If you expose it through a reverse proxy on an external domain, configure access control at the proxy. The backend expects the loopback upstream in the Host header and the original domain in `X-Forwarded-Host`. In a Caddy `reverse_proxy` block, use `header_up Host {upstream_hostport}` to set the upstream Host header.

## Browser profiles

Both browsers use `/home/bot`. Firefox creates new profiles under `~/.config/mozilla/firefox/` and uses `~/.mozilla/firefox/` if that directory already exists. Open `about:profiles` to see the active path. Chromium stores its profiles under `~/.config/chromium/`, usually in the `Default` subdirectory. Open `chrome://version` to see the active profile path.

Choose storage separately for each browser in `./config.sh`. Changes take effect on the next `./run`.

| Menu option | Stored value | Behavior |
| --- | --- | --- |
| tmpfs (default) | `tmpfs` | The profile and cache start empty and disappear when the container stops. Restarting the browser within the same desktop keeps its data. |
| Volume | `1` | The profile persists in `${CONTAINER_NAME}-firefox` or `${CONTAINER_NAME}-chromium`. |

For example, to keep the Firefox profile and use Chromium for a single session:

```ini
GROKBOT_FIREFOX_STORAGE=1
GROKBOT_CHROMIUM_STORAGE=tmpfs
```

An empty profile volume receives a one-time copy of the browser directory from the bot home. Switching storage modes preserves the volume's contents. Previously configured names in `GROKBOT_FIREFOX_VOLUME` and `GROKBOT_CHROMIUM_VOLUME` still select the persistent volume. Those volumes remain active until a new storage mode is selected.

## Root mode and file ownership

At the first prompt, Enter selects `GROKBOT_ROOTMODE=false`. The wizard keeps the saved choice on later runs. To change it, edit `GROKBOT_ROOTMODE` in `config.conf`. With `true`, Grok and the terminal run as UID 0 inside the rootless container. You can install packages with `dnf` in the writable system layer. The launcher removes that layer at the end of the session.

Podman maps the active container user (UID 1000 or 0) to the same host user in both modes. Files created with mode 0600 on a writable share therefore remain writable after switching modes. Explicit changes to ownership, ACLs or permissions still apply. A `:ro` mount remains read-only.

Root mode disables the inner Chromium sandbox for Grok/Electron and Chromium because they run as UID 0. Rootless Podman isolation, network filtering and NoNewPrivs remain active. Mounted profiles and shared folders persist across restarts.

## MicroBin

Set `GROKBOT_MICROBIN_ENABLED=true` to run MicroBin 2.1.0 in the same container for the duration of the desktop session. The default is `false`. The MicroBin icon opens `http://127.0.0.1:8080/` in the configured browser. Open `/pastalist` to see the list of pastes. To edit a paste later, select the editable option when creating it. The launcher uses the [original MicroBin icon](https://github.com/szabodanika/microbin/blob/v2.1.0/templates/assets/logo-square.png).

- `GROKBOT_MICROBIN_PUBLISH_PORT` defaults to empty. Enter a host port to publish the service on `127.0.0.1`. For example, port `18080` makes the list available at `http://127.0.0.1:18080/pastalist` on the host. The container browser always uses port 8080. If the host port is in use, choose another port or free it before starting.
- `GROKBOT_MICROBIN_STORAGE=tmpfs` (also the default when empty) stores pastes and attachments on a separate tmpfs at `/tmp/microbin`. Stopping the container clears it.
- `GROKBOT_MICROBIN_STORAGE=volume` mounts the named volume `grok-bot-microbin` at `/microbin`. Switching back to tmpfs preserves the volume's contents.

## Dedicated Tailscale node

Set `GROKBOT_TAILSCALE=1` to run a rootless userspace daemon in a separate container named `${CONTAINER_NAME}-tailscale`. The default is `0`. At first login, the launcher passes the configured auth key to the Tailscale CLI on standard input. The device identity lives in the dedicated `${CONTAINER_NAME}-tailscale` volume mounted at `/var/lib/tailscale`. The bot gets access to the local SOCKS5 proxy. Its environment, filesystem and profile do not contain the key or the state volume. After login, you can remove a one-time auth key from the local `.env` file.

The node keeps its identity between sessions. To log in manually without a saved key, run:

```bash
podman exec -it safrano9999-grokbot-tailscale tailscale --socket=/tmp/tailscaled.sock up --hostname=safrano9999-grokbot --accept-routes=false --accept-dns=false --shields-up
```

Once authorized, the bot can reach the tailnet destinations allowed for its node through SOCKS5 on `127.0.0.1:1055`. That includes hosts offering SSH if your tailnet rules allow them. Give the bot its own restricted device access. The daemon requires neither a TUN device nor network administration capabilities. To revoke access permanently, remove the node from the Tailscale admin console.

## Network and resource limits

A separate rootless network namespace uses the physical IPv4 uplink. The launcher applies its firewall before the bot starts. Outbound traffic is limited to public HTTP, HTTPS and HTTP/3, plus DNS to 1.1.1.1 and 9.9.9.9. The filter blocks private addresses, the Tailscale address range, link-local destinations, local routes and outbound SSH. IPv6 is limited to container loopback. MicroBin and noVNC each require an enabled service and an explicit host port to publish on IPv4 loopback.

The launcher sets no RAM limit by default. `ShmSize=0` allows shared memory under `/dev/shm` to grow as needed. By default the bot runs as UID 1000 with seccomp and NoNewPrivs. Chromium uses the SYS_CHROOT capability for its internal sandbox.

These settings apply when starting the container with `./run`. A native installation runs with the host user's permissions.
