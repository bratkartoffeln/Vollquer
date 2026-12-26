"""Synthetic numerical tables and geometry references. No installation required."""
import struct
import unittest

from tools import import_levels, import_physics


class PhysicsTests(unittest.TestCase):
    def tables(self, layout):
        base, ground = layout
        data = bytearray(ground+240)
        struct.pack_into("<30d", data, ground, *([2.5]*9+[0.01])*3)
        for i in range(12):
            struct.pack_into("<d", data, base+i*8, 1.0)
            struct.pack_into("<i", data, base+96+i*4, 1000 if i == 5 else 500)
            struct.pack_into("<i", data, base+144+i*4, 100+i)
            struct.pack_into("<d", data, base+432+i*8, 0.5)
            struct.pack_into("<8i", data, base+528+i*96, 0, 15, 25, 30, 55, 0, 199, -25)
            curve = [0, 25, 45, 50, 80+i, 0, 199, -20]
            struct.pack_into("<16i", data, base+560+i*96, *curve, *curve)
        return data

    def test_return_curve(self):
        data = bytearray(0x92C78) + struct.pack("<201i", *range(200), 199)
        self.assertEqual(import_physics.return_curve(data), bytes(range(200))+bytes([199]))
        with self.assertRaises(ValueError):
            import_physics.return_curve(data[:-1])
        for i, sample in ((0, 1), (102, 100), (180, -1), (200, 200)):
            invalid = data.copy()
            struct.pack_into("<i", invalid, 0x92C78+i*4, sample)
            with self.assertRaises(ValueError):
                import_physics.return_curve(invalid)

    def test_steering_keeps_model_order(self):
        base, ground = import_physics.LAYOUTS[0]
        data = self.tables((base, ground))
        struct.pack_into("<12d", data, base+192, *range(30, 42))
        struct.pack_into("<12d", data, base+288, *range(90, 102))
        struct.pack_into("<12i", data, base+384, *range(3, 15))
        steering = import_physics.steering(data)
        rows = list(struct.iter_unpack("<3f", steering[:-8]))
        self.assertEqual(struct.unpack_from("<2f", steering, -8), (41, 101))
        self.assertEqual(len(rows), 11)
        self.assertEqual(rows[7], (37, 97, 10))
        with self.assertRaises(ValueError):
            import_physics.steering(data[:base+430])
        for offset, fmt, value in [(192, "d", float("nan")), (288, "d", 0), (384, "i", 1),
                                   (192+88, "d", 201), (288+88, "d", 0)]:
            broken = data.copy()
            struct.pack_into("<"+fmt, broken, base+offset, value)
            with self.assertRaises(ValueError):
                import_physics.steering(broken)

    def test_place_points_in_rank_order(self):
        points = struct.pack("<6i", 12, 8, 6, 3, 2, 0)
        data = bytes(0x911c0)+points
        self.assertEqual(import_physics.place_points(data+b"extra"), points)
        for invalid in [data[:-1], data[:-4]+struct.pack("<i", -1), data[:-4]+struct.pack("<i", 3)]:
            with self.assertRaises(ValueError):
                import_physics.place_points(invalid)

    def test_rival_lists_and_substitutes(self):
        rows = [n for i in range(4) for n in range(10)]
        data = bytearray(0x97F98) + struct.pack("<40i", *rows)
        self.assertEqual(import_physics.rival_order(data), bytes(rows))
        with self.assertRaises(ValueError):
            import_physics.rival_order(data[:-1])
        for invalid in (0, 10, -1):
            struct.pack_into("<i", data, len(data)-4, invalid)
            with self.assertRaises(ValueError):
                import_physics.rival_order(data)

    def test_rival_pull_in_model_order(self):
        data = bytearray(0x98248+44)
        struct.pack_into("<11i", data, 0x98248, *reversed(range(11)))
        struct.pack_into("<44i", data, 0x98038, *range(-11, 33))
        pull = struct.unpack("<44i", import_physics.rival_pull(data))
        self.assertEqual(pull[::11], (-1, 10, 21, 32))
        self.assertEqual(pull[10::11], (-11, 0, 11, 22))
        struct.pack_into("<i", data, 0x98248, 0)
        with self.assertRaises(ValueError):
            import_physics.rival_pull(data)

    def test_rival_grip_in_model_order(self):
        data = bytearray(0x98248+44)
        base = import_physics.LAYOUTS[0][0]+11*8
        struct.pack_into("<d", data, base, 1.25)
        struct.pack_into("<11i", data, 0x98248, *reversed(range(11)))
        struct.pack_into("<44d", data, 0x980e8, *(1+i/64 for i in range(44)))
        row = struct.unpack("<45f", import_physics.rival_grip(data))
        self.assertEqual(row[0], 1.25)
        self.assertEqual(row[1::11], tuple(1+i/64 for i in (10, 21, 32, 43)))
        self.assertEqual(row[11::11], tuple(1+i/64 for i in (0, 11, 22, 33)))
        with self.assertRaises(ValueError):
            import_physics.rival_grip(data[:-1])
        for offset, fmt, value in [(0x98248, "i", 1), (base, "d", 0), (0x980e8, "d", float("nan"))]:
            bad = data.copy()
            struct.pack_into("<"+fmt, bad, offset, value)
            with self.assertRaises(ValueError):
                import_physics.rival_grip(bad)

    def test_ai_motor_and_class_multipliers(self):
        layout = import_physics.LAYOUTS[0]
        data = self.tables(layout)
        scales = layout[0]+528+12*96
        struct.pack_into("<8d", data, scales, 1, 1.25, 1.5, 1.75, 1, 1, 1, 1)
        row = struct.unpack("<25f", import_physics.rival_engine(data))
        self.assertEqual((row[0], row[5], row[13]), (111, 91, 91))
        self.assertEqual(row[17:21], (1, 1.25, 1.5, 1.75))
        for end in (100, scales+63):
            with self.assertRaises(ValueError):
                import_physics.rival_engine(data[:end])
        struct.pack_into("<d", data, scales, float("nan"))
        with self.assertRaises(ValueError):
            import_physics.rival_engine(data)

    def test_numeric_only_and_consistent_layouts(self):
        tables = [import_physics.parameters(self.tables(layout)) for layout in import_physics.LAYOUTS]
        self.assertEqual(tables[0], tables[1])
        self.assertEqual(tables[0][:4], b"VQH2")
        self.assertEqual(len(tables[0]), 1276)
        self.assertEqual(struct.unpack_from("<9f", tables[0], 880+36*10), (0, 15, 25, 30, 55, 0, 199, -25, 0.5))
        self.assertEqual(struct.unpack_from("<3f", tables[0], 44+76*5), (1, 1000, 105))

    def test_reject_unknown_or_malformed_data(self):
        with self.assertRaises(ValueError):
            import_physics.parameters(bytes(100))
        layout = import_physics.LAYOUTS[0]
        data = self.tables(layout)
        struct.pack_into("<i", data, layout[0]+560+8, 250)
        with self.assertRaises(ValueError):
            import_physics.parameters(data)

    def test_invalid_reverse_or_charge(self):
        layout = import_physics.LAYOUTS[0]
        for offset, fmt, value in [(528+8, "<i", 0), (432, "<d", float("nan"))]:
            data = self.tables(layout)
            struct.pack_into(fmt, data, layout[0]+offset, value)
            with self.assertRaises(ValueError):
                import_physics.parameters(data)

    def test_bolt_faces_and_bounds(self):
        data = bytearray(0x92488)
        data.extend(struct.pack("<II", 17, 22))
        for i in range(17):
            data.extend(struct.pack("<3i", i, -i, i))
        data.extend(struct.pack("<5I", 15, 0, 1, 2, 251)*20)
        data.extend(struct.pack("<5I", 20, 3, 4, 5, 0)*2)
        bolt = import_physics.lightning(data)
        self.assertEqual(len(bolt), 66*12)
        self.assertAlmostEqual(struct.unpack_from("<f", bolt, 60*12+4)[0], 3*0.021)
        with self.assertRaises(ValueError):
            import_physics.lightning(data[:-1])
        struct.pack_into("<I", data, len(data)-8, 17)
        with self.assertRaises(ValueError):
            import_physics.lightning(data)

    def test_relative_path_offsets(self):
        poses = struct.pack("<12i", *range(12))
        data = struct.pack("<iiII", -1, 1, 2, 0)+poses
        self.assertEqual(import_levels.paths({"pos": data}, 2), {1: poses})
        for malformed in [data[:-1], data+b"x", bytes(16)]:
            with self.assertRaises(ValueError):
                import_levels.paths({"pos": malformed}, 2)

    def test_surface_strips_keep_signed_race_slots(self):
        points = [(0, 0, 0), (0.045, 0, 0), (0, 0, 0.045)]
        parts = [(kind, None, points, [(1 << 16, 0, 1, 2)]) for kind in (0, 1, 5)]
        header = struct.pack("<9I", 200, 200, 512, 512, 101, 101, 2, 1, 1)
        cells = struct.pack("<IIHH", 0, 0, 1, 1)+bytes(12*(101*101-1))
        strips = b"".join(struct.pack("<4ihHI", 0, 0, 0, 0, 1, 11, 42*i)
                          for i in (2, 0))
        data = {"srf": header+cells+strips+struct.pack("<II", 0, 24), "plc": bytes(64)}
        old, new = [], []
        from types import SimpleNamespace
        table = SimpleNamespace(slots={0: 0, 1: 1, 2: -3}, slot_count=6)
        import_levels.surface_refs(data, parts, old)
        import_levels.surface_refs(data, parts, new, table)
        self.assertEqual(old[0][:4], b"VQH1")
        self.assertEqual(new[0][:4], b"VQR1")
        self.assertEqual(old[0][4:], new[0][4:-12])
        self.assertEqual(struct.unpack_from("<Iii", new[0], len(new[0])-12), (6, -3, 0))

    def test_surface_offsets_skip_scenery(self):
        parts = [(200, None, [], []), (1, None, [0]*4, [0]*2)]
        header = struct.pack("<9I", 200, 200, 512, 512, 1, 1, 1, 0, 0)
        data = header+bytes(12)+struct.pack("<6I", 0, 0, 0, 0, 25 << 16, 0)
        self.assertEqual(import_levels.surface_refs({"srf": data}, parts), {(1, 1)})
        with self.assertRaisesRegex(ValueError, "Rastergröße"):
            import_levels.surface_refs({"srf": data}, parts, [])
        with self.assertRaises(ValueError):
            import_levels.surface_refs({"srf": data[:-4]+struct.pack("<I", 42)}, parts)
