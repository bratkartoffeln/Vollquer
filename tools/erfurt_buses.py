"""Extract bus route variants and stops in the Erfurt driving grid.

Each route has flat x,z polylines in global decimetres. For line i, ways[i]
lists signed OSM IDs (negative means reverse) and ends[i] gives the final
vertex of each way. A stop_points entry is [line, vertex] or null for a
platform or unmatched stop. Missing and clipped members make a route partial.
"""
import argparse
from collections import defaultdict
from dataclasses import dataclass
from math import dist
from pathlib import Path

import numpy as np
import osmium
import shapely as geo

from erfurt import BOUNDS, OUTPUT, encode, extract, parts, project

FIELDS = ("ref", "name", "from", "to", "via", "operator", "colour")
ROAD_ROLES = ("", "forward", "backward")
LIMITS = tuple(round(v*10) for v in BOUNDS.bounds)


@dataclass
class Way:
    nodes: list
    points: list
    backward: bool
    construction: bool


def _relations(path):
    # Every relation is one variant. Keep repeated stops and repeated ways
    # (out and back on the same road) in the order mapped by contributors.
    routes = []
    objects = osmium.FileProcessor(path, osmium.osm.RELATION)
    for relation in objects.with_filter(osmium.filter.TagFilter(("route", "bus"))):
        if relation.tags.get("type") == "route":
            info = {key: relation.tags.get(key, "") for key in FIELDS}
            members = [(m.type, m.ref, m.role) for m in relation.members]
            routes.append((dict(id=relation.id, **info), members))
    return sorted(routes, key=lambda route: route[0]["id"])


def _inside(point, limits=LIMITS):
    x, z = point
    return limits[0] <= x <= limits[2] and limits[1] <= z <= limits[3]


def _objects(path, routes, limits=LIMITS):
    # Store only referenced features. Coordinates are global decimetres.
    wanted = {(kind, ref) for _, members in routes for kind, ref, role in members}
    stops, ways = {}, {}
    # State extracts have large gaps between node IDs. The sparse index
    # scales with the actual number of nodes rather than the ID range.
    objects = osmium.FileProcessor(path, osmium.osm.NODE | osmium.osm.WAY).with_locations("sparse_mem_array")
    # IdFilter allocates a bitmap up to the largest OSM ID (over 14
    # billion). Prefilter transport features and use the exact set above.
    for obj in objects.with_filter(osmium.filter.KeyFilter("highway", "public_transport", "railway", "route")):
        key = (obj.type_str(), obj.id)
        if key not in wanted:
            continue
        if obj.is_node():
            if not (obj.tags.get("public_transport") or obj.tags.get("highway") == "bus_stop"):
                continue
            xy = project(np.array([obj.location.lon, obj.location.lat]))*10
        else:
            nodes = list(obj.nodes)
            if len(nodes) < 2 or not all(n.location.valid() for n in nodes):
                continue
            points = np.rint(project(np.array([(n.lon, n.lat) for n in nodes]))*10).astype(int).tolist()
            if obj.tags.get("public_transport") != "platform" and obj.tags.get("highway") != "platform":
                backward = obj.tags.get("oneway:bus", obj.tags.get("oneway")) == "-1"
                ways[obj.id] = Way([n.ref for n in nodes], points, backward, obj.tags.get("highway") == "construction")
                continue
            platform = geo.LineString(points)
            if platform.is_ring:
                xy = geo.Polygon(platform).representative_point().coords[0]
            else:
                xy = platform.interpolate(0.5, normalized=True).coords[0]
        position = [round(float(v)) for v in xy]
        if _inside(position, limits):
            stops[key] = [key[0]+str(obj.id), obj.tags.get("name", ""), *position]
    return stops, ways


def _orient(way, role, entry, following):
    # Connectivity requires shared OSM node IDs, not matching rounded pixels.
    nodes, points = way.nodes, way.points
    outgoing = following.nodes if following else ()
    backward = role == "backward" or (role != "forward" and way.backward)
    if nodes[0] == nodes[-1]:
        # A roundabout member describes the entire ring. Traverse only the
        # arc from the preceding road to the following road in traffic order.
        if backward:
            nodes, points = nodes[::-1], points[::-1]
        if entry not in nodes or not outgoing:
            return None
        start = nodes.index(entry)
        nodes = nodes[start:-1]+nodes[:start+1]
        points = points[start:-1]+points[:start+1]
        end = next((i for i in range(1, len(nodes)) if nodes[i] in (outgoing[0], outgoing[-1])), None)
        if end is None:
            return None
        nodes, points = nodes[:end+1], points[:end+1]
    else:
        if not role:
            if entry in (nodes[0], nodes[-1]):
                backward = entry == nodes[-1]
            elif (nodes[0] in outgoing) != (nodes[-1] in outgoing):
                backward = nodes[0] in outgoing
        if backward:
            nodes, points = nodes[::-1], points[::-1]
    return nodes, points, backward


def _stop_points(stops, positions, circular):
    # The same position can be visited twice on a return loop. A circular
    # relation can start its ordered list of ways before the first stop.
    result = []
    previous = (-1, -1)
    for stop_id, name, x, z, role in stops:
        visits = positions.get(stop_id, [])
        match = next((p for p in visits if p > previous), None)
        if not match and circular and visits:
            match, circular = visits[0], False
        if match:
            previous = match
        result.append(match)
    return result


def _route(info, members, stops, ways, limits=LIMITS):
    stops_on_route, roads = [], []
    partial = False
    for kind, ref, role in members:
        if kind == "w" and role in ROAD_ROLES:
            roads.append((ref, role))
        elif (kind, ref) in stops:
            stop = [*stops[kind, ref], role]
            # Some unnamed bus platforms immediately follow their named
            # stop_position. Only borrow its label within 35 metres.
            if not stop[1] and role.startswith("platform") and stops_on_route:
                prior = stops_on_route[-1]
                if prior[-1].startswith("stop") and dist(stop[2:4], prior[2:4]) <= 350:
                    stop[1] = prior[1]
            stops_on_route.append(stop)
        else:
            partial = True

    lines, way_ids, ends = [], [], []
    stop_nodes = {int(s[0][1:]) for s in stops_on_route if s[-1].startswith("stop") and s[0].startswith("n")}
    positions = defaultdict(list)
    previous = None
    for i, (ref, role) in enumerate(roads):
        following = ways.get(roads[i+1][0]) if i+1 < len(roads) else None
        way = ways.get(ref)
        oriented = _orient(way, role, previous, following) if way else None
        if oriented is None:
            partial = True
            previous = None
            continue
        nodes, points, backward = oriented
        visits = {tuple(p): node for node, p in zip(nodes, points) if node in stop_nodes}
        if all(_inside(p, limits) for p in points):
            pieces = [points]
        else:
            partial = True
            clipped = geo.clip_by_rect(geo.LineString(points), *limits)
            pieces = [np.rint(geo.get_coordinates(line)).astype(int).tolist()
                      for line in parts(clipped, "LineString")]
        for piece in pieces:
            if previous != nodes[0] or not lines or lines[-1][-2:] != piece[0]:
                lines.append(piece[0].copy())
                way_ids.append([])
                ends.append([])
            line = lines[-1]
            before = len(line)
            for p in piece[1:]:
                if p != line[-2:]:
                    line.extend(p)
            if len(line) > before:
                way_ids[-1].append(-ref if backward else ref)
                ends[-1].append(len(line)//2-1)
                if visits:
                    for j in range(before-2, len(line), 2):
                        node = visits.get((line[j], line[j+1]))
                        if node is not None:
                            positions[f"n{node}"].append((len(lines)-1, j//2))
            elif not way_ids[-1]:
                lines.pop()
                way_ids.pop()
                ends.pop()
            previous = None
        previous = nodes[-1] if _inside(points[-1], limits) else None
    if not lines:
        return None
    circular = len(lines) == 1 and lines[0][:2] == lines[0][-2:]
    stop_points = _stop_points(stops_on_route, positions, circular)
    if any(not match and s[-1].startswith("stop") for match, s in zip(stop_points, stops_on_route)):
        partial = True
    return dict(info, stops=stops_on_route, stop_points=stop_points, lines=lines, ways=way_ids, ends=ends,
                partial=partial or len(lines) != 1 or not stops_on_route)


def network(path, date, limits=LIMITS):
    """Keep the original relation order and clip in the shared decimetre grid."""
    relations = _relations(path)
    stops, ways = _objects(path, relations, limits)
    routes = [route for info, members in relations if (route := _route(info, members, stops, ways, limits))]
    if not routes:
        raise ValueError("Keine Buslinien im Kartenausschnitt")
    construction = sorted({abs(ref) for route in routes for line in route["ways"] for ref in line
                           if ways[abs(ref)].construction})
    return dict(format=1, date=date, source="© OpenStreetMap contributors, ODbL 1.0",
                routes=routes, construction=construction)


def build_buses(cache, output):
    data = network(*extract(cache))
    routes = data["routes"]
    output.mkdir(parents=True, exist_ok=True)
    (output / "erfurt.bus.gz").write_bytes(encode(data))
    print(len(routes), "Busvarianten,", sum(not route["partial"] for route in routes), "vollständig")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    build_buses(args.cache, args.output)
