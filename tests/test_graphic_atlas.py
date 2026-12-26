import struct
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from tools.graphic_atlas import catalogue, font_sheet
from tools.import_levels import TRACKS


class AtlasTests(unittest.TestCase):
    def test_font_skips_empty_and_negative_spacing(self):
        font = bytearray(2126)
        font[:4] = b"LFT\0"
        font[10] = 2
        struct.pack_into("<ii", font, 12, 0, 2)
        struct.pack_into("<hh", font, 1676, 1, -6)
        font[-2:] = b"\x05\x09"
        width, height, sheet = font_sheet(font, False)
        self.assertEqual((width, height, sheet[0], sheet[width]), (3, 4, 5, 9))
        with self.assertRaises(ValueError):
            font_sheet(font[:-1], False)

    def test_offline_page_includes_each_effect_and_track(self):
        with TemporaryDirectory() as temp:
            home = Path(temp)
            out = home/"atlas"
            (home/"Baltazar/data").mkdir(parents=True)
            (home/"GENERAL").mkdir()
            (home/"sys.col").write_bytes(bytes(776))
            (home/"Baltazar/data/Menu.col").write_bytes(bytes(776))
            (home/"GENERAL/BOOM.TEX").write_bytes(bytes(range(256))*256)
            pic = bytearray(846+256*256)
            struct.pack_into("<HH", pic, 6, 256, 256)
            (home/"H_pan1.pic").write_bytes(pic)
            for track in TRACKS:
                directory = home/"LEVELS"/track
                directory.mkdir(parents=True)
                (directory/(track+".col")).write_bytes(bytes(776))
                (directory/(track+".shd")).write_bytes(bytes(range(256))*256)
                (directory/(track+".pan")).write_bytes(bytes(range(256))*256)
            count = catalogue(home, out)
            self.assertEqual(count, 4+3*len(TRACKS))
            self.assertEqual(len(list(out.glob("*.png"))), count)
            page = (out/"index.html").read_text(encoding="utf-8")
            self.assertIn("GENERAL/BOOM.TEX", page)
            self.assertIn("H_pan1.pic", page)
            self.assertNotIn("/*DATA*/", page)
            self.assertNotIn("https://", page)
