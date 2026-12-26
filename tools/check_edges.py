"""Join local Godot edge probes to the original SRF faces and draw an offline map."""
import argparse
from collections import Counter, defaultdict
import json
import math
from pathlib import Path
import struct
import subprocess

if __package__:
    from . import import_levels as levels
else:
    import import_levels as levels

ROOT = Path(__file__).resolve().parents[1]
OUT = levels.OUTPUT / "absturz"
TITLES = ["Moosejaw Falls", "Gold Rush", "Snake Island", "Lost Ruins",
          "Yodel Peaks", "Cape Thor", "Tokyo Bullet"]
MODELS = {0: "Coop", 5: "School Bus"}


def edge_key(a, b):
    # Godot stores vertices in single precision. Original horizontal units
    # are 45 mm, vertical units 21 mm, both well above rounding tolerance.
    return tuple(sorted(tuple(round(x*1000) for x in p) for p in (a, b)))


def restart_center(vertices, faces):
    """Mean of all eligible triangle corners, including repeated vertices.

    The game adds 25600 horizontally before integer division. This matters
    for rounding negative coordinates.
    """
    corners = [vertices[n] for face in faces if face[0] >> 16 < 40 for n in face[1:4]]
    if not corners:
        return None
    result = []
    for axis, scale, shift in ((0, levels.XZ, 25600), (1, levels.Y, 0), (2, levels.XZ, 25600)):
        total = sum(round(p[axis]/scale)+shift for p in corners)
        result.append(round((math.trunc(total/len(corners))-shift)*scale, 3))
    return result


def road_data(files):
    parts = [(k, g, v, list(f)) for k, g, v, f in levels.sections(files)]
    refs = levels.surface_refs(files, parts)
    triangles, neighbors = [], defaultdict(list)
    for section, face in sorted(refs):
        kind, _, points, faces = parts[section]
        flags, a, b, c = faces[face][:4]
        code = flags >> 16
        tri = [points[i] for i in (a, b, c)]
        if kind<=8 and code<78:
            triangles.append([round(x, 2) for p in tri for x in (p[0], p[2])])
        for i in range(3):
            neighbors[edge_key(tri[i-1], tri[i])].append((code, section))
    gates = levels.race_line(parts)
    candidates = {}
    for j, (section, _) in enumerate(gates):
        target = gates[j+2 if j+2<len(gates) else 0][0]
        candidates[section] = dict(section=target, at=restart_center(*parts[target][2:]))
    return triangles, neighbors, gates, candidates


def position(point, route):
    # Use the nearest segment in 3D so bridges do not jump to the lower deck.
    length, best, at, side = 0, math.inf, 0, ""
    for p, q in zip(route, route[1:]+route[:1]):
        d = [b-a for a, b in zip(p, q)]
        size = math.dist(p, q)
        if size < 0.01:
            continue
        t = min(1, max(0, sum((x-a)*v for x, a, v in zip(point, p, d))/size**2))
        gap = math.dist(point, [a+v*t for a, v in zip(p, d)])
        if gap < best:
            best, at = gap, length+size*t
            cross = d[0]*(point[2]-p[2])-d[2]*(point[0]-p[0])
            side = "abseits" if gap>15 else "quer" if abs(cross)<size*2 else "rechts" if cross>0 else "links"
        length += size
    return round(at), round(100*at/length, 1), side


def combine(runs):
    joined = {}
    counts = Counter()
    reference = None
    for model, records in runs.items():
        seen = set()
        for edge in records:
            key = edge_key(edge["a"], edge["b"])
            if key in seen:
                raise ValueError("Doppelte Prüfkante")
            seen.add(key)
            item = joined.setdefault(key, dict(a=edge["a"], b=edge["b"], rail=edge["rail"], tests=[]))
            if item["rail"] != edge["rail"]:
                raise ValueError("Unterschiedliche Banden")
            for trial in edge["trials"]:
                counts[trial["result"]] += 1
                if trial.get("recovered") is False:
                    raise ValueError("Rückkehr fehlgeschlagen")
                item["tests"].append(dict(model=model, **trial))
        if reference is None:
            reference = seen
        if not seen or seen != reference:
            raise ValueError("Unterschiedliche Streckenstände")
    return joined, counts


def classify(edge):
    if any(t["result"]=="fall" for t in edge["tests"]):
        return "wall" if set(edge["outside"]) & {80, 90} else "fall"
    if edge["rail"]:
        return "rail"
    if any(t["result"] in ("land", "road", "jump", "rail") for t in edge["tests"]):
        return "other"
    return "unknown"


def analyze(index, source, output):
    name = levels.TRACKS[index]
    files = {f.suffix[1:].lower(): f.read_bytes() for f in (source/"LEVELS").glob("*/*")
             if f.stem.lower()==name and f.suffix[1:].lower() in {"msh", "plc", "srf", "tri"}}
    triangles, neighbors, gates, candidates = road_data(files)
    route = [p for _, p in gates]
    runs = {}
    for slot, model in MODELS.items():
        data = json.loads((output/f"{index}-{slot}.json").read_text())
        if data["track"]!=name or data["model"]!=model:
            raise ValueError("Falsche Testdatei")
        runs[model] = data["edges"]
    joined, counts = combine(runs)
    items = []
    rails = []
    for key, edge in joined.items():
        contacts = sorted(neighbors[key])
        if not contacts or contacts[0][0]>=78:
            raise ValueError(f"{name} passt nicht zum Import bei {key}")
        edge["code"], edge["section"] = contacts[0]
        edge["outside"] = sorted(set(code for code, _ in contacts[1:]))
        edge["type"] = classify(edge)
        edge["candidate"] = candidates.get(edge["section"])
        if edge["type"]=="rail":
            rails.append([v for p in (edge["a"], edge["b"]) for v in (p[0], p[2])])
            continue
        p = [round((a+b)/2, 3) for a, b in zip(edge["a"], edge["b"])]
        edge["p"] = p
        edge["m"], edge["percent"], edge["side"] = position(p, route)
        items.append(edge)
    items.sort(key=lambda e: e["m"])
    # The import already contains the paired takeoff and landing points.
    with (output.parent/(name+".vqt")).open("rb") as stream:
        _, _, _, _, _, resets, jumps = struct.unpack("<4s6I", stream.read(28))
        start = struct.unpack("<4f", stream.read(16))
        stream.seek(28+resets*16)
        ramps = [struct.unpack("<7f", stream.read(28)) for _ in range(jumps)]
    (output/f"{index}-targets.json").write_text(json.dumps(list(candidates.values())))
    print(name, len(joined), "Kanten", len(rails), "Banden", sum(counts.values()), "Versuche",
          dict(Counter(e["type"] for e in items)), dict(counts))
    return dict(name=TITLES[index], roads=triangles, edges=items, rails=rails,
                start=start, ramps=ramps, counts=counts)


def check_targets(maps, output):
    for i, course in enumerate(maps):
        measured = json.loads((output/f"{i}-ground.json").read_text())
        expected = json.loads((output/f"{i}-targets.json").read_text())
        if len(measured)!=len(expected) or any(row["at"]!=point["at"] or row["section"]!=point["section"]
                                               for row, point in zip(measured, expected)):
            raise ValueError(f"{course['name']} hat veraltete Zielprüfungen")
        by_section = {row["section"]: row for row in measured}
        for edge in course["edges"]:
            if edge["candidate"]:
                edge["candidate"] = by_section[edge["candidate"]["section"]]
        print(course["name"], "Rücksetzproben", dict(Counter(row["result"] for row in measured)))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, help="Fahrten mit Godot 4.8 erneut durchführen")
    parser.add_argument("--source", type=Path, default=ROOT/"build/ignition/Original")
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    maps = []
    for i in range(len(levels.TRACKS)):
        if args.godot:
            for slot in MODELS:
                subprocess.run([str(args.godot), "--headless", "--path", str(ROOT/"game"),
                                "--fixed-fps", "15", "--script", "tests/edges.gd", "--",
                                str(i), str(OUT/f"{i}-{slot}.json"), str(slot)], check=True)
        maps.append(analyze(i, args.source, OUT))
    if args.godot:
        subprocess.run([str(args.godot), "--headless", "--path", str(ROOT/"game"),
                        "--fixed-fps", "15", "--script", "tests/edges.gd", "--",
                        "--targets", str(OUT)], check=True)
    check_targets(maps, OUT)
    template = Path(__file__).with_name("edges.html").read_text()
    payload = json.dumps(maps, separators=(",", ":"), allow_nan=False).replace("<", "\\u003c")
    (OUT/"index.html").write_text(template.replace("/*DATA*/[]", payload))
    print(OUT/"index.html")


if __name__ == "__main__":
    main()
