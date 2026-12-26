"""Synthetic archives, paths and sprite masks only."""
from io import BytesIO
from pathlib import Path
import struct
import tarfile
import tempfile
import unittest

from tools import import_overlay, local_game


class LocalGameTests(unittest.TestCase):
    def test_archive_cannot_escape_or_replace_files(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "game.tar.gz"
            for names in (["../escape"], ["/escape"], ["Cars/a", "cars/A"]):
                with tarfile.open(path, "w:gz") as archive:
                    for name in names:
                        item = tarfile.TarInfo(name)
                        item.size = 1
                        archive.addfile(item, BytesIO(b"a"))
                with self.assertRaises(ValueError):
                    local_game.unpack(path, Path(temp) / "staging")

    def test_import_only_race_classes(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "fun_win.btz"
            self.assertEqual(local_game.race_classes(path), bytes(2))
            data = bytearray(0x597)
            struct.pack_into("<I", data, 0, 31)
            for skill, unlock, expected in [(1, 3, bytes((1, 3))), (3, 2, bytes(2)), (4, 4, bytes(2))]:
                struct.pack_into("<I", data, 12, skill)
                struct.pack_into("<I", data, 0x587, unlock)
                path.write_bytes(data)
                self.assertEqual(local_game.race_classes(path), expected)

    def test_classic_profile_is_independent(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "Original").mkdir()
            (root / "Original/save").write_bytes(b"init")
            local_game.classic(root)
            (root / "Klassik/save").write_bytes(b"record")
            local_game.classic(root)
            self.assertEqual((root / "Klassik/save").read_bytes(), b"record")
            self.assertEqual((root / "Original/save").read_bytes(), b"init")

    def test_pos_roundtrip_and_frame_validation(self):
        data = struct.pack("<iiII6i", -1, 1, 1, 0, *range(6))
        files = {"plc": struct.pack("<I", 2), "pos": data}
        row = [1, 0, *range(6)]
        self.assertEqual(local_game.motions(files, iter([row])), data)
        for rows in ([], [row, row], [[0, 0, *range(6)]], [[1, 0, 999999, *range(5)]]):
            with self.assertRaises(ValueError):
                local_game.motions(files, iter(rows))

    def test_star_strip_excludes_adjacent_sprites(self):
        data = bytearray(256*256)
        data[83*256:84*256] = bytes([9])*256
        data[84*256] = 1
        data[116*256+164:116*256+166] = bytes([2, 9])
        data[117*256] = 9
        self.assertEqual(import_overlay.turbo_frames(data), bytes([1])+bytes(165*33-2)+bytes([2]))
        with self.assertRaises(ValueError):
            import_overlay.turbo_frames(data[:-1])

    def test_recovery_stars_have_a_transparent_border_and_white_core(self):
        pixels = import_overlay.return_stars(bytes([0, 71, 77, 158, 159]))
        self.assertEqual(pixels[:4], bytes(4))
        self.assertGreater(pixels[10], pixels[8])
        self.assertEqual(pixels[-4:], bytes([255])*4)
        self.assertEqual(sorted(pixels[3::4]), list(pixels[3::4]))

    def test_translucent_effects_have_independent_tiles(self):
        sheet = bytearray(2048)
        sheet[61:65] = bytes([46, 47, 49, 49])
        rgba = bytearray(4096)
        import_overlay.effect_pixels(sheet, rgba, 0, 0, 1, "mist")
        alpha = rgba[3::4]
        self.assertEqual(alpha[0], 0)
        self.assertLess(alpha[61], alpha[62])
        self.assertLess(alpha[62], alpha[63])
        self.assertLess(alpha[63], 255)
        self.assertLess(alpha[64], alpha[63])
