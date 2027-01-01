"""Approaches, low roads and split spans on a level synthetic DTM."""
from collections import Counter
import unittest

try:
    import numpy as np
    import scipy
    from PIL import Image
    from shapely import LineString, Point, box
except ImportError:
    LineString = None
else:
    from tools.erfurt_grades import Grades, bridge_grades


def way(index, a, b, bridge=False):
    return (["secondary", 6.4, "asphalt", bridge, False, 0, "Testweg", 1, 1, 0,
             ["", "", ""], index], LineString([a, b]), False)


@unittest.skipIf(LineString is None, "Install the optional map importer dependencies")
class BridgeGrades(unittest.TestCase):
    def setUp(self):
        self.road = way(1, (-20, 0), (20, 0), True)
        self.lower = way(2, (0, -50), (0, 50))

    def bake(self, roads, tags=None, rails=(), land=(), origin=(-250, -250)):
        return bridge_grades(roads, rails, land, tags or {}, [], np.full((33, 33), 170.0),
                             Counter(), origin=origin)

    def test_signed_clearance_and_approaches(self):
        tags = {1: {"maxheight": "2"}, 2: {"maxheight:physical": "4.5", "maxheight": "4.2"}}
        grades = self.bake([self.road, self.lower], tags)
        self.assertEqual(grades.levels[1], [17505, 17505])
        for side in (-1, 1):
            x = np.arange(20, 165, 0.5)*side
            heights = grades.sample(np.column_stack((x, np.zeros_like(x))))
            self.assertLess(abs(heights[0]-5.05), 0.04)
            self.assertGreater(heights[100], 1)
            self.assertLessEqual(np.abs(np.diff(heights)).max()/0.5, 0.06)
            self.assertEqual(heights[-1], 0)
        self.assertEqual(grades.sample(np.array([[0, 0]]))[0], 0)
        self.assertEqual(grades.grid, self.bake([self.lower, self.road], tags, origin=(-225, -125)).grid)

    def test_rail_water_and_no_crossing(self):
        rail = (3, {"railway": "rail", "electrified": "yes"}, self.lower[1])
        self.assertEqual(self.bake([self.road], rails=[rail]).levels[1], [17705, 17705])
        water = [("water", box(-5, -50, 5, 50))]
        self.assertEqual(self.bake([self.road], land=water).levels[1], [17130, 17130])
        self.assertEqual(self.bake([self.road]).grid, [])

    def test_way_split_carries_the_grade_onto_the_far_bank(self):
        tail = way(4, (45, 0), (20, 0), True)
        grades = self.bake([self.road, tail, self.lower])
        self.assertEqual(grades.levels[1][1], grades.levels[4][1])
        self.assertLessEqual(abs(grades.levels[4][1]-grades.levels[4][0]), 138)
        self.assertGreater(grades.sample(np.array([[65, 0]]))[0], 2)

    def test_existing_tunnels_do_not_raise_the_deck(self):
        self.lower[0][4] = True
        rail = (3, {"railway": "rail", "tunnel": "yes"}, self.lower[1])
        grades = self.bake([self.road, self.lower], rails=[rail])
        self.assertEqual(grades.levels[1], [17000, 17000])
        self.assertEqual(grades.grid, [])

    def test_short_underpass_keeps_its_lower_road(self):
        # The crossing lies in the middle of a terrain cell, so each
        # surrounding vertex contributes to the actual tyre height.
        upper = way(1, (-4, 1.9), (8, 1.9), True)
        lower = way(2, (1.95, -50), (1.95, 50))
        grades = self.bake([upper, lower], {2: {"maxheight": "4"}})
        self.assertEqual(grades.levels[1], [17455, 17455])
        self.assertEqual(grades.sample(np.array([[1.95, 1.9]]))[0], 0)
        self.assertGreater(grades.sample(np.array([[23, 1.9]]))[0], 3)

    def test_shared_deck_keeps_terrain_vertices_supporting_the_approach(self):
        grades = Grades((0, 0))
        line = LineString([(-12, 0), (12, 0)])
        grades.levels[1] = [17500, 17500]
        grades.shared_crossings.append((1, line, Point(9, 0), 175))
        grades._rise.update({(2, 0): 150, (3, 0): 150})
        grades.clear_passages()
        self.assertEqual(grades.grid, [3, 0, 150])
