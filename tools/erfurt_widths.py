"""Resolve carriageway widths on the connected network, before the tile cut."""
from collections import defaultdict
from math import hypot
import re


def metres(value):
    match = re.fullmatch(r"(\d+(?:[.,]\d+)?)\s*m?", (value or "").strip())
    return float(match[1].replace(",", ".")) if match else 0


def _columns(tags, suffix, count):
    # OSM columns run from the driver's left to right. Dedicated cycle
    # lanes may be included in width:lanes but not in the motor lane count.
    values = tags.get("width:lanes"+suffix, "").split("|")
    bikes = tags.get("bicycle:lanes"+suffix, tags.get("bicycle:lanes", "")).split("|")
    if len(values) != count and len(bikes) == len(values):
        values = [v for v, bike in zip(values, bikes) if bike != "designated"]
    if len(values) != count:
        return [0]*count
    return [v if 1.8 <= v <= 5.5 else 0 for v in map(metres, values)]


def lane_widths(tags, split, oneway):
    """Widths in profile order (right to left along the OSM way), or () if unknown."""
    forward, backward, shared = split
    n = sum(split)
    if not n:
        return ()
    widths = (_columns(tags, ":forward", forward)[::-1]
              + _columns(tags, ":both_ways", shared)[::-1]
              + _columns(tags, ":backward", backward))
    if not any(widths):
        widths = _columns(tags, "", n)
        if oneway >= 0:
            widths.reverse()
    # width can include parked vehicles, shoulders or even both roadways
    # of a divided street. Do not propagate such values as single lanes.
    limit = 4.25 if tags.get("highway") == "motorway" else 5.5
    for key in ("width", "width:carriageway", "est_width"):
        total = metres(tags.get(key))
        if 1.8*n <= total <= min(40, limit*n):
            if not any(widths):
                return (total/n,)*n
            missing = widths.count(0)
            if missing:
                rest = (total-sum(widths))/missing
                if 1.8 <= rest <= limit:
                    return tuple(w or rest for w in widths)
            break
    if any(widths):
        standard = default_width(tags.get("highway"), split)/n
        return tuple(w or standard for w in widths)
    return ()


def default_width(kind, split):
    n = sum(split)
    if kind == "motorway":
        return 3.5*n
    if split == (1, 1, 0) and kind in ("residential", "living_street"):
        return n*(2.7 if kind == "residential" else 2.4)
    if n == 1 and kind in ("service", "busway"):
        return 3.6
    return n*3.2


def continuations(roads):
    """Pair only mutually aligned ends with compatible traffic directions."""
    nodes = defaultdict(list)
    for road, line, _ in roads:
        if not sum(road[7:10]):
            continue
        for end, adjacent in ((0, 1), (-1, -2)):
            a, b = line.coords[end], line.coords[adjacent]
            x, z = b[0]-a[0], b[1]-a[1]
            length = hypot(x, z)
            if length:
                nodes[a].append((road, end, x/length, z/length))
    links = {}
    for arms in nodes.values():
        if len(arms) < 2:
            continue
        choices = {}
        for road, end, x, z in arms:
            scores = []
            for other, side, u, v in arms:
                if road is other:
                    continue
                # The same two-way street can narrow to a shared lane.
                shared = {tuple(road[7:10]), tuple(other[7:10])} == {(0, 0, 1), (1, 1, 0)}
                if not shared and (other[9] != road[9] or road[7:9] != other[7:9][::-1 if end == side else 1]):
                    continue
                same = road[6] and road[6] == other[6]
                if not same and (road[0] != other[0] or (road[6] and other[6])):
                    continue
                if road[0] != other[0] and any(k.endswith("_link") or k in ("service", "track", "busway")
                                              for k in (road[0], other[0])):
                    continue
                score = -(x*u+z*v)
                if score > (0.65 if same else 0.90):
                    scores.append((score+(0.25 if same else 0), (other[11], side)))
            scores.sort(reverse=True)
            if scores and (len(scores) == 1 or scores[0][0]-scores[1][0] > 0.08):
                choices[road[11], end] = scores[0][1]
        for a, b in choices.items():
            if choices.get(b) == a:
                links[a] = b
    return links


def inherit_widths(roads, measured, links):
    """Interpolate between nearby measurements. Estimates never feed back."""
    segments = {r[11]: (line.length, sum(r[7:10])) for r, line, _ in roads}

    def nearest(key):
        distance = 0
        start = key
        while key in links and distance < 200:
            way, end = links[key]
            length, lanes = segments[way]
            if way == start[0] or lanes != segments[start[0]][1]:
                return
            if way in measured:
                return distance, sum(measured[way])
            distance += length
            key = (way, -1-end)

    inherited = 0
    for road, line, _ in roads:
        way = road[11]
        if way in measured or not sum(road[7:10]):
            continue
        weighted = weight = 0
        for end in (0, -1):
            match = nearest((way, end))
            if match:
                distance, width = match
                # Fade distant observations back into the local standard.
                t = min(1, (200-distance)/100)
                w = 1/(distance+line.length/2)
                weighted += w*(road[1]+(width-road[1])*t)
                weight += w
        if weight:
            road[1] = round(weighted/weight, 2)
            inherited += 1
    _steady_widths(roads, links, measured)
    return inherited


def _steady_widths(roads, links, measured):
    """Suppress width chatter locally, without propagating a bottleneck."""
    snapshot = {r[11]: (r[1], sum(r[7:10])) for r, _, _ in roads}
    for road, line, _ in roads:
        way = road[11]
        width, n = snapshot[way]
        if not n or road[3] or road[0] in ("service", "track") or len(set(measured.get(way, ()))) > 1:
            continue
        nearby = []
        for end in (0, -1):
            neighbor = links.get((way, end))
            if neighbor and neighbor[0] in measured and snapshot[neighbor[0]][1] == n:
                nearby.append(snapshot[neighbor[0]][0])
        if not nearby:
            continue
        # Pick the narrower common value for small fluctuations. A single
        # very narrow reading between normal sections cannot set the width
        # of the surrounding street. Sustained narrow streets stay narrow.
        floor = 3.25 if road[0] == "motorway" else 2.4
        if max(width, *nearby)-min(width, *nearby) <= 0.30*n:
            road[1] = min(width, max(floor*n, min(nearby)))
        elif len(nearby) == 2 and width < floor*n <= min(nearby) and line.length < 50:
            road[1] = round(floor*n, 2)
