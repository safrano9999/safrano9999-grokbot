"""Print XKB defaults for a private desktop using the host session's layout."""
import configparser
import json
import os
from pathlib import Path
import re
import subprocess
import sys


def query(*args):
    try:
        return subprocess.check_output(args, stderr=subprocess.DEVNULL, timeout=2,
                                       text=True).strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def kde_layout():
    config = configparser.ConfigParser(interpolation=None, strict=False)
    try:
        config.read(Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "kxkbrc")
    except configparser.Error:
        config.clear()
    group = config["Layout"] if config.has_section("Layout") else {}
    layouts = group.get("LayoutList", "").split(",")
    variants = group.get("VariantList", "").split(",")
    # KWin exposes the active group and its XKB short name. The friendly
    # display name can be localized and is unsuitable for configuring XKB.
    call = ["busctl", "--user", "--json=short", "call", "org.kde.keyboard",
            "/Layouts", "org.kde.KeyboardLayouts"]
    current = query(*call, "getLayout")
    if current:
        index = json.loads(current)["data"][0]
        listing = query(*call, "getLayoutsList")
        active = json.loads(listing)["data"][0] if listing else []
        if 0 <= index < len(active) and active[index][0]:
            layout = active[index][0]
            variant = variants[index] if index < len(variants) and layouts[index:index + 1] == [layout] else ""
            return dict(layout=layout, variant=variant, model=group.get("Model"), options=group.get("Options"))
    if layouts[0] and group.get("Use", "true").lower() != "false":
        return dict(layout=layouts[0], variant=variants[0], model=group.get("Model"), options=group.get("Options"))
    return {}


def session_layout():
    if "KDE" in os.environ.get("XDG_CURRENT_DESKTOP", "").upper().split(":"):
        settings = kde_layout()
        if settings:
            return settings
    session_type = os.environ.get("XDG_SESSION_TYPE")
    wayland = Path(os.environ.get("XDG_RUNTIME_DIR", "/run")) / os.environ.get("WAYLAND_DISPLAY", "wayland-0")
    if os.environ.get("DISPLAY") and (session_type == "x11" or (session_type != "wayland" and not wayland.is_socket())):
        settings = {}
        for line in query("setxkbmap", "-query").splitlines():
            key, sep, value = line.partition(":")
            if sep:
                settings[key.strip()] = value.strip()
        if settings.get("layout"):
            return settings
    return {}


def system_layout():
    properties = ["Layout", "Variant", "Options", "Model"]
    result = query("busctl", "--system", "--json=short", "get-property", "org.freedesktop.locale1",
                   "/org/freedesktop/locale1", "org.freedesktop.locale1", *["X11" + p for p in properties])
    return {p.lower(): json.loads(line)["data"] for p, line in zip(properties, result.splitlines())}


def main():
    fields = ("layout", "variant", "options", "model", "rules")
    environment = {key: os.environ.get("XKB_DEFAULT_" + key.upper()) for key in fields}
    override = os.environ.get("GROKBOT_KEYBOARD_LAYOUT")
    if override:
        if not re.fullmatch(r"[a-zA-Z0-9_-]+(?:,[a-zA-Z0-9_-]+)*", override):
            raise SystemExit("GROKBOT_KEYBOARD_LAYOUT expects an XKB layout code such as de.")
        print(f"Keyboard layout: {override} (launcher override)", file=sys.stderr)
        print(f"XKB_DEFAULT_LAYOUT={override}")
        # Clear a variant inherited from a different host layout in both compositors.
        variant = environment["variant"] if environment["layout"] == override else ""
        print(f"XKB_DEFAULT_VARIANT={variant or ''}")
        return
    if environment["layout"]:
        settings = environment
        source = "launcher environment"
    else:
        settings = session_layout()
        source = "desktop session"
        if not settings:
            settings = system_layout()
            source = "system keyboard settings"
    if settings.get("layout"):
        print(f"Keyboard layout: {settings['layout']} ({source})", file=sys.stderr)
    else:
        print("Keyboard layout: using compositor defaults (host layout unavailable)", file=sys.stderr)
    for field in fields:
        key = "XKB_DEFAULT_" + field.upper()
        value = settings.get(field, environment[field])
        if value and "\n" not in value and "\r" not in value:
            print(f"{key}={value}")


if __name__ == "__main__":
    main()
