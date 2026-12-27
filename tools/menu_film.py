"""Rasterize the local PFM menu animation once, in PSQ playback order."""
from math import ceil
import struct
import zlib

WIDTH, HEIGHT = 320, 200
PAGE = 256 * 256
TEXTURES = ("canada", "cars", "divspr", "light", "smoke", "darksmok", "boom", "exsmoke")
FORMATS = {7: "<4H", 15: "<3HB", 17: "<4H", 18: "<4HB", 19: "<3HBB"}


def commands(block):
    pos = 0
    while pos < len(block):
        op = block[pos]
        pos += 1
        if op == 255 and pos == len(block):
            return
        if op not in FORMATS or pos == len(block):
            raise ValueError(f"Unbekannter PFM-Befehl {op}")
        fmt = FORMATS[op]
        end = pos+1+struct.calcsize(fmt)*block[pos]
        if end > len(block):
            raise ValueError("Unvollständige PFM-Zeichenliste")
        for record in struct.iter_unpack(fmt, block[pos+1:end]):
            yield op, record
        pos = end
    raise ValueError("Fehlendes Ende der PFM-Zeichenliste")


def decode(data, sequence):
    pos = 0
    frames = []
    points = uv = sprites = None
    while pos+8 <= len(data):
        tag, size = struct.unpack_from("<4sI", data, pos)
        pos += 8
        block = memoryview(data)[pos:pos+size]
        pos += size
        if tag == b"lixx" and not size and pos == len(data):
            break
        if tag == b"li01" and points is None:
            points = list(struct.iter_unpack("<hh", block))
        elif tag == b"li00" and points:
            frames.append((points, list(commands(block))))
            points = None
        elif tag == b"li02":
            uv = list(struct.iter_unpack("<6HI", block))
        elif tag == b"li03":
            sprites = list(struct.iter_unpack("<hh6H", block))
        else:
            raise ValueError(f"Unerwarteter PFM-Block {tag!r}")
    else:
        raise ValueError("Unvollständiger Menüfilm")
    if points is not None or not frames or uv is None or sprites is None:
        raise ValueError("Fehlende PFM-Bilddaten")
    ordered = []
    for start, count, flags in struct.iter_unpack("<3I", sequence):
        if flags or not count or start+count > len(frames) or len(ordered)+count > len(frames):
            raise ValueError("Ungültiger PSQ-Ausschnitt")
        ordered.extend(frames[start:start+count])
    if not ordered:
        raise ValueError("Leere PSQ-Schnittliste")
    return ordered, uv, sprites


def spans(a, b, c):
    """16 subpixels per pixel. Sample at the lower right, omit the far edges."""
    (x0,y0), (x1,y1), (x2,y2) = sorted((a,b,c), key=lambda p: p[1])
    slope = (x2-x0)/(y2-y0)
    for x, y, end_x, end_y in ((x0,y0,x1,y1), (x1,y1,x2,y2)):
        if y == end_y:
            continue
        step = (end_x-x)/(end_y-y)
        for row in range(max(0, ceil(y/16)-1), min(HEIGHT, ceil(end_y/16)-1)):
            sample = (row+1)*16
            left = x0+(sample-y0)*slope
            right = x+(sample-y)*step
            if left > right:
                left, right = right, left
            first, last = max(0, ceil(left/16)-1), min(WIDTH, ceil(right/16)-1)
            if first < last:
                yield row, first, last


def sprite(buf, points, record, sprites, textures, shade):
    index, sx, sy, point = record
    cx, cy, u, v, end_u, end_v, page, _ = sprites[index]
    if not (u <= end_u <= 256 and v <= end_v <= 256 and page < len(textures)//PAGE):
        raise ValueError("Ungültiges PFM-Sprite")
    px, py = points[point]
    x, y = px/16-cx*sx/256, py/16-cy*sy/256
    cols = range(max(0, ceil(x)), min(WIDTH, ceil(x+(end_u-u)*sx/256)))
    for row in range(max(0, ceil(y)), min(HEIGHT, ceil(y+(end_v-v)*sy/256))):
        base = page*PAGE+(v+int((row-y)*256/sy))*256+u
        for col in cols:
            value = textures[base+int((col-x)*256/sx)]
            if value:
                dest = row*WIDTH+col
                buf[dest] = shade[value*256+buf[dest]]


def render(frame, uv, sprites, textures, shade):
    points, records = frame
    buf = bytearray(WIDTH*HEIGHT)
    for op, record in records:
        if op == 7:
            sprite(buf, points, record, sprites, textures, shade)
            continue
        ia, ib, ic, value = record[:4]
        a, b, c = points[ia], points[ib], points[ic]
        x, y = a
        dx1, dy1 = b[0]-x, b[1]-y
        dx2, dy2 = c[0]-x, c[1]-y
        det = dx1*dy2-dx2*dy1
        if not det:
            continue
        if op in (17, 18):
            u,v,u1,v1,u2,v2,page = uv[value]
            if page >= len(textures)//PAGE:
                raise ValueError("Ungültige PFM-Texturseite")
            # UV coordinates have 8 fractional bits. Step horizontally in 16.16.
            ux, uy = ((u1-u)*dy2-(u2-u)*dy1)/det, ((u2-u)*dx1-(u1-u)*dx2)/det
            vx, vy = ((v1-v)*dy2-(v2-v)*dy1)/det, ((v2-v)*dx1-(v1-v)*dx2)/det
            du, dv = round(ux*4096), round(vx*4096)
            base = page*PAGE
            blend = op == 18 and not record[4]
        for row, first, last in spans(a,b,c):
            start, end = row*WIDTH+first, row*WIDTH+last
            if op == 19:
                buf[start:end] = buf[start:end].translate(shade[value*256:(value+1)*256])
            elif op == 15:
                buf[start:end] = bytes([value])*(last-first)
            else:
                dx, dy = (first+1)*16-x, (row+1)*16-y
                s = int((u+dx*ux+dy*uy)*256)
                t = int((v+dx*vx+dy*vy)*256)
                for dest in range(start, end):
                    pixel = textures[base+((t>>8)&0xff00)+((s>>16)&255)]
                    if op == 17 or pixel:
                        buf[dest] = shade[pixel*256+buf[dest]] if blend else pixel
                    s += du
                    t += dv
    return buf


def indexed_png(pixels, palette):
    def chunk(tag, data):
        return struct.pack(">I", len(data))+tag+data+struct.pack(">I", zlib.crc32(tag+data))

    rows = b"".join(b"\0"+pixels[i:i+WIDTH] for i in range(0, len(pixels), WIDTH))
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", WIDTH, HEIGHT, 8, 3, 0, 0, 0))
            + chunk(b"PLTE", palette) + chunk(b"IDAT", zlib.compress(rows, 3)) + chunk(b"IEND", b""))


def write(source, output):
    menu = source / "Baltazar/data"
    palette = (menu / "Menu.col").read_bytes()[8:]
    shade = (source / "LEVELS/Canada/canada.shd").read_bytes()
    if len(palette) != 768 or len(shade) != PAGE:
        raise ValueError("Fehlende Farbtabelle für den Menüfilm")
    frames, uv, sprites = decode((menu / "test.pfm").read_bytes(), (menu / "Default.psq").read_bytes())
    textures = bytearray()
    for name in TEXTURES:
        data = (menu / "textures" / (name+".tex")).read_bytes()[:16*PAGE]
        textures.extend(data.ljust(ceil(len(data)/PAGE)*PAGE, b"\0"))
    with output.open("wb") as stream:
        stream.write(struct.pack("<I", len(frames)))
        for frame in frames:
            png = indexed_png(render(frame, uv, sprites, textures, shade), palette)
            stream.write(struct.pack("<I", len(png)))
            stream.write(png)


# Blei_win.exe 0x47dc48, 0x412430 and the CDP dispatch table at 0x499b4d.
INTRO = ("Ign1", "Ign2", "Fun3_0", "Fun3_1", "Fun3_2", "Fun3_3")


def cdp_frames(data):
    """Expand a CDP 1.00 stream. Skips retain pixels of the preceding frame."""
    if len(data) < 784:
        raise ValueError("Unvollständiger CDP-Kopf")
    tag, version, count, loop, width, height, colors = struct.unpack_from("<4s6H", data)
    if (tag, version, loop, width, height, colors) != (b"CDP\0", 100, 0, WIDTH, HEIGHT, 256) or not 1 <= count <= 4096:
        raise ValueError("Unbekanntes CDP-Format")
    pixels = bytearray(WIDTH*HEIGHT)
    pos = 784

    def read(size=1):
        nonlocal pos
        if pos+size > len(data):
            raise ValueError("Unvollständiger CDP-Befehl")
        pos += size
        return data[pos-1] if size == 1 else data[pos-2]+256*data[pos-1]

    for _ in range(count):
        cursor = 0
        while True:
            op = read()
            if op == 255:
                break
            if op < 247:
                length, color = 1, read() if op == 246 else op
            elif op <= 250:
                length, color = op-245, None
            else:
                length = read(2 if op in (252, 254) else 1)
                color = read() if op >= 253 else None
            if not length or cursor+length > len(pixels):
                raise ValueError("Ungültige CDP-Lauflänge")
            if color is not None:
                pixels[cursor:cursor+length] = bytes([color])*length
            cursor += length
        yield bytes(pixels)
    if pos != len(data):
        raise ValueError("Unerwartete Daten nach dem letzten CDP-Bild")


def write_intro(source, output):
    menu = source / "Baltazar/data"
    with output.open("wb") as stream:
        stream.write(bytes(4))
        count = 0
        for name in INTRO:
            data = (menu / (name+".cdp")).read_bytes()
            palette = data[16:784]
            for pixels in cdp_frames(data):
                frame = indexed_png(pixels, palette)
                stream.write(struct.pack("<I", len(frame)))
                stream.write(frame)
                count += 1
        stream.seek(0)
        stream.write(struct.pack("<I", count))
