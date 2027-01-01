import unittest

from tools.erfurt_buildings import building_kind, building_record


def record(tags, area=80):
    return building_record(tags, building_kind(tags), area, [0, 0, 12, 0, 0, 6])


class BuildingTags(unittest.TestCase):
    def test_shelter_takes_precedence_over_generic_building(self):
        for kind in ("yes", "roof", "shelter", "transportation", None):
            tags = {"building": kind, "amenity": "shelter", "shelter_type": "public_transport",
                    "building:levels": "3", "height": "12"}
            self.assertEqual(record(tags, 8)[:3], ["shelter", 2.6, "flat"])
            self.assertEqual(record(tags, 8)[5]["levels"], 1)

    def test_platform_is_not_a_shelter_footprint(self):
        tags = {"public_transport": "platform", "shelter": "yes"}
        self.assertIsNone(building_kind(tags))
        tags["building"] = "roof"
        self.assertEqual(record(tags)[:3], ["platform_canopy", 3.5, "flat"])
        tags = {"building": "train_station", "building:levels": "3", "shelter": "yes"}
        self.assertEqual(record(tags)[:2], ["train_station", 9.6])

    def test_small_footprint_keeps_measured_height(self):
        self.assertEqual(record({"building": "yes"}, 12)[1], 3.0)
        self.assertEqual(record({"building": "yes", "height": "6,5 m"}, 12)[1], 6.5)

    def test_explicit_total_height_includes_roof(self):
        tags = {"building": "yes", "building:levels": "3", "roof:shape": "skillion",
                "roof:height": "1.5", "roof:direction": "WSW"}
        building = record(tags)
        self.assertEqual(building[1:3], [11.1, "skillion"])
        self.assertEqual(building[5], {"levels": 3, "rise": 1.5, "bearing": 247.5})
        tags.update({"height": "10", "roof:direction": "85.5°"})
        self.assertEqual(record(tags)[1], 10)
        self.assertEqual(record(tags)[5]["bearing"], 85.5)

    def test_across_and_bad_bearing(self):
        tags = {"building": "yes", "roof:orientation": "across", "roof:direction": "NaN"}
        self.assertEqual(record(tags)[5], {"across": True})
