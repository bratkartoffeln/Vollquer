"""Lane boundaries in metres to the left of the original OSM way."""
from collections import defaultdict
from dataclasses import dataclass
import math

import numpy as np
import shapely as geo


def placement(road, measured=None):
    """Where the mapped line runs relative to the motor-vehicle lanes."""
    forward, backward, shared = road[7:10]
    count = forward + backward + shared
    for i, tag in enumerate(road[12]):
        part, _, number = tag.partition(":")
        if not number.isdigit() or part not in ("middle_of", "left_of", "right_of"):
            continue
        direction = -1 if i == 2 or (i == 0 and road[5] < 0) else 1
        lanes = (forward if direction > 0 else backward) if i else count
        if not 1 <= int(number) <= lanes:
            continue
        edge = int(number) - {"middle_of": 0.5, "left_of": 1, "right_of": 0}[part]
        slot = lanes-edge if direction > 0 else count-lanes+edge
        return -np.interp(slot, np.arange(count+1), _edges(road, measured or {}))
    return None


def _unit(a, b):
    d = np.subtract(b, a)
    return d / np.linalg.norm(d)


def _turn_lanes(road, direction):
    """Count dedicated turns from each edge in the driver's direction."""
    columns = road[10][0 if direction == 1 else 1].split("|")
    if len(columns) != road[7 if direction == 1 else 8]:
        return 0, 0

    def count(sequence, side):
        # A combined through/turn or a merge is not a dedicated turn.
        commands = {side, "slight_"+side, "sharp_"+side}
        n = 0
        for column in sequence:
            if not all(turn in commands for turn in column.split(";")):
                break
            n += 1
        return n

    return count(columns, "left"), count(reversed(columns), "right")


def _extra_lanes(road, direction, before, sign, added, shift):
    """Only collapse lanes that actually appear at this transition."""
    left, right = _turn_lanes(road, direction)
    if left+right == added:
        return left, right
    if shift is not None and abs(shift) > 0.2:
        return (added, 0) if shift*direction > 0 else (0, added)
    if left+right > added:
        # At a two-way split the incoming lane continues to the stop line
        # even if it is marked left-only there. Open the new lane outside.
        if left == right == added == 1 and road[7 if direction > 0 else 8] == 2:
            return 0, 1
        # In a staged approach one edge may already have a turn pocket.
        # Its repeated arrow must not create that pocket a second time.
        old_left, old_right = _turn_lanes(before, sign)
        if left >= old_left and right >= old_right and left+right-old_left-old_right == added:
            return left-old_left, right-old_right
    return None


def _connection(links, road, line, direction, outgoing=False):
    """Find a continuation, respecting way reversals and junctions."""
    start, adj = (0, 1) if direction > 0 else (-1, -2)
    point = line.coords[start]
    tangent = _unit(point, line.coords[adj])
    best, result = 0.82, None
    for other, incoming, sign in links[point]:
        flow = -sign if outgoing else sign
        if other is road or (other[5] and flow != other[5]):
            continue
        if other[0] != road[0] and (not road[6] or other[6] != road[6]):
            continue
        vector = _unit(incoming.coords[-2 if sign > 0 else 1], point)
        score = tangent.dot(vector)
        if score > best:
            best, result = score, (other, incoming, flow, vector)
    return result


def _edges(road, measured):
    widths = measured.get(road[11])
    if widths and min(widths) != max(widths):
        return np.r_[0, np.cumsum(widths)] - road[1]/2
    return np.linspace(-road[1]/2, road[1]/2, sum(road[7:10])+1)


def _continue_pocket(links, result, road, line, direction, measured):
    # OSM often splits an approach at a crossing or a change of speed
    # limit. A repeated turn instruction is still the same pocket.
    while True:
        following = _connection(links, road, line, -direction, outgoing=True)
        if not following:
            return
        other, segment, sign, _ = following
        if other[3] or other[11] in result or any(other[12]) or other[6] != road[6]:
            return
        arrows = road[10][0 if direction > 0 else 1]
        if not arrows or other[10][0 if sign > 0 else 1] != arrows or other[9] != road[9]:
            return
        if other[7:9][::sign] != road[7:9][::direction]:
            return
        previous = result[road[11]][1]
        offset = (previous[0]+previous[-1])/2
        edges = _edges(other, measured) + offset*sign*direction
        result[other[11]] = (edges, edges, 0)
        road, line, direction = other, segment, sign


def lane_profiles(roads, measured=None):
    """Return profiles for placed carriageways and genuine lane additions.

    A new lane has zero width at its origin. At a right turn all through
    boundaries keep their positions. An inside pocket opens towards the
    centre, with a continuous deflection of any oncoming carriageway.
    """
    measured = measured or {}
    links = defaultdict(list)
    candidates = []
    for road, line, _ in roads:
        if road[0].removesuffix("_link") not in ("motorway", "trunk", "primary", "secondary",
                                                 "tertiary", "unclassified", "residential"):
            continue
        links[line.coords[0]].append((road, line, -1))
        links[line.coords[-1]].append((road, line, 1))
        if not road[3] and line.length >= 2 and (any(road[10]) or any(road[12])):
            candidates.append((road, line))

    result = {}
    # Resolve narrower approaches first, including any continuation up to
    # the next widening. OSM way numbers need not follow driving order.
    for road, line in sorted(candidates, key=lambda pair: sum(pair[0][7:10])):
        count = sum(road[7:10])
        shift = placement(road, measured)
        if not count:
            continue
        flat = _edges(road, measured)
        if shift:
            result[road[11]] = (flat+shift, flat+shift, 0)
        for direction in (1, -1):
            n, m = (7, 8) if direction > 0 else (8, 7)
            if road[n] < 2:
                continue
            approach = _connection(links, road, line, direction)
            if not approach:
                continue
            before, _, sign, axis = approach
            old, opposite = before[7:9][::sign]
            added = road[n] - old
            if old < 1 or added < 1 or opposite != road[m] or before[9] != road[9]:
                continue
            extra = _extra_lanes(road, direction, before, sign, added, shift)
            if not extra:
                continue
            left, right = extra
            # Work from the driver's right to the left. Collapse only the
            # new lane intervals. The continuing lanes match the approach.
            aim = (placement(before, measured) or 0)*sign
            incoming = _edges(before, measured)[::sign]*sign + aim
            previous = result.get(before[11])
            if previous and previous[2]*sign >= 0:
                incoming = previous[1][::sign]*sign
                aim = (incoming[0]+incoming[-1])/2
            entry = np.repeat(incoming, [1+right]+[1]*(old-1)+[1+left]+[1]*(opposite+before[9]))
            length = min(line.length*0.55, 24+8*added)
            if shift is None and not left and opposite:
                # Anchor the opposing divider to the actual curve. Projecting
                # onto the previous tangent mistakes a bend for a lane shift.
                shift = direction*entry[road[n]]-flat[road[n] if direction > 0 else -1-road[n]]
            elif shift is None:
                # Deduct a lateral shift already present in the mapped way.
                # Project only in the widening direction and cap at half
                # the added width so a bend cannot flip a turn pocket.
                delta = (left-right)*0.5*road[1]/count
                a = line.coords[0 if direction > 0 else -1]
                b = line.interpolate(direction*length)
                offset = (b.x-a[0])*axis[1] - (b.y-a[1])*axis[0]
                mapped = np.clip(offset, min(0, delta), max(0, delta))
                shift = direction*(aim+delta-mapped)
            if direction < 0:
                entry = -entry[::-1]
            result[road[11]] = (entry, flat+shift, length*direction)
            _continue_pocket(links, result, road, line, direction, measured)
            break
    for road, _, _ in roads:
        widths = measured.get(road[11])
        if widths and min(widths) != max(widths) and road[11] not in result:
            edges = _edges(road, measured)
            result[road[11]] = (edges, edges, 0)
    return result


@dataclass
class WidthBlend:
    distances: np.ndarray
    edges: np.ndarray


def smooth_widths(roads, profiles, links):
    """Share a cross-section at each join, including across short OSM pieces."""
    reach = 20.0
    by_id = {r[11]: (r, line) for r, line, _ in roads}
    approaches = {by_id[way][1].coords[0 if length > 0 else -1]
                  for way, (_, _, length) in profiles.items() if length}
    constraints = {}
    fixed = set()
    for way, end in links:
        road, _ = by_id[way]
        profile = profiles.get(way)
        if profile:
            start, finish, length = profile
            edges = start if (end == 0 and length > 0) or (end == -1 and length < 0) else finish
            if length:
                fixed.add(way)
        else:
            edges = _edges(road, {})
        if road[3]:
            fixed.add(way)
        constraints[way, end] = edges

    def match(edges, size):
        # A shared single lane has the same two outer edges as a
        # two-way road, but no centre line.
        if len(edges) == size:
            return edges
        return np.linspace(edges[0], edges[-1], size)

    def nearby(key, size):
        # Integrate a fixed distance on either side. A two-metre piece
        # between two long ways must not introduce a full-width bulge.
        remaining = reach
        distance = reach
        value = 0
        sign = 1
        while remaining > 0:
            way, end = key
            other = links.get((way, -1-end))
            if way in fixed:
                distance = reach-remaining
            length = min(remaining, by_id[way][1].length) if other and way not in fixed else remaining
            value += length*match(constraints[key], size)[::sign]*sign
            remaining -= length
            if other and end != other[1]:
                sign *= -1
            key = other
        return value/reach, distance

    targets = defaultdict(dict)
    for a, b in links.items():
        if a > b:
            continue
        sign = -1 if a[1] == b[1] else 1
        first = constraints[a]
        last = constraints[b][::sign]*sign
        # Keep the attachment of a new turning lane and the bridge deck
        # fixed. Blend the adjoining street towards those exact edges.
        if np.any(np.diff(first) <= 0) or np.any(np.diff(last) <= 0):
            continue
        if a[0] in fixed and b[0] in fixed:
            # A turn pocket can end directly at a bridge. Aim the full
            # width of the taper at the deck, preserving its narrow start.
            for key, deck in ((a, b), (b, a)):
                way = key[0]
                if not by_id[way][0][3] and by_id[deck[0]][0][3]:
                    start, _, length = profiles[way]
                    finish = match(constraints[deck], len(start))[::sign]*sign
                    profiles[way] = (start, finish, length)
            continue
        if a[0] in fixed:
            joint = first
        elif b[0] in fixed:
            joint = last
        else:
            size = max(len(first), len(last))
            first, da = nearby(a, size)
            last, db = nearby(b, size)
            joint = (first*db+last[::sign]*sign*da)/(da+db)
        for key, edges in ((a, joint), (b, joint[::sign]*sign)):
            way, end = key
            edges = match(edges, len(constraints[key]))
            if way not in fixed and not np.array_equal(np.rint(edges*100), np.rint(constraints[key]*100)):
                targets[way][end] = edges

    for way, ends in targets.items():
        road, line = by_id[way]
        length = line.length
        flat = profiles[way][1] if way in profiles else _edges(road, {})
        if length < reach and len(ends) == 1:
            # Do not undo a bridge or turn offset within a few metres.
            # Keep the far edge if it feeds the next turning pocket.
            end = -1 if 0 in ends else 0
            if (way, end) not in links and line.coords[end] not in approaches:
                flat = ends[-1-end]
        knots = [(0, ends.get(0, flat))]
        if length > 2*reach+0.25:
            if 0 in ends:
                knots.append((reach, flat))
            if -1 in ends:
                knots.append((length-reach, flat))
        knots.append((length, ends.get(-1, flat)))
        if len(knots) == 2 and np.array_equal(knots[0][1], knots[1][1]):
            profiles[way] = (knots[0][1], knots[0][1], 0)
        else:
            profiles[way] = WidthBlend(np.array([x for x, _ in knots]), np.array([v for _, v in knots]))
    return len(targets)


def boundaries(profile, distance, total):
    """Signed lane boundaries at one or more points along the original way."""
    if isinstance(profile, WidthBlend):
        x = profile.distances
        i = np.clip(np.searchsorted(x, distance)-1, 0, len(x)-2)
        start, finish = profile.edges[i], profile.edges[i+1]
        t = np.clip((distance-x[i])/(x[i+1]-x[i]), 0, 1)
        return start+(finish-start)*np.expand_dims(t*t*(3-2*t), -1)
    start, finish, length = profile
    if not length:
        return finish
    t = np.minimum(1, (distance if length > 0 else total-distance)/abs(length))
    return start+(finish-start)*np.expand_dims(t*t*(3-2*t), -1)


def samples(line, profile):
    """Resample the transition once, in map space before the tile cut."""
    if profile is None:
        return geo.get_coordinates(line), []
    original = geo.get_coordinates(line)
    along = np.r_[0, np.cumsum(np.hypot(*np.diff(original, axis=0).T))]
    if isinstance(profile, WidthBlend):
        x = profile.distances
        extra = np.unique(np.concatenate([np.linspace(a, b, math.ceil((b-a)/3)+1)
                                         for i, (a, b) in enumerate(zip(x, x[1:]))
                                         if not np.array_equal(profile.edges[i], profile.edges[i+1])]))
    else:
        _, finish, length = profile
        if not length:
            return original, [np.rint(finish*100).astype(int).tolist()]*len(original)
        extra = np.linspace(0, abs(length), max(4, math.ceil(abs(length)/3))+1)
        if length < 0:
            extra = along[-1]-extra
    extra = extra[np.abs(extra[:, None]-along).min(axis=1)>0.25]
    distance = np.sort(np.r_[along, extra])
    points = np.round(np.column_stack([np.interp(distance, along, column) for column in original.T]), 1)
    return points, np.rint(boundaries(profile, distance, along[-1])*100).astype(int).tolist()


def ribbon(line, edges):
    """Sweep both outer boundaries and close the ends at junctions."""
    points = geo.get_coordinates(line)
    direction = np.diff(points, axis=0)
    normals = direction[:, ::-1]*[1, -1]/np.linalg.norm(direction, axis=1)[:, None]
    joins = normals[:-1]+normals[1:]
    joins /= np.maximum(1.0, np.sum(joins*normals[1:], axis=1))[:, None]
    normals = np.vstack([normals[0], joins, normals[-1]])
    sides = np.asarray(edges)[:, [0, -1]]/100
    a = points+normals*sides[:, 0:1]
    b = points+normals*sides[:, 1:2]
    band = geo.Polygon(np.vstack([a, b[::-1]]))
    caps = [geo.Point((a[i]+b[i])/2).buffer((sides[i, 1]-sides[i, 0])/2, quad_segs=4)
            for i in (0, -1)]
    return geo.union_all([band if band.is_valid else band.buffer(0), *caps], grid_size=0.01)
