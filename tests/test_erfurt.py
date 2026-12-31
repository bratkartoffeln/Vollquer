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

    def street(self, ident, points, arrows="", reverse=False):
        count = arrows.count("|")+1
        forward, backward = (1, count) if reverse else (count, 1)
        commands = ["", arrows, ""] if reverse else [arrows, "", ""]
        attrs = ["tertiary", (count+1)*3.2, "asphalt", False, False, 0, "Ring",
                 forward, backward, 0, commands, ident, ["", "", ""]]
        return attrs, LineString(points[::-1] if reverse else points), False

    def test_right_split_follows_curved_divider_in_both_directions(self):
        for reverse in (False, True):
            for arrows in ("left|right", "through|right"):
                with self.subTest(reverse=reverse, arrows=arrows):
                    start = self.street(1, [(-45, -1.5), (0, 0)], reverse=not reverse)
                    opening = self.street(2, [(0, 0), (17, 1), (60, 4)], arrows, reverse)
                    tail = self.street(3, [(60, 4), (70, 5)], arrows, not reverse)
                    profiles = lane_profiles([tail, opening, start])
                    _, rows = samples(opening[1], profiles[2])
                    if reverse:
                        rows = (-numpy.array(rows)[::-1, ::-1]).tolist()
                    self.assertTrue(all(row[1:] == [-320, 0, 320] for row in rows))
                    widths = [row[1]-row[0] for row in rows]
                    self.assertEqual((widths[0], widths[-1]), (0, 320))
                    self.assertTrue(all(0 <= b-a <= 50 for a, b in zip(widths, widths[1:])))
                    _, rest = samples(tail[1], profiles[3])
                    expected = rows[-1] if reverse else [-v for v in rows[-1][::-1]]
                    self.assertEqual(rest, [expected]*2)

    def test_two_stage_widening_preserves_preceding_offset(self):
        start = self.street(1, [(-50, 0), (0, 0)])
        split = self.street(4, [(80, 0), (150, 0)], "left|through|right")
        for first, pocket in (("left|through;right", 0), ("through|right", 2)):
            opening = self.street(2, [(0, 0), (65, 0)], first)
            tail = self.street(3, [(65, 0), (80, 0)], first, True)
            profiles = lane_profiles([split, tail, opening, start])
            _, previous = samples(opening[1], profiles[2])
            _, rows = samples(split[1], profiles[4])
            entry = previous[-1].copy()
            entry.insert(pocket, entry[pocket])
            self.assertEqual(rows[0], entry)
            self.assertEqual(rows[-1], [-640, -320, 0, 320, 640])

    def test_ambiguous_split_respects_explicit_placement(self):
        start = self.way(-50, 0)
        opening = self.way(0, 60, "left|right", "middle_of:2")
        profile = lane_profiles([opening, start])[0]
        _, rows = samples(opening[1], profile)
        self.assertEqual(rows[0], [-160, 160, 160])
        self.assertEqual(rows[-1], [-160, 160, 480])

    def test_reject_incompatible_lane_changes(self):
        start = self.street(1, [(-50, 0), (0, 0)])
        opening = self.street(2, [(0, 0), (60, 0)], "left|right")
        # A shared lane replaces the opposing lane at the same time.
        opening[0][8:10] = [0, 1]
        self.assertFalse(lane_profiles([start, opening]))
        for commands in ("through|merge_to_right", "merge_to_left|through", "through|through;right"):
            self.assertFalse(lane_profiles([start, self.street(2, [(0, 0), (60, 0)], commands)]))
