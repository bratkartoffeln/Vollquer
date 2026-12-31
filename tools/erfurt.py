"""Rebuild the redistributable Erfurt test map from OSM and Mapterhorn.

The input directory is an offline cache. Only missing files are requested.
Run once per map revision, not on end-user installations.
"""
import argparse
import gzip
import json
import math
from pathlib import Path
import re
import struct
from urllib.parse import urlencode
from urllib.request import Request, urlopen

OUTPUT = Path(__file__).resolve().parents[1] / "game/world"
BBOX = "50.9629,11.0084,50.9860,11.0521"
NORTH, CENTER = 50.98578, 11.0302734375
METRES = 40075016.6856 / 360
EAST_SCALE = METRES * math.cos(math.radians(50.97455))
WAYS = """[out:json][timeout:90][bbox:%s];
(
  way[highway];
  way[building];
  way[landuse];
  way[natural~"^(wood|water|grassland|scrub)$"];
  way[leisure~"^(park|garden|pitch|playground)$"];
  way[waterway];
  way[amenity=parking];
  relation[natural=water];
  relation[waterway=riverbank];
  relation[building];
  node[natural=tree];
);
out geom;""" % BBOX
SQUARES = ('[out:json][timeout:30][bbox:%s];(way[amenity=marketplace];way[place=square];'
           'way["area:highway"=pedestrian];relation[place=square];relation[amenity=marketplace];);out geom;' % BBOX)
WIDTHS = dict(trunk=9, primary=9, secondary=8, tertiary=7, unclassified=5.5,
              residential=5.4, living_street=4.8, service=3.6, track=3.2,
              pedestrian=4, cycleway=2, footway=1.6, path=1.4)


def download(cache, file, url):
    path = cache / file
    if not path.exists():
        req = Request(url, headers={"User-Agent": "Vollquer-Erfurt-Map (+https://github.com/bratkartoffeln/Vollquer)",
                                    "Accept-Encoding": "gzip"})
        with urlopen(req, timeout=120) as response:
            data = response.read()
            if response.headers.get("Content-Encoding") == "gzip":
                data = gzip.decompress(data)
        path.write_bytes(data)
    return path.read_bytes()


def coordinates(p):
    return round(1500+(p["lon"]-CENTER)*EAST_SCALE, 1), round((NORTH-p["lat"])*METRES, 1)


def rings(element):
    # Join split outer rings of e.g. the Breitstrom. Courtyards are simplified.
    if element["type"] == "way":
        yield element["geometry"]
        return
    parts = [m["geometry"] for m in element["members"] if m["role"] == "outer" and m.get("geometry")]
    while parts:
        line = parts.pop()
        while line[-1] != line[0]:
            for i, part in enumerate(parts):
                if line[-1] in (part[0], part[-1]):
                    line += (part if line[-1] == part[0] else part[::-1])[1:]
                    parts.pop(i)
                    break
            else:
                break
        if line[0] == line[-1]:
            yield line


def metres(value):
    match = re.fullmatch(r"(\d+(?:[.,]\d+)?)\s*m?", value or "")
    return float(match[1].replace(",", ".")) if match else 0


def area_kind(t):
    if t.get("natural") == "water" or t.get("waterway") == "riverbank":
        return "water"
    if (t.get("place") == "square" or t.get("amenity") in ("parking", "marketplace")
            or t.get("area:highway") == "pedestrian" or t.get("highway") == "pedestrian"):
        return "square"
    if t.get("natural") in ("wood", "scrub") or t.get("landuse") == "forest":
        return "wood"
    if t.get("leisure") in ("garden", "park", "pitch", "playground"):
        return "park"
    if t.get("natural") == "grassland" or t.get("landuse") in ("grass", "meadow", "village_green", "flowerbed"):
        return "grass"
    if t.get("landuse") in ("industrial", "commercial", "farmland", "residential"):
        return t["landuse"]


def add_way(out, tags, geometry):
    points = []
    for p in geometry:
        point = coordinates(p)
        if not points or points[-1] != point:
            points.append(point)
    if len(points) < 2:
        return
    closed = points[0] == points[-1]
    name = tags.get("name", "")
    kind = tags.get("highway", "")
    if closed and len(points) >= 4:
        coords = [n for p in points[:-1] for n in p]
        if tags.get("building") and tags["building"] not in ("no", "roof", "bridge", "carport"):
            if tags.get("location") == "underground" or metres(tags.get("min_height")) > 2:
                return
            h = metres(tags.get("height")) or metres(tags.get("building:levels")) * 3.2
            out["buildings"].append([tags["building"], round(min(100, h), 1),
                                     tags.get("roof:shape", ""), name, coords])
            return
        land = area_kind(tags)
        if land and (not kind or tags.get("area") == "yes" or tags.get("type") == "multipolygon"):
            out["land"].append([land, coords])
            return
    if kind.removesuffix("_link") not in WIDTHS or tags.get("area") == "yes" or tags.get("indoor") == "yes":
        return
    oneway = {"yes": 1, "1": 1, "-1": -1}.get(tags.get("oneway"), 0)
    lanes = metres(tags.get("lanes"))
    width = metres(tags.get("width")) or lanes * 3.2
    if not width:
        width = WIDTHS[kind.removesuffix("_link")]
        if oneway or kind.endswith("_link"):
            width = min(width, 4.5)
    out["roads"].append([kind, round(min(24, max(1, width)), 1), tags.get("surface", ""),
                         tags.get("bridge", "no") != "no", tags.get("tunnel", "no") != "no",
                         oneway, name, [n for p in points for n in p]])


def build(cache, output):
    cache.mkdir(parents=True, exist_ok=True)
    elements = {}
    out = dict(roads=[], buildings=[], land=[], trees=[], source="© OpenStreetMap contributors, ODbL 1.0")
    for filename, query in [("erfurt.osm.json", WAYS), ("squares.json", SQUARES)]:
        url = "https://overpass-api.de/api/interpreter?" + urlencode({"data": query})
        data = json.loads(download(cache, filename, url))
        if data.get("remark") or not data.get("elements"):
            raise ValueError(f"{filename}: {data.get('remark', 'Keine Daten')}")
        out.setdefault("date", data["osm3s"]["timestamp_osm_base"])
        for e in data["elements"]:
            elements[e["type"], e["id"]] = e
    for e in elements.values():
        if e["type"] == "node":
            out["trees"].extend(coordinates(e))
        else:
            for geometry in rings(e):
                add_way(out, e["tags"], geometry)
    if not out["roads"] or not out["buildings"]:
        raise ValueError("Keine befahrbare Karte")
    terrain = bytearray()
    for y in (5486, 5487):
        for x in (8693, 8694):
            tile = download(cache, f"d{x%10}-{y%10}.webp", f"https://tiles.mapterhorn.com/14/{x}/{y}.webp")
            if tile[8:12] != b"WEBP":
                raise ValueError("Höhenkachel fehlt")
            terrain += struct.pack("<I", len(tile)) + tile
    output.mkdir(parents=True, exist_ok=True)
    # Keep elevation and the ODbL database separate. Both use a shared local
    # metre grid, centred at the join of the two x tiles.
    with gzip.GzipFile(output / "erfurt.osm.gz", "wb", mtime=0) as f:
        f.write(json.dumps(out, separators=(",", ":"), ensure_ascii=False).encode())
    (output / "erfurt.dem").write_bytes(terrain)
    print(out["date"], len(out["roads"]), "Wege", len(out["buildings"]), "Gebäude",
          len(out["land"]), "Flächen", len(out["trees"])//2, "Bäume")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    build(args.cache, args.output)
