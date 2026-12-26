import struct
import unittest

from tools import menu_film as film


def block(tag, payload=b""):
    return struct.pack("<4sI", tag, len(payload))+payload


def clip(value):
    vertices = struct.pack("<6h", 0, 0, 80, 0, 0, 80)
    draw = struct.pack("<2B3H2B", 15, 1, 0, 1, 2, value, 255)
    return block(b"li01", vertices)+block(b"li00", draw)


class MenuFilm(unittest.TestCase):
    def setUp(self):
        self.data = clip(7)+clip(9)+block(b"li02")+block(b"li03")+block(b"lixx")
        self.sequence = struct.pack("<6I", 1, 1, 0, 0, 1, 0)
        self.points = [(0, 0), (80, 0), (0, 80)]

    def test_cut_order_and_edges(self):
        frames, uv, sprites = film.decode(self.data, self.sequence)
        for frame, value in zip(frames, (9, 7), strict=True):
            pixels = film.render(frame, uv, sprites, b"", b"")
            self.assertEqual(pixels[:4], bytes([value, value, value, 0]))
            self.assertEqual(pixels.count(value), 6)

    def test_invalid_film(self):
        for data, sequence in ((self.data[:-1], self.sequence), (self.data, struct.pack("<3I", 1, 2, 0)),
                               (self.data, b""), (block(b"li01")+self.data, self.sequence)):
            with self.assertRaises(ValueError):
                film.decode(data, sequence)
        for bad in (b"\x00", b"\x07\x01\xff", b"\x11\x00", b"\xff\xff"):
            with self.assertRaises(ValueError):
                list(film.commands(bad))

    def test_texture_and_mask(self):
        uv = [(0, 0, 1280, 0, 0, 1280, 0)]
        texture = bytearray(film.PAGE)
        texture[257] = 4
        for op, second in ((17, 0), (18, 8)):
            commands = [(15, (0, 1, 2, 8)), (op, (0, 1, 2, 0, 1))]
            pixels = film.render((self.points, commands), uv, [], texture, b"")
            self.assertEqual(pixels[:2], bytes([4, second]))

    def test_shadows_and_sprite_clipping(self):
        shade = bytearray(film.PAGE)
        shade[256+8] = 3
        shade[512+3] = 4
        texture = bytearray(film.PAGE)
        texture[257] = 2
        sprites = [(1, 1, 0, 0, 2, 2, 0, 0)]
        commands = [(15, (0, 1, 2, 8)), (19, (0, 2, 1, 1, 0)), (7, (0, 256, 256, 0))]
        pixels = film.render((self.points, commands), [], sprites, texture, shade)
        self.assertEqual(pixels[:2], bytes([4, 3]))
        self.assertEqual(pixels[-1], 0)
