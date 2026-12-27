"""Format checks independent of proprietary archives and editor installs."""
from pathlib import Path
import struct
import tempfile
import unittest
import zlib

from tools import godot_classic as converter


class ProjectTests(unittest.TestCase):
    def test_free_drive_is_the_fifth_solo_row_only(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            menu = root / "Baltazar/data"
            menu.mkdir(parents=True)
            (root / "N_sysgfx.pic").write_bytes(bytes(846+256*412))
            (root / "menubkg.dat").write_bytes(bytes(0x9358))
            # One pixel per letter, with distinct selected and idle colors.
            for name, color in [("red_lite", 2), ("red_dark", 1)]:
                font = bytearray(2124)
                font[:4] = b"LFT\0"
                font[10] = 15
                for code in range(65, 91):
                    struct.pack_into("<H", font, 1676+2*(code-32), 1)
                (menu / (name+".lft")).write_bytes(font+bytes([color])*15)
            pages = list(converter.import_overlay.front_pages(root, b"A"*0x90400))
            self.assertEqual(len(pages), 16)
            last = (72+4*19)*320+86
            for page in pages[5:9]:
                self.assertEqual(page[last], 0)
            for index, page in enumerate(pages[11:]):
                ink = bytes([2 if index == 4 else 1])
                self.assertEqual(page[last:last+15], ink*5+bytes(5)+ink*5)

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

    def test_showroom_sorts_models_and_keeps_only_the_final_unlock(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            menu = root / "Baltazar/data"
            menu.mkdir(parents=True)
            (menu / "Menu.col").write_bytes(bytes(776))
            (menu / "Menucar.tex").write_bytes(bytes(6*65536+64))
            plc = bytearray(struct.pack("<I", 11))
            meshes = bytearray()
            for model in reversed(range(11)):
                plc.extend(struct.pack("<5i", len(meshes)//4, model, 0, 0, 0))
                meshes.extend(struct.pack("<II9i", 3, 1, model, -2, 1, 0, 0, 0, 1, 0, 0))
                meshes.extend(struct.pack("<10IHH", 17, 0, 1, 2, 32768, 16384, 0, 0, 0, 0, 0, 5))
            (menu / "Menucar.plc").write_bytes(plc)
            (menu / "Menucar.msh").write_bytes(meshes)
            raw = converter.showroom(root, root)
            self.assertEqual(len(raw), 1+11*64)
            self.assertEqual(raw[0], 0)
            for i in range(11):
                self.assertEqual(struct.unpack_from("<I5f", raw, 1+i*64), (1, -i, 2, -1, 0.5, 0.875))
            profile = bytearray(0x597)
            profile[0] = 31
            profile[0x587] = 3
            profile[0x58b] = 1
            (root / "fun_win.btz").write_bytes(profile)
            self.assertEqual(converter.showroom(root, root), b"\1"+raw[1:])
            (menu / "Menucar.msh").write_bytes(meshes[:-1])
            with self.assertRaises(ValueError):
                converter.showroom(root, root)

    def test_menu_table_recovers_transparent_shadows_and_opaque_black(self):
        palette = bytes(i for i in range(256) for _ in range(3))
        table = bytearray(65536)
        table[256:512] = bytes(i//2 for i in range(256))
        table[512:768] = bytes([220])*256
        colors = converter.selection_palette(palette, bytes(table))
        self.assertEqual(colors[:4], bytes(4))
        self.assertIn(colors[7], (127, 128))
        self.assertEqual(colors[8:16], bytes([220, 220, 220, 255, 0, 0, 0, 255]))
        with self.assertRaises(ValueError):
            converter.selection_palette(palette, b"")

    def test_menu_import_reads_only_known_valid_settings(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            self.assertEqual(converter.option_settings(path), {})
            profile = bytearray(b"!"*0x597)
            struct.pack_into("<i", profile, 0, 31)
            struct.pack_into("<i", profile, 0xf7, -1)
            struct.pack_into("<i", profile, 0xff, 11)
            struct.pack_into("<i", profile, 0x10b, 2)
            struct.pack_into("<i", profile, 0x113, 1)
            struct.pack_into("<i", profile, 0x48, 0)
            struct.pack_into("<i", profile, 0x68, 1)
            profile[0x17f:0x18f] = bytes(range(16))
            file = path / "fun_win.btz"
            file.write_bytes(profile)
            self.assertEqual(converter.option_settings(path), {
                "track": -1, "resolution": 2, "marks": 1, "auto0": 0, "auto1": 1,
                "keys": list(range(16))})
            self.assertEqual(file.read_bytes(), profile)
            file.write_bytes(profile[:-1])
            self.assertEqual(converter.option_settings(path), {})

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
