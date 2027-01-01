"""Interpret OSM building tags before discarding the source features."""
if __package__:
    from .erfurt_widths import metres
else:
    from erfurt_widths import metres


def building_kind(tags):
    """A shelter footprint and a platform with a shelter are different things."""
    kind = tags.get("building")
    if kind == "no":
        return kind
    if tags.get("amenity") == "shelter" or tags.get("shelter_type") == "public_transport" or \
            kind in ("shelter", "bus_stop", "waiting_shelter"):
        return "shelter"
    if tags.get("public_transport") == "platform" or tags.get("railway") == "platform":
        if kind in ("yes", "roof", "canopy", "transportation"):
            return "platform_canopy"
    return kind


def _bearing(value):
    compass = "N NNE NE ENE E ESE SE SSE S SSW SW WSW W WNW NW NNW".split()
    value = value.strip().upper()
    if value in compass:
        return compass.index(value)*22.5
    try:
        degrees = float(value.removesuffix("°").replace(",", "."))
    except ValueError:
        return None
    if 0 <= degrees <= 360:
        return degrees % 360


def building_record(tags, kind, area, coords):
    """Keep the original five fields compact. Extra metadata is optional."""
    height = metres(tags.get("height"))
    levels = metres(tags.get("building:levels"))
    shape = tags.get("roof:shape", "").strip().lower()
    rise = metres(tags.get("roof:height")) or metres(tags.get("roof:levels"))*2.7
    extra = {}
    if kind == "transportation" and area <= 24 and levels <= 1 and height <= 4:
        kind = "shelter"
    if kind in ("shelter", "platform_canopy"):
        # Ignore implausible multi-storey heights on waiting shelters.
        height = height if 2 <= height <= 4.5 else (3.5 if kind == "platform_canopy" else 2.6)
        shape = shape or "flat"
        levels = 1
    elif kind == "yes" and area <= 24 and not levels and not height:
        # Many garden sheds and unclassified small huts lack a specific type.
        height = 3.0
        shape = shape or "flat"
    if 0 < levels <= 40:
        extra["levels"] = levels
        if not height:
            height = levels*3.2 + (min(20, rise) if shape != "flat" else 0)
    if shape != "flat":
        if 0 < rise <= 20:
            extra["rise"] = rise
        direction = tags.get("roof:direction", "")
        bearing = _bearing(direction) if direction else None
        if bearing is not None:
            extra["bearing"] = bearing
        elif tags.get("roof:orientation", direction) == "across":
            extra["across"] = True
    fields = [kind, round(min(100, height), 1), shape, tags.get("name", ""), coords]
    if extra:
        fields.append(extra)
    return fields
