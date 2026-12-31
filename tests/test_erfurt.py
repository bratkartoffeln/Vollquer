"""Synthetic OSM approaches, independent of the date of the Erfurt extract."""
import unittest

from tools.erfurt_lanes import lanes, one_way, turns

try:
    import numpy
    from shapely import LineString
except ImportError:
    LineString = None
else:
    from tools.erfurt_turns import lane_profiles, samples


class Directions(unittest.TestCase):
    def test_driver_order_on_reversed_one_way(self):
        tags = {"oneway": "-1", "lanes": "2", "turn:lanes": "left|through;right"}
        direction = one_way(tags)
        self.assertEqual(direction, -1)
        self.assertEqual(lanes(tags, "primary", direction, 6.4), (0, 2, 0))
        self.assertEqual(turns(tags, direction), ["", "left|through;right", ""])

    def test_country_road_and_shared_centre(self):
        tags = {"lanes": "3", "lanes:backward": "1"}
        self.assertEqual(lanes(tags, "secondary", 0, 9.6), (2, 1, 0))
        tags["lanes:both_ways"] = "1"
        self.assertEqual(lanes(tags, "secondary", 0, 9.6), (1, 1, 1))

    def test_cycle_lane_does_not_move_motor_arrows(self):
        tags = {"lanes": "2", "turn:lanes": "through|through|right",
                "bicycle:lanes": "no|designated|no"}
        self.assertEqual(turns(tags, 1)[0], "through|right")


@unittest.skipIf(LineString is None, "Install the optional map importer dependencies")
class Pockets(unittest.TestCase):
    def way(self, begin, end, arrows="", placement=""):
        count = arrows.count("|")+1
        sign = 1 if begin < end else -1
        forward, backward = (count, 0) if sign > 0 else (0, count)
        commands = turns({"turn:lanes": arrows}, sign)
        attrs = ["primary", count*3.2, "asphalt", False, False, sign, "Ring",
                 forward, backward, 0, commands, begin, [placement, "", ""]]
        return attrs, LineString([(begin, 0), (end, 0)]), False

    def test_continue_right_pocket_across_reversed_way(self):
        start = self.way(-50, 0)
        opening = self.way(0, 60, "through|right", "middle_of:1")
        tail = self.way(100, 60, "through|right")
        profiles = lane_profiles([tail, opening, start])
        _, edges = samples(opening[1], profiles[0])
        self.assertEqual(edges[0], [-160, -160, 160])
        self.assertEqual(edges[-1], [-480, -160, 160])
        self.assertTrue(all(row[1:] == [-160, 160] for row in edges))
        _, rest = samples(tail[1], profiles[100])
        self.assertEqual(rest, [[-160, 160, 480]]*2)

    def test_combined_arrow_does_not_create_pocket(self):
        roads = [self.way(-50, 0), self.way(0, 60, "through|through;right")]
        self.assertFalse(lane_profiles(roads))

    def test_two_independent_turns(self):
        way = self.way(0, 80, "left|through|right")
        profiles = lane_profiles([self.way(-50, 0), way])
        _, edges = samples(way[1], profiles[0])
        self.assertEqual(edges[0], [-160, -160, 160, 160])
        self.assertEqual(edges[-1], [-480, -160, 160, 480])
