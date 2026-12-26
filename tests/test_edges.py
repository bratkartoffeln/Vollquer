"""Synthetic checks of the offline edge report."""
import unittest
from tools import check_edges as edges, import_levels


class EdgeTests(unittest.TestCase):
    def test_merge_flipped_edge_once_and_keep_both_results(self):
        a, b = [0, 0, 0], [1, 0, 2]
        first = dict(a=a, b=b, rail=False, trials=[dict(result="land")])
        second = dict(a=b, b=a, rail=False, trials=[dict(result="fall", recovered=True)])
        rows, counts = edges.combine({"small": [first], "large": [second]})
        self.assertEqual(len(rows), 1)
        self.assertEqual(counts, {"land": 1, "fall": 1})
        row = rows[edges.edge_key(a, b)]
        self.assertEqual(edges.classify(dict(row, outside=[80, 78])), "wall")
        self.assertEqual(edges.classify(dict(row, outside=[110])), "fall")
        self.assertEqual(edges.classify(dict(row, tests=[dict(result="miss")])), "unknown")

    def test_do_not_mix_maps_or_ignore_failed_resets(self):
        first = dict(a=[0, 0, 0], b=[2, 0, 0], rail=True, trials=[dict(result="rail")])
        for bad in ([], [first, first], [dict(first, a=[0, 1, 0])], [dict(first, rail=False)],
                    [dict(first, trials=[dict(result="fall", recovered=False)])]):
            with self.assertRaises(ValueError):
                edges.combine({"a": [first], "b": bad})

    def test_projection_uses_deck_and_driving_direction(self):
        route = [(0, 0, 0), (0, 0, -50), (0, 10, -50), (0, 10, 0)]
        self.assertEqual(edges.position([3, 0, -20], route), (20, 16.7, "rechts"))
        self.assertEqual(edges.position([3, 10, -20], route), (90, 75.0, "links"))

    def test_center_uses_repeated_corners_and_integer_world_offsets(self):
        points = [(0, 0, 0), (-0.045, -0.021, 0), (0, 0, 0.045), (0.18, 0, 0.09)]
        faces = [(0, 0, 1, 2), (24 << 16, 0, 2, 3), (80 << 16, 0, 3, 3)]
        self.assertEqual(import_levels.restart_center(points, faces), [0, 0, 0])
        self.assertEqual(import_levels.restart_center(points, faces[:1]), [-0.045, 0, 0])
        self.assertIsNone(import_levels.restart_center(points, faces[-1:]))
