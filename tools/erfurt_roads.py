"""Planar road unions. Work in metres and store clipped outlines in centimetres."""
from collections import defaultdict

import numpy as np
import shapely as geo

from erfurt_turns import ribbon

PATHS = {"footway", "cycleway", "path", "steps", "bridleway"}


def material(kind, surface):
    if surface in ("sett", "cobblestone", "unhewn_cobblestone", "paving_stones", "paving_stones:20", "brick"):
        return 2
    if surface in ("concrete", "concrete:plates", "concrete:lanes", "metal", "wood"):
        return 3
    if surface in ("grass", "grass_paver"):
        return 4
    if surface in ("gravel", "fine_gravel", "ground", "unpaved", "sand", "dirt", "earth", "mud",
                   "compacted", "pebblestone", "woodchips"):
        return 5
    if not surface:
        if kind in ("pedestrian", "footway", "steps"):
            return 2
        if kind in ("track", "path"):
            return 5
    return 1


def rings(shape, depth=0):
    # Break holes into simple polygons for Godot's triangulator.
    if shape.is_empty:
        return
    if shape.geom_type == "Polygon":
        if not shape.interiors:
            yield shape.exterior
        elif depth>=32:
            # A centimetre-sized island can snap the proposed bisector
            # back onto its edge. Triangulation preserves even that hole.
            for triangle in geo.get_parts(geo.constrained_delaunay_triangles(shape)):
                yield triangle.exterior
        else:
            x1, z1, x2, z2 = shape.bounds
            left, _, right, _ = shape.interiors[0].bounds
            cut = (left+right)*0.5
            for a, b in ((x1, cut), (cut, x2)):
                yield from rings(shape.intersection(geo.box(a, z1, b, z2)), depth+1)
    elif hasattr(shape, "geoms"):
        for member in shape.geoms:
            yield from rings(member, depth)


def _paths(shape):
    if shape.geom_type in ("LineString", "LinearRing"):
        if shape.length > 0.02:
            yield shape
    elif hasattr(shape, "geoms"):
        for part in shape.geoms:
            yield from _paths(part)


def _coords(line, origin):
    return np.rint((geo.get_coordinates(line)-origin)*100).astype(np.int32).reshape(-1).tolist()


def _area(shape):
    # Precision snapping can leave isolated lines along shared edges.
    return shape.buffer(0) if shape.geom_type == "GeometryCollection" else shape


def surfaces(roads, size, origin, tracks, medians=()):
    """Merge carriageways before deriving the edges, including through junctions.

    Leave a buffer until the final clip. No edge is ever generated from a
    tile boundary, and bridge approaches interrupt the kerb at each end.
    """
    pavement, throats = [], []
    lanes = defaultdict(list)
    for road in roads:
        kind, width, surface, bridge = road[:4]
        points = road[10]
        if kind in PATHS:
            continue
        # Perform GEOS operations in shared map coordinates so rounding
        # at a half-centimetre cannot depend on the receiving tile.
        line = geo.LineString((np.asarray(points).reshape(-1, 2)+origin*10)/10)
        if bridge:
            throats.append(geo.set_precision(line.buffer(width/2+1.3, quad_segs=3), 0.01))
            continue
        code = material(kind, surface)
        band = ribbon(line, road[15]) if road[15] else line.buffer(width/2, quad_segs=4)
        lanes[code].append(geo.set_precision(band, 0.01))
        if code <= 3 and width >= 4 and kind.removesuffix("_link") not in ("motorway", "trunk", "track"):
            border = band.buffer(1.3, quad_segs=4) if road[15] else line.buffer(width/2+1.3, quad_segs=4)
            pavement.append(geo.set_precision(border, 0.01))
    if medians:
        lanes[1].extend(medians)
    if not lanes:
        return [], []
    # A crossing is flush. No raised sidewalk or kerb across the rails.
    for track in tracks:
        if track[3] or (track[4] and not track[6]):
            continue
        coords = np.asarray(track[8]).reshape(-1, 2)/100 + origin
        for i, inset in enumerate(track[10]):
            if inset:
                throats.append(geo.LineString(coords[i:i+2]).buffer(track[2]/2000+0.65, quad_segs=3))
    clip = geo.box(*origin, *(origin+size))
    filled = geo.Polygon()
    faces, edges = [], []
    # Hard carriageways take precedence over minor trails at a junction.
    for code in (1, 2, 3, 5, 4, 7):
        group = pavement if code == 7 else lanes[code]
        if not group:
            continue
        cover = _area(geo.union_all(group, grid_size=0.01))
        visible = _area(cover.difference(filled, grid_size=0.01))
        if code == 7 and throats:
            visible = _area(visible.difference(geo.union_all(throats), grid_size=0.01))
        if code == 7:
            kerb = geo.line_merge(filled.boundary.intersection(visible, grid_size=0.01)).intersection(clip)
            edges = [_coords(line, origin) for line in _paths(geo.line_merge(kerb))]
        else:
            filled = _area(filled.union(cover, grid_size=0.01))
        shown = visible.intersection(clip, grid_size=0.01)
        for ring in rings(shown):
            path = _coords(ring, origin)[:-2]
            if len(path) == 6 and (path[0]-path[4])*(path[3]-path[5]) == (path[1]-path[5])*(path[2]-path[4]):
                continue
            if len(path) >= 6:
                faces.append([code, path])
    return faces, edges
