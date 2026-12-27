"""Installer entry point for the embedded Windows interpreter."""
from pathlib import Path
import shutil
import sys
import traceback


def shared_music(base):
    """Keep local CD tracks outside every version's uninstall directory."""
    shared = base / "Music"
    shared.mkdir(exist_ok=True)
    # 0.0.183 was the only release with version-local music.
    legacy = base / "0.0.183" / "Spiel" / "Music"
    for number in range(2, 8):
        old = legacy / f"Track{number:02}.mp3"
        new = shared / old.name
        if not old.is_file() or new.exists():
            continue
        try:
            with old.open("rb") as src, new.open("xb") as dst:
                try:
                    shutil.copyfileobj(src, dst)
                    dst.flush()
                except OSError:
                    dst.close()
                    new.unlink()
                    raise
            print(f"Musik übernommen: {old.name}")
        except OSError:
            traceback.print_exc()


def install(source, dest):
    with (dest / "Import.log").open("w", encoding="utf-8") as log:
        sys.stdout = sys.stderr = log
        try:
            from godot_classic import build
            if not (source / "Blei_win.exe").is_file():
                raise ValueError("Spielordner mit Blei_win.exe auswählen.")
            build(dest / "Godot_v4.8-stable_win64.exe", source, dest / "Spiel", installation=True)
        except Exception:
            traceback.print_exc()
            sys.exit(1)
        try:
            shared_music(dest.parent)
        except OSError:
            traceback.print_exc()


if __name__ == "__main__":
    install(*map(Path, sys.argv[1:]))
