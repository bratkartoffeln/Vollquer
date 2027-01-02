"""One load-bearing deck for both directions of long divided bridges."""
from collections import defaultdict
import gzip
import json
from pathlib import Path
import struct
from tempfile import NamedTemporaryFile

import numpy as np
import shapely as geo
from scipy.ndimage import gaussian_filter1d

from erfurt_decks import _mesh


def scan(directory):
    roads, mapped = {}, set()
    for file in sorted(directory.glob('*.cells')):
        x, z = map(int, file.stem.split('_'))
        raw = file.read_bytes()
        offsets = struct.unpack_from('<6401I', raw)
        for i, (a, b) in enumerate(zip(offsets, offsets[1:])):
            if a == b:
                continue
            payload = gzip.decompress(raw[a:b])
            if b'"motorway' not in payload and b'"trunk' not in payload:
                continue
            groups = json.loads(payload)
            for deck in groups[8]:
                mapped.update(deck[1])
            for r in groups[0]:
                if (not r[3] or r[4] or not r[5] or r[13] in roads or
                        r[0] not in ('motorway', 'trunk', 'motorway_link', 'trunk_link')
                        or len(r) < 17 or len(r[16]) != 2):
                    continue
                origin = np.array([x+i%80, z+i//80])*2500
                pts = (np.reshape(r[10], (-1, 2))+origin)/10
                line = geo.LineString(pts[::r[5]])
                if abs(line.length-r[14]) < 0.5 and line.length > 1:
                    roads[r[13]] = (r[0], r[6], line, r[1], r[16][::r[5]], sum(r[7:10]))
    return {k: v for k, v in roads.items() if k not in mapped}


def pairs(roads):
    # Rejoin split main lines in driving order, even across a lane change.
    starts, ends, links = defaultdict(list), defaultdict(list), defaultdict(list)
    for way, (kind, ref, line, _, _, _) in roads.items():
        if kind.endswith('_link'):
            for p in line.boundary.geoms:
                links[p.coords[0]].append(way)
        elif ref:
            starts[kind, ref, line.coords[0]].append(way)
            ends[kind, ref, line.coords[-1]].append(way)
    following = {v[0]: starts[k][0] for k, v in ends.items() if len(v) == len(starts[k]) == 1}
    chains = []
    for way in sorted({i for group in ends.values() for i in group}-set(following.values())):
        ids = [way]
        while ids[-1] in following:
            ids.append(following[ids[-1]])
        path = geo.line_merge(geo.MultiLineString([roads[i][2] for i in ids]), directed=True)
        if path.geom_type == 'LineString' and path.is_simple and path.length >= 90:
            chains.append((ids, path))
    used = set()
    for i, (ids, a) in enumerate(chains):
        if i in used:
            continue
        candidates = []
        for j, (others, b) in enumerate(chains[i+1:], i+1):
            if j in used or roads[ids[0]][:2] != roads[others[0]][:2]:
                continue
            # Opposing directions must run alongside throughout, not just
            # cross at the same interchange or briefly share a bank.
            t = np.linspace(0, 1, 21)
            first = geo.line_interpolate_point(a, t, normalized=True)
            second = geo.line_interpolate_point(b, 1-t, normalized=True)
            gaps = geo.distance(first, second)
            if gaps.max() > 25 or geo.distance(a, b) < 6:
                continue
            middle = (geo.get_coordinates(first)+geo.get_coordinates(second))/2
            left = geo.get_coordinates(first)-middle
            tangent = np.gradient(middle, axis=0)
            if np.all(tangent[:, 0]*left[:, 1]-tangent[:, 1]*left[:, 0] > 0):
                candidates.append((j, others, b))
        if len(candidates) != 1:
            continue
        j, others, b = candidates[0]
        branches = {k for line in (a, b) for p in line.coords for k in links[p]}
        used.add(j)
        yield ids, others, a, b.reverse(), sorted(branches)


def markings(roads, sides, mid, normal, links, half_gap):
    """Derive stripes from one smooth centreline. A ramp cuts only the outside line."""
    paint = []
    cuts = geo.union_all([roads[k][2].buffer(roads[k][3]/2-0.2, cap_style='flat') for k in links])
    carriageways = []
    for sign, ids in zip((1, -1), sides):
        counts = np.array([max(1, roads[k][5]) for k in ids])
        stops = np.cumsum([roads[k][2].length for k in ids])
        index = np.searchsorted(stops, np.linspace(0, stops[-1], len(mid)))
        lanes = counts[index]
        width = min(3.75, min(roads[k][3]/n for k, n in zip(ids, counts)))
        inner = max(1.5, np.median(half_gap)-width*counts.min()/2)
        side = normal*sign
        paint.append((False, mid+side*inner))
        # Taper the extra lane on the outside, keeping through lanes fixed.
        outer = inner+width*gaussian_filter1d(lanes.astype(float), 4, mode='nearest')-0.35
        edge = mid+side*outer[:, None]
        carriageways.append(geo.Polygon(np.vstack((mid, edge[::-1]))))
        for part in geo.get_parts(geo.LineString(edge).difference(cuts)):
            paint.append((False, geo.get_coordinates(part)))
        for n in range(1, counts.max()):
            offset = inner+width*n-0.18
            for run in np.split(np.arange(len(mid)), np.where(np.diff(outer>offset+0.25))[0]+1):
                if len(run)>1 and outer[run[0]]>offset+0.25:
                    paint.append((True, mid[run]+side[run]*offset))
    if links:
        paved = geo.union_all(carriageways)
        for k in links:
            for sign in (-1, 1):
                line = roads[k][2].offset_curve(sign*(roads[k][3]/2-0.2))
                for part in geo.get_parts(line.difference(paved)):
                    paint.append((False, geo.get_coordinates(part.segmentize(3))))
    return [(broken, np.rint(points*100).astype(int)) for broken, points in paint if len(points)>1]


def slab(roads, first, second, a, b, links):
    # Smooth the two surveyed axes at equal stations. Carry the greatest
    # required width all the way across, without steps at OSM way ends.
    t = np.linspace(0, 1, int(max(a.length, b.length)/3)+2)
    axes = [geo.get_coordinates(geo.line_interpolate_point(line, t, normalized=True)) for line in (a, b)]
    mid = (axes[0]+axes[1])/2
    smooth = gaussian_filter1d(mid, 3, axis=0)
    weight = np.minimum(1, np.minimum(t, 1-t)*a.length/24)[:, None]
    mid += weight*(smooth-mid)
    axis = geo.LineString(mid)
    tangent = np.gradient(mid, axis=0)
    normal = tangent[:, ::-1]*[-1, 1]/np.linalg.norm(tangent, axis=1)[:, None]
    half_gap = np.sum((axes[0]-mid)*normal, axis=1)
    if half_gap.min() < 3 or half_gap.max() > 10:
        return
    widths = [max(roads[k][3] for k in ids) for ids in (first, second)]
    # Allow for the outward shift of a third lane on tight medians.
    reach = [max(half_gap.max()+w/2, w+1.7) for w in widths]
    paint = markings(roads, (first, second[::-1]), mid, normal, links, half_gap)
    # Extend the skew cut to include the more distant of the two banks.
    along = normal[:, ::-1]*[1, -1]
    extension = np.abs(np.sum((axes[0]-mid)*along, axis=1))+1
    full = np.vstack((mid[0]-along[0]*extension[0], mid, mid[-1]+along[-1]*extension[-1]))
    sides = np.vstack((normal[0], normal, normal[-1]))
    asphalt = geo.Polygon(np.vstack((full+sides*reach[0], (full-sides*reach[1])[::-1])))
    if not asphalt.is_valid:
        return
    banks = [a.coords[0], b.coords[0], a.coords[-1], b.coords[-1]]
    levels = np.array([roads[first[0]][4][0], roads[second[-1]][4][-1],
                       roads[first[-1]][4][-1], roads[second[0]][4][0]])/100
    # Fit one straight grade between abutments. Only the approaches
    # adapt to the differing local ground elevations.
    start, end = levels.reshape(2, 2).mean(axis=1)
    if abs(end-start) > 0.055*axis.length or max(abs(levels[::2]-levels[1::2])) > 6:
        return
    grade = (end-start)/axis.length
    aprons = [(mid[0], -along[0], start, -grade, max(reach)+2),
              (mid[-1], along[-1], end, grade, max(reach)+2)]
    branches = []
    for k in links:
        _, _, line, width, heights, _ = roads[k]
        if line.coords[-1] in a.coords or line.coords[-1] in b.coords:
            line, heights = line.reverse(), heights[::-1]
        banks.append(line.coords[-1])
        out = np.subtract(line.coords[-1], line.coords[-2])
        aprons.append((line.coords[-1], out/np.linalg.norm(out), heights[-1]/100, 0, width/2+2))
        branches.append((line, heights[-1]/100))
        asphalt = asphalt.union(line.buffer(width/2+0.65))
    # Round off the gore at a diverging ramp, leaving only exterior rims.
    asphalt = asphalt.buffer(5).buffer(-5).simplify(0.06)
    outline = geo.set_precision(asphalt.buffer(1.55).simplify(0.05), 0.01)
    if outline.geom_type != 'Polygon':
        return
    cm, faces, edges = _mesh(outline, {1: asphalt})
    points = geo.points(cm/100)
    station = geo.line_locate_point(axis, points)
    y = start+grade*station
    for line, level in branches:
        # A detached slip road returns to its own bank beyond the gore.
        along = geo.line_locate_point(line, points, normalized=True)
        lateral = geo.distance(points, axis)
        blend = np.clip((lateral-max(reach)-2)/max(5, line.boundary.geoms[-1].distance(axis)-max(reach)-2), 0, 1)
        blend *= np.clip((7-geo.distance(points, line))/3, 0, 1)*along
        y += (level-y)*blend**2*(3-2*blend)
    segments = geo.linestrings(cm[edges]/100)
    rails = geo.distance(segments, geo.MultiPoint(banks)) > max(reach)+1
    xyz = np.column_stack((cm, np.rint(y*1000).astype(int)))
    # Two continuous longitudinal girders with a shared cap every ~36 m.
    piers = []
    supports = set(np.rint(np.linspace(0, len(mid)-1, max(3, round(axis.length/36)+1))[1:-1]))
    for k in range(len(mid)):
        pair = mid[k]+np.outer([-0.56*reach[1], 0.56*reach[0]], normal[k])
        piers.append(np.rint(pair.ravel()*100).astype(int).tolist()+[round((start+t[k]*(end-start))*1000), int(k in supports)])
    return first+second+links, xyz, faces, np.column_stack((edges, rails)), piers, aprons, paint


def distribute(tiles, ways, xyz, faces, edges, piers, aprons, paint):
    xy = xyz[:, :2]
    corners = xy[faces[:, :3]]
    lo, hi = corners.min(axis=1), corners.max(axis=1)
    offsets = np.array([[-7500,-7500], [7500,-7500], [7500,7500], [-7500,7500]])
    for x, z in np.unique(((xy[:, None]+offsets)//25000).reshape(-1, 2), axis=0):
        origin = np.array([x, z])*25000
        # Include the terrain transition and neighbouring tyre probes.
        keep = ((hi >= origin-6000) & (lo <= origin+31000)).all(axis=1)
        if not keep.any():
            continue
        subset = faces[keep].copy()
        ids, inverse = np.unique(subset[:, :3], return_inverse=True)
        subset[:, :3] = inverse.reshape(-1, 3)
        rim = edges[np.isin(edges[:, :2], ids).all(axis=1)].copy()
        rim[:, :2] = np.searchsorted(ids, rim[:, :2])
        points = xyz[ids].copy()
        points[:, :2] -= origin
        supports = [[*map(int, np.array(p[:4])-np.tile(origin, 2)), *p[4:]] for p in piers]
        banks = [[*map(int, np.rint(np.array(p)*100)-origin), *direction, y, slope, radius]
                 for p, direction, y, slope, radius in aprons]
        lines = [[dashed, (pts-origin).ravel().tolist()] for dashed, pts in paint]
        tiles[int(x), int(z)].append([-ways[0], ways, points.ravel().tolist(), subset.ravel().tolist(),
                                      rim.ravel().tolist(), supports, banks, lines])


def build(directory, date, roads=None):
    if roads is None:
        roads = scan(directory)
    tiles = defaultdict(list)
    count = 0
    for pair in pairs(roads):
        deck = slab(roads, *pair)
        if deck:
            distribute(tiles, *deck)
            count += 1
    with NamedTemporaryFile(dir=directory, delete=False) as tmp:
        index = []
        for (x, z), items in sorted(tiles.items()):
            data = gzip.compress(json.dumps(items, separators=(',', ':')).encode(), mtime=0)
            index.append([x, z, tmp.tell(), len(data)])
            tmp.write(data)
        header = json.dumps([date, index]).encode()
        tmp.write(header)
        tmp.write(struct.pack('<I', len(header)))
    Path(tmp.name).replace(directory/'viaducts.bin')
    print(count, 'Hauptbrücken in', len(tiles), 'Kacheln')


if __name__ == '__main__':
    import sys
    root = Path(sys.argv[1])
    index = json.loads((root/'world.json').read_text())
    build(root/index['data'], index['date'])
