"""Installer entry point for the embedded Windows interpreter."""
from pathlib import Path
import sys
import traceback

source, dest = map(Path, sys.argv[1:])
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
