"""Prüft die Rundenmatrix aus feld.gd. Ohne Argument die mitgelieferte CSV lesen."""
import argparse
import csv
import json
from pathlib import Path
from statistics import median

# Je Klasse die fünf regulären Gegner und das erste Ersatzmodell.
GRIDS = [(1, 3, 5, 0, 2, 6), (6, 1, 4, 8, 7, 3), (9, 6, 1, 3, 5, 4), (9, 6, 1, 3, 5, 4)]


def read(path):
    with path.open(newline="", encoding="utf-8") as file:
        return list(csv.DictReader(file))


def matrix(directory):
    for course in range(7):
        for skill in range(4):
            for mode in ("solo", "field"):
                yield from read(directory / f"{mode}{course}{skill}.csv")


def identity(row):
    return (int(row["course"]), int(row["skill"]), row["mode"], int(row["player"]),
            int(row["slot"]), int(row["model"]))


def validate(rows, baseline=False):
    expected = set()
    for course in range(7):
        for skill, grid in enumerate(GRIDS):
            for player in (10, grid[0]):
                for slot, regular in enumerate(grid[:5], 1):
                    model = regular if regular != player else grid[5]
                    expected.add((course, skill, "F", player, slot, model))
                    if player == 10 or slot == 1:
                        expected.add((course, skill, "S", player, slot, model))
    totals = {}
    for row in rows:
        mode = row["mode"]
        key = identity(row)
        if key not in expected:
            raise ValueError(f"Doppelte oder ungültige Zuordnung {key}")
        expected.remove(key)
        splits = json.loads(row["quarters"])
        finished = len(splits) == 3 and 0 < splits[0] < splits[1] < splits[2] < float(row["finish"])
        if not finished and not (baseline and float(row["finish"]) == -1):
            raise ValueError(f"Unvollständige Runde {key}")
        if int(row["samples"]) <= 0 or float(row["p95_m"]) < 0:
            raise ValueError(f"Keine Spurwerte {key}")
        events = tuple(int(row[k]) for k in ("passes", "bumps", "rails", "hazard_sounds"))
        if mode == "S":
            if events[0] or events[1] or events[3] or int(row["avoid_ticks"]):
                raise ValueError(f"Fremdeinfluss in der Einzelfahrt {key}")
        elif totals.setdefault(key[:4], events) != events:
            raise ValueError(f"Widersprüchliche Feldwerte {key}")
    if expected:
        raise ValueError(f"Fehlende Zeilen {sorted(expected)}")


def summary(rows):
    print("Kurs | Klasse | Solo s | Feld s | Solo zurück | Feld zurück | Überholungen | Stöße | Bande | Geräusche")
    for course in range(7):
        for skill in ("0", "1", "2", "3", "alle"):
            group = [r for r in rows if int(r["course"]) == course and skill in (r["skill"], "alle")]
            modes = [[r for r in group if r["mode"] == mode] for mode in ("S", "F")]
            times = [f'{median(float(r["finish"]) for r in m):.3f}' for m in modes]
            resets = [sum(len(json.loads(r["resets"])) for r in m) for m in modes]
            # Each lineup reports its events on all five rows. Count them only once.
            events = [sum(int(r[k]) for r in modes[1] if r["slot"] == "1")
                      for k in ("passes", "bumps", "rails", "hazard_sounds")]
            print(course, skill, *times, *resets, *events, sep=" | ")
    print("Klasse | Modus | Anzahl | Median s | p95 m | Bremsanteil % | Kurve km/h | Überholungen")
    for skill in range(4):
        for mode in ("S", "F"):
            group = [r for r in rows if int(r["skill"]) == skill and r["mode"] == mode]
            medians = [round(median(float(r[k]) for r in group), 3)
                       for k in ("finish", "p95_m", "brake_pct", "corner_kmh")]
            passes = sum(int(r["passes"]) for r in group if r["slot"] == "1")
            print(skill, mode, len(group), *medians, passes, sep=" | ")


def compare(before, after):
    validate(before, baseline=True)
    old = {identity(r): r for r in before}
    print("Geänderte Messungen (Kurs, Klasse, Modus, Spieler, Platz, Fahrzeug), Sekunden")
    for r in after:
        key = identity(r)
        if old[key] != r:
            print(key, old[key]["finish"], "→", r["finish"],
                  ", ".join(k for k in r if r[k] != old[key][k]))
    print("Klasse | Stand | Ziel | Median solo s | Median Feld s")
    for skill in range(4):
        for label, rows in [("vorher", before), ("nachher", after)]:
            done = [r for r in rows if int(r["skill"]) == skill and float(r["finish"]) > 0]
            times = [median(float(r["finish"]) for r in done if r["mode"] == mode) for mode in ("S", "F")]
            print(skill, label, len(done), *(f"{t:.3f}" for t in times), sep=" | ")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("quelle", nargs="?", type=Path, help="Messordner oder vollständige CSV")
    parser.add_argument("--csv", type=Path)
    parser.add_argument("--vorher", type=Path, help="Messordner vor der Änderung oder CSV mit den abweichenden alten Zeilen")
    args = parser.parse_args()
    source = args.quelle or Path(__file__).with_name("Runden.csv")
    rows = list(matrix(source)) if source.is_dir() else read(source)
    validate(rows)
    summary(rows)
    if args.vorher:
        if args.vorher.is_dir():
            before = list(matrix(args.vorher))
        else:
            previous = {identity(r): r for r in rows}
            for r in read(args.vorher):
                previous[identity(r)] = r
            before = previous.values()
        compare(before, rows)
    if args.csv:
        with args.csv.open("w", newline="", encoding="utf-8") as file:
            writer = csv.DictWriter(file, rows[0], lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)


if __name__ == "__main__":
    main()
