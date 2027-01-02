"""Approaches, slip roads and lane drops from local OSM geometry."""
import unittest

from tools.erfurt_widths import continuations, inherit_widths, lane_widths

try:
    import numpy as np
    from shapely import LineString
except ImportError:
    LineString = None
else:
    from tools.erfurt_turns import junction_profiles, lane_profiles, samples, smooth_widths, split_acceleration_lanes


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
    def test_divided_road_keeps_both_halves_at_the_nose(self):
        for reverse in (False, True):
            roads = [way(1, (-80, 0), (0, 0), 2, reverse),
                     way(2, (0, 0), (48, 10), 1, reverse),
                     way(3, (46, 0), (0, 0), 1, not reverse)]
            for road, _, _ in roads:
                road[0] = "trunk"
            roads[0][0][5:9] = [0, "A 1", 1, 1]
            result = {}
            junction_profiles(roads, result)
            for road, line, _ in roads[1:]:
                points, rows = samples(line, result[road[11]])
                if road[5] < 0:
                    points = points[::-1]
                    rows = -np.asarray(rows)[::-1, ::-1]
                end = 0 if road[11] == 2 else -1
                np.testing.assert_array_equal(rows[end], [-350, 0])
                np.testing.assert_array_equal(rows[-1-end], [-175, 175])
                self.assertEqual(points[1 if not end else -2, 1], 0)
                np.testing.assert_array_equal(np.diff(rows, axis=1), 350)

    def test_ordinary_forks_keep_their_geometry(self):
        for tip in [(45, -12), (45, 1), (12, 12)]:
            roads = [way(1, (-60, 0), (0, 0), 2), way(2, (0, 0), tip, 1),
                     way(3, (50, 0), (0, 0), 1)]
            for road, _, _ in roads:
                road[0] = "primary"
            roads[0][0][5:9] = [0, "A 1", 1, 1]
            result = {}
            junction_profiles(roads, result)
            self.assertFalse(result)

    def test_acceleration_lane_starts_at_link_even_inside_way(self):
        for split in (False, True):
            for reverse in (False, True):
                roads = [way(1, (-150, 0), (-48, 0), 2),
                         way(2, (-48, 0), (0, 0), 3, reverse, width=11.5),
                         way(3, (-125, 13), (0, 0), 1, not reverse, ramp=True)]
                lead, _, infer = roads[1]
                lead[12] = ["", "", "right_of:1"] if reverse else ["right_of:1", "", ""]
                if split:
                    roads.append(way(4, (0, 0), (120, 0), 3, arrows="none|none|merge_to_left", width=11.5))
                else:
                    line = LineString([(-48, 0), (0, 0), (3, 0), (12, 0)])
                    roads[1] = lead, line.reverse() if reverse else line, infer
                originals = split_acceleration_lanes(roads, {})
                narrow = roads[1][0]
                self.assertEqual(sum(narrow[7:10]), 2)
                self.assertEqual(originals.get(narrow[11], narrow[11]), 2)
                stats, rows = profiles(roads)
                self.assertEqual(stats["ramp_joins"], 1)
                np.testing.assert_array_equal(rows[4 if split else 2][0], [-733, -350, 0, 350])
                np.testing.assert_array_equal(rows[3][-1], [-733, -350])
                result = {}
                junction_profiles(roads, result)
                points, edges = samples(roads[2][1], result[3])
                # The ramp's inner boundary must stay off the through lanes.
                inner = np.asarray(edges)[:, -1 if reverse else 0] * (1 if reverse else -1)
                self.assertGreaterEqual(np.min(points[:, 1]-inner/100), 3.44)

    def test_ambiguous_or_crossing_ramps_keep_the_existing_lanes(self):
        for start in [(0, 50), (-100, -30), (-100, 30)]:
            roads = [way(1, (-150, 0), (-48, 0), 2), way(2, (-48, 0), (0, 0), 3),
                     way(3, start, (0, 0), 1, ramp=True), way(4, (0, 0), (120, 0), 3)]
            if start != (-100, 30):
                roads[1][0][12][0] = "right_of:1"
            before = list(roads)
            split_acceleration_lanes(roads, {})
            self.assertEqual(roads, before)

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
