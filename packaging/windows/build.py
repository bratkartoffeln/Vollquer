"""Build the Windows installer on Linux with NSIS. Only explicit local builds include private data."""
from pathlib import Path
import argparse
import hashlib
import shutil
import subprocess
import tempfile
import zipfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CACHE = ROOT / "build/Klassik-Godot-Windows"
VERSION = (HERE / "version.txt").read_text().strip()
NAME = f"Vollquer-Classic-{VERSION}-Windows-x64.exe"
GODOT = "https://raw.githubusercontent.com/godotengine/godot/4.8-stable/"
FILES = {
    "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip":
        "a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001",
    "https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-amd64.zip":
        "4acbed6dd1c744b0376e3b1cf57ce906f9dc9e95e68824584c8099a63025a3c3",
    GODOT + "LICENSE.txt": "b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80",
    GODOT + "COPYRIGHT.txt": "6acd88cfabbcdca0e435cb90b2f90145e06bdd84231b63a420a9ee3585f1a07a",
}
TOOLS = ("godot_classic", "local_game", "menu_film", "import_overlay", "import_levels",
         "import_physics", "import_cars", "road_audio")


def prepare(stage):
    for url, digest in FILES.items():
        path = CACHE / url.split("/")[-1]
        if not path.exists():
            subprocess.run(["curl", "-fLsS", "--retry", "3", url, "-o", str(path)], check=True)
        if hashlib.sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Prüfsumme falsch: {path}")
        if path.suffix == ".zip":
            with zipfile.ZipFile(path) as archive:
                archive.extractall(stage / ("python" if path.name.startswith("python") else "engine"))
        else:
            shutil.copyfile(path, stage / "engine" / path.name)
    (stage / "python/python312._pth").write_text("python312.zip\n.\n../tools\n")
    shutil.copyfile(stage / "python/LICENSE.txt", stage / "engine/Python-LICENSE.txt")
    paths = subprocess.check_output(["git", "ls-files", "-z", "game"], cwd=ROOT).decode().split("\0")
    for rel in [p for p in paths if p] + [f"tools/{name}.py" for name in TOOLS]:
        if (rel.startswith("game/Music/") and rel != "game/Music/.gdignore") or (
                Path(rel).suffix not in {".gd", ".uid", ".tscn", ".tres", ".md", ".godot", ".cfg",
                                         ".gdshader", ".gdshaderinc", ".json", ".py"}
                and rel not in {"game/tracks/materials.webp", "game/vollquer.png", "game/vollquer.ico",
                                "game/classic/germany/preview.png"}
                and Path(rel).name not in {"LICENSE", ".gdignore"}):
            raise ValueError(rel)
        target = stage / rel
        target.parent.mkdir(exist_ok=True, parents=True)
        target.write_bytes(subprocess.check_output(["git", "show", ":" + rel], cwd=ROOT))
    shutil.copyfile(HERE / "install.py", stage / "tools/install.py")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--local-full", action="store_true", help="Private Kopie mit Spiel und Musik")
    args = parser.parse_args()
    flags = []
    OUT = CACHE
    if args.local_full:
        source = ROOT / "build/ignition/Klassik"
        music = ROOT / "game/Music"
        if not (source / "Blei_win.exe").is_file() or not all(
                (music / f"Track{i:02}.mp3").is_file() for i in range(2, 8)):
            parser.error("Lokale Klassik-Kopie und Track02.mp3 bis Track07.mp3 erforderlich")
        flags = [f"-DORIGINAL={source}", f"-DMUSIC={music}"]
        NAME = "Privat-" + NAME
        OUT = OUT / "Privat"
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=OUT) as directory:
        prepare(Path(directory))
        subprocess.run(["makensis", "-V2", *flags, f"-DSTAGE={directory}", f"-DVERSION={VERSION}",
                        f"-DTARGET={OUT / NAME}", str(HERE / "setup.nsi")], check=True)
    digest = hashlib.sha256((OUT / NAME).read_bytes()).hexdigest()
    (OUT / (NAME + ".sha256")).write_text(f"{digest}  {NAME}\n")
    print(NAME, digest)
