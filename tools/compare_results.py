"""Validate and summarize M01 logs. Run after the headless comparison."""
import json
from itertools import product
from math import ceil, isfinite
from pathlib import Path
from statistics import median

REPORT = Path(__file__).resolve().parents[1] / "reports" / "M01"
MODELS = ("Easy", "Advanced")
TESTS = {"sprint": "0–100 s", "brake": "Asphalt m", "gravel": "Schotter m",
         "circle": "Kreisradius m", "ramp": "Flugzeit s"}


def rows(name, count):
    lines = (REPORT / name).read_text(encoding="utf-8").splitlines()
    result = [json.loads(line) for line in lines if line.startswith("{")]
    if (len(result) != count or lines[-1] != f"M01 | {count} Läufe | 0 Fehler"
            or any("ERROR" in line or "FEHLER" in line for line in lines)):
        raise ValueError(f"{name} unvollständig oder fehlerhaft")
    return result


def stats(values):
    center = median(values)
    return (center, sorted(values)[ceil(len(values)*0.95)-1],
            max(abs(v-center) for v in values))


def summarize():
    results = rows("runs.log", 200)
    print("# Messwerte für V01 bei 120 Hz\n")
    print("Zehn Läufe je Zeile. Δ bezeichnet die größte absolute Abweichung vom Median.")
    print("Die drei letzten Spalten zeigen die Verteilung des Controller-p95 je Lauf in µs.\n")
    print("| Modell | Wagen | Messung | Median | p95 | Δ | µs Median | µs p95 | µs Δ |")
    print("|---|---:|---|---:|---:|---:|---:|---:|---:|")
    for model, count in product(MODELS, (1, 8)):
        measurements = {}
        for test, unit in TESTS.items():
            group = [r for r in results if (r["model"], r["count"], r["test"]) == (model, count, test)]
            if sorted(r["run"] for r in group) != list(range(1, 11)):
                raise ValueError((model, count, test))
            for r in group:
                if r["end"][-1] != 4 or not all(map(isfinite, r["end"])) or not r["value"] > 0:
                    raise ValueError(r)
            measurements[test] = [r["value"] for r in group]
            values = stats(measurements[test]) + stats([r["p95_us"] for r in group])
            print(f"| {model} | {count} | {unit} | " + " | ".join(f"{v:.5f}" for v in values) + " |")
        if not all(g > b for b, g in zip(measurements["brake"], measurements["gravel"])):
            raise ValueError("Bremsweg auf Schotter")
        if abs(median(measurements["sprint"]) / 8.3 - 1) > 0.1:
            raise ValueError("Sprintziel")
    print("\n## Simulierte Bildrate bei unverändertem Physiktakt\n")
    rates = [rows(f"fps{fps}.log", 4) for fps in (30, 60, 144)]
    for model, test in product(MODELS, ("sprint", "brake")):
        values = [next(r["value"] for r in batch if r["model"] == model and r["test"] == test)
                  for batch in rates]
        spread = max(values)/min(values) - 1
        print(f"- {model}, {TESTS[test]} bei 30 / 60 / 144 FPS → "
              + " / ".join(f"{v:.5f}" for v in values) + f" (Spanne {spread:.3%})")
        if spread > 0.02:
            raise ValueError("Bildratenabweichung über 2 %")


if __name__ == "__main__":
    summarize()
