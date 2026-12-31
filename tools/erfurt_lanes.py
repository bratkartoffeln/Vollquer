"""Motor-vehicle lanes relative to the original OSM way direction."""


def one_way(tags):
    """Return +1 along the way, -1 against it, or 0 for two-way traffic."""
    for key in ("oneway:motorcar", "oneway:motor_vehicle", "oneway:vehicle", "oneway"):
        value = tags.get(key)
        if value:
            return {"yes": 1, "true": 1, "1": 1, "-1": -1, "reverse": -1}.get(value, 0)
    if tags.get("junction") == "roundabout":
        return 1
    return int(tags.get("highway") in ("motorway", "motorway_link")
               and not tags.get("lanes:backward"))


def turns(tags, oneway) -> list[str]:
    """Keep the original left-to-right order as seen by each driver."""
    directions = ("forward", "backward", "both_ways")
    groups = [tags.get("turn:lanes:" + key, "") for key in directions]
    if oneway:
        # A plain turn:lanes follows traffic even on a reversed OSM way.
        index = 0 if oneway > 0 else 1
        groups[index] = groups[index] or tags.get("turn:lanes", "")
        # A separate cycle lane sometimes adds a column to turn:lanes
        # without contributing to the number of motor-vehicle lanes.
        bikes = tags.get("bicycle:lanes", "").split("|")
        arrows = groups[index].split("|")
        if len(arrows) == len(bikes) and "designated" in bikes:
            motors = [a for a, b in zip(arrows, bikes) if b != "designated"]
            if str(len(motors)) == tags.get("lanes"):
                groups[index] = "|".join(motors)
        groups[index] = groups[index] or tags.get("turn", "")
    for i, key in enumerate(directions):
        groups[i] = groups[i] or tags.get("turn:" + key, "")
    return groups


def _count(tags, suffix=""):
    value = tags.get("lanes" + suffix, "")
    if value.isdecimal() and 0 < int(value) <= 12:
        return int(value)
    # Empty positions in turn:lanes still represent lanes. A semicolon
    # within a position offers different manoeuvres in that same lane.
    turns = tags.get("turn:lanes" + suffix, "")
    return min(12, turns.count("|") + 1) if turns else 0


def lanes(tags, base, oneway, width):
    """Return (forward, backward, shared), counting each physical lane once."""
    if base in ("footway", "cycleway", "path", "steps", "bridleway", "pedestrian"):
        return 0, 0, 0
    total = _count(tags)
    if oneway:
        count = total or _count(tags, ":forward" if oneway > 0 else ":backward")
        if not count:
            # Each motorway carriageway has its own way. Shoulders are
            # outside the traffic lanes. Ramps can carry a single lane.
            if base == "motorway" and tags.get("highway") == "motorway":
                count = max(2, int(width / 3.5))
            else:
                count = max(1, int(width / 3.0))
        count = min(count, 12)
        return (count, 0, 0) if oneway > 0 else (0, count, 0)
    forward = _count(tags, ":forward")
    backward = _count(tags, ":backward")
    shared = _count(tags, ":both_ways") or int(bool(tags.get("turn:both_ways")))
    if forward or backward:
        # A frequent compact tagging is lanes=3, lanes:backward=1.
        if not forward:
            forward = max(1, total - backward - shared)
        if not backward:
            backward = max(1, total - forward - shared)
        return forward, backward, max(shared, total - forward - backward)
    if not total:
        if width < 4.8 and not shared:
            return 0, 0, 1
        total = 2 + shared
    # Avoid inventing a privileged direction for an unallocated odd
    # centre lane. This also covers a single lane shared by both flows.
    each = max(0, total - shared) // 2
    return each, each, total - 2 * each
