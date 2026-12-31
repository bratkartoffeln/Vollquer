"""Vergleiche Linien und KI-Daten in historischen Importen, Classic und Eigen."""
import argparse
from hashlib import sha256
from importlib import import_module
from io import BytesIO
import os
from pathlib import Path
from struct import iter_unpack, pack, unpack_from
import subprocess
import sys
import tempfile
import zipfile

# Ausschließlich diese geprüften Stände als Python-Module laden.
HISTORY = {
    14: "d2eec9c5a9efdad20d765cf98e4ffcf813d0d2a3",
    19: "98cf32eaf0c25fd12996aa100dcdb1b4234c7da4",
    21: "ce76321d6e4beaf5d7103884b08b8d71d35af678",
    22: "bb48486f079f6bd17ad1f4a26c7caebba289b272",
    23: "d493733a46d1ffe159eda4c929821fa8dae6e0e9",
    26: "83a3440648f40653eb13854a8c82b468cf79a0fc",
    27: "94ec87868964c14d4cf2c6d8b249894691ac17ae",
    46: "dc1f0e5ddd161420694426249447563482340ff5",
    59: "19b511e5885972f66170d8b7eb172e8b1cab354a",
    60: "b54b78c188fdea2d5e30b458664a5dd134395b7e",
    152: "488f3e1b390e13f834fcffa4bf25e291713b3e2b",
    153: "185d5168ef48f3a48dc33115688e1353e39a84c1",
    205: "2309a63f3d873c1985fe5e6e7aee6f3c4c9ddf68",
    335: "b9fc4ace24ef82f957adb400a0328a7bdf75f7e1",
}
ORIGINAL = Path("build/ignition/Original")
TRACKS = ("canada", "usa", "carib", "brazil", "austria", "iceland", "japan")


def load_importer(folder, version, commit):
    package = f"history{version}"
    blob = subprocess.check_output(["git", "archive", "--format=zip", commit + ":tools", "*.py"])
    with zipfile.ZipFile(BytesIO(blob)) as archive:
        archive.extractall(Path(folder) / package)
    return import_module(package + ".local_game")


def main_route(vqt):
    # Wie Level.build() die Geometrie, den Atlas und alle bewegten Objekte überspringen.
    _, rows, faces, road, walls, gates, jumps = unpack_from("<4s6I", vqt)
    p = 28 + gates * 16 + jumps * 28 + faces * 60 + (road + walls) * 36 + rows * 2**20 + road
    actors, = unpack_from("<I", vqt, p)
    p += 4
    for _ in range(actors):
        frames, = unpack_from("<I", vqt, p + 12)
        p += 32 + 24 * frames
    count, = unpack_from("<I", vqt, p)
    return vqt[p+8:p+8+12*count]


def side_route(vqi):
    count, = unpack_from("<I", vqi, 8)
    # VQI1 bis VQI4 haben dieselben 168 Kopfbytes bis auf die Versionskennung.
    p = 168
    forks = []
    points = bytearray()
    for _ in range(count):
        first, end, size = unpack_from("<III", vqi, p)
        forks.extend((first, end, len(points)//12, size))
        p += 12
        points += vqi[p:p+12*size]
        p += 12*size
    return pack(f"<{len(forks)}i", *forks), bytes(points), p


def compare(actual, expected, label):
    if actual != expected:
        raise ValueError(f"Abweichung bei {label}")


def check_navigation(name, versions, total):
    """Prüfe auch die älteren VQI-Formate mit ihren jeweils vorhandenen Feldern."""
    current = versions[335]
    forks, side, p = side_route(current)
    # Ab VQI2 gibt es Profile, Sichtweiten, Torvektoren und Beläge. VQI3 ergänzt Höhen und Teilung.
    # Ab VQI4 stehen ganz hinten die Schildcodes.
    gates = current[p+420:-total]
    compare(len(gates), 21*total, name)
    for version, data in versions.items():
        header = b"VQI1" if version == 26 else b"VQI2" if version == 27 else b"VQI3" if version == 46 else b"VQI4"
        expected = bytearray(header + current[4:p])
        if version >= 27:
            expected += current[p:p+420]
            for i, (x, z, surface, height, mid, split) in enumerate(iter_unpack("<3fiiB", gates)):
                if surface == -21 or surface in (79, 90, 97):
                    since = 152 if surface == -21 else 153
                    if version == 335:
                        print(f"{name} Torindex {i} ab 0.0.{since} Kennung {int(surface)}")
                    if version < since:
                        surface = 0
                expected += pack("<3f", x, z, surface)
                if version >= 46:
                    expected += pack("<iiB", height, mid, split)
        if version >= 59:
            expected += current[-total:]
        compare(data, expected, f"{name} VQI 0.0.{version}")
    print(f"{name} Hauptpunkte {total-len(side)//12}, Nebenpunkte {len(side)//12}, Wege {len(forks)//16}")


def fingerprints(main, vqi, mirror):
    """Dieselbe Feldfolge wie in linien.gd, mit unabhängig gespiegelten X-Koordinaten."""
    def reflect(points):
        if not mirror:
            return points
        return b"".join(pack("<3f", -x, y, z) for x, y, z in iter_unpack("<3f", points))

    forks, side, p = side_route(vqi)
    total = (len(main)+len(side))//12
    start = p+420
    edges, heights, midpoints, splits = (bytearray() for _ in range(4))
    for x, z, surface, height, mid, split in iter_unpack("<3fiiB", vqi[start:start+21*total]):
        edges += pack("<3f", x, surface, z)
        heights += pack("<i", height)
        midpoints += pack("<i", mid)
        splits.append(split)
    meta = vqi[12:168] + vqi[p:start] + reflect(edges) + heights + midpoints + splits
    return [sha256(data).hexdigest() for data in (reflect(main), forks+reflect(side), meta)]


def check_scene(godot, version, path, signatures, eigen=False):
    script = Path(__file__).with_suffix(".gd").resolve()
    cmd = [godot, "--headless", "--path", path, "--script", script]
    if eigen:
        cmd.extend(["--", "--eigen"])
    elif version == 335:
        cmd.extend(["--", "--sight"])
    with tempfile.TemporaryDirectory() as profile:
        output = subprocess.check_output(cmd, text=True, timeout=600, env=dict(os.environ, XDG_DATA_HOME=profile))
    check_output(output, version, path, signatures, eigen)


def check_output(output, version, path, signatures, eigen):
    observed = [line.split()[1:] for line in output.splitlines() if line.startswith("LINES ")]
    compare(len(observed), len(signatures[version]), f"{path} Zeilenzahl")
    for row, expected in zip(observed, signatures[version]):
        compare(row, expected, f"{path} {expected[0]} Variante {expected[1]}")
    if version == 335:
        # Über die vollständige Ausgabe der 14 SIGHT-Zeilen aus Godot 4.8 (0.0.153).
        sight = [s for s in output.splitlines() if s.startswith("SIGHT ")]
        digest = sha256(("\n".join(sight)+"\n").encode()).hexdigest()
        compare(digest, "4931cd684c56ed47d091fa745981317b0dfd0637572f76eafe120dc6fdc4d285",
                f"{path} Lenkziele")
        print(f"{path} {sum(int(row.split()[3]) for row in sight)} Zielabfragen wie in 0.0.153.")
    if eigen:
        rules = [s for s in output.splitlines() if s.startswith("RULES ")]
        compare(len(rules), 1, f"{path} Eigen-Regeln")
        # Die beiden historisch veränderten Schalter stehen getrennt vor der Prüfsumme.
        compare(rules[0].split()[-1], "d8f25295cebc97273680dc96aff7fd45539d69887f810b41c581ec7eb2dca204",
                f"{path} KI-Regeln ab 0.0.191")
        roads = [s for s in output.splitlines() if s.startswith("ROAD ")]
        compare([row.split()[1:3] for row in roads], [row[:2] for row in observed], f"{path} Fahrbahnen")
        print(path, rules[0], *roads, sep="\n")
        print("SHA-256 der ROAD-Zeilen", sha256(("\n".join(roads)+"\n").encode()).hexdigest())
    mode = "Eigen" if eigen else "Classic"
    print(f"{path} {mode} stimmt für {len(observed)} Varianten mit Import 0.0.{version} überein.")


def run():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--projekt", nargs=2, action="append", default=[],
                        metavar=("IMPORTVERSION", "PFAD"))
    parser.add_argument("--eigen", action="append", default=[], metavar="PFAD",
                        help="Zusätzlich den Eigenmodus mit frischem Profil ab 0.0.191 testen")
    args = parser.parse_args()
    exe = (ORIGINAL / "Blei_win.exe").read_bytes()
    signatures = {46: [], 335: []}
    with tempfile.TemporaryDirectory() as folder:
        sys.path.insert(0, folder)
        modules = {v: load_importer(folder, v, sha) for v, sha in HISTORY.items()}
        for name in TRACKS:
            files = {f.suffix[1:].lower(): f.read_bytes()
                     for f in (ORIGINAL / "LEVELS").glob("*/*")
                     if f.stem.lower() == name and f.is_file()}
            main = main_route(Path(f"build/strecken/{name}.vqt").read_bytes())
            for version, module in modules.items():
                route = main_route(module.levels.geometry(files))
                compare(route, main, f"{name} Hauptlinie 0.0.{version}")
            nav = {v: mod.navigation(exe, name, files) for v, mod in modules.items() if v >= 26}
            compare(nav[335], Path(f"build/strecken/{name}.vqi").read_bytes(), f"{name} VQI lokal")
            total = (len(main)+len(side_route(nav[335])[1]))//12
            check_navigation(name, nav, total)
            for mirror in (0, 1):
                for v, rows in signatures.items():
                    rows.append([name, str(mirror), *fingerprints(main, nav[v], mirror)])
                print(*signatures[335][-1], flush=True)
    for version, path in args.projekt:
        check_scene(args.godot, int(version), path, signatures)
    for path in args.eigen:
        check_scene(args.godot, 335, path, signatures, eigen=True)


if __name__ == "__main__":
    run()
