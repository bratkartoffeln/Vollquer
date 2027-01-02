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
    tangents: tuple = ()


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


def _section(road, line, profiles, end):
    profile = profiles.get(road[11])
    if profile is None:
        return _edges(road, {})
    return boundaries(profile, line.length if end else 0, line.length)


def _join_profile(road, line, profile, ends):
    """Keep the other end of a way intact, including a previous taper."""
    total = line.length
    if isinstance(profile, WidthBlend):
        knots = set(profile.distances)
    elif profile and profile[2]:
        length = profile[2]
        knots = {0, length if length > 0 else total+length, total}
    else:
        knots = {0, total}
    sections = {}
    tangents = []
    for end, (target, reach, full, tangent) in ends.items():
        # If both shoulders move on a short way, use a single full-width
        # cross-section in the middle rather than weaving between offsets.
        if len(ends) == 2 and total < 2*max(item[1] for item in ends.values()):
            reach = total/2
        else:
            reach = min(reach, total*0.7)
        pivot = total-reach if end else reach
        if tangent is not None and reach >= 8:
            tangents.append((end, reach, tangent))
        knots = {x for x in knots if (x < pivot-0.3 if end else x > pivot+0.3)}
        sections[total if end else 0] = target
        if full is None or total < 25:
            full = boundaries(profile, pivot, total) if profile else _edges(road, {})
        if tangent is not None and tangent[1] is None:
            sections[total-3 if end else 3] = target
        if pivot in sections:
            full = (sections[pivot]+full)/2
        sections[pivot] = full
    for x in knots:
        sections[x] = boundaries(profile, x, total) if profile else _edges(road, {})
    distances = sorted(sections)
    edges = np.array([sections[x] for x in distances])
    if not tangents and np.all(edges == edges[0]):
        return edges[0], edges[0], 0
    return WidthBlend(np.array(distances), edges, tuple(tangents))


def _lane_change(main, narrow, ramp, profiles, targets, shoulders):
    wide, line, end, outward = main
    road, segment, side, axis = narrow
    if wide[3] or line.length < 5 or wide[9] != road[9] or outward.dot(axis) > -0.9:
        return
    # Work in the direction of the traffic gaining or losing lanes.
    # The OSM way itself can be reversed at either side of the join.
    sign = -1 if end == side else 1
    forward, backward = road[7:9][::sign]
    if wide[7] > forward > 0 and wide[8] == backward:
        direction = 1
    elif wide[8] > backward > 0 and wide[7] == forward:
        direction = -1
    else:
        return
    exiting = (direction > 0) == (end == -1)
    count = wide[7 if direction > 0 else 8]
    added = count-(forward if direction > 0 else backward)
    through = _section(road, segment, profiles, side)[::sign*direction]*sign*direction
    if np.any(np.diff(through) < 1.5):
        return
    commands = wide[10][0 if direction > 0 else 1].split("|")
    if ramp:
        link, branch, at, arm = ramp
        if link[3] or not link[5] or branch.length < 5 or sum(link[7:9]) != added:
            return
        # A slip road departing or joining here already carries a full
        # lane. Determine which edge it occupies in the driver's frame.
        if (link[5] > 0) != (exiting == (at == 0)) or axis.dot(arm) < 0.55:
            return
        lateral = (arm[0]*axis[1]-arm[1]*axis[0])*(1 if exiting else -1)
        if abs(lateral) < 0.025:
            return
        left = added if lateral > 0 else 0
    else:
        existing = _section(wide, line, profiles, end)
        if np.any(np.diff(existing) < 0.1):
            return  # the turn/placement pass already opens this lane here
        if exiting and any(_turn_lanes(wide, direction)):
            return  # do not drop a turn pocket before its destination
        # Merge arrows describe the destination, not the disappearing side.
        left = min(added, commands.count("merge_to_right")) if exiting else 0
        pos = placement(wide)
        if pos and "merge_to_left" not in commands and not left:
            left = added if pos*direction > 0 else 0
        elif not any(commands) and pos is None:
            left = shoulders.get((wide[11], direction, added), 0)
    right = added-left
    old = count-added
    step = wide[1]/sum(wide[7:10])
    collapsed = np.repeat(through, [1+right]+[1]*(old-1)+[1+left]+[1]*(len(through)-old-1))
    full = collapsed.copy()
    full[:right] -= step*np.arange(right, 0, -1)
    if left:
        full[count-left+1:count+1] += step*np.arange(1, left+1)
        full[count+1:] += step*left
    if ramp:
        shoulders[wide[11], direction, added] = left
        sign = link[5]
        slot = old if left else 0
        branch_edges = full[slot:slot+added+1]
        # Match the ramp to the outside lane, then return to the surveyed
        # centreline as the two road axes diverge.
        offset = abs(branch_edges[0]+branch_edges[-1])/2
        reach = min(90, max(15, 2.4*offset/abs(lateral)))
        targets[link[11]][at] = (branch_edges[::sign]*sign, reach, None, (-outward, axis))
    fast = wide[0] in ("motorway", "trunk")
    target = full if ramp else collapsed
    # Preserve the through lanes as the taper opens. Explicit placement
    # and adjacent bridge constraints take precedence over a guessed offset.
    anchor = None if wide[11] in profiles else full[::direction]*direction
    targets[wide[11]][end] = (target[::direction]*direction, 60 if fast else 32, anchor, None)
    return "ramp_joins" if ramp else ("lane_drops" if exiting else "lane_gains")


def split_acceleration_lanes(roads, measured):
    """Move a premature lane gain to the actual slip-road node.

    Some divided roads count the acceleration lane from the beginning of
    the gore. The slip road still occupies that lane up to the merge.
    Resolve this before computing widths, tangents and tile boundaries.
    """
    incoming = defaultdict(list)
    outgoing = defaultdict(list)
    links = defaultdict(list)
    for r, line, _ in roads:
        if not r[5] or r[3] or r[4]:
            continue
        if r[0] in ("motorway_link", "trunk_link"):
            links[line.coords[-1 if r[5] > 0 else 0]].append((r, line))
        elif r[0] in ("motorway", "trunk"):
            incoming[line.coords[-1 if r[5] > 0 else 0]].append(r)
            outgoing[line.coords[0 if r[5] > 0 else -1]].append((r, line))

    originals = {}
    for index in range(len(roads)):
        road, line, infer = roads[index]
        if road[0] not in ("motorway", "trunk") or not road[5] or road[3] or road[4]:
            continue
        sign = road[5]
        lanes = sum(road[7:10])
        points = list(line.coords)[::sign]
        previous = incoming.get(points[0], [])
        if lanes < 2 or len(previous) != 1 or points[0] in links:
            continue
        before = previous[0]
        if before[0] != road[0] or before[6] != road[6] or sum(before[7:10]) != lanes-1:
            continue
        joins = [i for i in range(1, len(points)) if points[i] in links]
        if len(joins) != 1:
            continue
        i = joins[0]
        node = points[i]
        if len(links[node]) != 1:
            continue
        link, branch = links[node][0]
        if sum(link[7:10]) != 1 or branch.length < 12:
            continue
        interior = i < len(points)-1
        if interior:
            if node in incoming or node in outgoing:
                continue
            after, next_point = road, points[i+1]
        else:
            if len(incoming[node]) != 1 or len(outgoing.get(node, [])) != 1:
                continue
            after, continuation = outgoing[node][0]
            next_point = continuation.coords[1 if after[5] > 0 else -2]
            if after[0] != road[0] or after[6] != road[6] or sum(after[7:10]) != lanes:
                continue
        lead = geo.LineString(points[:i+1][::sign])
        tail = geo.LineString(points[i:][::sign]) if interior else continuation
        if not 5 <= lead.length <= 120 or tail.length < 5:
            continue
        axis = _unit(node, points[i-1])
        arm = _unit(node, branch.coords[-2 if link[5] > 0 else 1])
        if axis.dot(_unit(node, next_point)) > -0.9 or axis.dot(arm) < 0.8:
            continue
        lateral = arm[1]*axis[0]-arm[0]*axis[1]
        if abs(lateral) < 0.025:
            continue
        # A collecting lane or a turn pocket must not be stolen by a
        # nearby ramp. Require matching placement or a merge arrow.
        shift = placement(road, measured)
        turn = after[10][0 if after[5] > 0 else 1].split("|")
        merge = turn[0] == "merge_to_right" if lateral > 0 else turn[-1] == "merge_to_left"
        if any(c.startswith("merge_to_") for c in turn) and not merge:
            continue
        if shift is not None:
            if shift*sign*lateral <= 0:
                continue
        elif not merge:
            continue
        if any(c not in ("", "none", "through", "merge_to_left", "merge_to_right")
               for c in road[10][0 if sign > 0 else 1].split("|")):
            continue
        narrow = road.copy()
        narrow[1] = before[1]
        narrow[7 if sign > 0 else 8] -= 1
        narrow[10] = ["", "", ""]
        narrow[12] = ["", "", ""]
        if interior:
            # Give each half independent profiles, retaining the original
            # positive OSM ID when serializing both halves.
            narrow[11] = -road[11]
            originals[narrow[11]] = road[11]
            roads.append((road, tail, infer))
        else:
            measured.pop(road[11], None)
        roads[index] = (narrow, lead, infer)
    return originals


def _divided_join(arms, profiles, targets):
    """Match the two halves of a two-way road to opposite one-way arms."""
    both = [a for a in arms if not a[0][5]]
    if len(both) != 1:
        return False
    main, line, end, outward = both[0]
    if main[0] not in ("trunk", "primary", "secondary") or tuple(main[7:10]) != (1, 1, 0):
        return False
    if any(r[0] != main[0] or r[3] or r[4] or (r[6] and main[6] and r[6] != main[6])
           for r, _, _, _ in arms):
        return False
    sign = 1 if end else -1
    edges = _section(main, line, profiles, end)[::sign]*sign
    if np.min(np.diff(edges)) < 2.4 or abs(edges[1]) > 0.1:
        return False
    axis = -outward
    left = axis[::-1]*[1, -1]
    branches = {}
    for road, branch, at, direction in arms:
        if not road[5]:
            continue
        if (branch.length < 16 or sum(road[7:10]) != 1 or direction.dot(axis) < 0.90
                or placement(road) is not None):
            return False
        travel = road[5] * (-1 if at else 1)
        branches[travel] = road, branch, at
    if len(branches) != 2:
        return False
    # Look past the shared node. A crossing, reversed fork or narrow
    # traffic island with overlapping branches is not a divided highway.
    reach = min(36, 0.7*min(b.length for _, b, _ in branches.values()))
    # Reject roundabouts and arms that turn across the through axis
    # inside the transition. A single tangent at the node is insufficient.
    offsets = []
    for _, branch, at in (branches[-1], branches[1]):
        points = geo.get_coordinates(branch)[::-1 if at else 1]
        delta = np.diff(points, axis=0)
        lengths = np.linalg.norm(delta, axis=1)
        active = np.r_[0, np.cumsum(lengths)[:-1]] < reach
        if np.any(delta[active] @ axis < 0.85*lengths[active]):
            return False
        offsets.append(np.interp([reach/2, reach], np.r_[0, np.cumsum(lengths)],
                                 (points-points[0]) @ left))
    width = sum(r[1] for r, _, _ in branches.values())/2
    halfway, gap = offsets[0]-offsets[1]
    if gap < 1.5*width or halfway < width*0.5:
        return False
    for travel, (road, branch, at) in branches.items():
        side = -1 if at else 1
        half = edges[:2] if travel == 1 else edges[1:]
        targets[road[11]][at] = (half[::side]*side, reach, None, (axis, None))
    return True


def junction_profiles(roads, profiles):
    """Join slip roads and taper unmarked changes on unambiguous through ways."""
    nodes = defaultdict(list)
    by_id = {}
    for road, line, _ in roads:
        if road[0].removesuffix("_link") not in ("motorway", "trunk", "primary", "secondary",
                                                 "tertiary", "unclassified", "residential"):
            continue
        by_id[road[11]] = (road, line)
        for end, adj in ((0, 1), (-1, -2)):
            point = line.coords[end]
            nodes[point].append((road, line, end, _unit(point, line.coords[adj])))
    counts = dict(ramp_joins=0, lane_drops=0, lane_gains=0)
    targets = defaultdict(dict)
    shoulders = {}
    # Process three-arm nodes first. A ramp tells us which side opens
    # or closes at the opposite end of an otherwise untagged way.
    for arms in sorted(nodes.values(), key=len, reverse=True):
        if len(arms) not in (2, 3):
            continue
        ramp = None
        if len(arms) == 3:
            if _divided_join(arms, profiles, targets):
                continue
            ramps = [a for a in arms if a[0][0].endswith("_link")]
            if len(ramps) != 1:
                continue
            ramp = ramps[0]
            arms = [a for a in arms if a is not ramp]
        main, narrow = sorted(arms, key=lambda a: -sum(a[0][7:10]))
        a, b = main[0], narrow[0]
        if a[0] != b[0] or (a[6] and b[6] and a[6] != b[6]) or sum(a[7:10]) == sum(b[7:10]):
            continue
        kind = _lane_change(main, narrow, ramp, profiles, targets, shoulders)
        if kind:
            counts[kind] += 1
    for way, ends in targets.items():
        road, line = by_id[way]
        profiles[way] = _join_profile(road, line, profiles.get(way), ends)
    return counts


def _side_width(line, side, n, nominal, footprints):
    """Keep the sidewalk between a widening and a nearby facade."""
    if not n:
        return nominal
    limit = n*nominal+1.5
    strip = line.buffer(side*limit, single_sided=True)
    for i in footprints.query(strip, predicate="intersects"):
        gap = line.distance(footprints.geometries[i])
        if gap > 0:
            limit = min(limit, gap)
    return min(nominal, max(2.5, (limit-1.5)/n))


def _fit_chain(base, stages, profiles, footprints):
    # Work in traffic order, right to left. Keep the two through lanes
    # either side of the mapped divider even on untagged short pieces.
    r, line = base
    sign = r[5]
    start = _section(r, line, profiles, -1 if sign > 0 else 0)[::sign]*sign
    if len(start) != 3 or abs(start[1]) > 0.1 or min(np.diff(start)) < 2.4:
        return False
    start = np.array([-start[0], start[-1]])
    births = [[], []]
    total = 0
    limits = []
    for road, line in stages:
        sign = road[5]
        count = sum(road[7:9])
        if any(road[12]):
            # Only a divider (not the middle of a lane) anchors this model.
            shift = placement(road)
            if shift is None:
                return False
            right = count*(0.5-sign*shift/road[1])
            if abs(round(right)-right)>0.01:
                return False
            right = round(right)
        else:
            edge = _section(road, line, profiles, 0 if sign > 0 else -1)[::sign]*sign
            right = 1+len(births[0])+int(edge[1]-edge[0] < 0.1)
        for side, lanes in enumerate((right, count-right)):
            if lanes < 1+len(births[side]):
                return False
            births[side].extend([total]*(lanes-1-len(births[side])))
        limits.append((total, right-1, count-right-1))
        total += line.length
    if sum(map(len, births)) < 2 or total < 15:
        return False

    # A curb constraint applies to the whole pocket. Never narrow and
    # immediately re-expand just because a facade ends partway along it.
    target = np.full(2, min(road[1]/sum(road[7:9]) for road, _ in stages))
    for (road, line), (_, right, left) in zip(stages, limits):
        for side, n in enumerate((right, left)):
            if n:
                target[side] = _side_width(line, road[5]*(1-2*side), n+1, target[side], footprints)

    def smooth(t):
        t = np.clip(t, 0, 1)
        return t*t*(3-2*t)

    for (road, line), (offset, right, left) in zip(stages, limits):
        # A lane may continue to open across several OSM way boundaries.
        x = np.linspace(0, line.length, math.ceil(line.length/2.5)+1)
        s = x+offset
        rows = [np.zeros_like(s)]
        for side, n in enumerate((right, left)):
            extent = start[side]+(target[side]-start[side])*smooth(s/min(total, 32))
            for born in [None]+births[side][:n]:
                if born is not None:
                    extent = extent+target[side]*smooth((s-born)/min(32, total-born))
                if side:
                    rows.append(extent)
                else:
                    rows.insert(0, -extent)
        edges = np.column_stack(rows)
        if road[5] < 0:
            edges = -edges[::-1, ::-1]
        profiles[road[11]] = WidthBlend(x, edges) if np.any(edges[0] != edges[-1]) else (edges[0], edges[0], 0)
    return True


def fit_approaches(roads, profiles, buildings):
    """Reconcile staged, explicitly placed approaches on divided streets."""
    incoming, outgoing = defaultdict(list), defaultdict(list)
    for r, line, _ in roads:
        if r[0] not in ("primary", "secondary", "tertiary", "unclassified", "residential"):
            continue
        if not r[5] or r[3] or r[4]:
            continue
        a, b = line.coords[0], line.coords[-1]
        if r[5] < 0:
            a, b = b, a
        incoming[b].append((r, line))
        outgoing[a].append((r, line, b))
    footprints = None
    fitted = 0
    for node, sources in incoming.items():
        if len(sources) != 1 or sum(sources[0][0][7:9]) != 2:
            continue
        start, axis = sources[0]
        stages = []
        size, length = 2, 0
        while len(outgoing[node]) == 1 and len(incoming[node]) == 1:
            road, line, end = outgoing[node][0]
            count = sum(road[7:9])
            if (count < size or (not stages and count == size) or count > size+1
                    or start[0] != road[0] or start[6] != road[6] or length+line.length > 180):
                break
            tangent = _unit(node, line.coords[1 if road[5] > 0 else -2])
            if tangent.dot(_unit(axis.coords[-2 if start[5] > 0 else 1], node)) < 0.95:
                break
            stages.append((road, line))
            start, axis, node = road, line, end
            size, length = count, length+line.length
        if size < 4 or not any(any(r[12]) for r, _ in stages):
            continue
        if footprints is None:
            footprints = geo.STRtree([b[3] for b in buildings if b[4][0] not in ("shelter", "platform_canopy")])
        fitted += int(_fit_chain(sources[0], stages, profiles, footprints))
    return fitted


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
                                         if profile.tangents or not np.array_equal(profile.edges[i], profile.edges[i+1])]))
    else:
        _, finish, length = profile
        if not length:
            return original, [np.rint(finish*100).astype(int).tolist()]*len(original)
        extra = np.linspace(0, abs(length), max(4, math.ceil(abs(length)/3))+1)
        if length < 0:
            extra = along[-1]-extra
    extra = extra[np.abs(extra[:, None]-along).min(axis=1)>0.25]
    distance = np.sort(np.r_[along, extra])
    points = np.column_stack([np.interp(distance, along, column) for column in original.T])
    if isinstance(profile, WidthBlend):
        # Equal offsets alone leave a kink: the ramp normal at the end of
        # a diagonal OSM way points across the lane. Line up the first bay
        # with the main carriageway and ease back to the mapped centreline.
        for end, reach, (tangent, through) in profile.tangents:
            s = (along[-1]-distance if end else distance)[:, None]
            if through is None:
                # Start with three metres of common tangent. Hermite
                # interpolation reaches the original axis with its own
                # heading, while the two half-profiles ease back to centre.
                mask = s[:, 0] <= reach
                span = reach-3
                u = np.clip((s[mask]-3)/span, 0, 1)
                finish = np.asarray(line.interpolate(-reach if end else reach).coords[0])
                before = line.interpolate(1-reach if end else reach-1).coords[0]
                exit_dir = _unit(before, finish)
                straight = original[end]+s[mask]*tangent
                delta = finish-(original[end]+reach*tangent)
                points[mask] = (straight + u*u*(3-2*u)*delta
                                + span*u*u*(u-1)*(exit_dir-tangent))
                continue
            weight = np.clip((reach-s)/(reach-3), 0, 1)**2
            points += weight*(original[end]+s*tangent-points)
            # On shallow merges the offset can decay faster than the axes
            # diverge. Keep the inside edge outside the through lane during
            # the blend. Leave the far end and the common tangent untouched.
            rows = boundaries(profile, distance, along[-1])
            inside = np.argmin(np.abs(rows[end]))
            side = np.sign(rows[end, inside])
            normal = through[::-1]*[1, -1]
            normal *= side * (1 if end == 0 else -1)
            gap = (points-original[end])@normal + side*(rows[:, inside]-rows[end, inside])
            fade = np.clip((reach-s)/5, 0, 1)*np.clip((s-3)/3, 0, 1)
            # A local tangent cannot predict a distant bend. Never pull
            # the ramp across a whole lane on the strength of this estimate.
            points += fade*np.clip(-gap[:, None], 0, 0.8)*normal
    return np.round(points, 1), np.rint(boundaries(profile, distance, along[-1])*100).astype(int).tolist()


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
