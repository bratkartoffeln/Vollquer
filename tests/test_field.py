import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

from tools.check_field import evaluate, read_runs


class FieldChecks(unittest.TestCase):
    def setUp(self):
        self.runs = [
            {"id": i, "reverse": i >= 20, "seed": 1 + i % 20,
             "drivers": [{"slot": s, "time": 130 + s, "routes": ["W"] * 3, "jams": [],
                          "resets": [], "kmh": 85, "passes": 0} for s in range(8)]}
            for i in range(40)
        ]

    def read(self):
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / "field.log"
            log.write_text("".join(f"RESULT {json.dumps(r)}\n" for r in self.runs)
                           + "M05 | Fehler 0\n", encoding="utf-8")
            return read_runs([log])

    def test_requires_all_seeds(self):
        self.runs[-1] = self.runs[0]
        with self.assertRaises(ValueError):
            self.read()

    def test_grace(self):
        self.runs[0]["drivers"][7]["time"] = 160.002
        with self.assertRaises(ValueError):
            self.read()

    def test_checks_each_direction_without_test_driver(self):
        for run in self.runs[:7]:
            run["drivers"][1]["time"] = -1
        self.runs[0]["drivers"][0]["time"] = -1
        with redirect_stdout(io.StringIO()):
            self.assertTrue(evaluate(self.read()))
            self.runs[7]["drivers"][1]["time"] = -1
            self.assertFalse(evaluate(self.read()))

    def test_repeated_jam(self):
        for run in self.runs[:2]:
            run["drivers"][3]["jams"] = [5]
        with redirect_stdout(io.StringIO()):
            self.assertFalse(evaluate(self.read()))
