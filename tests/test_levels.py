"""Synthetic fixtures only. No local game data required."""
from io import BytesIO
from pathlib import Path
import struct
import tarfile
import tempfile
import unittest
from unittest.mock import patch

from tools import import_levels as importer, local_game


def fixture():
    # A rectangular start section with two triangles and a two-colour texture.
    points = [(-100, 0, 0), (100, 0, 0), (100, 0, -200), (-100, 0, -200)]
    mesh = struct.pack("<II", 4, 2) + b"".join(struct.pack("<iii", *p) for p in points)
    for indices in [(0, 1, 2), (0, 2, 3)]:
        mesh += struct.pack("<10IHH", 1 << 16, *indices, 0, 0, 65535, 0, 65535, 65535, 0, 0)
    tri = bytearray(504)
    struct.pack_into("<H20xH", tri, 5, 0, 1)
    return {
        "msh": mesh, "tri": tri,
        "plc": struct.pack("<I5i", 1, 0, 4097, 0, 100, 0),
        "col": bytes(11) + bytes([20, 40, 60]) + bytes(762),
        "tex": bytes([1, 0]) * (importer.PAGE // 2),
    }


def archive(path, levels):
    with tarfile.open(path, "w:gz") as tar:
        for name, files in levels.items():
            for part, data in files.items():
                member = tarfile.TarInfo(f"LEVELS/{name}/{name.upper()}.{part.upper()}")
                member.size = len(data)
                tar.addfile(member, BytesIO(data))


class LevelTests(unittest.TestCase):
    def test_cd_without_conversion_tables(self):
        col = bytes(8) + bytes([0, 0, 8, 0, 0, 0, 252, 0, 0]) + bytes([255]) * (253*3)
        cube = importer.resolve_palette(col, [])
        self.assertEqual(len(cube), 64**3)
        self.assertEqual(cube[:3], bytes([1, 0, 0]))  # Tie at blue=4 goes to index 0.
        self.assertEqual(cube[63*4096], 2)
        self.assertEqual(cube[-1], 3)
        self.assertEqual(importer.resolve_palette(col, [bytes(64**3)]), cube)
        self.assertIs(importer.resolve_palette(col, [cube]), cube)
        with self.assertRaises(ValueError):
            importer.resolve_palette(col[:-1], [])

    def test_shading_palette_roundtrip(self):
        palette = bytes(8)+bytes(component for n in range(256) for component in ((n//64)*4, (n%64)*4, 0))
        cube = bytearray(64**3)
        for i in range(256):
            cube[i*64] = i
        self.assertEqual(importer.match_palette(palette, [bytes(64**3), cube]), cube)
        with self.assertRaises(ValueError):
            importer.match_palette(palette, [bytes(64**3)])
        with self.assertRaises(ValueError):
            importer.match_palette(palette, [cube[:-1]])

    def test_camera_codes_follow_road_order(self):
        plc = bytearray(4+3*20)
        for i, flags in enumerate((0x02140003, 0x070b0004, 0x05050005)):
            struct.pack_into("<I", plc, 8+20*i, flags)
        self.assertEqual(importer.camera_codes(plc, [1, 0, 2]), bytes([11, 20, 5]))
        plc[10] = 21
        with self.assertRaises(ValueError):
            importer.camera_codes(plc, [0])

    def test_animation_tiles_preserve_phase_and_repetitions(self):
        def frame(page, u):
            return (17, 0, 0, 0, u, 0, 0, 0, 0, 0, 0, page)
        a, b = frame(0, 256), frame(1, 16384+256)
        cycle, data = importer.frame_map([(250, None, [], [a, a, b, b])], 1)
        self.assertEqual(cycle, 4)
        self.assertEqual([data[i*128] for i in range(4)], [0, 0, 5, 5])
        self.assertEqual([data[i*128+10] for i in range(4)], [5, 5, 0, 0])
        with self.assertRaises(ValueError):
            importer.frame_map([(250, None, [], [frame(4, 0)])], 1)

    def test_mask_is_separate_from_surface_and_collision_data(self):
        files = fixture()
        mesh = bytearray(files["msh"])
        struct.pack_into("<I", mesh, 56, 1 << 16 | 19)
        struct.pack_into("<I", mesh, 100, 1 << 16 | 23)
        files.update(msh=mesh, shd=bytes(range(256))*256, conv=bytes(64**3))
        layers = []
        self.assertEqual(importer.geometry(files, layers=layers, interval=6), importer.geometry(files))
        data, = layers
        self.assertEqual(struct.unpack_from("<4s6I", data), (b"VQS2", 1, 2, 0, 6, 1, 2))
        self.assertEqual(struct.unpack_from("<4H", data, 28), (0, 0, 0, 1))
        self.assertEqual(data[-262144:-196608], files["shd"])
        self.assertEqual(data[-196608+3:-196608+6], bytes([20, 40, 60]))
        for bad in (dict(shd=b""), dict(conv=b"")):
            with self.assertRaises(ValueError):
                importer.geometry({**files, **bad}, layers=[])

    def test_traffic_contact_flags(self):
        files = fixture()
        for labels, disabled, count in [([79, 80], True, 0), ([300, 300], False, 0),
                                         ([79, 300], False, 1)]:
            faces = [(label << 16,) for label in labels]
            blob = importer.dynamic_part(files, 0, 300, 0, faces, b"")
            kind, _, _, _, marked = struct.unpack_from("<5I", blob)
            self.assertEqual(kind, 300 | (0x80000000 if disabled else 0))
            self.assertEqual(marked, count)
            if count:
                self.assertEqual(faces[0][0] >> 16, 300)

    def test_smoke_uses_placement_and_follows_moving_actors(self):
        files = fixture()
        items = [(353, 2), (351, 2), (358, 1), (359, 1), (354, 2), (351, 1)]
        plc = bytearray(files["plc"])
        struct.pack_into("<I", plc, 0, 1+len(items))
        model = files["msh"]
        for i, (kind, count) in enumerate(items):
            plc += struct.pack("<5i", len(files["msh"])//4, kind, i*10, 100, -20)
            files["msh"] += struct.pack("<II", 4, count)+model[8:56+44*count]
        files["plc"] = plc
        files["pos"] = struct.pack("<7iII6i", -1, -1, -1, -1, -1, -1, 1, 1, 0, *([0]*6))
        data = importer.geometry(files)
        # The three solid models stay in the terrain. The moving marker
        # remains a degenerate triangle with a POS route, no static copy.
        self.assertEqual(struct.unpack_from("<I", data, 8)[0], 9)
        expected = b"".join(struct.pack("<I3f", kind, i*10*importer.XZ,
                                        (180 if kind == 354 else 100)*importer.Y, -20*importer.XZ)
                            for i, (kind, _) in enumerate(items[:-1]))
        self.assertIn(struct.pack("<II", 1, 5), data)
        self.assertIn(expected, data)
        self.assertNotIn(struct.pack("<I3f", 351, 50*importer.XZ, 100*importer.Y, -20*importer.XZ), data)

    def test_geometry_and_palette(self):
        data = importer.geometry(fixture())
        self.assertEqual(struct.unpack_from("<4s6I", data), (b"VQT1", 1, 2, 2, 0, 1, 0))
        for value, expected in zip(struct.unpack_from("<4f", data, 28), (0, 2.1, -1.8, 0)):
            self.assertAlmostEqual(value, expected, places=5)
        offset = 28 + 16 + 2*60 + 2*36
        self.assertEqual(len(data), offset + 1024*256*4)
        self.assertEqual(data[offset:offset+8], bytes([20, 40, 60, 255, 0, 0, 0, 0]))

    def test_roadside_uses_srf_on_same_deck(self):
        a, b, inside = (0, 0, 0), (10, 0, 0), (0, 0, 1)
        def face(code, y):
            return (-10, 20, -3, 0, (code, (-10, y, -0.3), (20, y, -0.3), (5, y, -3)))
        for code in (80, 90):
            self.assertTrue(importer.contact_edge(a, b, inside, set(), [], [face(code, 0.1)]))
            self.assertFalse(importer.contact_edge(a, b, inside, set(), [], [face(code, -5)]))
            self.assertFalse(importer.contact_edge(a, b, inside, set(), [], [face(code, 1), face(1, 0)]))
        for code in (79, 110, 131):
            self.assertFalse(importer.contact_edge(a, b, inside, set(), [], [face(code, 0)]))

    def test_crossing_and_conditional_walls(self):
        a, b, inside = (0, 0, 0), (10, 0, 0), (0, 0, 1)
        def crossing(y):
            return [(1, (5, y, -1)), (2, (5, y, 1))]
        self.assertFalse(importer.contact_edge(a, b, inside, {80}, crossing(0), []))
        self.assertTrue(importer.contact_edge(a, b, inside, {90}, crossing(5), []))
        self.assertFalse(importer.contact_edge(a, b, inside, {90, 110}, [], []))

    def test_navigation_materials_and_rounding(self):
        points = [(-0.09, 0, 0), (0, 0, 0), (0, 0, 0.045), (0.45, 0, 0)]
        faces = [(16 << 16, 0, 1, 2), (25 << 16, 1, 2, 3), (80 << 16, 0, 2, 3)]
        self.assertEqual(importer.navigation_center(points, faces), (0, 0, 0))
        self.assertEqual(importer.navigation_center(points, faces[1:]), (3, 0, 0))
        self.assertIsNone(importer.navigation_center(points, faces[2:]))

    def test_original_order_with_shortcut_and_ramps(self):
        # Deliberately shuffled by file position, with a shorter type-5 arm.
        kinds = [0, 1, 3, 5, 4, 4, 4, 6, 5, 7, 2, 7]
        xs = [-10, 0, 10, 20, 40, 30, 20, 50, 35, 60, 110, 100]
        def part(k, x):
            p = (x*importer.XZ, 0, 0)
            return k, (p, p), [p], [(0, 0, 0, 0)]
        parts = [part(k, x) for k, x in zip(kinds, xs)]
        table = importer.RoadTable(parts)
        self.assertEqual(table.forks, [(1, 5, [3, 8])])
        self.assertEqual(table.slot_count, 11)
        self.assertEqual([table.slots[i] for i in table.sections],
                         [1, -2, 3, 4, 5, 6, 7, 8, 10, 0, -3, -4])
        self.assertEqual(table.sections, [1, 2, 6, 5, 4, 7, 9, 11, 10, 0, 3, 8])
        self.assertEqual((table.targets[3], table.targets[8]), (7, 7))
        self.assertEqual((table.targets[11], table.targets[10], table.targets[0]), (10, 0, 2))
        self.assertAlmostEqual(table.yaws[3], -1.57079632679)

    def test_navigation_reads_remapped_weights_but_direct_flags(self):
        points = [(x, 0, 0) for x in (0, 1, 2, 4, 6, 3, 7)]
        parts = [(k, (p, p), [p], [(0, 0, 0, 0)])
                 for k, p in zip((0, 1, 3, 4, 4, 5, 6), points)]
        parts = [(k, ((p[0], 0, -4), (p[0], 0, 4)), v, f) for k, (p, _), v, f in parts]
        parts[5] = (5, ((3, 0.021, -4), (3, 0, 4)), [(3, -0.084, 0)], parts[5][3])
        track = {"tri": bytearray(4+500*len(parts)), "plc": bytearray(4+20*len(parts))}
        track["plc"][11::20] = bytes(range(len(parts)))
        for i, marker in enumerate((255, 0xeb, 79, 90, 97, 23)):
            track["tri"][4+i*500] = marker
        track["tri"][4+2*500+109] = 1
        track["tri"][4+5*500+109] = 46
        exe = bytearray(0x92500)
        struct.pack_into("<6h", exe, 0x91f60, 1, 3, 5, 6, 8, 10)
        struct.pack_into("<12h", exe, 0x91f70, *(1, 42, 1)*4)
        struct.pack_into("<12h", exe, 0x91f70+24, *(2, 64, 0)*4)
        struct.pack_into("<16h", exe, 0x92018+32, *(-4, 97)*8)
        struct.pack_into("<d", exe, 0x92118, 0.25)
        with patch.object(importer, "sections", return_value=parts):
            data = local_game.navigation(exe, "canada", track)
            self.assertEqual(struct.unpack_from("<4sII3i", data), (b"VQI4", 6, 1, 2, 64, 1))
            self.assertEqual(struct.unpack_from("<2i", data, 60), (-4, 97))
            self.assertEqual(struct.unpack_from("<f", data, 124), (0.25,))
            self.assertEqual(struct.unpack_from("<3I3f", data, 168)[0:4], (1, 4, 1, 3))
            self.assertAlmostEqual(struct.unpack_from("<f", data, 184)[0], 0.0105)
            self.assertEqual(struct.unpack_from("<6I", data, 192), (1, 3, 5, 6, 8, 10))
            surfaces = [struct.unpack_from("<f", data, 192+420+21*i+8)[0] for i in range(len(parts))]
            self.assertEqual(surfaces, [-21, 79, 90, 97, 0, 0, 3])
            self.assertEqual(data[192+420+21*2-1], 1)
            x, z, surface, height, middle, split = struct.unpack_from("<3fiiB", data, len(data)-21-len(parts))
            self.assertEqual(data[-len(parts):], bytes([1, 2, 3, 4, 6, 0, 5]))
            self.assertEqual((height, middle, split), (-7, -7, 0))
            self.assertAlmostEqual(z, 4-18*importer.XZ, places=5)
            self.assertEqual((x, surface), (0, 3))
            with self.assertRaises(ValueError):
                local_game.navigation(exe[:180], "canada", track)
            struct.pack_into("<d", exe, 0x92118, float("nan"))
            with self.assertRaises(ValueError):
                local_game.navigation(exe, "canada", track)

    def test_height_weight_and_invalid_branch(self):
        centers = [(0, 0, 0), (1, 0, 0), (2, 3, 0), (6, 0, 0)]
        self.assertEqual(importer.road_order([0, 1, 2, 2], centers), ([0, 1, 3, 2], []))
        self.assertIsNone(importer.road_order([0, 1, 3, 4], centers))
        self.assertIsNone(importer.road_order([0, 1, 7, 2], centers))

    def test_jump_follows_branch_link_and_requires_open_space(self):
        def patch(start, end):
            a, b = (-5, 0, start), (5, 0, start)
            c, d = (5, 0, end), (-5, 0, end)
            return (5, (0, 0, start, 0), [(a, b, c), (a, c, d)])
        landing = patch(-36, -48)
        origin = patch(0, -10)
        other = patch(-10, -16)
        # Another arm of the fork sits between the records in file order.
        result, = importer.jumps([origin, other, landing], {0: 2})
        self.assertEqual(result[:3], (0, 0, -10))
        self.assertAlmostEqual(result[5], -37.8)
        self.assertFalse(list(importer.jumps([patch(0, -36), landing], {0: 1})))
        self.assertFalse(list(importer.jumps([origin, landing], {})))

    def test_bad_geometry(self):
        for part in importer.PARTS:
            with self.subTest(part=part), self.assertRaises((ValueError, struct.error)):
                importer.geometry({**fixture(), part: b"x"})
        files = fixture()
        mesh = bytearray(files["msh"])
        struct.pack_into("<I", mesh, 60, 1000)
        with self.assertRaises(ValueError):
            importer.geometry({**files, "msh": mesh})

    def test_bad_second_track_preserves_first(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "levels.tar.gz"
            output = Path(temp) / "test"
            output.mkdir()
            existing = output / "usa.vqt"
            existing.write_bytes(b"old")
            archive(path, {"usa": fixture(), "japan": {**fixture(), "tri": b"x"}})
            with self.assertRaises(ValueError):
                importer.convert(path, output)
            self.assertEqual(existing.read_bytes(), b"old")
            self.assertFalse((output / "japan.vqt").exists())

    def test_unknown_members_ignored_and_incomplete_rejected(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "levels.tar.gz"
            archive(path, {"unknown": fixture(), "usa": fixture()})
            self.assertEqual(set(importer.read_levels(path)), {"usa"})
            archive(path, {"usa": {"msh": b"data"}})
            with self.assertRaises(ValueError):
                importer.read_levels(path)
