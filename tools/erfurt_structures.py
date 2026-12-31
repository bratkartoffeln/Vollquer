"""Match OSM ways to physical decks before cutting the map into cells."""
from collections import Counter, defaultdict
from dataclasses import dataclass
from math import hypot

import shapely as geo


@dataclass
class Structure:
    id: int
    shape: geo.Polygon
    ways: list[int]


@dataclass
class _Span:
    id: int
    kind: str
    width: float
    line: geo.LineString
    tags: dict

    @property
    def road(self):
        return self.kind not in ("tram", "footway", "cycleway", "path", "pedestrian", "steps", "bridleway")

    @property
    def direction(self):
        a, b = self.line.coords[0], self.line.coords[-1]
        x, y = b[0]-a[0], b[1]-a[1]
        length = max(0.01, hypot(x, y))
        return x/length, y/length


def _parallel(a, b):
    x, y = a.direction
    u, v = b.direction
    return abs(x*u+y*v)


def _compatible(members, outline):
    # Unspecified values provide no evidence for two different structures.
    for key in ("layer", "level", "bridge:ref", "bridge:structure", "bridge:name"):
        values = {s.tags[key] for s in members if s.tags.get(key)}
        if outline.get(key):
            values.add(outline[key])
        if len(values) > 1:
            return False
    return True


def _mapped(ident, tags, shape, members):
    if len(members) < 2 or not _compatible(members, tags):
        return
    roads = [s for s in members if s.road]
    trams = sum(s.kind == "tram" for s in members)
    if not roads and not 0 < trams < len(members):
        return
    # Some outlines enclose both motorway decks, including the central gap.
    if len(roads) > 1 and any(s.kind.removesuffix("_link") in ("motorway", "trunk") for s in roads):
        return
    axis = max(members, key=lambda s: s.line.length)
    if any(_parallel(axis, s) < 0.8 for s in members):
        return
    # A speed-limit or surface change alone is not a parallel crossing.
    if len(members) == 2 and members[0].line.touches(members[1].line):
        return
    for s in members:
        if not shape.covers(s.line):
            # A surveyed abutment can miss the end of a path by a few dm.
            shape = geo.snap(shape, s.line, 1.0)
    if shape.is_valid and all(shape.covers(s.line) for s in members):
        return Structure(ident, shape, sorted(s.id for s in members))


def _alongside(road, side):
    if side.road or _parallel(road, side) < 0.97:
        return False
    a, b = road.line, side.line
    if min(a.length, b.length) < 0.8*max(a.length, b.length):
        return False
    x, y = road.direction
    offset = abs((a.centroid.x-b.centroid.x)*x + (a.centroid.y-b.centroid.y)*y)
    if offset > min(8, a.length*0.3):
        return False
    # Only widen the search beyond touching corridors if OSM indicates
    # a separately mapped sidewalk or cycle lane on this very street.
    separate = any(k.startswith(("sidewalk", "cycleway")) and v == "separate"
                   for k, v in road.tags.items())
    gap = 5 if separate else 1.0
    return a.hausdorff_distance(b) <= (road.width+side.width)/2 + gap


def _inferred(candidates, land):
    # Require both ends of each span on dry land across the SAME water
    # polygon. Never chain neighbouring carriageways via a common footpath.
    waters = geo.STRtree([p for kind, p in land if kind == "water"])
    crossings = defaultdict(list)
    for s in candidates:
        if s.kind.removesuffix("_link") in ("motorway", "trunk") or s.kind == "steps":
            continue
        for i in waters.query(s.line, predicate="crosses"):
            if waters.geometries[i].disjoint(s.line.boundary):
                crossings[i].append(s)
    groups = {}
    for spans in crossings.values():
        for road in spans:
            if not road.road:
                continue
            members = [road]+[s for s in spans if _alongside(road, s)]
            if len(members) < 2 or not _compatible(members, {}):
                continue
            ids = tuple(sorted(s.id for s in members))
            groups[ids] = members
    used = Counter(i for ids in groups for i in ids)
    for ids, members in groups.items():
        if all(used[i] == 1 for i in ids):
            bands = [s.line.buffer(s.width/2+0.2, cap_style="flat") for s in members]
            yield Structure(-ids[0], geo.union_all(bands).convex_hull, list(ids))


def group_bridges(roads, rails, tags, outlines, land) -> list[Structure]:
    """Prefer one unambiguous footprint over proximity or street names."""
    spans = {r[11]: _Span(r[11], r[0], r[1], line, tags[r[11]])
             for r, line, _ in roads if r[3] and not r[4] and r[11] in tags}
    for i, t, line in rails:
        if t.get("railway") == "tram" and t.get("bridge", "no") != "no" and t.get("tunnel", "no") == "no":
            spans.setdefault(i, _Span(i, "tram", 2.9, line, tags.get(i, t)))
    tree = geo.STRtree([p for _, _, p in outlines])
    groups = defaultdict(list)
    unmapped = []
    for span in spans.values():
        matches = tree.query(span.line, predicate="intersects")
        if not len(matches):
            unmapped.append(span)
            continue
        # A conflicting or ambiguous outline also rules out inference.
        covers = [i for i in matches if _compatible([span], outlines[i][1])
                  and tree.geometries[i].intersection(span.line).length >= 0.95*span.line.length
                  and tree.geometries[i].buffer(1.0).covers(span.line)]
        if len(covers) == 1:
            groups[covers[0]].append(span)
    result = [_mapped(*outlines[i], members) for i, members in groups.items()]
    result.extend(_inferred(unmapped, land))
    return sorted((s for s in result if s), key=lambda s: s.id)
