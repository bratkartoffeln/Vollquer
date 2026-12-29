"""Prepare the local Vollquer project for the VS Code Godot debugger."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
RUN = BUILD / "Klassik-Godot-F5"
IMPORTS = ("assets", "cars", "geometry", "levels", "classic/rules.tres")


def complete(folder):
    return all((folder / name).exists() for name in (*IMPORTS, "project.godot", "classic/main.tscn"))


def link(target, dest):
    if dest.is_symlink():
        dest.unlink()
    dest.symlink_to(target, target_is_directory=target.is_dir())


def source_project():
    versions = {int(match[1]): folder for folder in BUILD.iterdir()
                if (match := re.fullmatch(r"Klassik-Godot-(\d+)", folder.name)) and complete(folder)}
    data = versions[max(versions)] if versions else BUILD / "Klassik-Godot"
    if not complete(data):
        sys.exit("Kein vollständiger lokaler Import. Siehe game/classic/README.md.")
    print("Spieldaten:", data)
    source = ROOT / "game"
    dest = RUN / "source"
    dest.mkdir(exist_ok=True)
    # Merge the directories that contain both source and generated files.
    for sub in ("", "classic", "classic/germany", "tracks"):
        out = dest / sub
        out.mkdir(exist_ok=True)
        for old in out.iterdir():
            if old.is_symlink():
                old.unlink()
        for item in (source / sub).iterdir():
            if item.name not in (".godot", "classic", "tracks", "project.godot") and item != source / "classic/germany":
                link(item, out / item.name)
    for name in (*IMPORTS, ".godot", "tracks/materials.webp.import", "classic/germany/preview.png.import"):
        if (data / name).exists() and not (dest / name).exists():
            link(data / name, dest / name)
    config = (source / "project.godot").read_text()
    config = config.replace("Vollquer – Nachtschicht in Funkenau", "Vollquer Klassik")
    (dest / "project.godot").write_text(config.replace("res://scenes/start.tscn", "res://classic/main.tscn"))
    return dest


def prepare(active):
    RUN.mkdir(parents=True, exist_ok=True)
    project = next((p for p in active.parents if p.parent == BUILD
                    and p.name.startswith("Klassik-Godot") and p != RUN
                    and (p / "project.godot").is_file()), None)
    if project is None:
        project = source_project()
    print("F5:", project)
    link(project, RUN / "current")


if __name__ == "__main__":
    prepare(Path(sys.argv[1]).absolute())
