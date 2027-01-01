"""Verify the tile producer against complete and partial OSM extracts."""
from collections import Counter
import gzip
import json
from pathlib import Path
import sys
import tempfile
import unittest

try:
    import numpy as np
    import osmium
    from PIL import Image
    import scipy
    from shapely import LineString, box
except ImportError:
    LineString = None
else:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
    try:
        import erfurt
        from erfurt_grades import Grades
        from erfurt_houses import bridge_houses, spans_water, support_houses
        from erfurt_live import FULL, inside, read_window
    finally:
        sys.path.pop(0)


@unittest.skipIf(LineString is None, "Install the Erfurt map dependencies")
class OnDemand(unittest.TestCase):
    def test_crossfall(self):
        for raw, expected in (("-2,5%", -0.025), ("3°", 0.05240778), ("0%", 0)):
            self.assertAlmostEqual(erfurt.crossfall({"incline:across": raw}), expected)
        for raw in ("up", "98%", "5°", "NaN%", "3"):
            self.assertIsNone(erfurt.crossfall({"incline:across": raw}))
        self.assertIsNone(erfurt.crossfall({"incline": "7%"}))

    def test_distant_width_transition_does_not_change_this_tile(self):
        road = ["track", 4, "asphalt", False, False, 0, "", 0, 0, 1, ["", "", ""], 101]
        line = LineString([(0, 50), (330, 50), (680, 130), (1500, 130)])
        def tiles(profiles):
            cells = [[[], [], [], []] for _ in range(erfurt.COLS*erfurt.ROWS)]
            erfurt.distribute(cells, Counter(), [], [(road, line, False)], profiles, Grades((0, 0)))
            return [cells[erfurt.owner(x, 100)[0]][0] for x in (100, 1450)]

        plain, tail = tiles({})
        local, changing = tiles({101: (np.array([-3, 3]), np.array([-2, 2]), -25)})
        self.assertEqual(plain, local)
        self.assertNotEqual(tail, changing)

    def test_house_over_stream_but_not_on_bank(self):
        stream = box(-0.5, -50, 0.5, 50)
        self.assertTrue(spans_water(box(-12, -5, 8, 5), stream))
        self.assertFalse(spans_water(box(0.1, -5, 10, 5), stream))
        self.assertTrue(spans_water(box(-4, -4, 4, 4), box(-20, -20, 20, 20)))

    def test_mapped_and_inferred_house_decks(self):
        land = [("water", box(-1, -50, 1, 50))]
        outline = [(53, {}, box(-10, -5, 10, 5))]
        way = (["pedestrian", 4, "", True, False, 0, "Bridge", 0, 0, 0, [], 74],
               LineString([(-10, 0), (10, 0)]), False)
        buildings = [(0, 0, 0, box(-4, z, 4, z+3), ["house", 6, "", "", []], z)
                     for z in (1, 10)]
        structures = []
        houses = bridge_houses(buildings, [way], land, outline, structures)
        self.assertEqual([s.ways for s in structures], [[74]])
        self.assertEqual([h[-1] for h in houses], [53, None])
        decks = [[[53, [74], [0, 125, 193000], [], []]]]
        counts = Counter()
        support_houses(houses, decks, np.full((33, 33), 190.0), Grades((-250, -250)),
                       lambda *_: [(0, 0, 0)], counts)
        self.assertEqual(counts, {"house_slabs": 1, "bridge_houses": 2})
        self.assertEqual(buildings[0][4][5]["deck"], 3.0)
        self.assertEqual(buildings[1][4][5]["deck"], 0.9)
        self.assertTrue(decks[0][1][3])

    def test_raw_xml_to_repeatable_border_tiles_without_buildings(self):
        nodes = []
        for i, x in enumerate((-80, 0, 80), 1):
            lon = erfurt.CENTER+(x-1500)/erfurt.EAST_SCALE
            lat = erfurt.NORTH-25/erfurt.METRES
            nodes.append(f'<node id="{i}" version="1" lat="{lat}" lon="{lon}"/>')
        xml = '<osm version="0.6">' + ''.join(nodes) + """
            <way id="101" version="1"><nd ref="1"/><nd ref="2"/>
            <tag k="highway" v="primary"/><tag k="width" v="6.8"/><tag k="incline:across" v="+3%"/></way>
            <way id="102" version="1"><nd ref="2"/><nd ref="3"/><tag k="incline" v="7%"/>
            <tag k="highway" v="primary"/></way>
            <way id="103" version="1"><nd ref="1"/><nd ref="2"/><nd ref="3"/>
            <tag k="railway" v="tram"/><tag k="gauge" v="unknown"/>
            <tag k="layer" v="unspecified"/></way>
            <way id="104" version="1"><nd ref="1"/><nd ref="9"/><nd ref="3"/>
            <tag k="highway" v="secondary"/></way>
            <way id="105" version="1"><nd ref="8"/><nd ref="9"/>
            <tag k="highway" v="primary"/></way></osm>"""
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder)/"new.osm"
            path.write_text(xml)
            features = read_window(path, FULL)
        graph = erfurt.prepare(features, np.full((33, 33), 170.0))
        for x in (2, -2):
            self.assertFalse(inside((-1, 0, 2, 1), x, 0))
        for x in (-1, 0):
            self.assertTrue(inside((-1, 0, 2, 1), x, 0))
            i = erfurt.owner(250*x, 0)[0]
            data = erfurt.cell_bytes(graph, i)
            self.assertEqual(erfurt.cell_bytes(graph, i), data)
            groups = json.loads(gzip.decompress(data))
            self.assertEqual(len(groups), 9)
            self.assertEqual({row[13]: row[1] for row in groups[0]}, {101: 6.8, 102: 6.8})
            self.assertEqual({row[13]: row[16:] for row in groups[0]}, {101: [[], 0.03], 102: []})
            self.assertTrue(groups[4])
            self.assertEqual(groups[6][0][:6], [103, "tram", 1000, False, False, 0])
