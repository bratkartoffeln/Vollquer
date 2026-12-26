"""Format checks independent of proprietary archives and editor installs."""
from pathlib import Path
import struct
import tempfile
import unittest
import zlib

from tools import godot_classic as converter


class ProjectTests(unittest.TestCase):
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
