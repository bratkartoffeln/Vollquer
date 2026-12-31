"""Reproduce width changes without downloading the OSM extract."""
import unittest

from tools.erfurt_widths import continuations, default_width, inherit_widths, lane_widths

try:
    import numpy as np
    from shapely import LineString
except ImportError:
    LineString = None
else:
    from tools.erfurt_turns import boundaries, lane_profiles, samples, smooth_widths


class WidthTags(unittest.TestCase):
    def test_width_in_metres_and_invalid_totals(self):
        for key in ("width", "width:carriageway", "est_width"):
            self.assertEqual(lane_widths({key: "6,50 m"}, (1, 1, 0), 0), (3.25, 3.25))
        for width in ("20", "3;4", "0", "unknown"):
            self.assertEqual(lane_widths({"width": width}, (1, 0, 0), 1), ())

    def test_per_lane_order_and_cycle_lane(self):
        tags = {"width:lanes:forward": "3.5|1.6|3.2", "bicycle:lanes": "no|designated|yes"}
        self.assertEqual(lane_widths(tags, (2, 0, 0), 1), (3.2, 3.5))
        tags = {"width:lanes:forward": "3", "width:lanes:backward": "3|4.5"}
        self.assertEqual(lane_widths(tags, (1, 2, 0), 0), (3, 3, 4.5))
        tags = {"width:lanes": "3|", "width": "6.5"}
        self.assertEqual(lane_widths(tags, (0, 2, 0), -1), (3, 3.5))
        self.assertEqual(lane_widths(tags, (2, 0, 0), 1), (3.5, 3))

    def test_standards(self):
        self.assertEqual(default_width("secondary", (1, 1, 0)), 6.4)
        self.assertEqual(default_width("motorway", (3, 0, 0)), 10.5)
        self.assertEqual(default_width("residential", (1, 1, 0)), 5.4)


def way(index, a, b, width=6.4, lanes=(1, 1, 0), turn="", bridge=False):
    record = ["secondary", width, "asphalt", bridge, False, 0, "Testweg",
              *lanes, [turn, "", ""], index, ["", "", ""]]
    return record, LineString([(a, 0), (b, 0)]), False


@unittest.skipIf(LineString is None, "Install the Erfurt map dependencies")
class WidthJoins(unittest.TestCase):
    def test_interpolate_without_branch_or_remote_feedback(self):
        branch = way(5, 0, 100)[0], LineString([(0, 0), (0, 100)]), False
        roads = [way(1, -50, 0, 5), way(2, 40, 0), way(3, 40, 350, 7),
                 way(4, 350, 580), branch, way(6, 580, 600)]
        links = continuations(roads)
        self.assertNotIn((5, 0), links)
        self.assertEqual(inherit_widths(roads, {1: (2.5, 2.5), 3: (3.5, 3.5)}, links), 2)
        self.assertEqual([r[1] for r, _, _ in roads], [5, 6, 7, 7, 6.4, 6.4])

    def test_short_section_does_not_make_a_bulge(self):
        roads = [way(1, -50, 0, 6), way(2, 0, 2, 10), way(3, 2, 80, 6)]
        profiles = {}
        smooth_widths(roads, profiles, continuations(roads))
        for record, line, _ in roads:
            _, edges = samples(line, profiles[record[11]])
            self.assertLessEqual(max(e[-1]-e[0] for e in edges), 620)
        self.assertAlmostEqual(boundaries(profiles[1], 50, 50)[0], -3.1)

    def test_reversed_way_and_bridge_anchor(self):
        roads = [way(1, -80, 0, 6), way(2, 80, 0, 7), way(3, 80, 120, 8, bridge=True)]
        profiles = lane_profiles(roads, {1: (2.5, 3.5)})
        smooth_widths(roads, profiles, continuations(roads))
        np.testing.assert_allclose(boundaries(profiles[1], 80, 80),
                                   -boundaries(profiles[2], 80, 80)[::-1])
        np.testing.assert_allclose(boundaries(profiles[2], 0, 80), [-4, 0, 4])
        self.assertNotIn(3, profiles)
        _, edges = samples(roads[1][1], profiles[2])
        self.assertLessEqual(np.abs(np.diff(edges, axis=0)).max(), 12)

    def test_narrow_shared_lane_preserves_outer_edges(self):
        roads = [way(1, -50, 0, 4, (0, 0, 1)), way(2, 0, 50)]
        profiles = {}
        smooth_widths(roads, profiles, continuations(roads))
        np.testing.assert_allclose(boundaries(profiles[1], 50, 50), [-2.6, 2.6])
        np.testing.assert_allclose(boundaries(profiles[2], 0, 50), [-2.6, 0, 2.6])

    def test_turn_matches_approach_and_bridge(self):
        roads = [way(1, -50, 0, 7), way(2, 0, 80, 9.6, (2, 1, 0), "through|right"),
                 way(3, 80, 110, 9.6, (2, 1, 0), bridge=True)]
        profiles = lane_profiles(roads, {1: (3, 4)})
        smooth_widths(roads, profiles, continuations(roads))
        np.testing.assert_allclose(boundaries(profiles[2], 0, 80), [-3.5, -3.5, -0.5, 3.5])
        np.testing.assert_allclose(boundaries(profiles[2], 80, 80), [-4.8, -1.6, 1.6, 4.8])

    def test_short_exit_keeps_the_deck_alignment(self):
        roads = [way(1, -32, 0, 12.8, (4, 0, 0), bridge=True), way(2, 0, 2.4, 12.8, (4, 0, 0))]
        for road, _, _ in roads:
            road[5] = 1
            road[12][0] = "right_of:1"
        profiles = lane_profiles(roads)
        smooth_widths(roads, profiles, continuations(roads))
        _, edges = samples(roads[1][1], profiles[2])
        self.assertEqual(edges, [[-640, -320, 0, 320, 640]]*2)

    def test_placement_follows_actual_divider(self):
        road = way(1, 0, 60, 10.5, (1, 2, 0))
        road[0][12][2] = "left_of:1"
        profile = lane_profiles([road], {1: (3, 3, 4.5)})[1]
        np.testing.assert_allclose(boundaries(profile, 0, 60), [-3, 0, 3, 7.5])
