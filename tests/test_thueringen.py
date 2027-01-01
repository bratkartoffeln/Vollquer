"""State borders, cross-region terrain and valid road islands."""
import gzip
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch

try:
    import numpy as np
    import osmium
    import scipy
    from PIL import Image
    import shapely as geo
except ImportError:
    np = None
else:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
    try:
        import thueringen as state
        import thueringen_heights as dem
        from erfurt_roads import rings
        from world_tunnels import chains
    finally:
        sys.path.pop(0)


@unittest.skipIf(np is None, "Install the OSM map tools")
class StatePack(unittest.TestCase):
    def test_tunnel_chain_keeps_oneway_direction_and_rejects_forks(self):
        road = ["motorway", 11.5, "asphalt", False, True, 1, "A 4", 3, 0, 0]
        ways = {1: (road, [(600, 0), (1200, 0)]), 2: (road, [(0, 0), (600, 0)])}
        [(members, _, line)] = chains(ways)
        self.assertEqual(set(members), {1, 2})
        self.assertEqual(list(line.coords), [(0, 0), (60, 0), (120, 0)])
        ways[3] = (road, [(600, 0), (1000, 400)])
        self.assertEqual(list(chains(ways)), [])
        del ways[3]
        ways[2] = (road, [(600, 0), (0, 0)])
        self.assertEqual(list(chains(ways)), [])

    def test_mask_keeps_small_exclave_and_omits_foreign_interior(self):
        main = geo.box(-5000, -5000, 5000, 5000).difference(geo.box(-1000, -1000, 1000, 1000))
        remote = geo.box(-50040, 0, -50020, 30)
        cells = {(x+u, z+v) for x, z, mask in state.regions(main.union(remote))
                 for v, u in zip(*np.where(mask))}
        self.assertIn((-201, 0), cells)
        self.assertIn((0, -20), cells)
        self.assertNotIn((0, 0), cells)
        self.assertNotIn((-100, 0), cells)

    def test_height_blend_matches_city_and_countryside(self):
        heights = np.full((1, 5), 300.)
        x = dem.city.ORIGIN[0]+np.array([-250, 0, 250, 500, 750])
        z = np.array([dem.city.ORIGIN[1]+750])
        dem._blend(heights, x, z, np.full((120, 120), 10000))
        np.testing.assert_array_equal(heights[0], [300, 300, 250, 200, 200])

    def test_unsigned_mountain_and_shared_abutment(self):
        profiles = {(-40, -40): np.array([[-40*64, -123, 241]], dtype="<i4")}
        mountain = np.full((2, 2), 98000)
        with patch.object(state, "terrain", return_value=mountain):
            a, b = [gzip.decompress(state.height_patch(x, -40, None, profiles)) for x in (-120, -40)]
        self.assertEqual(a, b)
        self.assertEqual(struct.unpack_from("<H", a)[0], 49000)
        self.assertEqual(struct.unpack_from("<iii", a, 8), (-40*64, -123, 241))

    def test_ramp_follows_surface_across_tile_edge_and_fades_away_from_road(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            rows = np.array([[x, 1, 2000] for x in (1, 6, 10)], dtype="<i4")
            rows.tofile(folder/"-40_-40.rise")
            face = [1, [24500, 0, 25000, 0, 25000, 1200, 24500, 1200]]
            def read_cell(_, x, z):
                return [[], [], [], [], [face]] if (x, z)==(-1, 0) else None
            with patch.object(state, "cell", read_cell):
                kept = state.supported_grades(folder, [(-40, -40, None)])[-40, -40]
            self.assertEqual(kept[:, 0].tolist(), [1, 6])
            self.assertEqual(kept[0, 2], 2000)
            self.assertTrue(0 < kept[1, 2] < 2000)

    def test_small_traffic_island_survives_centimetre_precision(self):
        shape = geo.set_precision(geo.box(0, 0, 10, 10).difference(geo.box(1, 1, 1.01, 7)), 0.01)
        faces = [geo.Polygon(ring) for ring in rings(shape)]
        self.assertAlmostEqual(sum(f.area for f in faces), shape.area, places=6)
        self.assertFalse(any(f.contains(geo.Point(1.005, 2)) for f in faces))

    def test_index_for_negative_coordinates_and_unavailable_cell(self):
        with tempfile.TemporaryDirectory() as work:
            folder = Path(work)
            payload = state.city.encode([["Straße"]])
            start = (state.SIZE**2+1)*4
            offsets = [start]+[start+len(payload)]*(state.SIZE**2)
            (folder/"-120_-40.cells").write_bytes(np.array(offsets,dtype="<u4").tobytes()+payload)
            self.assertEqual(state.cell(folder, -120, -40), [["Straße"]])
            self.assertIsNone(state.cell(folder, -119, -40))
            self.assertIsNone(state.cell(folder, -121, -40))
