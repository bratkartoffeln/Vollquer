"""Build a movable, editor-ready Godot project from the user's local Classic files."""
import argparse
import io
import json
from pathlib import Path
import shutil
import struct
import subprocess
import tempfile
import wave
import zipfile
import zlib

if __package__:
    from . import import_overlay, local_game, menu_film
else:
    import import_overlay, local_game, menu_film

ROOT = Path(__file__).resolve().parents[1]
DEFAULT = ROOT / "build" / "Klassik-Godot"


def png(path, width, height, rgba):
    def chunk(tag, data):
        return struct.pack(">I", len(data))+tag+data+struct.pack(">I", zlib.crc32(tag+data))

    if not 0 < width <= 4096 or not 0 < height <= 4096 or len(rgba) != 4*width*height:
        raise ValueError(f"Ungültige Bildgröße {path}")
    rows = b"".join(b"\x00"+rgba[i:i+4*width] for i in range(0, len(rgba), 4*width))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 6, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))


def indexed(dest, width, height, indices, palette, transparent=True, shadows=False):
    if len(palette) != 768:
        raise ValueError("Ungültige Palette")
    pixels = bytearray(len(indices)*4)
    for channel in range(3):
        pixels[channel::4] = indices.translate(palette[channel::3])
    pixels[3::4] = indices.translate(bytes([0 if transparent else 255])+bytes([255])*255)
    if shadows:
        # Low palette entries in the menu frame describe the drop shadow.
        pixels[3::4] = indices.translate(bytes(range(0, 240, 16))+bytes([255])*241)
    png(dest, width, height, pixels)


def record_data(source, exe):
    """Keep local initials and the fourteen five-place lists, never the full profile."""
    profile = source / "fun_win.btz"
    data = profile.read_bytes() if profile.is_file() and profile.stat().st_size == 0x597 else b""
    if data[:4] == struct.pack("<I", 31):
        values = data[0x6c:0x6f]+data[0xe4:0xe7]+data[0x1bf:0x507]
    else:
        values = b"PL1PL2"+bytes(840)
    # 0x424b34 / 0x424c4d. Preserve PAN indices for the in-race messages.
    font = (source / "fonts/small.LFT").read_bytes()
    messages = bytearray(160*24)
    for i, offset in enumerate((0x97ac4, 0x97a64)):
        text = exe[offset:offset+16].split(b"\0")[0]
        letters = [import_overlay.result_glyph(font, c, 12) for c in text]
        width = sum(w for w, _, _ in letters)
        if not 0 < width <= 160:
            raise ValueError("Ungültige Rekordmeldung")
        x = 80-width//2
        for w, h, glyph in letters:
            for j in range(h):
                pos = (12*i+j)*160+x
                messages[pos:pos+w] = glyph[j*w:(j+1)*w]
            x += w
    return values+messages


def showroom(source, out):
    """Menucar has one textured mesh per slot, independent of the racing models."""
    menu = source / "Baltazar/data"
    plc, mesh, tex = [(menu / ("Menucar."+ext)).read_bytes() for ext in ("plc", "msh", "tex")]
    if len(plc) != 224 or plc[:4] != struct.pack("<I", 11) or len(tex) != 6*65536+64:
        raise ValueError("Unbekannte Fahrzeugauswahl")
    indexed(out / "Menucar.png", 256, 1536, tex[:6*65536], (menu / "Menu.col").read_bytes()[8:], False)
    profile = source / "fun_win.btz"
    data = profile.read_bytes() if profile.is_file() and profile.stat().st_size == 0x597 else b""
    mirror = data[:4] == struct.pack("<I", 31) and data[0x587:0x58c] == struct.pack("<IB", 3, 1)
    result = bytearray([mirror])
    models = sorted((model, word*4) for word, model, *_ in struct.iter_unpack("<5i", plc[4:]))
    for slot, (model, pos) in enumerate(models):
        count, faces = struct.unpack_from("<II", mesh, pos)
        start = pos+8+12*count
        end = start+44*faces
        if slot != model or not faces or end > len(mesh):
            raise ValueError("Ungültiges Menümodell")
        result.extend(struct.pack("<I", faces))
        for op, i, j, k, u, v, a, b, c, d, _, layer in struct.iter_unpack("<10IHH", mesh[start:end]):
            if op & 65535 != 17 or layer >= 6 or max(i, j, k) >= count:
                raise ValueError("Ungültige Fläche im Menümodell")
            for index, s, t in ((i, u, v), (j, a, b), (k, c, d)):
                x, y, z = struct.unpack_from("<iii", mesh, pos+8+index*12)
                result.extend(struct.pack("<5f", -x, -y, -z, s/65536, (layer+t/65536)/6))
    return result


def selection_palette(palette, table):
    """Fit one RGBA per source index to the 256 possible Menu.tab backgrounds."""
    if len(table) != 65536 or len(palette) != 768:
        raise ValueError("Unbekannte Menütabelle")
    channels = [palette[i::3] for i in range(3)]
    means = [sum(c)/256 for c in channels]
    centered = [value-means[i] for i, c in enumerate(channels) for value in c]
    variance = sum(x*x for x in centered)
    rgba = bytearray(1024)
    for i in range(1, 256):
        row = table[i*256:i*256+256]
        if row.count(row[0]) == 256:
            rgba[4*i:4*i+4] = palette[3*row[0]:3*row[0]+3]+b"\xff"
            continue
        colors = [row.translate(c) for c in channels]
        covariance = sum(x*y for x, y in zip(centered, b"".join(colors)))
        background = min(1, max(0, covariance/variance)) if variance else 0
        alpha = 1-background
        if round(255*alpha):
            for k, color in enumerate(colors):
                value = (sum(color)/256-background*means[k])/alpha
                rgba[4*i+k] = max(0, min(255, round(value)))
            rgba[4*i+3] = round(255*alpha)
    return bytes(rgba)


def option_settings(source):
    settings = {}
    profile = source / "fun_win.btz"
    if profile.is_file() and profile.stat().st_size == 0x597:
        data = profile.read_bytes()
        if data[:4] == struct.pack("<I", 31):
            for name, pos, low, high in [
                    ("ghost", 0x10, 0, 1), ("hazards", 0x14, 0, 1), ("track", 0xf7, -1, 7),
                    ("cd", 0xfb, 0, 1), ("volume", 0xff, 0, 10), ("size", 0x103, 0, 3),
                    ("resolution", 0x10b, 0, 2), ("perspective", 0x10f, 0, 1),
                    ("marks", 0x113, 0, 1), ("smoke", 0x117, 0, 1), ("mipmap", 0x15b, 0, 1),
                    ("auto0", 0x48, 0, 1), ("auto1", 0x68, 0, 1), ("device0", 0x123, 0, 2),
                    ("device1", 0x127, 0, 2), ("gas0", 0x12b, 0, 1), ("gas1", 0x12f, 0, 1),
                    ("row0", 0x50b, 0, 6), ("row1", 0x543, 0, 2), ("row2", 0x52b, 0, 5),
                    ("row3", 0x52f, 0, 2)]:
                value, = struct.unpack_from("<i", data, pos)
                if low <= value <= high:
                    settings[name] = value
            settings["keys"] = list(data[0x17f:0x18f])
    return settings


def option_data(source):
    """Import the German labels, menu primitives and only the relevant profile fields."""
    menu = source / "Baltazar/data"
    exe = (source / "Blei_win.exe").read_bytes()
    groups = [
        (0x90310, 0x90300, 0x902f0, 0x902dc, 0x902c8, 0x902b0, 0x9029c),
        (0x904f4, 0x904cc, 0x904b8),
        (0x904ac, 0x904a0, 0x90470, 0x90464, 0x90454, 0x9044c),
        (0x90440, 0x90434, 0x90428),
        (0x906d8, 0x90404, 0x903e4, 0x903c4, 0x903b0, 0x9039c, 0x90384),
        (0x90534, 0x9052c, 0x90528, 0x90520, 0x90514, 0x90508, 0x9084c, 0x904fc),
        (0x90544, 0x9053c), (0x7bcbc, 0x7bca8, 0x7bfd0),
        (0x904e8, 0x90824, 0x904e0, 0x904d4), (0x904c8, 0x904c4),
        (0x907e4, 0x907dc, 0x907d4), (0x90498, 0x90490, 0x90488, 0x9047c),
        (0x90410, 0x9041c), (0x903fc, 0x903f0), (0x903d8, 0x9069c, 0x903d0),
        (0x7bdec, 0x7bdd8, 0x7bdc4, 0x7bdb0), (0x7bd18, 0x7bd08, 0x7bcf8, 0x7bce8, 0x7bdb0)]
    labels = [[exe[p:p+32].split(b"\0")[0].decode("ascii") for p in group] for group in groups]
    if any(not name for group in labels for name in group):
        raise ValueError("Fehlende Beschriftung der Optionen")
    settings = option_settings(source)
    info = json.dumps([labels, settings]).encode("ascii")
    frame = (source / "menubkg.dat").read_bytes()
    if len(frame) != 0x9358:
        raise ValueError("Ungültige Optionsrahmen")
    palette = selection_palette((menu / "Menu.col").read_bytes()[8:], (menu / "Menu.tab").read_bytes())
    result = bytearray(struct.pack("<I", len(info))+info+palette+frame+frame.translate(import_overlay.BLUE_FRAME))
    for title in ("red_dark", "red_lite", "bluedark", "bluelite", "red_grey"):
        font = (menu / (title+".lft")).read_bytes()
        for code in range(33, 127):
            if struct.unpack_from("<i", font, 12+(code-32)*4)[0] < 0:
                result.append(0)
                continue
            width, _, glyph = import_overlay.result_glyph(font, code, 15)
            result.append(width)
            result.extend(glyph)
    return bytes(result)


def selection_files(source, out, exe, palette):
    menu = source / "Baltazar/data"
    rgba = selection_palette(palette, (menu / "Menu.tab").read_bytes())

    def picture(name, w, h, indices):
        pixels = bytearray(4*len(indices))
        for channel in range(4):
            pixels[channel::4] = indices.translate(rgba[channel::4])
        png(out / (name+".png"), w, h, pixels)

    picture("courses", 320, 3600, import_overlay.course_pages(source, exe))
    picture("players", 320, 16, import_overlay.player_labels(source, exe))
    for src, name, w, h in (("bilar", "ratings", 186, 671), ("Car_sel", "Car_sel", 255, 74),
                            ("Trk_spr", "course_maps", 115, 693)):
        picture(name, w, h, (menu / (src+".pic")).read_bytes()[846:])


def menu_files(source, out):
    menu = source / "Baltazar/data"
    palette = (menu / "Menu.col").read_bytes()[8:]
    exe = (source / "Blei_win.exe").read_bytes()
    pages = list(import_overlay.front_pages(source, exe))
    indexed(out / "boards.png", 320, 1622, import_overlay.record_sheet(source, exe), palette, shadows=True)
    indexed(out / "front.png", 320, len(pages)*200, b"".join(pages), palette, shadows=True)
    selection_files(source, out, exe, palette)
    for name in ("Conspr", "Ign_logo", "bilar"):
        data = (menu / (name+".pic")).read_bytes()
        width, height = struct.unpack_from("<HH", data, 6)
        indexed(out / (name+".png"), width, height, data[846:], palette)
    for name in ("red_lite", "bluelite"):
        data = (menu / (name+".lft")).read_bytes()
        if data[:4] != b"LFT\0" or data[10] != 15:
            raise ValueError("Unbekannte Menüschrift")
        glyphs = bytearray(512*105)
        widths = []
        for j, offset in enumerate(struct.unpack_from("<224i", data, 12)):
            width, = struct.unpack_from("<H", data, 1676+2*j)
            widths.append(width)
            if offset == -1:
                continue
            if not 0 < width <= 16 or offset < 0 or 2124+offset+width*15 > len(data):
                raise ValueError("Ungültiges Zeichen")
            for y in range(15):
                i = 2124+offset+y*width
                pos = (j//32*15+y)*512+j%32*16
                glyphs[pos:pos+width] = data[i:i+width]
        indexed(out / (name+".png"), 512, 105, glyphs, palette)
    (out / "widths.txt").write_text(",".join(map(str, widths)))
    for path in (source / "LEVELS").glob("*/*"):
        if path.suffix.lower() == ".pic" and path.stem.lower() in local_game.levels.TRACKS:
            data = path.read_bytes()
            width, height = struct.unpack_from("<HH", data, 6)
            indexed(out / (path.stem.lower()+".png"), width, height, data[846:], data[72:840], False)
    for wav in ("0_sel", "1_flip", "2_no", "3_intro"):
        sound(out / (wav+".wav"), (menu / "Sound/0_grp0" / (wav+".wav")).read_bytes())


def sound(path, data):
    with wave.open(io.BytesIO(data), "rb") as src, wave.open(str(path), "wb") as dest:
        dest.setparams(src.getparams())
        pcm = src.readframes(src.getnframes())
        if len(pcm)%2:
            pcm += b"\x80"
        dest.writeframes(pcm)


def storm_sounds(source, output):
    for stem, name in (("01_thund", "thunder"), ("02_light", "lightning")):
        path = source / "LEVELS/Canada/Sound" / (stem+".pat")
        if not path.is_file():
            continue
        data = path.read_bytes()
        if not data.startswith(b"GF1PATCH110") or len(data) <= 335 or data[294]&7 != 2:
            raise ValueError(f"Unbekannter Gewittersound {path}")
        size, start, end, rate = struct.unpack_from("<3IH", data, 247)
        if (size, start, end, rate) != (len(data)-335, 0, 0, 11025):
            raise ValueError(f"Ungültige Gewitterdaten {path}")
        with wave.open(str(output / (name+".wav")), "wb") as stream:
            stream.setparams((1, 1, rate, size, "NONE", ""))
            stream.writeframes(data[335:] + b"\x80"*(size % 2))


def assets(source, intermediate, output):
    files = local_game.game_assets(source, intermediate)
    files[intermediate / "handling.vqh"] = local_game.physics.parameters((source / "Blei_win.exe").read_bytes())
    for path, data in files.items():
        if path.suffix == ".wav":
            sound(output / path.name, data)
            continue
        if path.suffix == ".vqt":
            rows, faces, ground, walls, gates, jumps = struct.unpack_from("<6I", data, 4)
            offset = 28+16*gates+28*jumps+faces*60+(ground+walls)*36
            png(output / (path.stem+".png"), 1024, 256*rows, data[offset:offset+rows*1048576])
        if path.name == "cars.vqc":
            png(output / "cars.png", 1024, 512, data[-2097152:])
        if path.name == "soot.vqa":
            rgba = bytearray(b"\x00"*(len(data)*4))
            rgba[3::4] = data
            png(output / "soot.png", 256, 128, bytes(rgba))
            continue
        if path.name == "splash.vqa":
            rgba = bytearray(b"\xff"*(len(data)*4))
            rgba[3::4] = data
            png(output / "splash.png", 64, 704, bytes(rgba))
            continue
        if path.name == "maps.vqa":
            png(output / "menu/Trk_spr.png", 115, 693, data)
            continue
        if path.name == "panel.vqf":
            png(output / "panel.png", 1024, 512, data[4:])
            continue
        path.write_bytes(data)
    menu_files(source, output / "menu")
    (intermediate / "options.bin").write_bytes(option_data(source))
    (intermediate / "showroom.bin").write_bytes(showroom(source, output / "menu"))
    (intermediate / "records.bin").write_bytes(record_data(source, (source / "Blei_win.exe").read_bytes()))
    menu_film.write(source, intermediate / "film.bin")
    menu_film.write_intro(source, intermediate / "intro.bin")
    storm_sounds(source, output)


def preserve_record_shadows(project):
    # The automatic bleed fix replaces even the low nonzero shadow colours.
    settings = project / "assets/menu/boards.png.import"
    settings.write_text(settings.read_text().replace("process/fix_alpha_border=true",
                                                     "process/fix_alpha_border=false"))


def build(engine, source, output, bundle=False, *, installation=False):
    if output.exists() or (bundle and output.with_suffix(".zip").exists()):
        raise FileExistsError("Ziel existiert. Für einen neuen Import --output mit freiem Namen angeben.")
    output.parent.mkdir(parents=True, exist_ok=True)
    # Keep unpacked originals under the same Git exclusion as the final build.
    with tempfile.TemporaryDirectory(prefix="Klassik-Godot-tmp-", dir=output.parent) as temp:
        dest = Path(temp) / "game"
        shutil.copytree(ROOT / "game", dest, copy_function=shutil.copyfile,
                        ignore=shutil.ignore_patterns(".godot", "README.md"))
        (dest / "assets/menu").mkdir(parents=True)
        for folder in ("cars", "levels", "geometry"):
            (dest / folder).mkdir()
        raw = Path(temp) / "staging"
        raw.mkdir()
        if source.is_file():
            extracted = Path(temp) / "original"
            local_game.unpack(source, extracted)
            source = extracted
        assets(source, raw, dest / "assets")
        config = dest / "project.godot"
        config.write_text(config.read_text().replace("Vollquer – Nachtschicht in Funkenau", "Vollquer Klassik")
                          .replace("res://scenes/start.tscn", "res://classic/main.tscn"))
        (dest / "README.md").write_text((ROOT / "game/classic/README.md").read_text())

        def godot(*args):
            result = subprocess.run([str(engine), "--headless", "--path", str(dest), *args],
                                    encoding="utf-8", errors="replace", timeout=300, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if result.returncode or "ERROR:" in result.stdout:
                raise RuntimeError(result.stdout[-3500:])
            if "--script" in args:
                print(result.stdout.strip().splitlines()[-1])

        godot("--import")
        godot("--quit-after", "3", "--script", "classic/convert.gd", "--", str(raw))
        (dest / "assets/menu/widths.txt").unlink()
        preserve_record_shadows(dest)
        godot("--import")
        godot("--script", "classic/render_hd.gd")
        test_args = ["--", "--installation"] if installation else []
        godot("--fixed-fps", "15", "--script", "tests/native.gd", *test_args)
        if bundle:
            with zipfile.ZipFile(Path(temp) / "source.zip", "x", zipfile.ZIP_DEFLATED) as archive:
                for file in sorted(dest.rglob("*")):
                    rel = file.relative_to(dest)
                    if file.is_file() and ".godot" not in rel.parts:
                        archive.write(file, Path(output.name) / rel)
            (Path(temp) / "source.zip").rename(output.with_suffix(".zip"))
        dest.rename(output)
    print(output / "project.godot")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engine", type=Path)
    parser.add_argument("--source", type=Path, default=local_game.ROOT / "Klassik",
                        help="Vollständiges Archiv oder Ordner mit Blei_win.exe")
    parser.add_argument("--output", type=Path, default=DEFAULT)
    parser.add_argument("--zip", action="store_true")
    args = parser.parse_args()
    build(args.engine, args.source.resolve(), args.output.resolve(), args.zip)
