"""Build the portable Linux demo with the local, pinned Godot application."""
import argparse
import hashlib
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
GODOT_SHA = "282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a"
NAME = "Vollquer-0.0.10-linux-x86_64"


def build(engine: Path) -> None:
    engine = engine.resolve(strict=True)
    if hashlib.sha256(engine.read_bytes()).hexdigest() != GODOT_SHA:
        raise ValueError("Für dieses Paket wird der Linux-Build aus docs/Abhaengigkeiten.md benötigt.")
    output = ROOT / "build"
    output.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        dest = Path(temp) / NAME
        dest.mkdir()
        package = dest / "Vollquer.pck"
        subprocess.run([str(engine), "--headless", "--path", str(ROOT / "game"),
                        "--export-pack", "Linux", str(package)], check=True)
        if not package.is_file():
            raise FileNotFoundError(package)
        shutil.copy2(engine, dest / "godot")
        shutil.copytree(ROOT / "docs/licenses", dest / "licenses")
        for model in ("advanced", "easy"):
            shutil.copyfile(ROOT / "game/vendor" / model / "LICENSE",
                            dest / "licenses" / f"{model}-LICENSE.txt")
        launcher = dest / "Vollquer"
        launcher.write_text("""#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
exec ./godot --path . --main-pack "$PWD/Vollquer.pck" "$@" -- --rennen
""", encoding="utf-8")
        launcher.chmod(0o755)
        (dest / "Liesmich.txt").write_text("""Vollquer 0.0.10 · Arcade · Linux x86_64
Starte ./Vollquer im entpackten Ordner. Godot 4.8-stable ist enthalten.
Enter startet das Rennen. Pfeiltasten ändern Wagen, Richtung und Distanz.
W und S geben Gas und bremsen. A und D lenken. Leertaste zieht die Handbremse.
Shift antippen für Turbo. Mit E das gesammelte Extra verwenden.
Grüne Pfeile ab 54 km/h zum Springen nutzen. Die Landung füllt den Turbo.
Bei der Schrottpresse rechts halten. Plattgedrückt lenkst du 1,2 s seitenverkehrt.
Nach einer Explosion landest du automatisch wieder auf der Fahrbahn.
Unter Esc lassen sich dynamische Schatten zuschalten.
Für das bisherige freie Rennen im Menü bei Modus einmal links drücken.
Dort Shift für Schub halten.
Das Schraubenschlüssel-Symbol zeigt die Servicegasse.
R halten zum Zurücksetzen. Esc pausiert und öffnet die Tastenbelegung.
8 öffnet die Auswahl. Enter startet das Rennen mit denselben Einstellungen neu.
Die Hinweise zur Godot-Laufzeit und zu den Radmodellen stehen unter licenses/.
""", encoding="utf-8")
        archive = Path(temp) / (NAME + ".tar.gz")
        with tarfile.open(archive, "w:gz", compresslevel=5) as bundle:
            bundle.add(dest, arcname=NAME)
        archive.replace(output / archive.name)
        print(output / archive.name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", type=Path)
    build(parser.parse_args().engine)
