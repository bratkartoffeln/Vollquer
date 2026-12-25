"""Validate the M02 trace replays and print a Markdown comparison."""
import json
from pathlib import Path
from statistics import mean

ROOT = Path(__file__).resolve().parents[1]
REPORT = ROOT / "reports" / "M02"


def load(fps):
    rows = {}
    for line in (REPORT / f"fps{fps}.log").read_text().splitlines():
        if "ERROR" in line or "FEHLER" in line:
            raise ValueError(line)
        if line.startswith("["):
            run, surface, unit, values = json.loads(line)
            if len(values) != 3 or min(values) <= 0 or (run, surface, unit) in rows:
                raise ValueError(line)
            rows[run, surface, unit] = values
    if len(rows) != (40 if fps == 30 else 4):
        raise ValueError(f"{fps} FPS unvollständig")
    return rows


series = [load(rate) for rate in (30, 60, 144)]
catalog = json.loads((ROOT / "design/katalog.json").read_text())
print("| Fahrzeug | Asphalt s | Schotter s | Asphalt m | Schotter m | FPS-Spanne max |")
print("| --- | ---: | ---: | ---: | ---: | ---: |")
for i, car in enumerate(catalog["cars"][:3]):
    spread = 0
    averages = []
    for unit in ("s", "m"):
        for surface in ("Asphalt", "Schotter"):
            samples = [batch[1, surface, unit][i] for batch in series]
            spread = max(spread, max(samples) / min(samples) - 1)
            averages.append(mean(series[0][j, surface, unit][i] for j in range(1, 11)))
    if spread > 0.02 or abs(averages[0]/car["t100_s"] - 1) > 0.1:
        raise ValueError(car["id"])
    for run in range(1, 11):
        if series[0][run, "Schotter", "m"][i] <= series[0][run, "Asphalt", "m"][i]:
            raise ValueError("Bremsweg " + car["id"])
    print(f"| {car['name']} | " + " | ".join(f"{n:.3f}" for n in averages) + f" | {spread:.3%} |")
for run in range(1, 11):
    times = series[0][run, "Schotter", "s"]
    if times[2] >= min(times[:2]):
        raise ValueError("Schottersprint")
