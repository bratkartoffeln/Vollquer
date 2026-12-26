"""Decode the supplied German high-resolution panels, digits and 4x4 effects."""
import struct


def effect_pixels(sheet, rgba, left, top, height, layers):
    """Soften coverage inside each tile, never mixing adjacent animation frames."""
    for y in range(top, top+height):
        for x in range(left, left+256):
            pos = y*1024+x
            pixel = sheet[pos]
            if not pixel:
                continue
            r, g, b = rgba[pos*4:pos*4+3]
            if layers == "mist":
                r, g, b = 216, 240, 249
                alpha = {46: 52, 47: 108, 48: 168, 49: 215}.get(pixel, 64)
            elif layers == "smoke":
                if 34 <= pixel <= 44:
                    r, g, b = 92, 83, 78
                    alpha = (45-pixel)*13
                else:
                    alpha = 90
            else:
                alpha = {219: 65, 220: 116, 221: 178}.get(pixel, 235)
            neighbors = sum(1 for dx, dy in ((1,0),(-1,0),(0,1),(0,-1))
                            if 0 <= x%64+dx < 64 and 0 <= y%64+dy < 64
                            and sheet[pos+dx+1024*dy])
            rgba[pos*4:pos*4+4] = bytes((r, g, b, alpha*(neighbors+1)//5))


def splash_frames(data, exe):
    """Read the water impact strip in the order used by the Windows renderer."""
    offset = 0x966E0
    if len(data) != 256*256 or len(exe) < offset+11*16:
        raise ValueError("Fehlende Gischtgrafik")
    frames = bytearray()
    for i in range(11):
        x, y, right, bottom = struct.unpack_from("<4I", exe, offset+i*16)
        if x%64 or y%64 or (right, bottom) != (x+64, y+64) or right > 256 or bottom > 256:
            raise ValueError("Ungültiges Gischtbild")
        for row in range(y, bottom):
            for value in data[row*256+x:row*256+right]:
                if value and not 46 <= value <= 63:
                    raise ValueError("Unbekannte Gischtfarbe")
                frames.append((value-45)*255//18 if value else 0)
    return bytes(frames)


def turbo_frames(data):
    """Five 33-pixel stars between the ring sprites and the arrow row."""
    if len(data) != 256*256:
        raise ValueError("Ungültige Effektgrafik")
    return b"".join(data[y*256:y*256+165] for y in range(84, 117))


def return_stars(stars):
    """Use the original star intensities with the blue-white respawn colours."""
    colors = {71: (3, 54, 117, 60), 72: (5, 85, 180, 90), 73: (10, 112, 218, 125),
              74: (23, 140, 235, 165), 75: (50, 163, 247, 185), 76: (78, 179, 255, 205),
              77: (110, 211, 255, 230), 158: (183, 238, 255, 246), 159: (255, 255, 255, 255)}
    return b"".join(bytes(colors.get(p, (0, 0, 0, 0))) for p in stars)


def start_lights(pic):
    if len(pic) != 846+227*271 or struct.unpack_from("<HH", pic, 6) != (227, 271):
        raise ValueError("Unbekannte Startampel")
    for frame in range(4):
        yield b"".join(pic[846+227*y+123:846+227*(y+1)] for y in range(139+frame*33, 172+frame*33))


def particle_masks(folder):
    """Preserve the indices used as SHD rows, including transparent zero."""
    masks = bytearray()
    for name, rows in (("BOOM", 256), ("EXSMOKE", 256), ("SMOKE", 256), ("DARKSMOK", 128)):
        data = (folder / "GENERAL" / (name+".TEX")).read_bytes()
        if len(data) != 256*rows:
            raise ValueError(f"Unbekannte Effektgröße für {name}")
        masks.extend(data)
    return bytes(masks)


def instrument_glass(sheet, rgba):
    """The low indices inside the gauges describe glass and its highlights."""
    # Approximate transmission from the supplied picture. Leave the bezel,
    # numerals and the illuminated lightning symbol at their palette colours.
    for left, top, width, height in ((0, 72, 158, 130), (161, 0, 45, 44), (161, 88, 45, 111)):
        for y in range(top, top+height):
            for x in range(left, left+width):
                pos = y*1024+x
                index = sheet[pos]
                if 1 <= index <= 9:
                    alpha = (20, 28, 35, 44, 54, 72, 95, 155, 235)[index-1]
                    rgba[pos*4:pos*4+4] = bytes((244, 241, 252, alpha))


def panel_indices(folder):
    sheet = bytearray(1024*512)

    def put(x, y, w, h, pixels):
        if len(pixels) != w*h or x+w > 1024 or y+h > 512:
            raise ValueError("Ungültige Grafik")
        for j in range(h):
            pos = (j+y)*1024+x
            sheet[pos:pos+w] = pixels[j*w:(j+1)*w]

    for i, name in enumerate(("H_pan1", "H_pan2", "H_signs")):
        pic = (folder / (name+".pic")).read_bytes()
        width, height = struct.unpack_from("<HH", pic, 6)
        if (width, height) != (256, 320 if i == 1 else 256):
            raise ValueError("Unbekanntes Grafikformat")
        put(i*256, 0, width, height, pic[846:])
    for name, x, y in (("BOOM", 768, 0), ("EXSMOKE", 768, 256), ("SMOKE", 0, 256)):
        put(x, y, 256, 256, (folder / "GENERAL" / (name+".TEX")).read_bytes())
    for i, light in enumerate(start_lights((folder / "N_pangfx.pic").read_bytes())):
        put(544+104*(i%2), 400+33*(i//2), 104, 33, light)
    stars = turbo_frames((folder / "GENERAL/DIVSPR.TEX").read_bytes())
    put(544, 320, 165, 33, stars)
    for name, chars, y, height, step in (("SPEED", "0123456789", 320, 29, 18),
                                         ("YELLOW", "0123456789:-", 352, 24, 20),
                                         ("POS", "123456", 384, 66, 46)):
        font = (folder / "fonts" / (name+"_H.LFT")).read_bytes()
        if font[:4] != b"LFT\0" or font[10] != height:
            raise ValueError("Unbekannte Schrift")
        for j, char in enumerate(chars):
            slot = ord(char)-32
            offset = 2124+struct.unpack_from("<I", font, 12+4*slot)[0]
            width, = struct.unpack_from("<H", font, 1676+2*slot)
            if not 0 < width <= step:
                raise ValueError("Unbekannte Zeichenbreite")
            # Windows centres the glyph on the cell midpoint. Odd widths
            # (1, 4 and 7 in YELLOW_H) leave the extra pixel on the left.
            left = step//2-width//2
            put(256+j*step+left, y, width, height, font[offset:offset+width*height])
    return sheet, stars


def laurels(pic):
    """Three 89 x 84 finish badges, in rank order (Windows 0x41f0b4)."""
    if len(pic) != 846+242*172 or struct.unpack_from("<HH", pic, 6) != (242, 172):
        raise ValueError("Unbekannte Zielgrafik")
    return b"".join(pic[origin+242*y:origin+242*y+89] for y in range(84)
                    for origin in (0x3e7, 0x567e, 0x56d7))


def result_glyph(font, code, height):
    if len(font) < 2124 or font[:4] != b"LFT\0" or not 33 <= code < 128:
        raise ValueError("Unbekannte Ergebnisschrift")
    offset = 2124+struct.unpack_from("<i", font, 12+(code-32)*4)[0]
    width = struct.unpack_from("<H", font, 1676+(code-32)*2)[0]
    if (not 0 < width <= 16 or font[10] != height or offset < 2124
            or offset+width*height > len(font)):
        raise ValueError("Unbekanntes Ergebniszeichen")
    return width, height, font[offset:offset+width*height]


def joined_buttons(sheet, frame, x, y, sizes):
    """0x4011c0. Connect adjacent rows with a joint for their width difference."""
    def corner(x, y, offset, width=16):
        # 0x401730 blits 19 lines in reverse order, skipping transparent pixels.
        for j in range(19):
            start = offset+(18-j)*width
            for i, pixel in enumerate(frame[start:start+width]):
                if pixel:
                    sheet[(y+j)*320+x+i] = pixel

    for row, size in enumerate(sizes):
        for j in range(24):
            start = (y+8+row*19+j)*320+x
            sheet[start:start+size] = bytes([frame[0x9340+j]])*size
    corner(x-16, y, 0)
    corner(x+sizes[0], y, 0x130)
    for row, (prev, size) in enumerate(zip(sizes, sizes[1:]), 1):
        top = y+19*row
        corner(x-32, top, 0x4c0, 32)
        delta = prev-size
        if abs(delta) <= 15:
            joint = 0x44e0 if delta >= 0 else 0x6880
            corner(x+min(prev, size), top, joint+abs(delta)*32*19, 32)
        else:
            corner(x+prev, top, 0x390 if delta > 0 else 0x9210)
            corner(x+size, top, 0x8fb0 if delta > 0 else 0x130)
    corner(x-16, y+19*len(sizes), 0x260)
    corner(x+sizes[-1], y+19*len(sizes), 0x390)


# 0x401000 uses these PAN substitutions on the blue frame only.
BLUE_FRAME = bytes.maketrans(bytes.fromhex("c1 c3 c4 d5 d6 fd c0 c2"),
                             bytes.fromhex("f5 bd be b4 bb bc bd f4"))


def course_pages(folder, exe):
    """The selection has five to seven active rows, plus grey locked courses."""
    menu = folder / "Baltazar/data"
    light, dark, grey = [(menu / (name+".lft")).read_bytes()
                         for name in ("red_lite", "red_dark", "red_grey")]
    frame = (folder / "menubkg.dat").read_bytes()
    labels = [exe[p:p+20].split(b"\0")[0] for p in
              (0x7c2d8, 0x7c32c, 0x7c31c, 0x7c310, 0x7c304, 0x7c2f8, 0x7c2e8)]
    sizes = [sum(result_glyph(light, c, 15)[0] if c != 32 else 5 for c in text) for text in labels]
    if min(sizes) <= 0 or max(sizes) > 250 or len(frame) != 0x9358:
        raise ValueError("Unbekannte Streckenauswahl")
    atlas = bytearray()
    for unlocked in range(5, 8):
        for selected in range(unlocked):
            sheet = bytearray(320*203)
            joined_buttons(sheet, frame, 34, 51, sizes)
            for i, text in enumerate(labels):
                font = grey if i >= unlocked else light if i == selected else dark
                put_label(sheet, 34, 63+19*i, font, text)
            atlas.extend(sheet[:320*200])
    return bytes(atlas)


def put_label(sheet, x, y, font, text, height=15, space=5):
    for c in text:
        if c == 32:
            x += space
            continue
        w, h, glyph = result_glyph(font, c, height)
        for j in range(h):
            pos = (y+j)*320+x
            sheet[pos:pos+w] = glyph[j*w:(j+1)*w]
        x += w


def player_labels(folder, exe):
    font = (folder / "fonts/mini.LFT").read_bytes()
    sheet = bytearray(320*16)
    for i, p in enumerate((0x7bfa8, 0x7bf90)):
        text = exe[p:p+32].split(b"\0")[0]
        width = sum(result_glyph(font, c, 8)[0] if c != 32 else 2 for c in text)
        put_label(sheet, 160-width//2, 8*i, font, text, 8, 2)
    return bytes(sheet)


def record_sheet(folder, exe):
    """Native records controls, five fixed-width rows, quit dialogue and name font."""
    menu = folder / "Baltazar/data"
    red, light, blue, bright = [(menu / (name+".lft")).read_bytes()
                                for name in ("red_dark", "red_lite", "bluedark", "bluelite")]
    frame = (folder / "menubkg.dat").read_bytes()
    if len(frame) != 0x9358 or len(exe) < 0x90554:
        raise ValueError("Unbekannte Rekordgrafik")

    def label(offset):
        text = exe[offset:offset+20].split(b"\0")[0]
        if not text:
            raise ValueError("Fehlende Beschriftung der Rekordtafel")
        return text

    def width(text):
        return sum(result_glyph(light, c, 15)[0] if c != 32 else 5 for c in text)

    def put(x, y, font, text):
        put_label(sheet, x, y, font, text)

    def buttons(x, y, labels):
        sizes = [width(text) for text in labels]
        if max(sizes)+x+16 > 320:
            raise ValueError("Unbekannte Breite in der Rekordtafel")
        joined_buttons(sheet, frame, x, y, sizes)

    atlas = bytearray()
    for location in (0x7c338, 0x7c32c, 0x7c31c, 0x7c310, 0x7c304, 0x7c2f8, 0x7c2e8):
        for time_label in (0x90328, 0x90320):
            for selected in range(2):
                sheet = bytearray(320*80)
                left = [label(0x7bf78), label(0x90330)]
                right = [label(location), label(time_label)]
                buttons(26, 0, left)
                red_frame = sheet
                sheet = bytearray(320*80)
                buttons(142, 0, right)
                sheet = bytearray(b or r for b, r in zip(sheet.translate(BLUE_FRAME), red_frame))
                for i in range(2):
                    put(26, 12+19*i, light if i == selected else red, left[i])
                    put(142, 12+19*i, bright if i == selected else blue, right[i])
                atlas.extend(sheet[8*320:52*320])

    sheet = bytearray(320*120)
    for x, size in ((52, 15), (94, 45), (166, 102)):
        joined_buttons(sheet, frame, x, 0, [size]*5)
    sheet = sheet.translate(BLUE_FRAME)
    for i in range(5):
        number = str(i+1).encode()
        put(59-width(number)//2, 12+19*i, blue, number)
    atlas.extend(sheet[8*320:108*320])

    choices = [label(0x90544), label(0x9053c)]
    for selected in range(2):
        sheet = bytearray(320*200)
        buttons(109, 58, [label(0x7bcd4)])
        sheet = sheet.translate(BLUE_FRAME)
        put(109, 70, bright, label(0x7bcd4))
        buttons(140, 103, choices)
        for i, choice in enumerate(choices):
            put(140, 115+19*i, light if i == selected else red, choice)
        atlas.extend(sheet[60*320:160*320])

    sheet = bytearray(320*90)
    for code in range(33, 127):
        index = code-32
        if struct.unpack_from("<i", blue, 12+4*index)[0] != -1:
            put(16*(index%16), 15*(index//16), blue, bytes([code]))
    return bytes(atlas+sheet)


def front_pages(folder, exe):
    """One indexed layer per cursor position, including the German title."""
    menu = folder / "Baltazar/data"
    fonts = [(menu / name).read_bytes() for name in ("red_dark.lft", "red_lite.lft")]
    icons = (folder / "N_sysgfx.pic").read_bytes()
    frame = (folder / "menubkg.dat").read_bytes()
    pages = ((83, (0x9028c, 0x90280, 0x90274, 0x9026c, 0x90264)),
             (86, (0x90374, 0x90364, 0x90358, 0x90348)),
             (84, (0x90338, 0x7bf80)))
    if len(icons) != 846+256*412 or len(frame) != 0x9358:
        raise ValueError("Unbekannte Menügrafik")
    for x, offsets in pages:
        labels = [exe[p:p+30].split(b"\0")[0] for p in offsets]
        sizes = [sum(result_glyph(fonts[1], c, 15)[0] for c in label) for label in labels]
        if min(sizes) < 1 or max(sizes)+x+32 > 320:
            raise ValueError("Unbekannte Breite im Hauptmenü")
        sheet = bytearray(320*200)
        for j in range(58):
            pos = (j+2)*320+54
            sheet[pos:pos+215] = icons[0x874e+256*j:0x874e+256*j+215]
        joined_buttons(sheet, frame, x, 60, sizes)
        for selected in range(len(labels)):
            for row, label in enumerate(labels):
                pos = (72+19*row)*320+x
                for c in label:
                    width, _, glyph = result_glyph(fonts[row == selected], c, 15)
                    for j in range(15):
                        start = pos+j*320
                        sheet[start:start+width] = glyph[j*width:(j+1)*width]
                    pos += width
            yield bytes(sheet)


def results_sheet(folder, exe):
    """Assemble native 320-wide result strips. Keep the track PAN indices."""
    icons = (folder / "N_sysgfx.pic").read_bytes()
    frame = (folder / "menubkg.dat").read_bytes()
    large = (folder / "Baltazar/data/red_lite.lft").read_bytes()
    dark = (folder / "Baltazar/data/red_dark.lft").read_bytes()
    small = (folder / "fonts/small.LFT").read_bytes()
    if (len(icons) != 846+256*412 or struct.unpack_from("<HH", icons, 6) != (256, 412)
            or len(frame) != 0x9358 or len(exe) < 0x94c80):
        raise ValueError("Unbekannte Ergebnisgrafik")
    sheet = bytearray(320*1098)

    def put(x, y, w, h, pixels):
        if len(pixels) != w*h or not (0 <= x <= 320-w and 0 <= y <= 1098-h):
            raise ValueError("Ungültiger Ergebnisausschnitt")
        for j in range(h):
            pos = (j+y)*320+x
            sheet[pos:pos+w] = pixels[j*w:(j+1)*w]

    def glyph(font, code):
        return result_glyph(font, code, 12 if font is small else 15)

    def caption(x, y, font, text):
        glyphs = [glyph(font, c) if c != 32 else (4 if font is small else 5, 0, b"") for c in text]
        x -= sum(g[0] for g in glyphs)//2
        for w, h, pixels in glyphs:
            put(x, y, w, h, pixels)
            x += w

    def bar(x, y, length):
        # 0x4011c0. The corner tiles are stored bottom-up in pairs.
        for j in range(24):
            row = (10-j if j < 11 else 67-j)*16
            put(x, y+j, 16, 1, frame[row:row+16])
            put(x+16, y+j, length, 1, frame[0x9340+j:0x9341+j]*length)
            put(x+16+length, y+j, 16, 1, frame[row+304:row+320])

    put(0, 0, 256, 224, icons[846:846+256*224])
    for i in range(12):
        # The eleven three-letter driver codes are stored in reverse model order.
        start = 0x7aea8-i*4
        code = exe[start:start+3] if i < 11 else b"PL1"
        x, y = 72*(i%4), 224+24*(i//4)
        bar(x, y, 40)
        caption(x+37, y+4, large, code)
        # 0x43a238 centres the same lettering two pixels further left.
        bar(x, y+256, 40)
        caption(x+35, y+260, large, code)
    widths = bytearray()
    for i, c in enumerate(b"0123456789:-"):
        w, h, pixels = glyph(large, c)
        widths.append(w)
        put(i*16, 296, w, h, pixels)
    bar(0, 312, 95)
    bar(32, 336, 225)
    caption(160, 340, large, exe[0x93c26:0x93c44].split(b"\0")[0])
    caption(160, 360, small, exe[0x93e5d:0x93e8a].split(b"\0")[0])
    # Championship screens use a shorter points window and their own headings.
    for y, start in ((384, 0x93cde), (408, 0x93d96)):
        title = exe[start:start+30].split(b"\0")[0]
        width = sum(glyph(large, c)[0] if c != 32 else 5 for c in title)
        bar(144-width//2, y, width)
        caption(160, y+4, large, title)
    caption(160, 372, small, exe[0x949c4:0x94a28].split(b"\0")[0].replace(b"\xb4", b""))
    caption(160, 432, small, exe[0x9402a:0x94048].split(b"\0")[0])
    bar(0, 448, 22)
    # 0x43ad7e. Two lines in the small font and two selectable rows.
    # The German umlaut in the first line is an LFT character code.
    for y, start in ((552, 0x94c1c), (567, 0x94c4e)):
        caption(160, y, small, exe[start:start+50].split(b"\0")[0])
    options = [exe[p:p+30].split(b"\0")[0] for p in (0x9363a, 0x935fe)]
    lengths = [sum(glyph(large, c)[0] for c in text) for text in options]
    delta = lengths[0]-lengths[1]
    if abs(delta) > 14 or max(lengths) > 150:
        raise ValueError("Unbekannte Breite der Wiederholungsoptionen")

    for selected, y in enumerate((584, 642)):
        joined_buttons(sheet, frame, 63, y, lengths)
        for row, text in enumerate(options):
            font = large if row == selected else dark
            caption(64+lengths[row]//2, y+12+row*19, font, text)
    # 0x41f02a. Preserve the final 16 rows below the regular icon strip.
    for j in range(50):
        put(0, 700+j, 153, 1, icons[0xc14e+256*j:0xc14e+256*j+153])

    # 0x4383f0. Four joined buttons, plus a separate blue value. Keep
    # one strip per font so game code can select each row independently.
    def option(offset):
        value = exe[offset:offset+30].split(b"\0")[0]
        if not value:
            raise ValueError("Fehlender Text im Pausenmenü")
        return value

    labels = [option(p) for p in (0x935c2, 0x935e0, 0x935fe, 0x9361c)]
    sizes = [sum(glyph(large, c)[0] for c in label) for label in labels]
    grey = (folder / "Baltazar/data/red_grey.lft").read_bytes()
    blue = (folder / "Baltazar/data/bluelite.lft").read_bytes()
    if max(sizes) > 120 or sizes[3] != 93:
        raise ValueError("Unbekannte Breite im Pausenmenü")
    for style, font in enumerate((dark, large, grey)):
        y = 750+100*style
        joined_buttons(sheet, frame, 70, y, sizes)
        for row, label in enumerate(labels):
            caption(70+sizes[row]//2, y+12+row*19, font, label)
        value = option(0x93676 if style == 1 else 0x93658)
        width = sum(glyph(blue, c)[0] for c in value)
        if width > 111:
            raise ValueError("Unbekannte Breite der CD-Auswahl")
        joined_buttons(sheet, frame, 193, y+57, [width])
        for j in range(y+65, y+89):
            start = j*320+180
            sheet[start:start+width+29] = sheet[start:start+width+29].translate(BLUE_FRAME)
        caption(193+width//2, y+69, blue, value)
    # 0x4388c0. The parentheses have no glyph or advance in red_lite.
    for y, start in ((1050, 0x93ab6), (1074, 0x939fe)):
        label = option(start).replace(b"(", b"").replace(b")", b"")
        width = sum(glyph(large, c)[0] if c != 32 else 5 for c in label)
        bar(145-width//2, y, width)
        caption(160, y+4, large, label)
    return bytes(widths+sheet)


def result_cameras(exe):
    """0x4371ec selects three five-float views per course, one per score page."""
    views = bytearray()
    for i in range(21):
        start = 0x96cd0+20*i
        row = exe[start:start+20]
        if len(row) != 20:
            raise ValueError("Unvollständige Zielkamera")
        x, y, z, pitch, yaw = struct.unpack("<5f", row)
        if not (0 < x < 51200 and 0 < z < 51200 and -10000 < y < 10000
                and 0 < pitch < 1.571 and 0 <= yaw < 6.284):
            raise ValueError("Ungültige Zielkamera")
        views.extend(row)
    return bytes(views)


def ceremony_data(folder, exe):
    """0x41f147 and 0x43b067. Four rows of trophies and the German small font."""
    pic = (folder / "Pokal.pic").read_bytes()
    if len(pic) != 846+207*426 or struct.unpack_from("<HH", pic, 6) != (207, 426):
        raise ValueError("Unbekannte Pokalgrafik")
    font = (folder / "fonts/small.LFT").read_bytes()
    texts = []
    for offset, size, count in ((0x95235, 35, 7), (0x94e88, 30, 4), (0x95728, 40, 1),
                                (0x95836, 35, 2), (0x9402a, 50, 1), (0x9476c, 100, 1)):
        for i in range(count):
            value = exe[offset+i*size:offset+(i+1)*size].split(b"\0")[0]
            if not value or any(c < 32 or c >= 127 for c in value):
                raise ValueError("Unbekannter Text der Siegerehrung")
            texts.append(value)
    for i, value in enumerate(texts):
        token = {2: b"%s", 6: b"%d", 11: b"%s"}.get(i, b"")
        if value.count(b"%") != int(bool(token)) or token not in value:
            raise ValueError("Ungültiger Platzhalter der Siegerehrung")

    # The bottom six rows of tiles hold LFT glyphs. Preserve index zero and PAN masks.
    atlas = bytearray(256*512)
    for y in range(426):
        atlas[y*256:y*256+207] = pic[846+y*207:846+(y+1)*207]
    widths = bytearray(96)
    widths[0] = 4
    letters = b"".join(texts).replace(b"%s", b"").replace(b"%d", b"0123456789")
    for code in set(letters) - {32}:
        w, h, pixels = result_glyph(font, code, 12)
        widths[code-32] = w
        base = (426+12*((code-32)//16))*256+16*(code%16)
        for j in range(h):
            atlas[base+j*256:base+j*256+w] = pixels[j*w:(j+1)*w]
    return bytes(atlas+widths)+b"".join(value.ljust(100, b"\0") for value in texts)


def pursuit_data(folder, exe):
    """0x41ee85. Original course markers and the elimination animation."""
    pic = (folder / "N_pangfx.pic").read_bytes()
    if len(pic) != 846+227*271 or struct.unpack_from("<HH", pic, 6) != (227, 271):
        raise ValueError("Unbekannte Verfolgergrafik")
    atlas = bytearray(256*160)

    def put(x, y, w, h, offset, source=pic, stride=227):
        for j in range(h):
            start = offset+j*stride
            row = source[start:start+w]
            if len(row) != w:
                raise ValueError("Unvollständige Verfolgergrafik")
            atlas[(y+j)*256+x:(y+j)*256+x+w] = row

    for i in range(11):
        put(i*12, 0, 12, 17, 0x7e98+(i//4)*12+(i%4)*17*227)
    put(132, 0, 17, 12, 0xbae4)
    for i in range(10):
        put(i*24, 17, 24, 23, 0x3a1+(i//5)*23*227+(i%5)*24)
    pos = (folder / "fonts/POS_H.LFT").read_bytes()
    slash = ord("/")-32
    if len(pos) < 2124 or pos[10] != 66 or struct.unpack_from("<H", pos, 1676+2*slash)[0] != 36:
        raise ValueError("Unbekannter Schrägstrich")
    put(0, 40, 36, 66, 2124+struct.unpack_from("<I", pos, 12+4*slash)[0], pos, 36)

    labels = [exe[p:p+32].split(b"\0")[0] for p in (0x97eb4, 0x979c0)]
    labels += [exe[0x7aea8-i*4:0x7aeab-i*4] for i in range(11)]
    if (any(not s or len(s)>=32 or not all(32<=c<127 for c in s) for s in labels)
            or not labels[1].startswith(b"%s ") or b"%" in labels[1][2:]):
        raise ValueError("Unbekannte Verfolgertexte")
    font = (folder / "fonts/small.LFT").read_bytes()
    widths = bytearray(96)
    widths[0] = 4
    for code in set(b"".join(labels).replace(b"%s", b"")+b"ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")-{32}:
        w, h, pixels = result_glyph(font, code, 12)
        widths[code-32] = w
        put(48+((code-32)%12)*16, 40+((code-32)//12)*12, w, h, 0, pixels, w)
    return bytes(atlas+widths)+b"".join(s.ljust(32, b"\0") for s in labels)


def instrument_data(folder, exe, tracks):
    """High-resolution windows, offsets, masks and track-specific PAN colours."""
    rectangles = exe[0x96110:0x96340]  # 0x497910, 35 rectangles
    offsets = exe[0x964a0:0x96510]  # 0x497ca0, 28 screen parameters
    labels = exe[0x963a0:0x963c0]  # 0x497ba0, 8 text offsets
    if len(rectangles) != 560 or len(offsets) != 112 or len(labels) != 32:
        raise ValueError("Unvollständige Instrumentendaten")
    for x, y, w, h in struct.iter_unpack("<4i", rectangles):
        if not (0 <= x < x+w <= 256 and 0 <= y < y+h <= 320):
            raise ValueError("Ungültiger Instrumentenausschnitt")
    if struct.unpack_from("<4i", rectangles, 48) != (0, 72, 157, 130):
        raise ValueError("Unbekannte Instrumentenversion")
    sheet, _ = panel_indices(folder)
    data = bytearray(b"VQP9"+rectangles+offsets+labels+sheet)
    files = {(p.stem.lower(), p.suffix.lower()): p for p in (folder / "LEVELS").glob("*/*")}
    for track in tracks:
        colors = files[track, ".col"].read_bytes()[8:]
        pan = files[track, ".pan"].read_bytes()
        if len(pan) != 65536 or len(colors) != 768:
            raise ValueError(f"Ungültige Instrumentenpalette für {track}")
        # The filled gauge is drawn using row 215 before the glass is applied.
        if len(set(pan[215*256:216*256])) != 1:
            raise ValueError("Ungültige Turbofarbe")
        data.append(pan[215*256])
        pixels = bytearray(3*65536)
        for channel in range(3):
            pixels[channel::3] = pan.translate(colors[channel::3])
        data.extend(pixels)
    data.extend(laurels((folder / "N_sysg_2.pic").read_bytes()))
    data.extend(results_sheet(folder, exe))
    data.extend(result_cameras(exe))
    data.extend(ceremony_data(folder, exe))
    data.extend(pursuit_data(folder, exe))
    return bytes(data)


def overlay(folder):
    palette = (folder / "sys.col").read_bytes()[8:]
    if len(palette) != 768:
        raise ValueError("Ungültige Systempalette")
    sheet, stars = panel_indices(folder)
    rgba = bytearray(len(sheet)*4)
    for i in range(3):
        rgba[i::4] = sheet.translate(palette[i::3])
    rgba[3::4] = sheet.translate(b"\0"+b"\xff"*255)
    instrument_glass(sheet, rgba)
    effect_pixels(sheet, rgba, 0, 256, 128, "mist")
    effect_pixels(sheet, rgba, 768, 0, 256, "fire")
    effect_pixels(sheet, rgba, 768, 256, 256, "smoke")
    blue = return_stars(stars)
    for row in range(33):
        offset = 4*((360+row)*1024+544)
        rgba[offset:offset+660] = blue[row*660:(row+1)*660]
    return b"VQF1"+rgba
