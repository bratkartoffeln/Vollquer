"""Copy the authoritative design files byte for byte into the exportable project."""
import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = ("katalog.json", "kranbogen.json")


def sync(check=False):
    target = ROOT / "game" / "data"
    if not check:
        target.mkdir(parents=True, exist_ok=True)
    stale = []
    for name in FILES:
        source = (ROOT / "design" / name).read_bytes()
        dest = target / name
        if check:
            if not dest.exists() or dest.read_bytes() != source:
                stale.append(name)
        else:
            dest.write_bytes(source)
    if stale:
        raise SystemExit("Veralteter Datenimport: " + ", ".join(stale)
                         + "; python tools/import_design.py ausführen.")
    print("OK | Datenimport " + ("identisch" if check else "kopiert") + " | 2 JSON-Dateien")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    sync(parser.parse_args().check)
