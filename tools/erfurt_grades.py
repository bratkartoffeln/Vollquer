"""Fit bridge decks and their approach embankments before cutting OSM ways."""
from collections import defaultdict
import heapq

import numpy as np
from scipy.ndimage import map_coordinates
import shapely as geo

if __package__:
    from .erfurt_heights import ORIGIN, STEP
    from .erfurt_widths import metres
else:
    from erfurt_heights import ORIGIN, STEP
    from erfurt_widths import metres


GRID = 250/64  # Ground.STEPS, not the coarser original terrain texture.
GRADE = 0.055
DECK = 0.55
LOOKBACK = np.arange(4, 41, 4)
PATHS = {"bridleway", "cycleway", "footway", "path", "steps"}


class Grades:
    def __init__(self, origin):
        self.origin = origin
        self.levels = {}
        self._rise = {}
        self.shared_crossings = []
        self.extended = {}

    @property
    def grid(self):
        return [v for (x, z), h in sorted(self._rise.items()) for v in (x, z, h)]

    def sample(self, points):
        """Bilinear interpolation, mirrored by MapData on a global grid."""
        p = points/GRID
        base = np.floor(p).astype(int)
        fraction = p-base
        result = np.zeros(len(p))
        for i, j in ((0, 0), (1, 0), (0, 1), (1, 1)):
            weights = np.prod(1-np.abs(fraction-[i, j]), axis=1)
            result += weights * [self._rise.get((x+i, z+j), 0) for x, z in base]
        return result/100

    def clear_passages(self):
        """After baking shared slabs, remove earthwork under their lower ways.

        A terrain vertex influences adjacent cells up to one grid interval
        in both directions. Keep any vertex that still supports an approach.
        """
        clear = set()
        for way, line, point, required in self.shared_crossings:
            axis = np.array([line.coords[0], line.coords[-1]])
            direction = axis[1]-axis[0]
            direction /= np.linalg.norm(direction)
            p = np.array(point.coords[0])
            t = line.project(point, normalized=True)
            deck = np.interp(t, [0, 1], self.levels[way])/100
            if required + self.sample(p[None, :])[0] <= deck+0.05:
                continue
            x, z = np.floor(p/GRID).astype(int)
            margin = GRID*np.abs(direction).sum()
            for corner in ((x, z), (x+1, z), (x, z+1), (x+1, z+1)):
                a, b = (np.array(corner)*GRID-axis) @ direction
                if self.extended.get(way) == (t > 0.5) or (a > margin and -b > margin):
                    clear.add(corner)
        for corner in clear:
            self._rise.pop(corner, None)


def _clearance(kind, tags):
    # A restriction on the lower way describes the space BELOW the girder.
    # A maxheight on the bridge itself would instead refer to traffic atop it.
    for key in ("maxheight:physical", "maxheight"):
        height = metres(tags.get(key))
        if 1.5 <= height <= 12:
            return height
    if kind in ("rail", "tram"):
        return 6.5 if tags.get("electrified", "yes") != "no" else 5.0
    return 2.6 if kind in PATHS or kind == "pedestrian" else 4.7


def _ramp(grades, sample, bank, outside, width, target, lift, obstacles):
    # Extend the earthwork as far as required on BOTH banks. Compute a
    # lower bound on absolute altitude, not a second slope added to the DEM.
    direction = outside-bank
    direction /= np.linalg.norm(direction)
    reach = min(220, lift/GRADE+60)
    shoulder = max(6, lift*2.5)
    side = direction[::-1]*[1, -1]
    rect = bank + np.outer([-2*GRID, reach], direction)
    margin = (width+shoulder)*np.abs(side)
    start = np.floor((rect.min(axis=0)-margin)/GRID).astype(int)
    end = np.ceil((rect.max(axis=0)+margin)/GRID).astype(int)
    ids = np.indices(end-start+1).reshape(2, -1).T+start
    points = ids*GRID
    along = (points-bank) @ direction
    lateral = np.abs((points-bank) @ side)
    keep = (along > -2*GRID) & (along < reach) & (lateral < width+shoulder)
    ids, points, along, lateral = (a[keep] for a in (ids, points, along, lateral))
    # Round off both the crest and the toe. The raised ground recedes
    # under the abutment, leaving the channel or lower road undisturbed.
    fall = GRADE*(np.hypot(np.maximum(0, along), 6)-6)
    # A sampled cutting can contain a short second dip. Enforce the
    # approach limit in the run from the outer bank towards the span too.
    bank_heights = sample(bank+np.outer(LOOKBACK, direction))
    envelope = bank_heights-GRADE*np.abs(along[:, None]-LOOKBACK)
    ground = sample(points)
    excess = target-fall-ground
    rise = np.where(excess > 0.25, excess, np.maximum(0, excess+0.25)**2)
    rise = np.maximum(rise, envelope.max(axis=1)-ground)
    rise *= np.clip((reach-along)/18, 0, 1)
    rise *= np.clip(2+along/GRID, 0, 1)
    rise *= np.clip(1-(lateral-width)/shoulder, 0, 1)
    if obstacles:
        # A nearby lower carriageway may run obliquely to the embankment.
        markers = geo.points(points)
        for line, half in obstacles:
            distance = geo.distance(line, markers)
            # At very short abutments the nominal road edges can be less
            # than one mesh interval apart. Keep the lower axis free.
            rise *= np.maximum(np.clip((distance-half)/GRID, 0, 1),
                               np.clip(distance-0.25, 0, 1)*np.clip(2+along/GRID, 0, 1))
    for pair, cm in zip(ids, np.rint(rise*100).astype(int)):
        if cm > 0:
            key = int(pair[0]), int(pair[1])
            grades._rise[key] = max(int(cm), grades._rise.get(key, 0))


def bridge_grades(roads, rails, land, tags, structures, heights, counts, origin=ORIGIN):
    grades = Grades(origin)
    terrain = np.rint(heights*50)

    def sample(points):
        return map_coordinates(terrain, ((points-origin)/STEP).T[::-1],
                               order=3, mode="nearest", prefilter=False)/50

    tracks = [(r[0], line, r[1], tags.get(r[11], {})) for r, line, _ in roads if not r[3] and not r[4]]
    tracks.extend((t["railway"], line, 3.2, t) for _, t, line in rails
                  if t.get("bridge", "no") == "no" and t.get("tunnel", "no") == "no")
    lower = geo.STRtree([line for _, line, _, _ in tracks])
    water = geo.STRtree([shape for kind, shape in land if kind == "water"])
    group = {way: s.id for s in structures for way in s.ways}
    spans = {}
    banks = defaultdict(list)
    levels = {}
    passages = []
    # One physical deck can carry two roads and several paths in opposite
    # OSM directions. Constrain all its approaches to the same bank levels.
    for r, line, _ in roads:
        if not r[3] or r[4] or (r[0] in PATHS and r[11] not in group):
            continue
        way = r[11]
        points = np.array([line.coords[0], line.coords[-1]])
        if np.linalg.norm(points[1]-points[0]) < 1:
            continue
        endpoints = sample(points)
        profile = endpoints.copy()
        obstacles = []
        constraints = []
        for i in lower.query(line, predicate="crosses"):
            kind, road, width, attrs = tracks[i]
            for hit in geo.get_parts(line.intersection(road)):
                if hit.geom_type != "Point":
                    continue
                clearance = DECK+_clearance(kind, attrs)
                constraints.append((hit, clearance))
                obstacles.append((road, width/2))
                if way not in group:
                    passages.append(hit.coords[0])
                else:
                    elevation = sample(np.asarray(hit.coords))[0]
                    grades.shared_crossings.append((way, line, hit, elevation+clearance))
        for i in water.query(line, predicate="intersects"):
            hit = line.intersection(water.geometries[i])
            if hit.length > 0.5:
                constraints.append((hit.interpolate(0.5, normalized=True), DECK+0.75))
        if constraints:
            along = [line.project(p, normalized=True) for p, _ in constraints]
            floors = sample(np.array([p.coords[0] for p, _ in constraints]))
            floor = floors+np.array([clearance for _, clearance in constraints])
            profile += max(0, np.max(floor-np.interp(along, [0, 1], endpoints)))
            counts["clearance_spans"] += 1
        ele = metres(tags.get(way, {}).get("ele"))
        if ele and abs(ele-endpoints.mean()) <= 20:
            profile += max(0, ele-profile.mean())
        # A low-resolution DTM may already descend towards the riverbed
        # well before the abutment. Look back into the approach, too.
        for n in (0, 1):
            tangent = points[n]-line.coords[1 if n == 0 else -2]
            tangent /= np.linalg.norm(tangent)
            bank = sample(points[n]+np.outer(LOOKBACK, tangent))
            profile[n] = max(profile[n], np.max(bank-GRADE*LOOKBACK))
        spans[way] = line, r[1], points, endpoints, obstacles
        for n in (0, 1):
            p = tuple(points[n])
            levels[p] = max(levels.get(p, -np.inf), profile[n])
            banks[p].append((way, n))

    links = defaultdict(list)
    for line, _, points, _, _ in spans.values():
        a, b = map(tuple, points)
        links[a].append((b, line.length))
        links[b].append((a, line.length))
    for s in structures:
        members = [spans[w][2] for w in s.ways if w in spans]
        if not members:
            continue
        a, b = max(members, key=lambda ends: np.linalg.norm(ends[1]-ends[0]))
        for sign in (-1, 1):
            keys = [tuple(p) for ends in members for p in ends
                    if sign*((p-(a+b)/2) @ (b-a)) > 0]
            if keys:
                for k in keys[1:]:
                    links[keys[0]].append((k, 0))
                    links[k].append((keys[0], 0))

    # A speed limit, fork or change of name can split a bridge into
    # several ways. Propagate the required grade to the actual banks.
    queue = [(-y, p) for p, y in levels.items()]
    heapq.heapify(queue)
    while queue:
        neg, p = heapq.heappop(queue)
        if -neg < levels[p]:
            continue
        for other, distance in links[p]:
            y = -neg-GRADE*distance
            if y > levels[other]:
                levels[other] = y
                heapq.heappush(queue, (-y, other))

    for way, (line, width, points, ends, obstacles) in spans.items():
        target = [levels[tuple(p)] for p in points]
        grades.levels[way] = [round(100*y) for y in target]
        for n in (0, 1):
            lift = target[n]-ends[n]
            if lift < 0.05 or len(banks[tuple(points[n])]) > 1:
                continue
            inward = np.array(line.coords[1 if n == 0 else -2])
            _ramp(grades, sample, points[n], 2*points[n]-inward,
                  width/2+2, target[n], lift, obstacles)
            counts["approach_ramps"] += 1
    # One terrain triangle can reach from a bank right into a short
    # underpass. Preserve all four lower vertices. The individual span
    # extends over this cut; shared slabs instead meet their full outline.
    if passages:
        points = np.asarray(passages)
        affected = grades.sample(points) > 0.03
        for x, z in np.floor(points[affected]/GRID).astype(int):
            for corner in ((x, z), (x+1, z), (x, z+1), (x+1, z+1)):
                grades._rise.pop(corner, None)
    return grades
