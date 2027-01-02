"""Shared divided bridges independent of the installed state archive."""
from collections import defaultdict
from pathlib import Path
import sys
import unittest

try:
    import numpy as np
    from shapely import LineString
    import scipy
    import PIL
except ImportError:
    LineString = None
else:
    sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'tools'))
    try:
        from world_viaducts import distribute, pairs, slab
    finally:
        sys.path.pop(0)


@unittest.skipIf(LineString is None, "Install the optional map importer dependencies")
class Viaduct(unittest.TestCase):
    def setUp(self):
        # A spurious 10 m valley at the internal node must not bend the plate.
        self.roads = {
            1: ('motorway', 'A', LineString([(100, 6), (250, 6)]), 7, [20000, 19000], 2),
            2: ('motorway', 'A', LineString([(250, 6), (400, 6)]), 11.5, [19000, 20300], 3),
            3: ('motorway', 'A', LineString([(400, -6), (100, -6)]), 7, [20300, 20000], 2),
            4: ('motorway_link', '', LineString([(180, 39), (225, 12), (250, 6)]), 3.2, [20100, 19000], 1),
        }

    def test_grade_and_outer_edges(self):
        pair, = pairs(self.roads)
        ids, xyz, faces, rim, piers, banks, lines = slab(self.roads, *pair)
        self.assertEqual(set(ids), set(self.roads))
        self.assertEqual(len(banks), 3)
        self.assertTrue(any(row[-1] for row in piers))
        self.assertTrue(any(dashed for dashed, _ in lines))
        center = xyz[(np.abs(xyz[:, 1]) < 800) & (xyz[:, 0] >= 10000) & (xyz[:, 0] <= 40000)]
        self.assertGreater(len(center), 100)
        np.testing.assert_allclose(center[:, 2], 200000+(center[:, 0]-10000)/10, atol=1)
        rails = xyz[rim[rim[:, 2] == 1, :2]]
        self.assertTrue((np.abs(rails[:, :, 1]) > 800).all())

    def test_tile_seam_matches_exactly(self):
        tiles = defaultdict(list)
        distribute(tiles, *slab(self.roads, *next(pairs(self.roads))))
        def vertices(x):
            points = np.reshape(tiles[x, 0][0][2], (-1, 3))+[25000*x, 0, 0]
            return points[np.abs(points[:, 0]-25000)<1000]
        self.assertTrue(len(vertices(0)))
        np.testing.assert_array_equal(vertices(0), vertices(1))

    def test_independent_structures(self):
        for other in ([(400, -36), (100, -36)], [(100, -6), (400, -6)], [(250, -90), (250, 90)]):
            self.roads[3] = ('motorway', 'A', LineString(other), 7, [20300, 20000], 2)
            self.assertFalse(list(pairs(self.roads)))

    def test_incompatible_heights(self):
        self.roads[3][4][:] = [23000, 22000]
        self.assertIsNone(slab(self.roads, *next(pairs(self.roads))))
