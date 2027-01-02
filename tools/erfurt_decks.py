"""Build one watertight surface per shared crossing before cutting tiles."""
from collections import defaultdict
from math import dist

import numpy as np
from scipy.ndimage import map_coordinates
import shapely as geo
from shapely.affinity import translate

from erfurt_heights import ORIGIN, STEP
from erfurt_roads import PATHS, material


def tram_medians(structures, roads, rails):
    """Continue a paved tram median to the next nearby junction on either bank."""
    trams = {i: line for i, tags, line in rails if tags["railway"] == "tram"}
    lanes = {}
    approaches = defaultdict(list)
    for r, line, _ in roads:
        if r[0] in PATHS or r[4] or not r[5] or not r[6] or material(r[0], r[2]) != 1:
            continue
        if r[3]:
            lanes[r[11]] = (r, line)
        elif line.length <= 20:
            approaches[r[0], r[6], line.coords[0]].append(line)
            approaches[r[0], r[6], line.coords[-1]].append(line.reverse())
    for structure in structures:
        pair = [lanes[i] for i in structure.ways if i in lanes]
        tracks = [trams[i] for i in structure.ways if i in trams]
        if len(pair) != 2 or not tracks:
            continue
        (r, a), (other, b) = pair
        if r[0] != other[0] or r[6] != other[6]:
            continue
        median = geo.MultiLineString([a, b]).convex_hull
        if not any(median.contains(track.centroid) for track in tracks):
            continue
        for end in (0, -1):
            p = a.coords[end]
            q = min((b.coords[0], b.coords[-1]), key=lambda v: dist(p, v))
            left, right = (approaches[r[0], r[6], point] for point in (p, q))
            if len(left) != 1 or len(right) != 1:
                continue
            u, v = left[0], right[0]
            area = geo.Polygon([*u.coords, *v.coords[::-1]])
            if (area.is_valid and u.hausdorff_distance(v) < 16
                    and area.intersection(median).area < 0.1 and abs(u.length-v.length) < 3):
                yield area


def _terrain(heights, points, grades=None):
    # Same cubic B-spline and 1/50 m quantisation as MapData.sample.
    origin = grades.origin if grades is not None else ORIGIN
    y = map_coordinates(heights, ((points-origin)/STEP).T[::-1],
                        order=3, mode="nearest", prefilter=False) / 50
    return y+grades.sample(points) if grades is not None else y


def _profile(lines, outline, points, heights, grades):
    # Match the two banks even on a skew span. Ignore endpoints at tram
    # switches and way splits inside the outline when fitting abutments.
    pairs = np.array([[line.coords[0], line.coords[-1]] for line in lines])
    vectors = pairs[:, 1]-pairs[:, 0]
    axis = vectors[np.linalg.norm(vectors, axis=1).argmax()]
    axis = axis/np.linalg.norm(axis)
    pairs[vectors @ axis < 0] = pairs[vectors @ axis < 0, ::-1]
    ends = pairs.reshape(-1, 2)
    outer = geo.distance(geo.points(ends), outline.boundary) < 1.5
    banks = np.tile([0, 1], len(lines))
    if len(set(banks[outer])) != 2:
        outer[:] = True
    ends, banks = ends[outer], banks[outer]
    start, end = [ends[banks == i].mean(axis=0) for i in (0, 1)]
    length = max(1, (end-start) @ axis)
    slope = axis / length
    if len(ends) >= 3:
        fit = np.linalg.lstsq(ends-start, banks, rcond=None)[0]
        if np.linalg.norm(fit)*length < 2 and fit @ axis > 0.6/length:
            slope = fit
    t = np.clip((points-start) @ slope, 0, 1)
    elevations = _terrain(heights, ends, grades)
    a, b = [np.median(elevations[banks == i]) for i in (0, 1)]
    # Leave only a slight crown once the approaches supply the clearance.
    level = a+(b-a)*t + min(0.20, length*0.003)*4*t*(1-t)
    # Match the camber of the approach near each end. In the middle
    # every lane and rail lies on the same span above the riverbed.
    ground = _terrain(heights, points, grades)
    blend = np.minimum(1, np.minimum(t, 1-t)*length/3)
    y = ground + np.maximum(0, level-ground)*blend + 0.025
    return y, axis, ends


def _mesh(outline, surfaces):
    # Node all cuts together, including the material boundaries. Adjacent
    # triangles must share vertices even where a cycle path ends mid-span.
    x, z, right, bottom = outline.bounds
    lines = [outline.boundary, *(cover.boundary for cover in surfaces.values())]
    for u in np.arange(x+3, right, 3):
        lines.append(geo.LineString([(u, z-1), (u, bottom+1)]))
    for v in np.arange(z+3, bottom, 3):
        lines.append(geo.LineString([(x-1, v), (right+1, v)]))
    # Clip long grid cuts before noding to avoid a quadratic grid in the
    # empty corners of kilometre-long diagonal viaducts.
    if (right-x)*(bottom-z) > 50000:
        border = 1+len(surfaces)
        lines[border:] = geo.intersection(lines[border:], outline.buffer(1))
    cuts = geo.union_all(lines, grid_size=0.01)
    cells = geo.get_parts(geo.polygonize(geo.get_parts(cuts)))
    cells = cells[geo.contains(outline, geo.point_on_surface(cells))]
    faces = geo.get_parts(geo.constrained_delaunay_triangles(cells))
    xyz = geo.get_coordinates(faces).reshape(-1, 4, 2)[:, :3]
    points, indices = np.unique(np.rint(xyz.reshape(-1, 2)*100).astype(int), axis=0, return_inverse=True)
    indices = indices.reshape(-1, 3)
    # Unallocated deck space connects walkways, platforms and kerbs.
    middle = geo.centroid(faces)
    codes = np.full(len(faces), 3)
    for code, cover in surfaces.items():
        codes[geo.contains(cover, middle)] = code
    edges = np.vstack([indices[:, [0, 1]], indices[:, [1, 2]], indices[:, [2, 0]]])
    edges, count = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
    return points, np.column_stack((indices, codes)), edges[count == 1]


def _abutment(structure, grades):
    # A short slab can end within one terrain cell of a lower passage.
    # Carry the flat end of a straight deck across the resulting earth cut.
    if grades is None or structure.shape.area < 0.97*structure.shape.convex_hull.area:
        return None
    for way, line, point, required in grades.shared_crossings:
        if way not in structure.ways:
            continue
        t = line.project(point, normalized=True)
        if min(t, 1-t)*line.length > 6:
            continue
        level = np.interp(t, [0, 1], grades.levels[way])/100
        if required+grades.sample(np.asarray(point.coords))[0] < level+0.9:
            continue
        delta = np.subtract(line.coords[0], line.coords[-1])
        return (6 if t < 0.5 else -6)*delta/np.linalg.norm(delta)


def deck_mesh(structure, paths, heights, grades=None):
    lines = []
    bands = defaultdict(list)
    carriageways = []
    tracks = []
    entries = []
    extension = _abutment(structure, grades)
    shape = structure.shape
    if extension is not None:
        shape = geo.union(shape, translate(shape, *extension)).convex_hull
    for way in structure.ways:
        line, kind, width, code = paths[way]
        if extension is not None:
            points = geo.get_coordinates(line)
            end = 0 if (points[0]-points[-1]) @ extension > 0 else -1
            grades.extended[way] = end == -1
            points[end] += extension
            line = geo.LineString(points)
        lines.append(line)
        if kind in PATHS and code == 1:
            code = 3
        if kind == "tram":
            tracks.append(line)
        elif kind not in PATHS:
            entries.append(line.boundary.buffer(width/2))
            if code == 1:
                carriageways.append(line)
        bands[code].append(line.buffer(width/2, quad_segs=3))
    if len(carriageways) == 2 and tracks:
        median = geo.MultiLineString(carriageways).convex_hull
        if any(median.contains(track.centroid) for track in tracks):
            bands[1].append(median)
    # A short overlap lets the wheels roll onto the shared slab at its
    # abutments, including through any rounding of the imported endpoints.
    outline = geo.set_precision(shape.buffer(0.15, join_style="mitre"), 0.01)
    covers = {k: geo.union_all(bands[k], grid_size=0.01) for k in (4, 5, 3, 2, 1) if k in bands}
    cm, faces, edges = _mesh(outline, covers)
    points = cm/100
    y, axis, ends = _profile(lines, outline, points, heights, grades)
    if extension is not None:
        # Fade the bias towards the terrain where the extension touches the ramp.
        mouths = geo.MultiPoint(ends)
        y -= np.clip(1-geo.distance(geo.points(points), mouths)/3, 0, 1)*0.02
    a, b = points[edges].transpose(1, 0, 2)
    # Only longitudinal exterior edges receive railings. Leave the mouths
    # open even at oblique entries or branches at one end of the bridge.
    lateral = np.abs((b-a) @ axis) > 0.9*np.linalg.norm(b-a, axis=1)
    segments = geo.linestrings(points[edges])
    clear = geo.distance(segments, geo.MultiPoint(ends)) > 0.7
    if entries:
        clear &= geo.disjoint(segments, geo.union_all(entries))
    return cm, np.rint(y*1000).astype(int), faces, np.column_stack((edges, lateral & clear))


def distribute_decks(structures, roads, rails, heights, tiles, cells, grades=None):
    paths = {r[11]: (line, r[0], r[1], material(r[0], r[2])) for r, line, _ in roads if r[3]}
    paths.update({i: (line, "tram", 3.2, 1) for i, tags, line in rails if tags["railway"] == "tram"})
    heights = np.rint(heights*50)
    for structure in structures:
        cm, y, faces, edges = deck_mesh(structure, paths, heights, grades)
        mesh = faces.ravel().tolist()
        trim = edges.ravel().tolist()
        for i, x, z in tiles(structure.shape, 12):
            local = cm-np.array([x, z])*100
            vertices = np.column_stack((local, y)).ravel().tolist()
            cells[i].append([structure.id, structure.ways, vertices, mesh, trim])
