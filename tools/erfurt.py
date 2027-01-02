"""Build Vollquer's offline map of Erfurt. Only the importer needs osmium."""
import argparse
import base64
from collections import Counter, defaultdict
import gzip
from io import BytesIO
import json
import math
from pathlib import Path
import shutil
import subprocess
from urllib.request import Request, urlopen

import numpy as np
import osmium
from PIL import Image, ImageDraw
import shapely as geo
from shapely.ops import substring

from erfurt_lanes import lanes, one_way, turns
from erfurt_buildings import building_kind, building_record
from erfurt_houses import bridge_houses, support_houses
from erfurt_grades import bridge_grades
from erfurt_decks import distribute_decks, tram_medians
from erfurt_rails import distribute_rails
from erfurt_structures import group_bridges
from erfurt_stops import distribute_stops, symbols
from erfurt_turns import fit_approaches, junction_profiles, lane_profiles, samples, smooth_widths, split_acceleration_lanes
from erfurt_widths import continuations, default_width, inherit_widths, lane_widths, metres
from erfurt_roads import rings, surfaces
from erfurt_heights import build_heights, NORTH, CENTER, METRES, EAST_SCALE, ORIGIN, SIZE

OUTPUT = Path(__file__).resolve().parents[1] / "game/world"
SOURCE = "https://download.geofabrik.de/europe/germany/thueringen-latest.osm.pbf"
TILE = 250
COLS, ROWS = (v // TILE for v in SIZE)
BOUNDS = geo.box(*ORIGIN, ORIGIN[0]+SIZE[0], ORIGIN[1]+SIZE[1])
WIDTHS = dict(motorway=10, trunk=9, primary=9, secondary=8, tertiary=7, unclassified=5.5,
              residential=5.4, living_street=4.8, service=3.6, track=3.2,
              busway=3.6, pedestrian=4, cycleway=2, footway=1.6, path=1.4, bridleway=2)
COLORS = dict(residential="#263846", commercial="#2c3c4b", industrial="#33404c",
              farmland="#304c40", grass="#275646", park="#216350", wood="#23503f",
              square="#586777", water="#2887b9")


def state_source(cache):
    cache.mkdir(parents=True, exist_ok=True)
    state = cache / "thueringen.osm.pbf"
    if not state.exists():
        req = Request(SOURCE, headers={"User-Agent": "Vollquer-Erfurt-Map (+https://github.com/bratkartoffeln/Vollquer)"})
        tmp = state.with_suffix(".part")
        with urlopen(req, timeout=180) as response, tmp.open("wb") as target:
            shutil.copyfileobj(response, target)
        tmp.replace(state)
    return state


def extract(cache):
    state, city = state_source(cache), cache / "erfurt.osm.pbf"
    if not city.exists() or city.stat().st_mtime < state.stat().st_mtime:
        # A small buffer around the play area retains road continuations.
        x1, z1, x2, z2 = BOUNDS.buffer(150).bounds
        box = (CENTER+(x1-1500)/EAST_SCALE, NORTH-z2/METRES, CENTER+(x2-1500)/EAST_SCALE, NORTH-z1/METRES)
        bbox = ",".join(str((math.floor if i < 2 else math.ceil)(n*1000)/1000) for i, n in enumerate(box))
        subprocess.run(["osmium", "extract", "--bbox", bbox,
                        "--strategy", "smart", "--overwrite", "--output", str(city), str(state)], check=True)
    return city, osmium.FileProcessor(state).header.get("osmosis_replication_timestamp")


def project(points):
    return np.round((points - [CENTER, NORTH]) * [EAST_SCALE, -METRES] + [1500, 0], 1)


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


def crossfall(tags):
    """Signed rise to the left of the OSM way. Ignore longitudinal incline."""
    raw = tags.get("incline:across", "").strip().replace(",", ".")
    if not raw.endswith(("%", "°")):
        return None
    try:
        value = float(raw[:-1])
    except ValueError:
        return None
    if not math.isfinite(value) or abs(value) > 8:
        return None
    slope = value/100 if raw.endswith("%") else math.tan(math.radians(value))
    return slope if abs(slope) <= 0.08 else None


def road(tags):
    kind = tags.get("highway", "")
    base = kind.removesuffix("_link")
    if base not in WIDTHS or tags.get("area") == "yes" or tags.get("indoor") == "yes":
        return
    oneway = one_way(tags)
    width = metres(tags.get("width")) or metres(tags.get("width:carriageway"))
    if not width:
        width = WIDTHS[base]
        if kind.endswith("_link") or (oneway and base != "motorway"):
            width = min(width, 4.5)
    split = lanes(tags, base, oneway, width)
    measured = lane_widths(tags, split, oneway)
    if sum(split):
        width = sum(measured) if measured else default_width(kind, split)
    return [kind, round(min(40, max(1, width)), 2), tags.get("surface", ""),
            tags.get("bridge", "no") != "no", tags.get("tunnel", "no") != "no",
            oneway, tags.get("name", tags.get("ref", "")), *split, turns(tags, oneway)], measured


def parts(shape, kind="Polygon"):
    if shape.is_empty:
        return
    if shape.geom_type == kind:
        yield shape
    elif hasattr(shape, "geoms"):
        for member in shape.geoms:
            yield from parts(member, kind)


def read_features(path):
    """Assemble multipolygons before clipping, including the river islands."""
    cells = [[[], [], [], []] for _ in range(COLS*ROWS)]
    counts = Counter()
    roads, land, rails, markers = [], [], [], []
    bridge_tags, outlines, buildings = {}, [], []
    measured = {}
    factory = osmium.geom.WKBFactory()
    src = osmium.FileProcessor(path).with_locations("sparse_mem_array").with_areas().with_filter(
        osmium.filter.KeyFilter("man_made", "public_transport", "railway", "highway", "building", "landuse", "natural", "leisure",
                                "waterway", "amenity", "place", "area:highway", "shelter_type"))
    for entry in src:
        tags = entry.tags
        if entry.is_node():
            for kind in symbols(tags):
                point = project(np.array([entry.location.lon, entry.location.lat]))
                rank = 2 if tags.get("public_transport") == "stop_position" else 0
                direction = tags.get("traffic_signals:direction", "")
                if kind == "light" and not direction:
                    direction = tags.get("direction", "")
                markers.append((rank, kind, "n"+str(entry.id), tags.get("name", ""),
                                direction if direction in ("forward", "backward") else "", *point))
            if tags.get("natural") == "tree":
                x = round(1500+(entry.location.lon-CENTER)*EAST_SCALE, 1)
                z = round((NORTH-entry.location.lat)*METRES, 1)
                cell = owner(x, z)
                if cell:
                    i, ox, oz = cell
                    cells[i][3].extend((round(10*(x-ox)), round(10*(z-oz))))
                    counts["trees"] += 1
        elif entry.is_way():
            attrs = road(tags)
            stream = tags.get("waterway") in ("river", "stream", "canal") and not tags.get("tunnel")
            railway = tags.get("railway") in ("tram", "rail")
            signs = list(symbols(tags, False))
            if not (attrs or stream or railway or signs) or len(entry.nodes) < 2:
                continue
            # Partial downloads may omit referenced nodes. Joining the
            # remaining ends would invent a straight road across the gap.
            nodes = [(n.lon, n.lat) for n in entry.nodes if n.location.valid()]
            if len(nodes) != len(entry.nodes):
                continue
            coords = project(np.array(nodes))
            shape = geo.remove_repeated_points(geo.LineString(coords))
            if shape.length < 0.1 or not BOUNDS.intersects(shape):
                continue
            if (tags.get("bridge", "no") != "no" or tags.get("maxheight:physical") or tags.get("maxheight")
                    or tags.get("incline:across") or (attrs and tags.get("tunnel", "no") != "no")):
                bridge_tags[entry.id] = dict(tags)
            for kind in signs:
                point = geo.Polygon(shape).representative_point() if shape.is_ring else shape.centroid
                markers.append((1, kind, "w"+str(entry.id), tags.get("name", ""), "", point.x, point.y))
            if railway:
                rails.append((entry.id, dict(tags), shape))
            if attrs:
                attrs, widths = attrs
                if widths:
                    measured[entry.id] = widths
                placement = [tags.get(k, "") for k in ("placement", "placement:forward", "placement:backward")]
                roads.append(([*attrs, entry.id, placement], shape, "bridge" not in tags and "ford" not in tags))
            elif stream:
                # Small watercourses often have only a centreline. Wide
                # channels also retain their surveyed bank polygons.
                width = metres(tags.get("width")) or (1.4 if tags.get("waterway") == "stream" else 3.5)
                land.append(("water", shape.buffer(min(width/2, 4), quad_segs=2)))
        elif entry.is_area():
            if tags.get("man_made") == "bridge":
                shape = geo.transform(geo.from_wkb(factory.create_multipolygon(entry)), project)
                for poly in parts(geo.make_valid(shape)):
                    if BOUNDS.intersects(poly):
                        outlines.append((entry.orig_id(), dict(tags), poly))
                # The Krämerbrücke also has a mapped building on it.
            building = building_kind(tags)
            area = area_kind(tags)
            if building:
                if building in ("no", "roof", "bridge", "carport", "canopy") or \
                        tags.get("location") == "underground" or metres(tags.get("min_height")) > 2:
                    continue
            elif not area or (tags.get("highway") and tags.get("area") != "yes" and entry.from_way()):
                continue
            shape = geo.transform(geo.from_wkb(factory.create_multipolygon(entry)), project)
            if not BOUNDS.intersects(shape):
                continue
            for poly in parts(shape):
                if building:
                    x1, z1, x2, z2 = poly.bounds
                    cell = owner((x1+x2)/2, (z1+z2)/2)
                    if cell:
                        i, ox, oz = cell
                        coords = local(poly.exterior, ox, oz, True)
                        if len(coords) >= 6:
                            record = building_record(tags, building, poly.area, coords)
                            cells[i][2].append(record)
                            buildings.append((i, ox, oz, poly, record, entry.id))
                            if tags.get("roof:shape"):
                                counts["roof_shapes"] += 1
                            if record[0] in ("shelter", "platform_canopy"):
                                counts["shelters"] += 1
                            counts["buildings"] += 1
                else:
                    land.append((area, poly if poly.is_valid else geo.make_valid(poly)))
    counts.update(roads=len(roads), land=len(land))
    return cells, counts, land, roads, rails, markers, bridge_tags, outlines, measured, buildings


def owner(x, z):
    col, row = math.floor((x-ORIGIN[0])/TILE), math.floor((z-ORIGIN[1])/TILE)
    if 0 <= col < COLS and 0 <= row < ROWS:
        return row*COLS+col, ORIGIN[0]+col*TILE, ORIGIN[1]+row*TILE


def tiles(shape, margin=0):
    x1, z1, x2, z2 = shape.bounds
    for row in range(max(0, math.floor((z1-margin-ORIGIN[1])/TILE)),
                     min(ROWS, math.floor((z2+margin-ORIGIN[1])/TILE)+1)):
        for col in range(max(0, math.floor((x1-margin-ORIGIN[0])/TILE)),
                         min(COLS, math.floor((x2+margin-ORIGIN[0])/TILE)+1)):
            yield row*COLS+col, ORIGIN[0]+col*TILE, ORIGIN[1]+row*TILE


def local(line, ox, oz, polygon=False):
    # Decimetres relative to the cell. Keep portal endpoints exactly equal.
    coords = np.rint((geo.get_coordinates(line)-[ox, oz])*10).astype(np.int32)
    if polygon:
        coords = coords[:-1]
    # The clip may create a new endpoint less than 5 cm from a node.
    if len(coords) >= 2 and np.array_equal(coords[0], coords[1]):
        coords = coords[1:]
    if len(coords) >= 2 and np.array_equal(coords[-2], coords[-1]):
        coords = coords[:-1]
    return coords.reshape(-1).tolist()


def road_parts(attrs, line, infer, waters):
    """Cover missing bridge tags only at actual bank-to-bank crossings."""
    if attrs[3] or attrs[4] or not infer or attrs[0] in ("path", "track", "footway", "cycleway", "bridleway"):
        yield attrs, line
        return
    spans = []
    for i in waters.query(line, predicate="crosses"):
        for segment in parts(line.intersection(waters.geometries[i]), "LineString"):
            ends = sorted(line.project(geo.Point(p)) for p in (segment.coords[0], segment.coords[-1]))
            if 1 < ends[0] and ends[1] < line.length-1 and 1 <= ends[1]-ends[0] < 100:
                spans.append((max(0, ends[0]-4), min(line.length, ends[1]+4)))
    merged = []
    for a, b in sorted(spans):
        if merged and a <= merged[-1][1]+2:
            merged[-1][1] = max(b, merged[-1][1])
        else:
            merged.append([a, b])
    start = 0
    for a, b in merged:
        if a-start > 0.1:
            yield attrs, substring(line, start, a)
        yield [*attrs[:3], True, *attrs[4:]], substring(line, a, b)
        start = b
    if start == 0:
        yield attrs, line
    elif line.length-start > 0.1:
        yield attrs, substring(line, start, line.length)


def distribute(cells, counts, land, roads, profiles, grades, tags=None, originals=None):
    waters = geo.STRtree([p for kind, p in land if kind == "water"])
    for kind, polygon in land:
        for i, x, z in tiles(polygon):
            piece = geo.clip_by_rect(polygon, x-1, z-1, x+TILE+1, z+TILE+1)
            if not piece.is_valid:
                piece = geo.make_valid(piece)
            for ring in rings(piece):
                coords = local(ring, x, z, True)
                if len(coords) >= 6:
                    cells[i][1].append([kind, coords])
    bridges = []
    junctions = defaultdict(set)
    for attrs, line, infer in roads:
        way = (originals or {}).get(attrs[11], attrs[11])
        slope = crossfall((tags or {}).get(way, {}))
        # Field 16 is reserved for bridge levels in format 5.
        extra = [] if slope is None else [[], slope]
        for record, section in road_parts(attrs, line, infer, waters):
            if record[3]:
                counts["bridges" if attrs[3] else "inferred"] += 1
                # A continuous bridge can be split into several OSM ways.
                # Every affected tile needs its neighbours' endpoint data
                # to construct the same height at the shared abutment.
                owners = set(tiles(section, record[1]/2+12))
                ends = (section.coords[0], section.coords[-1])
                for endpoint in ends:
                    junctions[endpoint].update(owners)
                # The deck is constant, but individual lanes can be unequal.
                profile = profiles.get(record[11]) if section is line else None
                bridges.append((record, section, ends, profile))
                continue
            # Keep entire segments on either side of the border. Rounding
            # two independently clipped endpoints would give the same road
            # two slightly different directions at the seam.
            profile = profiles.get(record[11]) if section is line else None
            points, edges = samples(section, profile)
            margin = max(15, record[1]/2+3)
            if edges:
                margin = max(margin, 3+np.max(np.abs(edges))/100)
            low = np.minimum(points[:-1], points[1:])-margin
            high = np.maximum(points[:-1], points[1:])+margin
            along = np.cumsum(np.hypot(*np.diff(points, axis=0).T))
            for i, x, z in tiles(section, margin):
                hits = ((low[:, 0] <= x+TILE) & (high[:, 0] >= x) &
                        (low[:, 1] <= z+TILE) & (high[:, 1] >= z))
                for start, end in np.flatnonzero(np.diff(hits, prepend=False, append=False)).reshape(-1, 2):
                    coords = local(geo.LineString(points[start:end+1]), x, z)
                    if len(coords) >= 4:
                        distance = along[start-1] if start else 0
                        rows = edges[start:end+1]
                        if rows:
                            # A blend at the far end of a kilometre-long way
                            # can lie outside the live extract. Use the same
                            # buffer for an ordinary, centred section either way.
                            half = record[1]*50
                            default = np.linspace(-half, half, len(rows[0]))
                            if np.allclose(rows, default, rtol=0, atol=1e-6):
                                rows = []
                        cells[i][0].append([*record[:10], coords, round(float(distance), 2),
                                            record[10], way, round(section.length, 2), rows, *extra])
    for record, section, (a, b), profile in bridges:
        _, edges = samples(section, profile)
        for i, x, z in sorted(junctions[a] | junctions[b]):
            cells[i][0].append([*record[:10], local(section, x, z), 0, *record[10:12],
                                round(section.length, 2), edges, grades.levels.get(record[11], [])])


def overview(land, roads, rails):
    """Bake the city-scale map once. The HUD uses the detailed local roads."""
    image = Image.new("RGB", (SIZE[0]//4, SIZE[1]//4), "#192c39")
    draw = ImageDraw.Draw(image)

    def xy(line):
        return np.rint((geo.get_coordinates(line)-ORIGIN)/4).astype(int).reshape(-1).tolist()

    for kind, area in sorted(land, key=lambda a: list(COLORS).index(a[0])):
        for poly in parts(area):
            if poly.area < 80:
                continue
            draw.polygon(xy(poly.exterior), fill=COLORS[kind])
            for hole in poly.interiors:
                draw.polygon(xy(hole), fill="#192c39")
    layers = [[], [], [], []]
    for attrs, line, _ in roads:
        kind = attrs[0].removesuffix("_link")
        layer = 1
        if kind in ("footway", "path", "track", "bridleway", "cycleway", "service"):
            layer = 0
        elif kind in ("secondary", "tertiary"):
            layer = 2
        elif kind in ("motorway", "trunk", "primary"):
            layer = 3
        layers[layer].append(line)
    for paths, color, width in zip(layers, ["#425766", "#c5d3d9", "#f7e4b7", "#ffc765"], [1, 2, 3, 5]):
        for line in paths:
            draw.line(xy(line), color, width, joint="curve")
    for elevated in (False, True):
        for _, tags, line in rails:
            if tags.get("tunnel", "no") != "no" or (tags.get("bridge", "no") != "no") != elevated:
                continue
            draw.line(xy(line), "#ff8395" if tags["railway"] == "tram" else "#ada2e5", 2)
        if not elevated:
            for attrs, line, _ in roads:
                if attrs[3] and attrs[1] >= 4:
                    draw.line(xy(line), "#c5d3d9", 2)
    preview = image.resize((SIZE[0]//8, SIZE[1]//8), Image.Resampling.BOX).quantize(64, dither=Image.Dither.NONE)
    stream = BytesIO()
    preview.save(stream, format="PNG")
    return base64.b64encode(stream.getvalue()).decode("ascii")


def encode(value):
    raw = json.dumps(value, separators=(",", ":"), ensure_ascii=False).encode()+b"\n"
    return gzip.compress(raw, compresslevel=7, mtime=0)


def prepare(features, heights, *, allow_empty=False):
    """Resolve the connected OSM graph once, before requesting individual cells."""
    cells, counts, land, roads, rails, markers, tags, outlines, measured, buildings = features
    if not roads and not allow_empty:
        raise ValueError("Keine befahrbare Karte")
    # Live imports use the packaged DEM, which is quantised to 2 cm.
    # Matching it here also keeps the railway profiles identical.
    heights = np.rint(heights*50)/50
    originals = split_acceleration_lanes(roads, measured)
    links = continuations(roads)
    counts["inherited_widths"] = inherit_widths(roads, measured, links)
    profiles = lane_profiles(roads, measured)
    counts["tapers"] = sum(bool(x[2]) for x in profiles.values())
    counts["width_blends"] = smooth_widths(roads, profiles, links)
    counts.update(junction_profiles(roads, profiles))
    counts["fitted_approaches"] = fit_approaches(roads, profiles, buildings)
    structures = group_bridges(roads, rails, tags, outlines, land)
    houses = bridge_houses(buildings, roads, land, outlines, structures)
    grades = bridge_grades(roads, rails, land, tags, structures, heights, counts, origin=ORIGIN)
    shared = {way for deck in structures for way in deck.ways}
    counts.update(decks=len(structures), shared_ways=len(shared),
                  inferred_decks=sum(deck.id < 0 for deck in structures))
    distribute(cells, counts, land, roads, profiles, grades, tags, originals)
    tracks = [[] for _ in cells]
    signs = [[] for _ in cells]
    decks = [[] for _ in cells]
    distribute_decks(structures, roads, rails, heights, tiles, decks, grades=grades)
    support_houses(houses, decks, heights, grades, tiles, counts)
    medians = list(tram_medians(structures, roads, rails))
    paved = defaultdict(list)
    for area in medians:
        for i, x, z in tiles(area, 2):
            paved[i].append(area)
    distribute_rails(rails, roads, land, heights, ORIGIN, counts, tiles, TILE, tracks, profiles, shared, medians)
    distribute_stops(markers, roads, rails, signs, counts, owner, profiles)
    grades.clear_passages()
    return cells, tracks, signs, decks, paved, grades.grid


def cell_bytes(prepared, i, tunnels=None):
    """Stateless final geometry pass, shared by live requests and the offline pack."""
    cells, tracks, signs, decks, paved, _ = prepared
    origin = np.array([i % COLS, i // COLS])*TILE + ORIGIN
    roads, land, buildings, trees = cells[i]
    ground = roads
    extra = []
    if tunnels:
        tubes, tiles, ids = tunnels
        indices = tiles.get(tuple(origin//TILE), ())
        buried = sorted({r[13] for r in roads if r[13] in ids})
        if indices or buried:
            # Keep the original lines for street names. Only the upper
            # road mesh loses the underground pavement and its kerbs.
            ground = [r for r in roads if r[13] not in ids]
            extra.append([buried, [tubes[k] for k in indices]])
    faces, kerbs = surfaces(ground, TILE, origin, tracks[i], paved.get(i))
    return encode([roads, sorted(land), buildings, trees, faces, kerbs, tracks[i], signs[i], decks[i], *extra])


def build(cache, output):
    path, date = extract(cache)
    features = read_features(path)
    cells, counts, land, roads, rails = features[:5]
    print(date, counts, flush=True)
    if not counts["buildings"]:
        raise ValueError("Keine Gebäude im Erfurter Ausschnitt")
    from world_tunnels import dynamic
    prepared = prepare(features, build_heights(cache, output))
    tunnels = dynamic(roads, features[6], (*np.floor_divide(ORIGIN, TILE), COLS, ROWS))
    print(counts, flush=True)
    # Each gzip member is independently readable JSON. Lengths let Godot
    # seek straight to the requested 250 m cell, even inside a PCK.
    blocks = []
    buffer = bytearray()
    for i in range(len(cells)):
        data = cell_bytes(prepared, i, tunnels)
        if not blocks or len(buffer)+len(data) > 1800000:
            if buffer:
                (output / f"erfurt-{len(blocks):02}.osm.gz").write_bytes(buffer)
            blocks.append([])
            buffer.clear()
        blocks[-1].append(len(data))
        buffer.extend(data)
    (output / f"erfurt-{len(blocks):02}.osm.gz").write_bytes(buffer)
    index = dict(format=5, origin=ORIGIN, size=SIZE, tile=TILE, date=date, counts=counts, blocks=blocks,
                 grades=prepared[-1], source="© OpenStreetMap contributors, ODbL 1.0",
                 overview=overview(land, roads, rails))
    (output / "erfurt.osm.gz").write_bytes(encode(index))
    from erfurt_buses import build_buses
    build_buses(cache, output)
    print(counts, len(blocks), "Dateien mit", len(cells), "Kacheln")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    build(args.cache, args.output)
