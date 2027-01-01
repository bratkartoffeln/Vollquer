"""Generate continuous track profiles before splitting them into streaming cells."""
from collections import defaultdict
from functools import lru_cache
import heapq
import math

import numpy as np
from scipy.ndimage import map_coordinates
import shapely as geo

from erfurt_heights import STEP
from erfurt_roads import PATHS
from erfurt_turns import ribbon, samples


def profiles(rails, roads, land, heights, origin, counts, lanes, deck_ways, medians):
    streets = geo.STRtree([line for _, line, _ in roads])
    paved = geo.STRtree([p for kind, p in land if kind == "square"] + medians)

    @lru_cache(maxsize=4096)
    def corridor(i):
        road, line, _ = roads[i]
        kind, width = road[:2]
        # Include the sidewalk, so sleepers end clear of the street.
        if road[11] in lanes:
            points, edges = samples(line, lanes[road[11]])
            return ribbon(geo.LineString(points), edges).buffer(1.4, quad_segs=3)
        return line.buffer(width/2 + (0.25 if kind in PATHS else 1.4), quad_segs=3)

    records = []
    # Every occurrence of a connected rail endpoint uses the same slope
    # constraint, even when the bridge itself is shorter than its approaches.
    nodes = {}
    neighbours = defaultdict(list)
    arms = defaultdict(list)
    levels = {}
    for way, tags, line in rails:
        kind = tags["railway"]
        counts[kind] += 1
        bridge = tags.get("bridge", "no") != "no"
        tunnel = tags.get("tunnel", "no") != "no"
        # A fresh OSM extract can contain textual or multiple values.
        # A malformed rail tag must not discard the entire road network.
        gauge = tags.get("gauge", "").split(";")[0].strip()
        gauge = int(gauge) if gauge.isdecimal() and 300 <= int(gauge) <= 2500 else (1000 if kind == "tram" else 1435)
        try:
            layer = int(tags.get("layer", "").split(";")[0])
        except ValueError:
            layer = 1 if bridge else -1 if tunnel else 0
        dense = geo.segmentize(line, 1.5)
        points = geo.get_coordinates(dense)
        centres = geo.points((points[1:]+points[:-1])/2)
        embed = np.zeros(len(centres), dtype=bool)
        above = np.zeros(len(centres), dtype=bool)
        overlap = np.zeros(len(centres), dtype=bool)
        for i in sorted(streets.query(line, predicate="dwithin", distance=14)):
            attrs, road, _ = roads[i]
            path, _, _, deck, passage = attrs[:5]
            area = corridor(i)
            if not line.intersects(area):
                continue
            inside = geo.intersects(area, centres)
            if deck and bridge and kind == "tram" and path not in PATHS:
                overlap |= inside
            elif (bridge and not deck) or (not tunnel and passage):
                # Roads through cuttings at the main station lie underneath
                # tracks even if a separate bridge tag is absent.
                if line.crosses(road) or (passage and line.intersects(road)):
                    above |= inside
            elif not bridge and not deck and passage == tunnel:
                embed |= inside
            elif bridge and deck and layer > 1 and line.crosses(road):
                above |= inside
        if not bridge and not tunnel:
            for i in paved.query(line, predicate="intersects"):
                embed |= geo.intersects(paved.geometries[i], centres)
        # A tram in its own reservation need not overlap the carriageway.
        # Resolve the shared deck before any clearance propagates to the banks.
        shared = bool(way in deck_ways or (bridge and overlap.mean() > 0.65)
                      or (tunnel and kind == "tram" and embed.mean() > 0.65))
        if shared:
            embed[:] = True
            above[:] = False
        # The rail bed clears the road surface and the traffic below it.
        # Across valleys, connect the banks instead of tracing the riverbed.
        lift = np.zeros(len(points))
        if bridge and not shared:
            heights_m = map_coordinates(heights, ((points-origin)/STEP).T[::-1],
                                        order=3, mode="nearest", prefilter=False)
            along = np.r_[0, np.cumsum(np.hypot(*np.diff(points, axis=0).T))]
            lift = np.maximum(0, np.interp(along, [0, along[-1]], heights_m[[0, -1]])-heights_m)
        crossing = np.r_[False, above] | np.r_[above, False]
        lift[crossing] = np.maximum(lift[crossing], 10.5 if layer > 1 else 5.5)
        # Keep the original OSM nodes (including switch points), changes
        # of surface, clearance constraints and the banks of each bridge.
        original = set(line.coords)
        keep = np.array([tuple(p) in original for p in points])
        keep[1:-1] |= embed[:-1] != embed[1:]
        keep |= lift > 0
        if bridge:
            keep[:] = True
        points = points[keep]
        embed = embed[keep[:-1]]
        ids = []
        for point, dz in zip(points, lift[keep]):
            key = (kind, *point)
            index = nodes.setdefault(key, len(nodes))
            ids.append(index)
            levels[index] = max(levels.get(index, 0), dz)
        for a, b, p, q in zip(ids, ids[1:], points, points[1:]):
            length = math.dist(p, q)
            neighbours[a].append((b, length))
            neighbours[b].append((a, length))
            unit = (q-p)/length
            arms[a].append(unit)
            arms[b].append(-unit)
        records.append((way, kind, gauge, bridge, tunnel, layer, shared, points, embed, ids))

    queue = [(-z, i) for i, z in levels.items() if z > 0]
    heapq.heapify(queue)
    while queue:
        neg, i = heapq.heappop(queue)
        if -neg < levels[i]:
            continue
        for other, distance in neighbours[i]:
            dz = -neg - distance*0.15
            if dz > levels[other]:
                levels[other] = dz
                heapq.heappush(queue, (-dz, other))

    def normal(index, direction):
        # At a switch the straight continuation sets the common tangent.
        vectors = arms[index]
        u = direction / np.linalg.norm(direction)
        axis = u - min(vectors, key=lambda a: a.dot(u))
        if axis.dot(u) > 1:
            u = axis / axis.dot(u)
        return [round(-u[1]*10000), round(u[0]*10000)]

    for way, kind, gauge, bridge, tunnel, layer, shared, points, embed, ids in records:
        rise = np.rint([levels[i]*100 for i in ids]).astype(np.int32)
        # Long ways can pass through several tiles. Only store the contiguous
        # segments near each tile, keeping tangents and sleeper phase intact.
        yield (way, kind, gauge, bridge, tunnel, layer, shared), points, embed, rise, ids, normal


def distribute_rails(rails, roads, land, heights, origin, counts, tiles, size, cells, lanes, deck_ways, medians):
    tracks = profiles(rails, roads, land, heights, origin, counts, lanes, deck_ways, medians)
    for attrs, points, embed, rise, ids, normal in tracks:
        low = np.minimum(points[:-1], points[1:])-4
        high = np.maximum(points[:-1], points[1:])+4
        along = np.cumsum(np.hypot(*np.diff(points, axis=0).T))
        for i, x, z in tiles(geo.LineString(points), 4):
            inside = ((low[:, 0] <= x+size) & (high[:, 0] >= x) &
                      (low[:, 1] <= z+size) & (high[:, 1] >= z))
            for a, b in np.flatnonzero(np.diff(inside, prepend=False, append=False)).reshape(-1, 2):
                start = normal(ids[a], points[a+1]-points[a])
                end = [-v for v in normal(ids[b], points[b-1]-points[b])]
                coords = np.rint((points[a:b+1]-[x,z])*100).astype(np.int32)
                offset = float(along[a-1]) if a else 0
                cells[i].append([*attrs, round(offset, 3), coords.reshape(-1).tolist(),
                                 rise[a:b+1].tolist(), embed[a:b].astype(int).tolist(), start, end])
