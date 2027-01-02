"""Reassemble long road tunnels from the same streamed cells used by World."""
from collections import defaultdict
import gzip
import json
from pathlib import Path
import struct
from tempfile import NamedTemporaryFile

import numpy as np
from shapely import LineString, box

from erfurt_roads import surfaces


ROAD_TYPES = {"motorway", "trunk", "primary", "secondary", "tertiary", "unclassified", "residential"}
MARGIN = 48  # camera starts descending 42 m before a portal


def chains(ways):
    # Stitch only unique continuations. Never connect adjacent carriageways.
    ends = defaultdict(list)
    for way, (_, points) in ways.items():
        for p in (points[0], points[-1]):
            ends[p].append(way)
    seen = set()
    for way, (road, points) in ways.items():
        if way in seen:
            continue
        seen.add(way)
        members = [way]
        points = list(points)
        for reverse in (False, True):
            while len(ends[points[-1]]) == 2:
                other = next((w for w in ends[points[-1]] if w not in seen), None)
                if other is None:
                    break
                attrs, path = ways[other]
                joins_forward = path[0] == points[-1]
                direction = attrs[5] if joins_forward else -attrs[5]
                split = list(attrs[7:10])
                if joins_forward == reverse:
                    split[0], split[1] = split[1], split[0]
                if (attrs[0] != road[0] or direction != (-road[5] if reverse else road[5])
                        or split != list(road[7:10]) or abs(attrs[1]-road[1]) > 0.5):
                    break
                seen.add(other)
                members.append(other)
                points.extend((path if joins_forward else path[::-1])[1:])
            points.reverse()
        # A branch or incompatible continuation is not a portal, even
        # when each arm would be long enough to make its own tunnel.
        if len(ends[points[0]]) != 1 or len(ends[points[-1]]) != 1:
            continue
        line = LineString(np.array(points)/10)
        if line.is_simple and not line.is_closed and line.length >= 100 and sum(road[7:10]) > 0:
            yield members, road, line


def scan(directory):
    pieces = defaultdict(dict)
    attrs = {}
    for file in sorted(directory.glob('*.cells')):
        x, z = map(int, file.stem.split('_'))
        raw = file.read_bytes()
        offsets = struct.unpack_from('<6401I', raw)
        for i, (a, b) in enumerate(zip(offsets, offsets[1:])):
            if a == b:
                continue
            payload = gzip.decompress(raw[a:b])
            if b'true' not in payload:
                continue
            for r in json.loads(payload)[0]:
                if not r[4] or r[3] or r[0] not in ROAD_TYPES:
                    continue
                way = r[13]
                attrs[way] = r
                origin = np.array([x+i%80, z+i//80])*2500
                pts = np.reshape(r[10], (-1, 2))+origin
                pieces[way][r[11], -len(pts)] = list(map(tuple, pts))
    ways = {}
    for way, chunks in pieces.items():
        path = []
        for key in sorted(chunks):
            chunk = chunks[key]
            if path and chunk[0] not in path:
                break
            if len(path) <= 1 or chunk[-1] not in path:
                path = (path[:path.index(chunk[0])] if path else [])+chunk
        else:
            if abs(LineString(path).length/10-attrs[way][14]) < 1:
                ways[way] = attrs[way], path
    return ways


def portal_lanes(ways):
    """Match one extra outside lane at the end of an otherwise uniform bore."""
    ends = defaultdict(list)
    for way, (_, points) in ways.items():
        for point in (points[0], points[-1]):
            ends[point].append(way)
    core = ways.copy()
    tapers = {}
    for way, (road, points) in ways.items():
        if not road[5] or sum(road[7:10]) < 2:
            continue
        for outer, inner in ((points[0], points[-1]), (points[-1], points[0])):
            if len(ends[outer]) != 1 or len(ends[inner]) != 2:
                continue
            other = next(k for k in ends[inner] if k != way)
            base, path = ways[other]
            extra = round(road[1]-base[1], 2)
            if (base[0] != road[0] or not base[5] or sum(road[7:10]) != sum(base[7:10])+1
                    or not 2.4 <= extra <= 5):
                continue
            length = LineString(points).length/10
            if not 25 <= length <= 120 or LineString(path).length/10 < length:
                continue
            # Keep the direction. chains() still rejects opposing traffic.
            attrs = list(road)
            attrs[1] = base[1]
            attrs[7:10] = base[7:10] if road[5] == base[5] else [base[8], base[7], base[9]]
            core[way] = attrs, points
            tapers[outer] = [round(length, 2), extra]
    return core, tapers


def layout(ways, window=None):
    """Resolve both portals before assigning geometry to any tile."""
    coverage = None
    if window is not None:
        x, z, w, h = window
        coverage = box(x*250, z*250, (x+w)*250, (z+h)*250).buffer(-MARGIN, join_style="mitre")
    tiles = defaultdict(list)
    tubes = []
    ids = set()
    core, tapers = portal_lanes(ways)
    for members, r, line in chains(core):
        # The neighbouring offline pack may have a different alignment or
        # no tunnel at all. Never end a bore at a live session boundary.
        if coverage is not None and not coverage.covers(line):
            continue
        ids.update(members)
        left, top, right, bottom = np.floor(np.array(line.buffer(MARGIN).bounds)/250).astype(int)
        for x in range(left, right+1):
            for z in range(top, bottom+1):
                if line.distance(box(x*250, z*250, x*250+250, z*250+250)) <= MARGIN:
                    tiles[int(x), int(z)].append(len(tubes))
        points = np.rint(np.asarray(line.coords)*10).astype(int)
        tube = [r[6], r[1], sum(r[7:10]), points.flatten().tolist(), r[5]]
        ends = [tapers.get(tuple(p), [0, 0]) for p in (points[0], points[-1])]
        if any(end[0] for end in ends):
            tube.append(ends[0]+ends[1])
        tubes.append(tube)
    return tubes, tiles, ids


def dynamic(roads, tags, window):
    """Use complete OSM ways before clipping, in the same dm grid as scan()."""
    ways = {}
    for road, line, _ in roads:
        if not road[4] or road[3] or road[0] not in ROAD_TYPES:
            continue
        way = road[11]
        info = tags.get(way, {})
        if info.get("tunnel", "yes") not in ("yes", "true", "1"):
            continue
        points = list(map(tuple, np.rint(np.asarray(line.coords)*10).astype(int)))
        ways[way] = road, points
    return layout(ways, window)


def build(directory, date):
    from thueringen import cell
    tubes, tiles, ids = layout(scan(directory))
    patches = []
    for (x, z), indices in tiles.items():
        data = cell(directory, x, z)
        if data:
            ground = [r for r in data[0] if r[13] not in ids]
            faces, edges = data[4:6]
            if len(ground) != len(data[0]):
                faces, edges = surfaces(ground, 250, np.array([x, z])*250, data[6])
            patches.append([x, z, indices, faces, edges])
    payload = json.dumps([date, tubes, patches, sorted(ids)], separators=(',', ':')).encode()
    if len(payload) >= 33554432:
        raise ValueError('Tunnel index too large')
    with NamedTemporaryFile(dir=directory, delete=False) as tmp:
        tmp.write(gzip.compress(payload, mtime=0))
    Path(tmp.name).replace(directory/'tunnels.gz')
    print(len(tubes), 'Röhren in', len(patches), 'Kacheln')


if __name__ == '__main__':
    import sys
    root = Path(sys.argv[1])
    index = json.loads((root/'world.json').read_text())
    build(root/index['data'], index['date'])
