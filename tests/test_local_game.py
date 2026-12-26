"""Synthetic archives, paths and sprite masks only."""
from io import BytesIO
from pathlib import Path
import struct
import tarfile
import tempfile
import unittest
from unittest.mock import patch
import wave

from tools import import_overlay, local_game


class LocalGameTests(unittest.TestCase):
    def test_cone_masks_follow_the_three_frame_offsets(self):
        image = bytearray(256*256)
        exe = bytearray(0x966e0)
        for i, x in enumerate((0, 128, 0)):
            y = 64 if i == 2 else 0
            struct.pack_into("<4I", exe, 0x96690+32*i, x, y, x+64, y+64)
            image[y*256+x] = 129+i
        result = local_game.cone_masks(image, exe)
        self.assertEqual(len(result), 192*64)
        self.assertEqual(result[:192:64], bytes([129, 130, 131]))
        image[0] = 5
        with self.assertRaises(ValueError):
            local_game.cone_masks(image, exe)

    def test_separate_rolling_textures(self):
        sounds = local_game.road_audio
        seen = set()
        for material in sounds.MATERIALS:
            with wave.open(BytesIO(sounds.roll(material))) as clip:
                self.assertEqual(clip.getparams()[:4], (1, 2, 22050, 66150))
                pcm = clip.readframes(66150)
            self.assertNotIn(pcm, seen)
            seen.add(pcm)
            data = struct.unpack("<66150h", pcm)
            self.assertLess(max(map(abs, data)), 30000)
            self.assertGreater(sum(x*x for x in data)/len(data), 4000**2)
            self.assertLess(abs(data[0]-data[-1]), 20000)
        self.assertEqual(len(seen), 6)

    def test_prop_sample_respects_xi_length_and_delta_wrap(self):
        data = bytearray(338)
        data[:21] = b"Extended Instrument: "
        struct.pack_into("<HIII3B", data, 296, 1, 4, 0, 0, 64, 0, 0)
        data.extend([1, 255, 128, 1, 42])
        with wave.open(BytesIO(local_game.prop_sound(data))) as sample:
            self.assertEqual(sample.getframerate(), 22050)
            self.assertEqual(sample.readframes(8), bytes([129, 128, 0, 1]))
        with self.assertRaises(ValueError):
            local_game.prop_sound(data[:-2])
        data[312] = 1
        with self.assertRaises(ValueError):
            local_game.prop_sound(data)

    def test_course_audio_reuses_pcm_and_skips_empty_slots(self):
        plc = struct.pack("<I", 3)+b"".join(struct.pack("<5i", 0, code, -100, 8, 200)
                                              for code in (400, 400, 407))
        track = {"plc": plc, "pos": struct.pack("<3i", -1, -1, -1)}
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            file = folder / "00_test.wav"
            with wave.open(str(file), "wb") as w:
                w.setparams((1, 1, 11025, 4, "NONE", ""))
                w.writeframes(bytes([128, 255, 0, 127]))
            raw = local_game.course_sounds(track, folder)
            self.assertEqual(struct.unpack_from("<4sII", raw), (b"VQA1", 2, 1))
            self.assertEqual(struct.unpack_from("<3I2f", raw, 12), (0, 400, 0, -4.5, 9.0))
            self.assertEqual(raw[12:32], raw[32:52])
            self.assertEqual(raw[52:], struct.pack("<4I4B", 0, 4, 4, 1, 0, 127, 128, 255))
            file.write_bytes(b"bad")
            with self.assertRaises(ValueError):
                local_game.course_sounds(track, folder)

    @patch.object(import_overlay, "pursuit_data", return_value=bytes(256*160+96+13*32))
    @patch.object(import_overlay, "ceremony_data", return_value=bytes(256*512+96+1600))
    @patch.object(import_overlay, "panel_indices", return_value=(bytes(1024*512), None))
    def test_instrument_table_preserves_background_and_fill(self, _indices, _ceremony, _pursuit):
        exe = bytearray(0x96cd0+420)
        views = [struct.pack("<5f", 20000+i, 300, 24000, 0.9, i%6) for i in range(21)]
        exe[0x96cd0:] = b"".join(views)
        exe[0x96110:0x96340] = struct.pack("<4i", 0, 0, 1, 1)*35
        struct.pack_into("<4i", exe, 0x96140, 0, 72, 157, 130)
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)/"LEVELS"/"Ice"
            path.mkdir(parents=True)
            palette = bytes(8)+bytes(range(256))*3
            (path/"Ice.col").write_bytes(palette)
            pan = bytearray(range(256))*256
            pan[215*256:216*256] = bytes([216])*256
            pan[2*256+10] = 45
            (path/"Ice.pan").write_bytes(pan)
            pic = bytearray(846+242*172)
            struct.pack_into("<HH", pic, 6, 242, 172)
            for i, offset in enumerate((846+153, 846+88*242, 846+88*242+89)):
                pic[offset] = i+1
                pic[offset+83*242+88] = i+4
            (Path(temp)/"N_sysg_2.pic").write_bytes(pic)
            with patch.object(import_overlay, "results_sheet", return_value=bytes(12+320*1098)):
                data = import_overlay.instrument_data(Path(temp), exe, ["ice"])
            self.assertEqual(data[:4], b"VQP9")
            data = data[:-(256*160+96+13*32)]
            data = data[:-(256*512+96+1600)]
            self.assertEqual(data[-420:], b"".join(views))
            data = data[:-420-12-320*1098]
            badges = data[-267*84:]
            self.assertEqual(badges[:267:89], bytes([1, 2, 3]))
            self.assertEqual(badges[-179::89], bytes([4, 5, 6]))
            with self.assertRaisesRegex(ValueError, "Zielgrafik"):
                import_overlay.laurels(pic[:-1])
            data = data[:-267*84]
            self.assertEqual(data[-3*65536-1], 216)
            table = data[-3*65536:]
            pos = 3*(2*256+10)
            self.assertEqual(table[pos:pos+6], palette[143:146]+palette[41:44])
            pan[215*256] = 0
            (path/"Ice.pan").write_bytes(pan)
            with self.assertRaisesRegex(ValueError, "Turbofarbe"):
                import_overlay.instrument_data(Path(temp), exe, ["ice"])

    def test_ceremony_keeps_all_trophy_rows_and_validates_fields(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            (path/"fonts").mkdir()
            font = bytearray(2124+12)
            font[:4] = b"LFT\0"
            font[10] = 12
            for i in range(96):
                struct.pack_into("<H", font, 1676+i*2, 1)
            font[-12:] = bytes([193])*12
            (path/"fonts/small.LFT").write_bytes(font)
            pic = bytearray(846+207*426)
            struct.pack_into("<HH", pic, 6, 207, 426)
            for y, w in [(0, 61), (103, 61), (197, 69), (333, 61)]:
                for i in range(3):
                    pic[846+207*y+i*w] = 1+i
            (path/"Pokal.pic").write_bytes(pic)
            exe = bytearray(0x96000)
            for start in [0x95235+35*i for i in range(7)]+[0x94e88+30*i for i in range(4)]+[
                    0x95728, 0x95836, 0x95859, 0x9402a, 0x9476c]:
                exe[start] = ord("X")
            exe[0x9527b:0x9527d] = b"%s"
            exe[0x95728:0x9572a] = b"%s"
            exe[0x95307:0x95309] = b"%d"
            block = import_overlay.ceremony_data(path, exe)
            self.assertEqual(len(block), 256*512+96+1600)
            for y, w in [(0, 61), (103, 61), (197, 69), (333, 61)]:
                self.assertEqual(block[y*256:y*256+3*w:w], bytes([1, 2, 3]))
            self.assertEqual(block[256*512+ord("1")-32], 1)
            self.assertEqual(block[-100], ord("X"))
            exe[0x95308] = ord("s")
            with self.assertRaisesRegex(ValueError, "Platzhalter"):
                import_overlay.ceremony_data(path, exe)
            (path/"Pokal.pic").write_bytes(pic[:-1])
            with self.assertRaisesRegex(ValueError, "Pokalgrafik"):
                import_overlay.ceremony_data(path, exe)

    def test_result_cameras_reject_missing_and_invalid_records(self):
        with self.assertRaisesRegex(ValueError, "Unvollständige Zielkamera"):
            import_overlay.result_cameras(b"")
        with self.assertRaisesRegex(ValueError, "Ungültige Zielkamera"):
            import_overlay.result_cameras(bytes(0x96cd0+420))

    def test_result_strips_keep_indices_and_read_bottom_up_corners(self):
        def letters(height):
            data = bytearray(2124+height)
            data[:4] = b"LFT\0"
            data[10] = height
            for i in range(224):
                struct.pack_into("<H", data, 1676+i*2, 1)
            data[2124:] = bytes([192])*height
            return data

        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            (path/"Baltazar/data").mkdir(parents=True)
            (path/"fonts").mkdir()
            for name, colour in (("red_lite", 192), ("red_grey", 64), ("bluelite", 200)):
                font = letters(15)
                font[2124:] = bytes([colour])*15
                (path/f"Baltazar/data/{name}.lft").write_bytes(font)
            (path/"fonts/small.LFT").write_bytes(letters(12))
            (path/"Baltazar/data/red_dark.lft").write_bytes(letters(15).replace(b"\xc0"*15, b"\x80"*15))
            icons = bytearray(846+256*412)
            struct.pack_into("<HH", icons, 6, 256, 412)
            icons[846+80*256+228] = 220
            (path/"N_sysgfx.pic").write_bytes(icons)
            background = bytearray(0x9358)
            background[10*16] = 240
            background[-24:] = bytes(range(24))
            (path/"menubkg.dat").write_bytes(background)
            exe = bytearray(0x96510)
            exe[0x7ae80:0x7aeac] = b"ABC\0"*11
            exe[0x93c26:0x93c29] = b"ABC"
            exe[0x93e5d:0x93e60] = b"ABC"
            exe[0x93cde:0x93ce1] = b"ABC"
            exe[0x93d96:0x93d99] = b"ABC"
            exe[0x9402a:0x9402d] = b"ABC"
            exe[0x949c4:0x949c8] = b"A\xb4BC"
            exe[0x94c1c:0x94c1f] = b"ABC"
            exe[0x9363a:0x9363d] = b"ABC"
            exe[0x935fe:0x93601] = b"ABC"
            for p in (0x935c2, 0x935e0, 0x93658, 0x93676, 0x93ab6, 0x939fe):
                exe[p:p+3] = b"ABC"
            # Match the 93-pixel CD row with six synthetic 15-pixel letters.
            exe[0x9361c:0x93625] = b"KKKKKKABC"
            for name in ("red_lite", "red_dark", "red_grey"):
                file = path/f"Baltazar/data/{name}.lft"
                font = bytearray(file.read_bytes())
                struct.pack_into("<H", font, 1676+2*(ord("K")-32), 15)
                font.extend(font[-15:]*14)
                file.write_bytes(font)
            data = import_overlay.results_sheet(path, exe)
            self.assertEqual(len(data), 12+320*1098)
            self.assertEqual(data[:12], bytes([1])*12)
            sheet = data[12:]
            self.assertEqual(sheet[80*320+228], 220)
            self.assertEqual(sheet[224*320], 240)
            self.assertEqual(sheet[312*320+16:336*320:320], bytes(range(24)))
            self.assertEqual(sheet[340*320+159], 192)
            self.assertEqual(sheet[360*320+159], 192)
            for y in (372, 388, 412, 432):
                self.assertEqual(sheet[y*320+159], 192)
            self.assertEqual(sheet[448*320], 240)
            self.assertEqual(sheet[552*320+159], 192)
            for y, first, second in [(584, 192, 128), (642, 128, 192)]:
                self.assertEqual(sheet[(y+12)*320+64], first)
                self.assertEqual(sheet[(y+31)*320+64], second)
            for y, colour in ((750, 128), (850, 192), (950, 64)):
                self.assertEqual(sheet[(y+31)*320+70], colour)
                self.assertEqual(sheet[(y+69)*320+193], 200)
            for y in (1050, 1074):
                self.assertEqual(sheet[(y+4)*320+159], 192)
            exe[0x9361c] = 0
            with self.assertRaisesRegex(ValueError, "Pausenmenü"):
                import_overlay.results_sheet(path, exe)
            (path/"menubkg.dat").write_bytes(background[:-1])
            with self.assertRaisesRegex(ValueError, "Ergebnisgrafik"):
                import_overlay.results_sheet(path, exe)

    def test_track_maps_keep_transparency_and_menu_colours(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)/"Baltazar"/"data"
            path.mkdir(parents=True)
            pic = bytearray(846+115*693)
            struct.pack_into("<HH", pic, 6, 115, 693)
            pic[846+115*99] = 2
            (path/"Trk_spr.pic").write_bytes(pic)
            (path/"Menu.col").write_bytes(bytes(8)+bytes(range(256))*3)
            maps = local_game.track_maps(Path(temp))
            self.assertEqual(maps[:4], bytes((0, 1, 2, 0)))
            offset = 4*115*99
            self.assertEqual(maps[offset:offset+4], bytes((6, 7, 8, 255)))
            (path/"Trk_spr.pic").write_bytes(pic[:-1])
            with self.assertRaises(ValueError):
                local_game.track_maps(Path(temp))

    def test_instrument_glass_preserves_frame_and_transparent_edges(self):
        sheet = bytearray(1024*256)
        rgba = bytearray([40, 30, 20, 255])*len(sheet)
        for x, y in ((12, 90), (175, 6), (176, 120), (175, 70)):
            pos = y*1024+x
            sheet[pos:pos+4] = bytes((0, 2, 9, 229))
            rgba[pos*4+3] = 0
        import_overlay.instrument_glass(sheet, rgba)
        for x, y in ((12, 90), (175, 6), (176, 120), (175, 70)):
            pos = y*1024+x
            alpha = rgba[pos*4+3:pos*4+16:4]
            self.assertEqual(alpha[0], 0)
            self.assertEqual(alpha[3], 255)
            if y == 70:
                self.assertEqual(alpha[1:3], bytes([255, 255]))
            else:
                self.assertLess(0, alpha[1])
                self.assertLess(alpha[1], alpha[2])
                self.assertLess(alpha[2], 255)

    def test_particle_masks_preserve_shade_rows(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "GENERAL"
            path.mkdir()
            for name, value in (("BOOM", 213), ("EXSMOKE", 0), ("SMOKE", 155), ("DARKSMOK", 34)):
                (path / (name+".TEX")).write_bytes(bytes([value])*256*(128 if value == 34 else 256))
            data = import_overlay.particle_masks(path.parent)
            self.assertEqual(len(data), 256*896)
            self.assertEqual(data[::65536], bytes((213, 0, 155, 34)))
            (path / "BOOM.TEX").write_bytes(data[:65535])
            with self.assertRaises(ValueError):
                import_overlay.particle_masks(path.parent)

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

    def test_start_signal_frames(self):
        pic = bytearray(846+227*271)
        struct.pack_into("<HH", pic, 6, 227, 271)
        for i in range(4):
            pic[846+(139+i*33)*227+123] = 2*i+1
            pic[846+(172+i*33)*227-1] = 2*i+2
        lights = list(import_overlay.start_lights(pic))
        self.assertEqual(lights, [bytes([j])+bytes(104*33-2)+bytes([j+1]) for j in (1, 3, 5, 7)])
        with self.assertRaises(ValueError):
            list(import_overlay.start_lights(pic[:-1]))

    def test_splash_strip_uses_frame_table_and_opacity(self):
        image = bytearray(256*256)
        exe = bytearray(0x966e0+11*16)
        for i in range(11):
            x, y = 64*(i%4), 64*(i//4)
            struct.pack_into("<4I", exe, 0x966e0+(10-i)*16, x, y, x+64, y+64)
            image[y*256+x] = 63-i
        strip = import_overlay.splash_frames(image, exe)
        self.assertEqual(len(strip), 11*4096)
        self.assertEqual(strip[-4096:], bytes([255])+bytes(4095))
        self.assertEqual(strip[0], 8*255//18)
        for bad in (image[:-1], bytes([45])+image[1:]):
            with self.assertRaises(ValueError):
                import_overlay.splash_frames(bad, exe)
        exe[0x966e0] = 1
        with self.assertRaises(ValueError):
            import_overlay.splash_frames(image, exe)

    def test_pursuit_markers_and_notice_validation(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            (path/"fonts").mkdir()
            pic = bytearray(846+227*271)
            struct.pack_into("<HH", pic, 6, 227, 271)
            pic[0x7e98+2*12+2*17*227] = 193
            pic[0x3a1+4*24+23*227] = 228
            pic[0xbae4] = 250
            (path/"N_pangfx.pic").write_bytes(pic)
            pos = bytearray(2124+36*66)
            pos[10] = 66
            struct.pack_into("<H", pos, 1676+2*15, 36)
            pos[-1] = 42
            (path/"fonts/POS_H.LFT").write_bytes(pos)
            (path/"fonts/small.LFT").write_bytes(b"")
            exe = bytearray(0x98000)
            exe[0x97eb4:0x97eb8] = b"LAST"
            exe[0x979c0:0x979c6] = b"%s OUT"
            for i in range(11):
                exe[0x7aea8-i*4:0x7aeab-i*4] = b"CAR"
            with patch.object(import_overlay, "result_glyph", return_value=(8, 12, bytes(96))):
                block = import_overlay.pursuit_data(path, exe)
                self.assertEqual(len(block), 256*160+96+13*32)
                self.assertEqual([block[i] for i in (120, 17*256+216, 132, 105*256+35)], [193, 228, 250, 42])
                exe[0x979c0] = 0
                with self.assertRaisesRegex(ValueError, "Verfolgertexte"):
                    import_overlay.pursuit_data(path, exe)

    def test_splash_sample_preserves_unsigned_pcm(self):
        patch = bytearray(335)
        patch[:11] = b"GF1PATCH110"
        patch[294] = 98
        struct.pack_into("<3IH", patch, 247, 3, 0, 0, 22050)
        patch.extend([0, 128, 255])
        with wave.open(BytesIO(local_game.effect_sound(patch))) as sample:
            self.assertEqual((sample.getnchannels(), sample.getsampwidth(), sample.getframerate()), (1, 1, 22050))
            self.assertEqual(sample.readframes(3), bytes([0, 128, 255]))
        for bad in (patch[:-1], patch+b"x", b"X"+patch[1:]):
            with self.assertRaises(ValueError):
                local_game.effect_sound(bad)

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
