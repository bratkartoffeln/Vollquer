"""Export a local, offline catalogue of the supplied indexed graphics."""
import argparse
import base64
import html
import json
from pathlib import Path
import struct

if __package__:
    from .godot_classic import indexed
    from .import_levels import indexed_atlas, PAGE, TRACKS
else:
    from godot_classic import indexed
    from import_levels import indexed_atlas, PAGE, TRACKS


def font_sheet(data, legacy):
    if legacy:
        count, height = struct.unpack_from("<HH", data)
        if count != 56 or height != 10:
            raise ValueError("Unbekannte FNT-Schrift")
        widths = data[6:6+count]
        offsets = struct.unpack_from("<56i", data, 454)
        start = 1350
    else:
        if data[:4] != b"LFT\0":
            raise ValueError("Unbekannte LFT-Schrift")
        height = data[10]
        widths = struct.unpack_from("<224h", data, 1676)
        offsets = struct.unpack_from("<224i", data, 12)
        start = 2124
    glyphs = [(w, o) for w, o in zip(widths, offsets) if o >= 0 and w > 0]
    step = max(w for w, _ in glyphs)+2
    if not height or step > 128:
        raise ValueError("Ungültiges Zeichenmaß")
    cols = min(len(glyphs), 16)
    width = step*cols
    rows = (len(glyphs)+cols-1)//cols
    pixels = bytearray(width*rows*(height+2))
    for i, (w, offset) in enumerate(glyphs):
        if start+offset+w*height > len(data):
            raise ValueError("Unvollständiges Zeichen")
        for y in range(height):
            src = start+offset+y*w
            dst = (i//cols*(height+2)+y)*width+i%cols*step
            pixels[dst:dst+w] = data[src:src+w]
    return width, rows*(height+2), pixels


def encode(data):
    return base64.b64encode(data).decode("ascii")


def catalogue(source, out):
    out.mkdir(parents=True, exist_ok=True)
    files = {p.relative_to(source).as_posix().lower(): p for p in source.rglob("*")
             if p.is_file() and p.suffix.lower() in {".pic", ".tex", ".lft", ".fnt", ".shd", ".pan", ".col", ".tab"} and not p.name.lower().endswith("conv.tab")}
    system = files["sys.col"].read_bytes()[8:]
    menu = files["baltazar/data/menu.col"].read_bytes()[8:]
    tables = {}
    for track in TRACKS:
        prefix = f"levels/{track}/{track}."
        palette = files[prefix+"col"].read_bytes()[8:]
        shd = files[prefix+"shd"].read_bytes()
        pan = files[prefix+"pan"].read_bytes()
        if len(palette) != 768 or len(shd) != 65536 or len(pan) != 65536:
            raise ValueError(track)
        tables[track] = [encode(palette), encode(shd), encode(pan)]
    cards = []
    effects = {}
    panels = {}
    for i, (name, path) in enumerate(sorted(files.items())):
        ext = path.suffix.lower()
        data = path.read_bytes()
        palette = menu if name.startswith("baltazar/") else system
        if name.startswith("levels/"):
            palette = files[name.rsplit(".", 1)[0]+".col"].read_bytes()[8:]
        key = True
        image = f"bild-{i:02}.png"
        if ext == ".pic":
            width, height = struct.unpack_from("<HH", data, 6)
            pixels = data[846:]
            if width == 256 and name in {"h_pan1.pic", "h_pan2.pic", "h_signs.pic"}:
                panels[image] = encode(pixels)
            section = "Menü" if name.startswith("baltazar/") else "HUD"
            if name.startswith("levels/"):
                section, palette, key = "Vorschau", data[72:840], False
        elif ext in {".lft", ".fnt"}:
            section = "Schrift"
            width, height, pixels = font_sheet(data, ext == ".fnt")
            if ext == ".fnt":
                palette = bytes.fromhex("000000 ffffff 777777")+bytes(759)
        elif ext in {".shd", ".pan", ".col", ".tab"}:
            section, key = "Tabellen", False
            if ext == ".col":
                palette = data[8:]
                pixels, width, height = bytes(range(256)), 16, 16
            else:
                pixels, width, height = data, 256, 256
        elif len(data) <= PAGE:
            section = "Effekte" if name.startswith("general/") else "Menüeffekte"
            width, height = 256, len(data)//256
            effects[image] = encode(data)
            # Static preview on medium grey, replaced by the live comparison.
            shd = files["levels/canada/canada.shd"].read_bytes()
            palette = files["levels/canada/canada.col"].read_bytes()[8:]
            pixels = data.translate(shd[240::256])
            key = False
        else:
            section = "Fahrzeuge" if path.stem.lower() in {"cars", "menucar"} else "Strecken"
            pages = (len(data)+PAGE-256)//PAGE
            rows, pixels = indexed_atlas({"tex": data, "col": bytes(8)+palette}, pages)
            width, height = 1024, rows*256
        if len(pixels) != width*height:
            raise ValueError(path.name)
        indexed(out/image, width, height, pixels, palette, key)
        label = html.escape(path.relative_to(source).as_posix())
        cards.append((section, f'<button class="card" data-section="{section}"><img src="{image}" '
                      f'alt="{label}"><b>{label}</b><small>{width} × {height}</small></button>'))
    order = ["Effekte", "Fahrzeuge", "Strecken", "HUD", "Vorschau", "Schrift", "Menü", "Menüeffekte", "Tabellen"]
    cards.sort(key=lambda c: order.index(c[0]))
    template = Path(__file__).with_name("graphic_atlas.html").read_text(encoding="utf-8")
    page = template.replace("/*DATA*/", json.dumps([tables, effects, panels])).replace(
        "<!--CARDS-->", "\n".join(card for _, card in cards))
    (out/"index.html").write_text(page, encoding="utf-8")
    return len(cards)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("out", type=Path)
    args = parser.parse_args()
    print(catalogue(args.source, args.out), "Einträge")
