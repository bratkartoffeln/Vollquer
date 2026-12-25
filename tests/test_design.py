"""Entwurfsdaten und Referenzrechnungen, keine Tests der späteren Spielengine."""
from itertools import combinations
import json
from math import dist, isfinite
from pathlib import Path
import unittest

DESIGN = Path(__file__).resolve().parents[1] / "design"
K = json.loads((DESIGN / "katalog.json").read_text(encoding="utf-8"))
T = json.loads((DESIGN / "kranbogen.json").read_text(encoding="utf-8"))
CARS = {c["id"]: c for c in K["cars"]}
TRACKS = {t["id"]: t for t in K["tracks"]}
PARTS = {p["id"]: p for p in K["parts"]}


def build_pi(car, *ids):
    parts = [PARTS[i] for i in ids]
    if len({p["slot"] for p in parts}) != len(parts):
        raise ValueError("Slot doppelt belegt")
    return CARS[car]["pi"] + sum(p["pi"] for p in parts)


def segment_lengths(points, closed):
    """Uniforme Catmull-Rom-Kurve in 3D, Randpunkte zyklisch bzw. doppelt."""
    pts = ([points[-1]] + points + points[:2] if closed
           else [points[0]] + points + [points[-1]])
    samples = T["samples_per_segment"]
    for i in range(len(pts) - 3):
        a, b, c, d = pts[i:i+4]
        length, prev = 0.0, b
        for j in range(1, samples + 1):
            t = j / samples
            point = tuple(y + 0.5 * t * (z - x + t * (
                2*x - 5*y + 4*z - w + t * (3*(y-z) + w - x)))
                for x, y, z, w in zip(a, b, c, d))
            length += dist(prev, point)
            prev = point
        yield length


class CatalogTests(unittest.TestCase):
    def test_ids(self):
        self.assertEqual((K["version"], T["version"]), (1, 1))
        for group, prefix, count in (("cars", "V", 12), ("tracks", "T", 12),
                                     ("parts", "B", 14), ("items", "P", 8),
                                     ("cups", "C", 4)):
            self.assertCountEqual([row["id"] for row in K[group]],
                                  [f"{prefix}{i:02}" for i in range(1, count+1)])
        self.assertEqual([ch["n"] for ch in K["chapters"]], list(range(1, 7)))
        self.assertCountEqual([e["id"] for e in K["events"]],
                              [f"E{n}{i}" for n in range(1, 7) for i in range(1, 6)])

    def test_events(self):
        self.assertEqual({e["track"] for e in K["events"]}, set(TRACKS))
        for e in K["events"]:
            with self.subTest(event=e["id"]):
                n = e["chapter"]
                self.assertEqual(n, int(e["id"][1]))
                ch, track = K["chapters"][n-1], TRACKS[e["track"]]
                self.assertEqual(e["cap"], ch["cap"])
                self.assertEqual(e["reverse"], e["kind"] == "Rückspiel")
                if e["reverse"]:
                    self.assertEqual(track["rev"], 1)
                self.assertGreater(e["laps"], 0)
                if e["kind"] == "Zeitfahrt":
                    self.assertTrue(e["flying"])
                    self.assertFalse(e["items"])
                    self.assertGreater(e["target_s"], 0)
                if e["kind"] == "Duell":
                    self.assertEqual((e["rival"], e["rival_car"]), (ch["rival"], ch["car"]))
                    self.assertLessEqual(CARS[e["rival_car"]]["pi"], e["cap"])
                    self.assertFalse(e["items"])
                    self.assertEqual(e["goal"], "Sieg")

    def test_stock_progression(self):
        """Alle Starter und alle 3-aus-4-Kombinationen je Kapitel, ohne Käufe."""
        starters = [c for c in CARS.values() if c["unlock"] == 0]
        self.assertEqual({c["id"] for c in starters}, {"V01", "V02", "V03"})
        self.assertTrue(all(c["unlock"] in range(7) for c in CARS.values()))
        self.assertEqual([ch["cap"] for ch in K["chapters"]], [460, 490, 520, 555, 595, 640])
        for ch in K["chapters"]:
            entries = [e for e in K["events"] if e["chapter"] == ch["n"]]
            self.assertCountEqual([e["kind"] for e in entries],
                                  ["Lauf", "Lauf", "Zeitfahrt", "Rückspiel", "Duell"])
            prelim = [e for e in entries if e["kind"] != "Duell"]
            duel, = [e for e in entries if e["kind"] == "Duell"]
            for row in [ch] + entries:
                for key in ("min_pi", "pi_min", "entry_fee", "retry_cost"):
                    self.assertEqual(row.get(key, 0), 0)
            for car in starters:
                for three in combinations(prelim, 3):
                    path = three + (duel,)
                    self.assertLessEqual(car["pi"], min(e["cap"] for e in path))
                    self.assertEqual(sum(e["credits_first"] for e in path), 5000)

    def test_credits(self):
        """Erfolg zahlt pro ID nur einmal die Erstprämie, danach den Wiederholungsbetrag."""
        self.assertEqual((K["starter_credits"], K["repeat_credits"]), (1200, 300))
        cash, completed = K["starter_credits"], set()
        for expected in (37200, 46200):
            for e in K["events"]:
                cash += K["repeat_credits"] if e["id"] in completed else e["credits_first"]
                completed.add(e["id"])
            self.assertEqual(cash, expected)

    def test_slots_and_caps(self):
        slots = {p["slot"] for p in PARTS.values()}
        self.assertEqual(slots, {"Reifen", "Bremsen", "Fahrwerk", "Antrieb", "Motor",
                                 "Differenzial", "Karosserie", "Speicher"})
        self.assertTrue(all(ch["part"] in slots | {"Lackierung"} for ch in K["chapters"]))
        self.assertTrue(all(p["cost"] > 0 and p["pi"] > 0 for p in PARTS.values()))
        self.assertLessEqual(PARTS["B01"]["cost"], K["starter_credits"])
        with self.assertRaises(ValueError):
            build_pi("V02", "B01", "B02")
        cap = K["chapters"][0]["cap"]
        self.assertLessEqual(build_pi("V02", "B01"), cap)
        self.assertGreater(build_pi("V02", "B01", "B06"), cap)

    def test_cups(self):
        self.assertEqual([c["cap"] for c in K["cups"]], [460, 520, 580, 640])
        self.assertTrue(all(len(c["tracks"]) == 3 for c in K["cups"]))
        self.assertCountEqual([t for c in K["cups"] for t in c["tracks"]], list(TRACKS))
        self.assertEqual(K["points"], [15, 12, 10, 8, 6, 4, 2, 1])


class KranbogenTests(unittest.TestCase):
    def test_nodes(self):
        self.assertEqual(T["id"], "T01")
        loop, short = T["loop"], T["shortcut"]
        self.assertTrue(all(len(p) == 3 and all(map(isfinite, p)) for p in loop + short))
        a, b = T["split_node"], T["merge_node"]
        self.assertTrue(0 < a < T["service_node"] < b < len(loop))
        self.assertEqual((short[0], short[-1]), (loop[a], loop[b]))
        cp = T["cp_nodes"]
        self.assertEqual(len(cp), 4)
        self.assertEqual(cp, sorted(set(cp)))
        self.assertEqual(T["reset_nodes"], [0] + cp)
        for node in cp + T["pickups_nodes"]:
            self.assertTrue(0 < node < len(loop) and not a < node < b)
        self.assertEqual(T["grid_rows"] * len(T["grid_lateral_m"]), len(K["points"]))

    def test_lengths(self):
        self.assertEqual((T["unit"], T["spline"], T["samples_per_segment"]),
                         ("m", "uniform_catmull_rom", 64))
        main = list(segment_lengths(T["loop"], True))
        short = list(segment_lengths(T["shortcut"], False))
        via = main[:T["split_node"]] + short + main[T["merge_node"]:]
        self.assertEqual(round(sum(main)), T["main_m"])
        self.assertEqual(round(sum(via)), T["via_shortcut_m"])
        self.assertLess(sum(via), sum(main))
        self.assertEqual(T["main_m"], TRACKS[T["id"]]["length_m"])


if __name__ == "__main__":
    unittest.main()
