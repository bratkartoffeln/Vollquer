"""Erste Abweichung pro Wagen und Messgröße in zwei Spuren aus feld.gd."""
import argparse
import csv
from collections import defaultdict


def read(path, player, slot):
    cars = defaultdict(dict)
    with open(path, newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            key = tuple(int(row[name]) for name in ("player", "slot", "model"))
            if player is not None and key[0] != player or slot is not None and key[1] != slot:
                continue
            tick = int(row["tick"])
            if tick in cars[key] or None in row.values():
                raise ValueError(f"Ungültige Spur {path} {key} {tick}")
            cars[key][tick] = row
    if not cars:
        raise ValueError(f"Keine passenden Wagen in {path}")
    return cars


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("a")
    parser.add_argument("b")
    parser.add_argument("--spieler", type=int)
    parser.add_argument("--platz", type=int)
    args = parser.parse_args()
    a, b = [read(path, args.spieler, args.platz) for path in (args.a, args.b)]
    if a.keys() != b.keys():
        raise ValueError("Unterschiedliche Fahrzeuge oder Aufstellungen")
    for key in a:
        left, right = a[key], b[key]
        print("Spieler, Platz, Fahrzeug", key, "Schritte", len(left), len(right))
        seen = set()
        for tick in sorted(left.keys() | right.keys()):
            if tick not in left or tick not in right:
                print(tick, "Ende der gemeinsamen Spur")
                break
            for name, value in left[tick].items():
                other = right[tick][name]
                if name not in seen and value != other:
                    print(tick, name, value, "→", other)
                    seen.add(name)


if __name__ == "__main__":
    main()
