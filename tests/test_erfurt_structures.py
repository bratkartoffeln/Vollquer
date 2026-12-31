"""Reproduce shared decks and misleading neighbours without downloading OSM."""
import unittest

try:
    from shapely import LineString, box
except ImportError:
    LineString = None
else:
    from tools.erfurt_structures import group_bridges


@unittest.skipIf(LineString is None, "Install the optional map importer dependencies")
class BridgeGroups(unittest.TestCase):
    def setUp(self):
        self.tags = {}
        self.roads = []
        self.rails = []
        self.water = [("water", box(8, -50, 20, 50))]
        self.deck = [(101, {"layer": "1"}, box(0, -10, 30, 10))]

    def add(self, i, kind, z, begin=0, end=30, **tags):
        tags = {"bridge": "yes", "layer": "1", **tags}
        self.tags[i] = tags
        line = LineString([(begin, z), (end, z)])
        if kind in ("tram", "rail"):
            tags["railway"] = kind
            self.rails.append((i, tags, line))
        else:
            tags["highway"] = kind
            width = 2 if kind in ("path", "footway", "cycleway") else 6
            row = [kind, width, "asphalt", True, False, 0, "", 1, 1, 0, [], i]
            self.roads.append((row, line, False))

    def groups(self):
        return group_bridges(self.roads, self.rails, self.tags, self.deck, self.water)

    def test_one_outline_with_both_directions_trams_and_paths(self):
        self.add(8, "cycleway", -9)
        self.add(7, "tertiary", -6, 30, 0)
        self.add(6, "tram", -5, 30, 0)
        self.add(5, "tram", -2)
        self.add(4, "tertiary", 3, 0, 14)
        self.add(3, "tertiary", 3, 14, 30)
        self.add(2, "footway", 9)
        self.add(1, "rail", 2)
        (deck,) = self.groups()
        self.assertEqual(deck.id, 101)
        self.assertEqual(deck.ways, [2, 3, 4, 5, 6, 7, 8])
        self.assertTrue(deck.shape.equals(self.deck[0][2]))

    def test_tram_and_path_with_slightly_short_outline(self):
        self.add(1, "path", 3, -0.3)
        self.add(2, "tram", 0)
        (deck,) = self.groups()
        self.assertTrue(deck.shape.is_valid)
        self.assertTrue(deck.shape.covers(self.roads[0][1]))

    def test_separate_outlines_override_proximity(self):
        self.deck = [(1, {}, box(0, -4, 30, 3)), (2, {}, box(0, 3.2, 30, 6))]
        self.add(1, "secondary", 0)
        self.add(2, "footway", 4)
        self.assertFalse(self.groups())

    def test_conflicting_reference_or_layer(self):
        self.add(1, "tertiary", 0)
        self.add(2, "path", 4, layer="2")
        self.assertFalse(self.groups())
        self.deck.clear()
        self.assertFalse(self.groups())
        self.tags[2]["layer"] = "1"
        self.tags[1]["bridge:ref"] = "5032 507/1"
        self.tags[2]["bridge:ref"] = "5032 507/2"
        self.assertFalse(self.groups())

    def test_split_motorway_within_one_coarse_outline(self):
        self.add(1, "motorway", 5)
        self.add(2, "motorway", -5, 30, 0)
        self.add(3, "cycleway", -9)
        self.assertFalse(self.groups())

    def test_only_same_level_members_of_outline(self):
        self.add(1, "tertiary", 0)
        self.add(2, "path", 4)
        self.add(3, "tertiary", -3, layer="2")
        self.add(4, "cycleway", 5, -12, 42)
        (deck,) = self.groups()
        self.assertEqual(deck.ways, [1, 2])

    def test_rail_only_stays_with_rail_renderer(self):
        self.add(1, "tram", -2)
        self.add(2, "tram", 2)
        self.add(3, "rail", 7)
        self.assertFalse(self.groups())

    def test_fallback_requires_shared_water_and_similar_alignment(self):
        self.deck.clear()
        self.add(14, "secondary", 0)
        self.add(3, "path", 4, 30, 0)
        (deck,) = self.groups()
        self.assertEqual((deck.id, deck.ways), (-3, [3, 14]))
        for _, line, _ in self.roads:
            self.assertTrue(deck.shape.buffer(0.01).covers(line))
        self.water = [("water", box(8, -2, 16, 2)), ("water", box(8, 3, 16, 5))]
        self.assertFalse(self.groups())
        self.water = [("water", box(8, -50, 20, 50))]
        self.roads[1] = (self.roads[1][0], LineString([(4, 12), (26, -12)]), False)
        self.assertFalse(self.groups())

    def test_fallback_never_joins_two_roads_through_one_path(self):
        self.deck.clear()
        self.add(1, "secondary", 0)
        self.add(2, "cycleway", 4)
        self.add(3, "secondary", 8)
        self.assertFalse(self.groups())
