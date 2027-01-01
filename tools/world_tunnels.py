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
                if (attrs[0] != road[0] or direction != (-road[5] if reverse else road[5])
                        or attrs[7:10] != road[7:10] or abs(attrs[1]-road[1]) > 0.5):
                    break
                seen.add(other)
                members.append(other)
                points.extend((path if joins_forward else path[::-1])[1:])
            points.reverse()
        line = LineString(np.array(points)/10)
        if line.is_simple and line.length >= 100:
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
                if not r[4] or r[3] or r[0] not in (
                        'motorway', 'trunk', 'primary', 'secondary', 'tertiary', 'unclassified', 'residential'):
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


def build(directory, date):
    from thueringen import cell
    tiles = defaultdict(list)
    tubes = []
    ids = set()
    for members, r, line in chains(scan(directory)):
        ids.update(members)
        left, top, right, bottom = np.floor(np.array(line.buffer(32).bounds)/250).astype(int)
        for x in range(left, right+1):
            for z in range(top, bottom+1):
                if line.distance(box(x*250, z*250, x*250+250, z*250+250)) <= 32:
                    tiles[int(x), int(z)].append(len(tubes))
        tubes.append([r[6], r[1], sum(r[7:10]), np.rint(np.asarray(line.coords)*10).astype(int).flatten().tolist(), r[5]])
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
