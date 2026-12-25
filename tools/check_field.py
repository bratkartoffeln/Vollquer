"""Evaluate the complete M05 field series from one or more Godot logs."""
import argparse
from collections import Counter
import csv
import json
from pathlib import Path
from statistics import mean


def read_runs(paths):
    runs = {}
    for path in paths:
        lines = path.read_text(encoding="utf-8").splitlines()
        # A stopped batch may contain finished races. Never count a START by itself.
        if any("ERROR:" in line or "FEHLER |" in line or
               (line.startswith("M05 |") and line != "M05 | Fehler 0") for line in lines):
            raise ValueError(f"{path} enthält Testfehler")
        for line in lines:
            if not line.startswith("RESULT "):
                continue
            run = json.loads(line[7:])
            key = run["id"]
            if key in runs or (run["reverse"], run["seed"]) != (key >= 20, key % 20 + 1):
                raise ValueError(f"Doppelter Lauf oder falscher Startwert bei {key}")
            rows = run["drivers"]
            if [r["slot"] for r in rows] != list(range(8)):
                raise ValueError(f"Unvollständiges Feld bei {key}")
            finishes = [row["time"] for row in rows if row["time"] > 0]
            if not finishes or max(finishes) - min(finishes) > 30.001:
                raise ValueError(f"Ungültiger Nachlauf bei {key}")
            for row in rows:
                if row["time"] > 0 and len(row["routes"]) != 3:
                    raise ValueError(f"Fehlende Route bei {key}")
            runs[key] = run
    if set(runs) != set(range(40)):
        raise ValueError("Je Richtung sind 20 Rennen erforderlich")
    return [runs[i] for i in range(40)]


def export(runs, out):
    with out.open("w", encoding="utf-8", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["Richtung", "Seed", "Sitz", "Wagen", "Links_ticks", "Mitte_ticks",
                         "Rechts_ticks", "Wechsel", "Brems_ticks", "kmh", "max_kmh",
                         "Überholungen", "Stauknoten", "Resetknoten", "Wege", "Ziel_s"])
        for run in runs:
            for d in run["drivers"]:
                writer.writerow(["R" if run["reverse"] else "N", run["seed"], d["slot"],
                                 d["car"], *d["lanes"], d["changes"], d["brake_ticks"],
                                 d["kmh"], d["peak"], d["passes"], " ".join(map(str, d["jams"])),
                                 " ".join(map(str, d["resets"])), "".join(d["routes"]),
                                 d["time"] if d["time"] > 0 else "DNF"])


def evaluate(runs):
    ok = True
    for reverse in [False, True]:
        selected = [run for run in runs if run["reverse"] == reverse]
        rows = [row for run in selected for row in run["drivers"][1:]]
        finishes = [row["time"] for row in rows if row["time"] > 0]
        jams = Counter(node for row in rows for node in row["jams"])
        resets = Counter(node for row in rows for node in row["resets"])
        print("Gegenrichtung" if reverse else "Normalrichtung")
        print(f"Ziel {len(finishes)}/{len(rows)}, Mittel {mean(finishes) if finishes else 0:.3f} s")
        print(f"Tempo {mean(row['kmh'] for row in rows):.2f} km/h, "
              f"Überholungen {sum(row['passes'] for row in rows)}")
        print("Staus", jams.most_common(), "Resets", resets.most_common())
        print("Routen", Counter(route for row in rows for route in row["routes"]))
        ok &= len(finishes) >= 0.95 * len(rows) and max(jams.values(), default=0) < 2
    return ok


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--csv", type=Path)
    args = parser.parse_args()
    series = read_runs(args.logs)
    if args.csv:
        export(series, args.csv)
    raise SystemExit(0 if evaluate(series) else 1)
