"""Approaches, slip roads and lane drops from local OSM geometry."""
import unittest

from tools.erfurt_widths import continuations, inherit_widths, lane_widths

try:
    import numpy as np
    from shapely import LineString
except ImportError:
    LineString = None
else:
    from tools.erfurt_turns import junction_profiles, lane_profiles, samples, smooth_widths


def way(index, a, b, count, reverse=False, ramp=False, arrows="", width=None):
    kind = "motorway_link" if ramp else "motorway"
    commands = ["", arrows, ""] if reverse else [arrows, "", ""]
    road = [kind, width or count*3.5, "asphalt", False, False, -1 if reverse else 1,
            "" if ramp else "A 1", 0 if reverse else count, count if reverse else 0,
            0, commands, index, ["", "", ""]]
    return road, LineString([b, a] if reverse else [a, b]), False


def profiles(roads):
    result = lane_profiles(roads)
    smooth_widths(roads, result, continuations(roads))
    stats = junction_profiles(roads, result)
    rows = {}
    for road, line, _ in roads:
        if road[11] in result:
            _, edges = samples(line, result[road[11]])
            rows[road[11]] = -np.array(edges)[::-1, ::-1] if road[5] < 0 else np.array(edges)
    return stats, rows


@unittest.skipIf(LineString is None, "Install the Erfurt map dependencies")
class Junctions(unittest.TestCase):
    def test_ramp_tangent_follows_the_outer_lane(self):
        for reverse in (False, True):
            roads = [way(1, (-80, 0), (0, 0), 2), way(2, (0, 0), (180, 0), 3),
                     way(3, (-80, 32), (0, 0), 1, reverse, ramp=True)]
            result = {}
            junction_profiles(roads, result)
            ramp, _ = samples(roads[2][1], result[3])
            if reverse:
                ramp = ramp[::-1]
            np.testing.assert_array_equal(ramp[0], [-80, 32])
            np.testing.assert_array_equal(ramp[-1], [0, 0])
            self.assertEqual(ramp[-2, 1], 0)
            self.assertTrue(np.all(np.diff(ramp[:, 0]) > 0))
            self.assertTrue(np.all(np.diff(ramp[:, 1]) <= 0))

    def test_acceleration_lane_only_closes_after_entry(self):
        for reverse in (False, True):
            roads = [way(1, (-80, 0), (0, 0), 2, not reverse),
                     way(2, (0, 0), (180, 0), 3, reverse, arrows="none|none|merge_to_left"),
                     way(3, (180, 0), (280, 0), 2, reverse),
                     way(4, (-80, 25), (0, 0), 1, not reverse, ramp=True)]
            stats, edges = profiles(roads[::-1])
            self.assertEqual((stats["ramp_joins"], stats["lane_drops"]), (1, 1))
            np.testing.assert_array_equal(edges[2][0], [-700, -350, 0, 350])
            np.testing.assert_array_equal(edges[2][0, :2], edges[4][-1])
            np.testing.assert_array_equal(edges[2][-1], [-350, -350, 0, 350])
            self.assertTrue(np.all(edges[2][:, 1:] == [-350, 0, 350]))

    def test_exit_on_either_side_without_arrows(self):
        for lateral in (-25, 25):
            roads = [way(1, (-80, 0), (0, 0), 2), way(2, (0, 0), (140, 0), 3, True),
                     way(3, (140, 0), (250, 0), 2), way(4, (140, 0), (220, lateral), 1, True, True)]
            stats, edges = profiles(roads)
            self.assertEqual((stats["lane_gains"], stats["ramp_joins"]), (1, 1))
            slot = 2 if lateral < 0 else 0
            width = edges[2][:, slot+1]-edges[2][:, slot]
            self.assertEqual((width[0], width[-1]), (0, 350))
            self.assertTrue(np.all(np.diff(width) >= 0))
            np.testing.assert_array_equal(edges[2][-1, slot:slot+2], edges[4][0])

    def test_incompatible_link_does_not_consume_a_lane(self):
        for end in [(0, 100), (100, 25)]:
            roads = [way(1, (-80, 0), (0, 0), 3), way(2, (0, 0), (120, 0), 2),
                     way(3, end, (0, 0), 1, ramp=True)]
            self.assertEqual(profiles(roads)[0]["ramp_joins"], 0)

    def test_both_outer_lanes_merge(self):
        roads = [way(1, (-100, 0), (0, 0), 4, arrows="merge_to_right|none|none|merge_to_left"),
                 way(2, (0, 0), (100, 0), 2)]
        np.testing.assert_array_equal(profiles(roads)[1][1][-1], [-350, -350, 0, 350, 350])

    def test_local_minimum_and_motorway_shoulders(self):
        self.assertFalse(lane_widths({"highway": "motorway", "width": "11.5"}, (2, 0, 0), 1))
        for middle, expected in [(7.4, 7), (5, 6.5)]:
            roads = [way(1, (-80, 0), (0, 0), 2), way(2, (0, 0), (30, 0), 2, width=middle),
                     way(3, (30, 0), (120, 0), 2)]
            measured = {r[11]: (r[1]/2,)*2 for r, _, _ in roads}
            inherit_widths(roads, measured, continuations(roads))
            self.assertEqual([r[1] for r, _, _ in roads], [7, expected, 7])
