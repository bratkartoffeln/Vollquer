"""Format checks independent of proprietary archives and editor installs."""
from pathlib import Path
import struct
import tempfile
import unittest
import zlib

from tools import godot_classic as converter


class ProjectTests(unittest.TestCase):
    def test_record_profile_extracts_only_initials_and_tables(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "fonts").mkdir()
            font = bytearray(2124+12)
            font[:4] = b"LFT\0"
            font[10] = 12
            struct.pack_into("<H", font, 1676+2*(65-32), 1)
            font[-12:] = bytes([190])*12
            (root / "fonts/small.LFT").write_bytes(font)
            exe = bytearray(0x97ad4)
            exe[0x97a64] = exe[0x97ac4] = 65
            data = converter.record_data(root, exe)
            self.assertEqual(data[:846], b"PL1PL2"+bytes(840))
            self.assertEqual(data[846+80::160], bytes([190])*24)
            profile = bytearray(0x597)
            profile[0] = 31
            profile[0x6c:0x6f] = b"ABC"
            profile[0xe4:0xe7] = b"XYZ"
            profile[0x1bf:0x507] = bytes([29])*840
            profile[0x507:] = b"!"*(len(profile)-0x507)
            (root / "fun_win.btz").write_bytes(profile)
            data = converter.record_data(root, exe)
            self.assertEqual(data[:846], b"ABCXYZ"+bytes([29])*840)
            self.assertNotIn(b"!", data)
            self.assertEqual((root / "fun_win.btz").read_bytes(), profile)

    def test_texture_keeps_index_zero_transparent(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "sheet.png"
            converter.indexed(path, 2, 1, bytes([0, 1]), bytes([0, 0, 0, 30, 60, 90])+bytes(762))
            png = path.read_bytes()
            self.assertEqual(png[:8], b"\x89PNG\r\n\x1a\n")
            self.assertEqual(struct.unpack_from(">2I", png, 16), (2, 1))
            self.assertEqual(zlib.decompress(png[png.index(b"IDAT")+4:]),
                             bytes([0, 0, 0, 0, 0, 30, 60, 90, 255]))

    def test_rejects_bad_dimensions_and_palette(self):
        with self.assertRaises(ValueError):
            converter.png(None, 0, 2, b"")
        with self.assertRaises(ValueError):
            converter.indexed(None, 2, 2, bytes(4), bytes(767))

    def test_never_overwrites_edited_project_or_zip(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            saved = root / "classic.zip"
            saved.write_bytes(b"edited")
            with self.assertRaises(FileExistsError):
                converter.build(None, None, root / "classic", True)
            self.assertEqual(saved.read_bytes(), b"edited")
            with self.assertRaises(FileExistsError):
                converter.build(None, None, root)
