"""Generate the Thuringia overview and bus routes in the global game grid."""
from pathlib import Path

import numpy as np
import osmium
from PIL import Image, ImageDraw
import shapely as geo

from erfurt import COLORS, area_kind, encode, parts, project
from erfurt_buses import network
from thueringen_heights import ORIGIN, SIZE

# The player's immediate surroundings are drawn from full driving geometry.
# At statewide scale, residential blocks replace individual driveways.
RESOLUTION = 50
PIXELS = tuple(m//RESOLUTION for m in SIZE)
LIMITS = tuple(10*v for v in (*ORIGIN, ORIGIN[0]+SIZE[0], ORIGIN[1]+SIZE[1]))
AREAS = ("farmland", "grass", "wood", "residential", "commercial", "industrial", "water")
# Draw at twice the screen resolution to keep narrow paths legible on zoom.
LINES = {
    "river": ("#3793c8", 3), "unclassified": ("#627b89", 1),
    "tertiary": ("#94aeb8", 2), "rail": ("#ada2e5", 2), "tram": ("#ff8395", 2),
    "secondary": ("#c5d3d9", 3), "primary": ("#f7e4b7", 4),
    "trunk": ("#ffc765", 5), "motorway": ("#ffc765", 7),
}


def _pixels(points):
    projected = (project(points)-ORIGIN)*(2/RESOLUTION)
    return np.rint(projected).astype(np.int32).ravel()


def _polygon(draw, polygon):
    draw.polygon(_pixels(geo.get_coordinates(polygon.exterior)).tolist(), 1)
    for hole in polygon.interiors:
        draw.polygon(_pixels(geo.get_coordinates(hole)).tolist(), 0)


def _line(tags):
    if tags.get("tunnel", "no") != "no":
        return None
    if tags.get("railway") in ("rail", "tram"):
        return tags["railway"]
    if tags.get("waterway") in ("river", "canal"):
        return "river"
    return tags.get("highway", "").removesuffix("_link")


def _layers(source, size):
    # Paint filled areas while streaming. Keep only the projected lines
    # instead of allocating another full-sized raster per highway class.
    layers = {key: Image.new("1", size) for key in (*AREAS, "border")}
    lines = {key: [] for key in LINES}
    pens = {key: ImageDraw.Draw(layer) for key, layer in layers.items()}
    factory = osmium.geom.WKBFactory()
    objects = osmium.FileProcessor(source).with_locations("sparse_mem_array")
    objects.with_areas(osmium.filter.KeyFilter("landuse", "natural", "waterway", "ISO3166-2"))
    objects.with_filter(osmium.filter.KeyFilter("landuse", "natural", "waterway", "ISO3166-2",
                                              "highway", "railway"))
    for entry in objects:
        if entry.is_way():
            kind = _line(entry.tags)
            if kind not in LINES or len(entry.nodes) < 2:
                continue
            if not all(n.location.valid() for n in entry.nodes):
                continue
            xy = np.array([(n.lon, n.lat) for n in entry.nodes])
            lines[kind].append(_pixels(xy))
        elif entry.is_area():
            kind = "border" if entry.tags.get("ISO3166-2") == "DE-TH" else area_kind(entry.tags)
            if kind != "border" and kind not in AREAS:
                continue
            shape = geo.from_wkb(factory.create_multipolygon(entry))
            for polygon in parts(shape):
                _polygon(pens[kind], polygon)
    return layers, lines


def atlas(source):
    size = tuple(2*m for m in PIXELS)
    layers, lines = _layers(source, size)
    border = layers.pop("border")
    if not border.getbbox():
        raise ValueError("Thüringer Landesgrenze fehlt in der Übersicht")
    image = Image.new("RGB", size, "#213c3d")
    for kind in AREAS:
        image.paste(COLORS[kind], mask=layers.pop(kind))
    draw = ImageDraw.Draw(image)
    for kind, (color, width) in LINES.items():
        for points in lines.pop(kind):
            draw.line(points.tolist(), color, width)
    # OSM ways can extend well outside the state. Keep the outline and any
    # exclaves visible without suggesting a driveable map in adjacent states.
    result = Image.new("RGB", size, "#11202b")
    result.paste(image, mask=border)
    return result.resize(PIXELS, Image.Resampling.BOX)


def build(source: Path, output: Path, date: str):
    output.mkdir(parents=True, exist_ok=True)
    atlas(source).save(output/"overview.png")
    routes = network(source, date, limits=LIMITS)
    (output/"thueringen.bus.gz").write_bytes(encode(routes))
