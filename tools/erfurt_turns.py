"""Lane boundaries in metres to the left of the original OSM way."""
from collections import defaultdict
import math

import numpy as np
import shapely as geo


def placement(road):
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
        return direction * (count/2 - lanes + edge) * road[1]/count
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


def _continue_pocket(links, result, road, line, direction):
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
        edges = result[road[11]][1] * (other[1]/road[1])
        if sign != direction:
            edges = -edges[::-1]
        result[other[11]] = (edges, edges, 0)
        road, line, direction = other, segment, sign


def lane_profiles(roads):
    """Return profiles for placed carriageways and genuine lane additions.

    A new lane has zero width at its origin. At a right turn all through
    boundaries keep their positions. An inside pocket opens towards the
    centre, with a continuous deflection of any oncoming carriageway.
    """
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
        shift = placement(road)
        if not count:
            continue
        flat = np.linspace(-road[1]/2, road[1]/2, count+1)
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
            widths = np.ones(count)*before[1]/(count-added)
            widths[:right] = 0
            widths[road[n]-left:road[n]] = 0
            aim = (placement(before) or 0)*sign
            previous = result.get(before[11])
            if previous and previous[2]*sign >= 0:
                edges = previous[1]
                aim = sign*(edges[0]+edges[-1])/2
            entry = np.r_[0, np.cumsum(widths)] - before[1]/2 + aim
            length = min(line.length*0.55, 24+8*added)
            if shift is None and not left and opposite:
                # Anchor the opposing divider to the actual curve. Projecting
                # onto the previous tangent mistakes a bend for a lane shift.
                shift = direction*(entry[road[n]]-flat[road[n]])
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
            _continue_pocket(links, result, road, line, direction)
            break
    return result


def boundaries(profile, distance, total):
    """Signed lane boundaries at one or more points along the original way."""
    start, finish, length = profile
    if not length:
        return finish
    t = np.minimum(1, (distance if length > 0 else total-distance)/abs(length))
    return start+(finish-start)*np.expand_dims(t*t*(3-2*t), -1)


def samples(line, profile):
    """Resample the transition once, in map space before the tile cut."""
    if profile is None:
        return geo.get_coordinates(line), []
    _, finish, length = profile
    if not length:
        points = geo.get_coordinates(line)
        return points, [np.rint(finish*100).astype(int).tolist()]*len(points)
    original = geo.get_coordinates(line)
    along = np.r_[0, np.cumsum(np.hypot(*np.diff(original, axis=0).T))]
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
