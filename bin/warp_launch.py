"""Open one Warp tab that runs a command, via a generated single-tab launch configuration.

Warp types a launch config's command into the new session like user input, so its block starts
properly. Running it from a precmd hook instead skips Warp's Preexec, and Warp's input editor
then keeps capturing keys. Launch configs always open in a new window.
"""
import pathlib
import re
import subprocess
import threading
import time
import urllib.parse

LAUNCH_DIR = pathlib.Path.home() / ".warp" / "launch_configurations"
PREFIX = "zz-auto-"
KEEP_S = 10


def yq(s):
    return "'" + str(s).replace("'", "''") + "'"


def config_yaml(name, title, cwd, command):
    # Warp looks the file up by its name field, so it must equal the file stem.
    return "\n".join([
        "---",
        f"name: {yq(name)}",
        "windows:",
        "  - tabs:",
        f"      - title: {yq(title)}",
        "        layout:",
        f"          cwd: {yq(cwd)}",
        "          commands:",
        f"            - exec: {yq(command)}",
        "",
    ])


def config_path(title):
    slug = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
    return LAUNCH_DIR / f"{PREFIX}{slug}.yaml"


def open_tab(title, cwd, command):
    """Write the config, open it, and delete it once Warp has read it."""
    path = config_path(title)
    LAUNCH_DIR.mkdir(parents=True, exist_ok=True)
    path.write_text(config_yaml(path.stem, title, cwd, command))
    time.sleep(1)  # let Warp's watcher index the new file
    subprocess.run(["open", "warp://launch/" + urllib.parse.quote(path.name)], check=True)
    t = threading.Timer(KEEP_S, lambda: path.unlink(missing_ok=True))
    t.start()
    t.join()
