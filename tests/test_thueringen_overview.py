"""Statewide bus routes and the overview share the same projection."""
import gzip
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

try:
    import numpy as np
    import osmium
    from PIL import Image
    import scipy
    from shapely import LineString
except ImportError:
    LineString = None
else:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
    try:
        import erfurt
        import erfurt_buses
        import thueringen_overview as overview
    finally:
        sys.path.pop(0)


@unittest.skipIf(LineString is None, "Install the World map dependencies")
class StateOverview(unittest.TestCase):
    def test_scale_and_priority(self):
        self.assertEqual(overview.PIXELS, (4200, 3400))
        self.assertEqual(overview.LIMITS, (-900000, -800000, 1200000, 900000))
        self.assertEqual(overview._line({"highway": "motorway_link"}), "motorway")
        self.assertEqual(overview._line({"railway": "tram", "highway": "tertiary"}), "tram")
        self.assertIsNone(overview._line({"highway": "motorway", "tunnel": "yes"}))

    def test_route_outside_erfurt(self):
        # A small rectangle in the statewide grid, well outside Erfurt.
        origin = (45000, -30000)
        sites = [(50, 50), (900, 50), (900, 900), (50, 900), (200, 500), (800, 500)]
        xml = ['<osm version="0.6">']
        for index, (x, z) in enumerate(sites, 1):
            lon = erfurt.CENTER+(origin[0]+x-1500)/erfurt.EAST_SCALE
            lat = erfurt.NORTH-(origin[1]+z)/erfurt.METRES
            xml.append(f'<node id="{index}" version="1" lat="{lat}" lon="{lon}">')
            if index >= 5:
                xml.append('<tag k="public_transport" v="stop_position"/>')
            xml.append('</node>')
        xml.append("""
            <way id="7" version="1"><nd ref="1"/><nd ref="2"/><nd ref="3"/>
            <nd ref="4"/><nd ref="1"/><tag k="ISO3166-2" v="DE-TH"/></way>
            <way id="8" version="1"><nd ref="5"/><nd ref="6"/>
            <tag k="highway" v="primary"/></way>
            <relation id="9" version="1"><member type="node" ref="5" role="stop"/>
            <member type="node" ref="6" role="stop"/><member type="way" ref="8" role=""/>
            <tag k="type" v="route"/><tag k="route" v="bus"/></relation>
            </osm>""")
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            source = folder/"test.osm"
            source.write_text("".join(xml))
            with patch.object(overview, "PIXELS", (20, 20)), patch.object(overview, "ORIGIN", origin):
                overview.build(source, folder, "test")
            with Image.open(folder/"overview.png") as atlas:
                self.assertEqual(atlas.size, (20, 20))
                self.assertNotEqual(atlas.getpixel((0, 0)), atlas.getpixel((5, 5)))
                self.assertGreater(atlas.getpixel((10, 10))[0], 150)
            data = json.loads(gzip.decompress((folder/"thueringen.bus.gz").read_bytes()))
            self.assertEqual(data["date"], "test")
            route, = data["routes"]
            self.assertFalse(route["partial"])
            self.assertEqual(route["lines"], [[452000, -295000, 458000, -295000]])
            self.assertEqual(route["stop_points"], [[0, 0], [0, 1]])
            with self.assertRaises(ValueError):
                erfurt_buses.network(source, "test")
