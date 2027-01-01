"""Support houses over water on mapped decks or on their own slab."""
import numpy as np
import shapely as geo

from erfurt_decks import _mesh, _terrain
from erfurt_structures import Structure


def spans_water(house, water):
    """Reject slight bank overlaps, but retain narrow streams under a house."""
    wet = water.intersection(house).area
    if wet < 0.5:
        return False
    if wet >= 0.5*house.area:
        return True
    # A stream may be much narrower than the footprint. Both banks must
    # then support a substantial part of the building.
    dry = geo.get_parts(house.difference(water))
    return np.count_nonzero(geo.area(dry) >= max(1.0, 0.05*house.area)) >= 2


def bridge_houses(buildings, roads, land, outlines, structures):
    """Include the full outline of an inhabited single-road bridge."""
    water = geo.STRtree([p for kind, p in land if kind == "water"])
    spans = geo.STRtree([p for _, _, p in outlines])
    known = {s.id for s in structures}
    assigned = {way for s in structures for way in s.ways}
    bridges = [(r[11], line) for r, line, _ in roads if r[3] and not r[4]]
    ways = geo.STRtree([line for _, line in bridges])
    result = []
    footprints = [b[3] for b in buildings]
    if not footprints:
        return result
    candidates = np.union1d(water.query(footprints)[0], spans.query(footprints)[0])
    for i in candidates:
        cell, x, z, house, record, area_id = buildings[i]
        if record[0] in ("shelter", "platform_canopy", "houseboat", "boathouse"):
            continue
        if not house.is_valid:
            house = house.buffer(0)
        if house.area < 1:
            continue
        deck = None
        for j in sorted(spans.query(house)):
            ident, _, outline = outlines[j]
            if outline.intersection(house).area < 0.7*house.area:
                continue
            if ident not in known:
                members = [bridges[k][0] for k in ways.query(outline.buffer(0.5), predicate="covers")
                           if bridges[k][0] not in assigned]
                if len(members) != 1 or not len(water.query(outline, predicate="intersects")):
                    continue
                structures.append(Structure(ident, outline, members))
                known.add(ident)
                assigned.update(members)
            deck = ident
            break
        if deck is None:
            hits = water.query(house, predicate="intersects")
            if not len(hits) or not spans_water(house, geo.union_all(water.geometries[hits])):
                continue
        result.append((cell, x, z, house, record, area_id, deck))
    return result


def support_houses(houses, decks, heights, grades, tiles, counts):
    """Place the floor at the deck elevation, with the water left below it."""
    terrain = np.rint(heights*50)
    for i, x, z, shape, record, area_id, deck in houses:
        if deck is not None:
            group = next(d for d in decks[i] if d[0] == deck)
            points = np.reshape(group[2], (-1, 3))
            distance = geo.distance(geo.points(points[:, :2]/100+[x, z]), shape)
            level = np.median(points[distance <= distance.min()+0.5, 2])/1000
        else:
            # A water crossing with no mapped road is a building foundation,
            # not a new drivable street. Use its actual footprint and no rails.
            slab = geo.set_precision(shape.buffer(0.18, join_style="mitre"), 0.01)
            cm, faces, edges = _mesh(slab, {})
            if not len(cm):
                continue
            points = cm/100
            level = float(np.max(_terrain(terrain, points, grades)))+0.9
            trim = np.column_stack((edges, np.zeros(len(edges), dtype=int))).ravel().tolist()
            for k, ox, oz in tiles(slab, 2):
                coords = np.column_stack((cm-[ox*100, oz*100], np.full(len(cm), round(level*1000))))
                decks[k].append([-10**13-area_id, [], coords.ravel().tolist(), faces.ravel().tolist(), trim])
            counts["house_slabs"] += 1
        if len(record) == 5:
            record.append({})
        record[5]["deck"] = round(float(level)-190, 3)  # MapData.DATUM
        counts["bridge_houses"] += 1
