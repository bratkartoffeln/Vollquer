"""Successive lane additions on divided urban roads."""
import unittest

try:
    import numpy as np
    from shapely import LineString, box
except ImportError:
    LineString = None
else:
    from tools.erfurt_turns import fit_approaches, junction_profiles, lane_profiles, ribbon, samples


def approach(reverse=False):
    # A two-lane road picks up a bus lane, then right and left turn lanes.
    # The first short piece does not state where the OSM line runs.
    data = [(2, 0, 40, "", ""),
            (3, 40, 51, "", "left;through|through;right|none"),
            (4, 51, 64, "right_of:1", "left;through|through|right|none"),
            (5, 64, 86, "right_of:2", "left|through|through|right|none"),
            (5, 86, 112, "right_of:2", "left|through|through|right|none")]
    roads = []
    for i, (n, x, end, placed, turns) in enumerate(data):
        road = ["tertiary", n*3.2, "asphalt", False, False, -1 if reverse else 1, "Ring",
                0 if reverse else n, n if reverse else 0, 0,
                ["", turns, ""] if reverse else [turns, "", ""], i, [placed, "", ""]]
        line = LineString([(x, 0), (end, 0)])
        roads.append((road, line.reverse() if reverse else line, False))
    return roads


@unittest.skipIf(LineString is None, "Install the Erfurt map dependencies")
class Approaches(unittest.TestCase):
    def test_right_left_and_building_clearance(self):
        for reverse in (False, True):
            roads = approach(reverse)
            profiles = lane_profiles(roads)
            junction_profiles(roads, profiles)
            wall = box(55, 9.75, 110, 30)
            buildings = [(0, 0, 0, wall, ["parking"], 4)]
            self.assertEqual(fit_approaches(roads[::-1], profiles, buildings), 1)
            previous = np.array([-320, 0, 320])
            for road, line, _ in roads[1:]:
                coords, edges = samples(line, profiles[road[11]])
                self.assertGreaterEqual(ribbon(LineString(coords), edges).distance(wall), 1.49)
                rows = np.array(edges)
                if reverse:
                    rows = -rows[::-1, ::-1]
                # All existing boundaries match across way splits. A new lane
                # starts on the preceding edge, even if it is still widening.
                np.testing.assert_array_equal(np.unique(rows[0]), np.unique(previous))
                self.assertTrue(np.all(np.diff(rows, axis=1) >= 0))
                self.assertTrue(np.all(np.any(rows == 0, axis=1)))
                self.assertTrue(np.all(np.diff(rows[:, 0]) <= 0))
                self.assertTrue(np.all(np.diff(rows[:, -1]) >= 0))
                previous = rows[-1]
            np.testing.assert_array_equal(previous, [-825, -550, -275, 0, 320, 640])

    def test_reject_inconsistent_placement_and_ambiguous_forks(self):
        for mode in ("conflict", "fork", "bridge"):
            roads = approach()
            if mode == "conflict":
                roads[3][0][12][0] = "right_of:4"
            elif mode == "fork":
                roads.append((roads[2][0].copy(), LineString([(51, 0), (65, 5)]), False))
            else:
                roads[2][0][3] = True
            profiles = lane_profiles(roads)
            self.assertEqual(fit_approaches(roads, profiles, []), 0)
