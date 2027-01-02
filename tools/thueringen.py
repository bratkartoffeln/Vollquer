"""Build the optional Thuringia pack. The offline Erfurt game remains self-contained."""
import argparse
from concurrent.futures import ProcessPoolExecutor, as_completed
from functools import lru_cache
import gzip
import json
import math
import os
from pathlib import Path
import shutil
import struct
import subprocess
from tempfile import TemporaryDirectory

import numpy as np
import osmium
import shapely as geo

import erfurt as city
from erfurt_heights import NORTH, CENTER, METRES, EAST_SCALE, STEP

WEST, NORTH_Z = -90000, -80000
WIDTH, HEIGHT = 210000, 170000
SIZE = 80  # 20 km per archive, indexed by the usual 250 m cells.
HALO = 4   # complete the graph for another kilometre on each side
TILE = city.TILE
DEM_SHAPE = (int(HEIGHT/STEP)+1, int(WIDTH/STEP)+1)
FORMAT = 1


def outline(source):
    """Use the state's actual administrative boundary, including enclaves."""
    with TemporaryDirectory() as work:
        part = Path(work)/"border.osm.pbf"
        subprocess.run(["osmium", "getid", "-r", str(source), "r62366", "-o", str(part)], check=True)
        for obj in osmium.FileProcessor(part).with_locations().with_areas():
            if obj.is_area() and obj.tags.get("ISO3166-2") == "DE-TH":
                polygon = geo.from_wkb(osmium.geom.WKBFactory().create_multipolygon(obj))
                return geo.make_valid(geo.transform(polygon, city.project))
    raise ValueError("Thüringer Landesgrenze fehlt im OSM-Auszug")


def regions(border):
    # Leave a shoulder outside the border for the car and the camera.
    # A distance query also keeps small exclaves and narrow corners.
    geo.prepare(border)
    shape = border.buffer(375).simplify(2)
    geo.prepare(shape)
    for z in range(-360, 360, SIZE):
        for x in range(-360, 480, SIZE):
            if not shape.intersects(geo.box(x*TILE, z*TILE, (x+SIZE)*TILE, (z+SIZE)*TILE)):
                continue
            xx, zz = np.meshgrid(np.arange(x, x+SIZE)*TILE, np.arange(z, z+SIZE)*TILE)
            mask = geo.intersects(shape, geo.box(xx, zz, xx+TILE, zz+TILE))
            if np.any(mask):
                yield x, z, mask


def name(x, z):
    return f"{x}_{z}"


def split(source, cache, jobs):
    # Several extracts per PBF scan. Smart preserves complete ways and members
    # of multipolygons that continue outside the requested rectangle.
    cache.mkdir(parents=True, exist_ok=True)
    missing = []
    for x, z, _ in jobs:
        path = cache/(name(x, z)+".osm.pbf")
        if path.exists():
            continue
        x1, z1 = (x-HALO)*TILE, (z-HALO)*TILE
        x2, z2 = (x+SIZE+HALO)*TILE, (z+SIZE+HALO)*TILE
        bbox = [CENTER+(x1-1500)/EAST_SCALE, NORTH-z2/METRES,
                CENTER+(x2-1500)/EAST_SCALE, NORTH-z1/METRES]
        missing.append({"output": path.name, "bbox": bbox})
    # osmium keeps a dense node bit map per output even for sparse areas.
    # Bound memory independently of the size of the selected state.
    for i in range(0, len(missing), 2):
        batch = missing[i:i+2]
        with TemporaryDirectory(dir=cache) as work:
            config = Path(work)/"areas.json"
            config.write_text(json.dumps({"directory": str(Path(work).resolve()), "extracts": batch}))
            subprocess.run(["osmium", "extract", "-c", str(config), "--strategy", "smart", str(source)], check=True)
            for record in batch:
                f = Path(work)/record["output"]
                f.replace(cache/f.name)
        print(f"{i+len(batch)}/{len(missing)} OSM-Ausschnitte", flush=True)


def terrain(raw, x, z, pad):
    """Read the exact same border samples on both sides of a region."""
    data = np.memmap(raw, dtype="<i4", mode="r", shape=DEM_SHAPE)
    v = np.arange(-pad, SIZE*16+pad+1)
    rows = (v+z*16-int(NORTH_Z/STEP)).clip(0, data.shape[0]-1)
    cols = (v+x*16-int(WEST/STEP)).clip(0, data.shape[1]-1)
    return data[np.ix_(rows, cols)]


def bake(job, parts, raw, target):
    """Each worker owns one grid at a time. Never split the graph at the output edge."""
    x, z, mask = job
    stem = name(x, z)
    city.ORIGIN = ((x-HALO)*TILE, (z-HALO)*TILE)
    city.COLS = city.ROWS = SIZE+2*HALO
    city.SIZE = (city.COLS*TILE, city.ROWS*TILE)
    city.BOUNDS = geo.box(*city.ORIGIN, (x+SIZE+HALO)*TILE, (z+SIZE+HALO)*TILE)
    features = city.read_features(parts/(stem+".osm.pbf"))
    graph = city.prepare(features, terrain(raw, x, z, HALO*16)/100, allow_empty=True)
    offsets = [(SIZE*SIZE+1)*4]
    # Store a zero-length entry only outside the state. Inside the state,
    # even forests without a single road have a proper, loadable tile.
    tmp = target/(stem+".part")
    with tmp.open("wb") as stream:
        stream.seek(offsets[0])
        for i, active in enumerate(mask.flat):
            if active:
                row, col = divmod(i, SIZE)
                data = city.cell_bytes(graph, (row+HALO)*city.COLS+col+HALO)
                if len(data) >= 4194304:
                    raise ValueError(f"Kachel zu groß: {x+col} {z+row}")
                stream.write(data)
            offsets.append(stream.tell())
        stream.seek(0)
        stream.write(np.asarray(offsets, dtype="<u4").tobytes())
    # Assign each height sample to exactly one core, independent of how
    # many neighbouring extraction rectangles contain the same bridge.
    rise = np.asarray(graph[-1], dtype="<i4").reshape(-1, 3)
    owner = ((rise[:, :2]//64-[x, z])//SIZE == 0).all(axis=1)
    rise[owner].tofile(target/(stem+".rise"))
    tmp.replace(target/(stem+".cells"))
    return stem, int(mask.sum()), offsets[-1], features[1]["fitted_approaches"]


def bake_all(jobs, parts, raw, target, workers):
    target.mkdir(parents=True, exist_ok=True)
    pending = [job for job in jobs if not (target/(name(*job[:2])+".cells")).is_file()]
    failures = []
    with ProcessPoolExecutor(max_workers=workers) as pool:
        tasks = {pool.submit(bake, job, parts, raw, target): job[:2] for job in pending}
        for task in as_completed(tasks):
            try:
                print("Region", *task.result(), flush=True)
            except Exception:
                import traceback
                failures.append(tasks[task])
                traceback.print_exc()
    if failures:
        raise RuntimeError(f"Unvollständige Regionen: {failures}")


PLACES = (
    "Weimar", "Jena", "Gera", "Eisenach", "Gotha", "Nordhausen", "Suhl",
    "Mühlhausen/Thüringen", "Altenburg", "Ilmenau", "Arnstadt", "Apolda",
    "Saalfeld/Saale", "Sonneberg", "Meiningen", "Oberhof", "Greiz",
    "Heilbad Heiligenstadt", "Sondershausen", "Schleiz", "Bad Salzungen",
)


def centres(source):
    chosen = {}
    reader = osmium.FileProcessor(source, osmium.osm.NODE).with_filter(osmium.filter.KeyFilter("place"))
    for entry in reader:
        town = entry.tags.get("name")
        if town in PLACES and entry.tags.get("place") in ("city", "town"):
            chosen[town] = city.project(np.array([entry.location.lon, entry.location.lat]))
    return [(town.split("/")[0], chosen[town]) for town in PLACES]


def cell(folder, x, z):
    """Read back a single packed cell, including at negative map coordinates."""
    a, b = ((n+SIZE//2)//SIZE*SIZE-SIZE//2 for n in (x, z))
    archive = folder/(name(a, b)+".cells")
    if not archive.exists():
        return None
    with archive.open("rb") as f:
        f.seek(((z-b)*SIZE+x-a)*4)
        start, end = struct.unpack("<II", f.read(8))
        if end == start:
            return None
        f.seek(start)
        return json.loads(gzip.decompress(f.read(end-start)))


def road_start(folder, town, center):
    """Prefer a long straight, level, named lane near the mapped town centre."""
    x0, z0 = np.floor(center/TILE).astype(int)
    choices = []
    for z in range(z0-3, z0+4):
        for x in range(x0-3, x0+4):
            groups = cell(folder, x, z)
            if not groups:
                continue
            origin = np.array([x, z])*TILE
            for r in groups[0]:
                if (r[0] not in ("primary", "secondary", "tertiary", "unclassified", "residential")
                        or r[2] not in ("", "asphalt", "paved") or r[3] or r[4] or not r[6] or r[1]<5
                        or r[15] or any(r[12]) or not r[7]):
                    continue
                points = np.reshape(r[10], (-1, 2))/10
                for a, b in zip(points, points[1:]):
                    length = np.linalg.norm(b-a)
                    if length < 32:
                        continue
                    direction = (b-a)/length
                    # Choose the rightmost through lane, clear of the kerb.
                    width = r[1]/sum(r[7:10])
                    p = (a+b)/2+direction[::-1]*[-1, 1]*(r[1]-width)/2
                    if min(*p, *(TILE-p)) < 8:
                        continue
                    if not any(code == 1 and geo.contains_xy(geo.Polygon(np.reshape(coords, (-1, 2))/100), *p)
                               for code, coords in groups[4]):
                        continue
                    cost = np.linalg.norm(p+origin-center)-min(100, length)*2+80*(r[0] == "residential")
                    choices.append((cost, r[6], *np.round(p+origin, 2), math.atan2(*-direction)))
    if not choices:
        raise ValueError(f"Kein Startpunkt in {town}")
    _, street, x, z, yaw = min(choices)
    print(town, street, x, z, flush=True)
    return [town, x, z, round(yaw, 7)]


def supported_grades(packed, jobs):
    """Fade extrapolated earthworks where a road curves away from a bridge."""
    @lru_cache(maxsize=384)
    def surfaces(x, z):
        tile = cell(packed, x, z)
        if not tile:
            return []
        at = np.array([x, z])*TILE
        faces = [geo.Polygon(np.reshape(coords, (-1, 2))/100+at) for _, coords in tile[4]]
        # Decks are separate from the ground mesh. Protect the bank even
        # when only the neighbouring cell contains an approach road.
        for r in tile[0]:
            if r[3]:
                axis = geo.LineString(np.reshape(r[10], (-1, 2))/10+at)
                faces.append(axis.buffer(r[1]/2, quad_segs=2))
        return faces

    profiles = {}
    for x, z, _ in jobs:
        rows = np.fromfile(packed/(name(x, z)+".rise"), dtype="<i4").reshape(-1, 3)
        # Core ownership is unique. Apply the same adjustment to all
        # copies of the shared edge by filtering before adding the apron.
        keys = rows[:, :2]//64-[x, z]
        ids = keys[:, 1]*SIZE+keys[:, 0]
        order = np.argsort(ids)
        for idx in np.split(order, np.flatnonzero(np.diff(ids[order]))+1):
            if not len(idx):
                continue
            u, v = keys[idx[0]]+[x, z]
            faces = [f for i in range(u-1, u+2) for j in range(v-1, v+2) for f in surfaces(i, j)]
            points = geo.points(rows[idx, :2]*(TILE/64))
            distance = np.full(len(idx), 36.)
            if faces:
                pairs, gaps = geo.STRtree(faces).query_nearest(
                    points, max_distance=36, all_matches=False, return_distance=True)
                distance[pairs[0]] = gaps
            # Keep the entire surface, its interpolation stencil and the
            # adjacent shoulder intact. Taper over the following 24 metres.
            weight = np.clip((36-distance)/24, 0, 1)
            rows[idx, 2] = np.rint(rows[idx, 2]*weight**2*(3-2*weight))
        profiles[x, z] = rows[rows[:, 2]>0]
    return profiles


def height_patch(x, z, raw, profiles):
    # A two-cell apron keeps the cubic interpolation and the sparse grade
    # corrections identical on both sides, down to the last terrain vertex.
    data = terrain(raw, x, z, 32)
    if data.min() < 0 or data.max() > 131070:
        raise ValueError("Höhenraster außerhalb des gültigen Bereichs")
    buffer = bytearray((data//2).astype("<u2").tobytes())
    for i in range(x-SIZE, x+SIZE+1, SIZE):
        for j in range(z-SIZE, z+SIZE+1, SIZE):
            if (i, j) in profiles:
                samples = profiles[i, j]
                offset = samples[:, :2]-np.array([x, z])*64
                keep = ((offset >= -128) & (offset <= SIZE*64+128)).all(axis=1)
                buffer.extend(samples[keep].tobytes())
    return gzip.compress(bytes(buffer), compresslevel=2, mtime=0)


def install(jobs, packed, raw, overview, starts, output, date):
    """Publish a complete immutable generation before switching the small index."""
    from thueringen_heights import ATTRIBUTION
    output.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=output) as temp:
        dest = Path(temp)
        for part in ("overview.png", "thueringen.bus.gz"):
            shutil.copyfile(overview/part, dest/part)
        profiles = supported_grades(packed, jobs)
        items = []
        for x, z, mask in jobs:
            base = name(x, z)
            cells = packed/(base+".cells")
            with cells.open("rb") as f:
                offsets = np.fromfile(f, dtype="<u4", count=SIZE*SIZE+1).astype(int)
            if (offsets[0] != 4*len(offsets) or offsets[-1] != cells.stat().st_size
                    or not np.array_equal(np.diff(offsets)>0, mask.ravel()) or np.any(np.diff(offsets)<0)):
                raise ValueError(f"Fehler im Kachelindex {base}")
            shutil.copyfile(cells, dest/cells.name)
            patch = height_patch(x, z, raw, profiles)
            (dest/(base+".hgt")).write_bytes(patch)
            items.append([x, z, int(offsets[-1]), len(patch)])
        from world_tunnels import build as build_tunnels
        build_tunnels(dest, date)
        from world_viaducts import build as build_viaducts
        build_viaducts(dest, date)
        key = "region-"+dest.name
        index = dict(format=FORMAT, span=SIZE, data=key, date=date, regions=items, starts=starts,
                     cells=sum(int(j[2].sum()) for j in jobs),
                     sources=["© OpenStreetMap contributors, ODbL 1.0, https://www.openstreetmap.org/copyright",
                              "© GDI-Th, dl-de/by-2-0, via Mapterhorn, bearbeitet", ATTRIBUTION])
        (dest/"index.tmp").write_text(json.dumps(index, ensure_ascii=False, indent=2)+"\n")
        dest.rename(output/key)
        (output/key/"index.tmp").replace(output/"world.json")
    print(output, date, index["cells"], "Kacheln in", len(items), "Regionen")


def cache_key(source, terrain_file):
    """Reuse completed regions only when data and importer are unchanged."""
    import hashlib
    digest = hashlib.sha256()
    folder = Path(__file__).parent
    for path in [source, terrain_file, *sorted(folder.glob("erfurt*.py")), *sorted(folder.glob("thueringen*.py"))]:
        with path.open("rb") as stream:
            for chunk in iter(lambda: stream.read(1024*1024), b""):
                digest.update(chunk)
    return digest.hexdigest()[:20]


def build(cache, output, workers):
    import thueringen_heights
    import thueringen_overview
    source = city.state_source(cache)
    date = osmium.FileProcessor(source).header.get("osmosis_replication_timestamp")
    if not date:
        raise ValueError("OSM-Auszug ohne Stand")
    local = city.OUTPUT/"erfurt.dem"
    path = cache/cache_key(source, local)
    path.mkdir(parents=True, exist_ok=True)
    jobs = list(regions(outline(source)))
    split(source, path/"parts", jobs)
    raw = path/"state.raw"
    if not raw.exists() or raw.stat().st_size != np.prod(DEM_SHAPE)*4:
        thueringen_heights.build(cache, raw, local)
    if not (path/"overview/complete").exists():
        thueringen_overview.build(source, path/"overview", date)
        (path/"overview/complete").touch()
    packed = path/"packed"
    bake_all(jobs, path/"parts", raw, packed, workers)
    starts = [road_start(packed, *place) for place in centres(source)]
    install(jobs, packed, raw, path/"overview", starts, output, date)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--output", type=Path, default=city.OUTPUT.parents[1]/"build/World-Thueringen")
    parser.add_argument("--workers", type=int, default=min(4, os.cpu_count() or 1))
    args = parser.parse_args()
    if args.workers < 1:
        parser.error("--workers muss positiv sein")
    build(args.cache, args.output, args.workers)
