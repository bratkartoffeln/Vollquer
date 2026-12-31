"""Prüft historische Starts in Moosejaw Falls oder die beiden Einzelfahrten auf Cape Thor."""
import argparse
from io import BytesIO
import json
from math import dist
import os
from pathlib import Path
from statistics import mean
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile

REVISIONS = {
    287: "f5c4c807ca1c492b94472a4dc684002a5155353d",
    331: "4ca4d7745184dc92a5f1cf6b8fb42f59cb8154fa",
    332: "7f527e3d689ea2d18aa00f479384492db8ea673e",
    333: "ca4d771a1a5708309cb67f3cf440533903b4e510",
    334: "a9047f1e6ee203bb1415393fe494a784fabff2fe",
    335: "b9fc4ace24ef82f957adb400a0328a7bdf75f7e1",
}


def historical(godot, source, version, probe, *options):
    """Liest das Git-Archiv ohne Checkout. Alle Versionen teilen dieselben Importdaten."""
    with TemporaryDirectory() as temp:
        game = Path(temp, "game")
        blob = subprocess.check_output([
            "git", "archive", "--format=zip", REVISIONS[version] + ":game",
            "project.godot", "classic", "drive", "race", "scripts", "scenes", "data", "tracks", "tests", "vendor",
        ])
        with ZipFile(BytesIO(blob)) as archive:
            archive.extractall(game)
        for path in (".godot", "assets", "cars", "geometry", "levels", "classic/rules.tres",
                     "tracks/materials.webp.import", "classic/germany/preview.png.import"):
            (game / path).symlink_to((source / path).resolve(strict=True))
        return subprocess.check_output([
            godot, "--headless", "--path", game, "--fixed-fps", "120",
            "--script", Path(__file__).with_name(probe).resolve(), "--", *options,
        ], env={**os.environ, "XDG_DATA_HOME": temp}, text=True, timeout=180)


def run(godot, source, version):
    output = historical(godot, source, version, "start.gd")
    rows = [json.loads(line[6:]) for line in output.splitlines() if line.startswith("START ")]
    if len(rows) != (9 if version < 334 else 5) or rows[0]["cache"] or not all(r["cache"] for r in rows[1:]):
        raise ValueError(f"Unvollständige Messreihe oder falscher Cachezustand für 0.0.{version}")
    return rows


def distances(a, b, tick):
    return [dist(x[:2], y[:2]) for x, y in zip(a["samples"][tick], b["samples"][tick], strict=True)]


def report(rows):
    cold, warm, replay = rows[:3]
    print("Ampel-Hz, Ladezeit [ms], Cache, Gitter, Nächster, Schritte, Rest [ms], Stöße, "
          "Mittel zu Godot mit Windows-Zeiten [m], Maximum zur vollen 120-Hz-Ampel [mm]")
    for r in rows:
        horizontal = max(max(distances(r, warm, t)) for t in r["samples"])
        print(r["hz"] or "Windows", r["ms"], r["cache"], r["grid"], r["next"], r["steps"],
              round(r["rest_ms"], 4), len(r["hits"]), round(mean(distances(r, replay, "144")), 6),
              round(horizontal * 1000, 6), sep=" | ")
    for r in (warm, replay, *rows[6:]):
        d = r["samples"]
        print(r["hz"] or "Windows", r["ms"], "ms | Gegner 2 bis Schritt 36",
              "| Schritt, km/h, Rangierzähler, Rangierbefehl")
        print([(i, round(d[str(i)][1][9] * 3.6, 3), *d[str(i)][1][7:9])
               for i in range(r["steps"]+1, 37) if d[str(i-1)][1][7] != d[str(i)][1][7]], "Stöße", r["hits"])
        print("Gegner 4 bei Schritt 102, X, Z, Tempo, Lenkung", d["102"][3][:4])
    print("Unterschiede beim Neustart, jeweils Schritt, Wagen, Spalte und Betrag")
    print([(t, i, j, abs(x-y)) for t in cold["samples"]
           for i, (a, b) in enumerate(zip(cold["samples"][t], warm["samples"][t]), 1)
           for j, (x, y) in enumerate(zip(a, b), 1) if x != y])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot4.8")
    parser.add_argument("--projekt", type=Path, default=Path("build/Klassik-Godot-F5/current"))
    parser.add_argument("--insel", action="store_true", help="Cape Thor unter 0.0.335 ohne Streckenuhr")
    parser.add_argument("--ecken159", action="store_true", help="bei --insel die Messpunkte aus 0.0.159 verwenden")
    args = parser.parse_args()
    if args.insel:
        options = ["--ecken159"] if args.ecken159 else []
        print(historical(args.godot, args.projekt, 335, "insel.gd", *options))
        return
    if args.ecken159:
        parser.error("--ecken159 erfordert --insel")
    base = run(args.godot, args.projekt, 333)
    report(base)
    for version in REVISIONS:
        if version == 333:
            continue
        rows = run(args.godot, args.projekt, version)
        if rows != base[:len(rows)]:
            raise ValueError(f"Abweichung bei identischen Startbedingungen in 0.0.{version}")
        print(f"0.0.{version} stimmt in {len(rows)} Läufen mit 0.0.333 überein.")


if __name__ == "__main__":
    main()
