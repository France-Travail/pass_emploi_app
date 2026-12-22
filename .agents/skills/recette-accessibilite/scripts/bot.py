#!/usr/bin/env python3
"""Pilotage externe d'un AVD dédié, sans lecture de l'arbre de l'application."""
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import tempfile
import time

PACKAGE = "com.google.android.marvin.talkback"
SERVICE = PACKAGE + "/.TalkBackService"
TALKBACK_SERVICES = (SERVICE, PACKAGE + "/" + PACKAGE + ".TalkBackService")
SERVICES = "secure enabled_accessibility_services"
ENABLED = "secure accessibility_enabled"
FONT = "system font_scale"
ROTATION = "system user_rotation"
AUTO = "system accelerometer_rotation"
KEYS = (SERVICES, ENABLED, FONT, ROTATION, AUTO)


class Bot:
    def __init__(self, serial, name):
        if not re.fullmatch(r"emulator-\d+", serial):
            raise ValueError("Un émulateur Android est requis")
        self.serial = serial
        self.name = name
        actual = self.adb("emu", "avd", "name").splitlines()[0]
        if actual != name:
            raise ValueError(f"{serial} correspond à {actual}, AVD attendu {name}")
        self.backup = Path(tempfile.gettempdir()) / f"1j1s-{serial}-settings.json"

    def adb(self, *args):
        data = subprocess.check_output(["adb", "-s", self.serial, *args], timeout=12).decode().strip()
        if data.startswith("KO:"):
            raise RuntimeError(data)
        return data

    def shell(self, *args):
        return self.adb("shell", shlex.join(args))

    def settings(self):
        return {key: self.shell("settings", "get", *key.split()) for key in KEYS}

    def write(self, key, value):
        if value == "null":
            self.shell("settings", "delete", *key.split())
        else:
            self.shell("settings", "put", *key.split(), value)

    def start(self):
        # Une interruption doit laisser le même point de restauration à la prochaine invocation.
        initial = self.settings()
        with self.backup.open("x") as out:
            os.chmod(self.backup, 0o600)
            json.dump({"avd": self.name, "settings": initial}, out)
        print(f"État initial sauvegardé dans {self.backup}")

    def initial(self):
        saved = json.loads(self.backup.read_text())
        if saved["avd"] != self.name or set(saved["settings"]) != set(KEYS):
            raise ValueError("La sauvegarde ne correspond pas à cet AVD")
        return saved["settings"]

    def apply(self, target):
        current = self.settings()
        for key in (FONT, AUTO, ROTATION, SERVICES, ENABLED):
            if key in target and current[key] != target[key]:
                self.write(key, target[key])
        for _ in range(10):
            time.sleep(.2)
            observed = self.settings()
            if all(observed[key] == value for key, value in target.items()):
                return
        raise RuntimeError("Réglages non confirmés. Sauvegarde conservée pour restore.")

    def configure(self, args):
        self.initial()
        target = {}
        if args.scale:
            target[FONT] = str(args.scale / 100)
        if args.orientation:
            target[AUTO] = "0"
            target[ROTATION] = "0" if args.orientation == "portrait" else "1"
        if args.talkback:
            services = self.settings()[SERVICES]
            target[SERVICES], target[ENABLED] = talkback_settings(services, args.talkback == "on")
            if args.talkback == "on" and not self.shell("pm", "path", PACKAGE):
                raise RuntimeError("Installer Android Accessibility Suite sur cet AVD")
        if not target:
            raise ValueError("Préciser --talkback, --scale ou --orientation")
        self.apply(target)

    def restore(self):
        self.apply(self.initial())
        self.backup.unlink()
        print("Paramètres initiaux vérifiés")

    def gesture(self, action):
        self.initial()
        services = self.settings()[SERVICES].split(":")
        if not any(service in services for service in TALKBACK_SERVICES):
            raise RuntimeError("Activer TalkBack avant un geste")
        if not any("TalkBack" in line and "Bound services" in line
                   for line in self.shell("dumpsys", "accessibility").splitlines()):
            raise RuntimeError("Connexion de TalkBack non confirmée. Vérifier son démarrage sur l’AVD.")
        size = re.findall(r"(\d+)x(\d+)", self.shell("wm", "size"))[-1]
        width, height = map(int, size)
        if self.shell("settings", "get", "system", "user_rotation") in ("1", "3"):
            width, height = height, width
        if action == "activate":
            self.touch([width // 2], height // 2)
            time.sleep(.08)
            self.touch([width // 2], height // 2)
        else:
            points = [width * x // 100 for x in range(25, 76, 5)]
            self.touch(points if action == "next" else points[::-1], height // 2)

    def touch(self, points, y):
        # adb shell input contourne l'exploration tactile de TalkBack.
        try:
            for x in points:
                self.adb("emu", "event", "mouse", str(x), str(y), "0", "1")
                time.sleep(.01)
        finally:
            self.adb("emu", "event", "mouse", str(points[-1]), str(y), "0", "0")

    def capture(self, path):
        data = subprocess.check_output(["adb", "-s", self.serial, "exec-out", "screencap", "-p"], timeout=15)
        if not data.startswith(b"\x89PNG\r\n\x1a\n"):
            raise RuntimeError("Capture PNG indisponible")
        with path.open("xb") as out:
            out.write(data)


def talkback_settings(raw, enabled):
    services = [] if raw in ("null", "") else raw.split(":")
    others = [s for s in services if s not in TALKBACK_SERVICES]
    if enabled:
        others.append(SERVICE)
    return ":".join(others) or "null", "1" if others else "0"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--serial", default=os.environ.get("ANDROID_SERIAL", "emulator-5554"))
    parser.add_argument("--avd", default="Bot")
    commands = parser.add_subparsers(dest="action", required=True)
    for action in ("status", "start", "restore", "next", "previous", "activate"):
        commands.add_parser(action)
    commands.add_parser("shot").add_argument("path", type=Path)
    configure = commands.add_parser("set")
    configure.add_argument("--talkback", choices=["on", "off"])
    configure.add_argument("--scale", type=int, choices=[100, 130, 200])
    configure.add_argument("--orientation", choices=["portrait", "landscape"])
    args = parser.parse_args()
    bot = Bot(args.serial, args.avd)
    if args.action == "status":
        print(bot.name, bot.serial, "Android", bot.shell("getprop", "ro.build.version.release"))
        print(bot.shell("wm", "size"), bot.shell("wm", "density"))
        print("TalkBack installé", bool(bot.shell("pm", "path", PACKAGE)))
        print(bot.settings(), "Sauvegarde", bot.backup.exists())
    elif args.action == "start":
        bot.start()
    elif args.action == "restore":
        bot.restore()
    elif args.action == "set":
        bot.configure(args)
    elif args.action == "shot":
        bot.capture(args.path)
    else:
        bot.gesture(args.action)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
