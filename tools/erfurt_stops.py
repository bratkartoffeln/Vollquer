"""Transport signs. Prefer mapped boarding platforms over track-centre stops."""
from collections import defaultdict

import numpy as np
import shapely as geo

from erfurt_roads import PATHS
from erfurt_turns import boundaries


def symbols(tags, node=True):
    if node and tags.get("highway") == "traffic_signals":
        yield "light"
    railway = tags.get("railway")
    if railway in ("station", "halt") and node:
        yield "station" if railway == "station" else "halt"
    if tags.get("amenity") == "bus_station" or tags.get("highway") == "bus_stop":
        yield "bus"
    elif tags.get("public_transport") in ("platform", "stop_position", "station") and tags.get("bus") == "yes":
        yield "bus"
    if railway == "tram_stop" or (tags.get("tram") == "yes" and
                                  tags.get("public_transport") in ("platform", "stop_position")):
        yield "tram"


def distribute_stops(markers, roads, rails, cells, counts, owner, profiles):
    # Poles on a street centreline are displaced to the appropriate side.
    # An OSM platform already off the carriageway keeps its true position.
    lines = [(line, attrs[1], attrs[5], profiles.get(attrs[11]))
             for attrs, line, _ in roads if attrs[0] not in PATHS]
    trams = [(line, 2.4, 1, None) for _, tags, line in rails if tags["railway"] == "tram"]
    trees = {kind: geo.STRtree([r[0] for r in group]) for kind, group in [(False, lines), (True, trams)]}
    placed = defaultdict(list)
    for priority, kind, ident, name, direction, x, z in sorted(markers):
        location = geo.Point(x, z)
        if not owner(x, z):
            continue
        if kind != "light":
            key = (kind, name.lower().strip())
            # Retain opposite platforms. The stop position in the middle
            # of the carriageway usually refers to one of these platforms.
            if any(location.distance(p) < (32 if priority == 2 else 4) for p in placed[key]):
                continue
            placed[key].append(location)
        dx, dz = 1.0, 0.0
        tram = kind == "tram"
        if kind in ("light", "tram", "bus") and len(trees[tram]):
            group = trams if tram else lines
            # At a shared node several ways can be equally close. The
            # spatial tree's traversal order changes with the extract size.
            nearest = min(trees[tram].query_nearest(location))
            path, width, oneway, profile = group[nearest]
            at = path.project(location)
            a, b = path.interpolate(max(0, at-1)), path.interpolate(min(path.length, at+1))
            delta = np.array([b.x-a.x, b.y-a.y])
            sign = -1 if direction == "backward" or (not direction and oneway == -1) else 1
            dx, dz = sign*delta / max(0.001, np.linalg.norm(delta))
            centre = path.interpolate(at)
            side = -1 if (x-centre.x)*(-dz)+(z-centre.y)*dx < -0.5 and kind != "light" else 1
            extent = width/2
            if profile:
                edges = boundaries(profile, at, path.length)
                extent = -edges[0] if sign*side > 0 else edges[-1]
            if location.distance(centre) < extent:
                x = centre.x - dz*side*(extent+0.55)
                z = centre.y + dx*side*(extent+0.55)
        cell = owner(x, z)
        if cell:
            i, ox, oz = cell
            cells[i].append([kind, ident, name, round((x-ox)*100), round((z-oz)*100),
                             round(dx*1000), round(dz*1000)])
            counts[kind+"_signs"] += 1
