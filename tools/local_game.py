"""Prepare an isolated reference game and editable numeric data from a local archive."""
import argparse
import csv
import io
from itertools import accumulate
import json
from pathlib import Path
import shutil
import struct
import tarfile
import tempfile
import wave

if __package__:
    from . import road_audio
    from .import_overlay import instrument_data, overlay, particle_masks, splash_frames
    from . import import_cars, import_levels as levels, import_physics as physics
else:
    import road_audio
    from import_overlay import instrument_data, overlay, particle_masks, splash_frames
    import import_cars
    import import_levels as levels
    import import_physics as physics

ROOT = levels.OUTPUT.parent / "ignition"


def unpack(archive, dest):
    seen = set()
    total = 0
    with tarfile.open(archive, "r:gz") as src:
        for member in src:
            if member.isdir():
                continue
            path = Path(member.name)
            total += member.size
            if (not member.isfile() or path.is_absolute() or ".." in path.parts
                    or str(path).lower() in seen or len(seen) >= 1024
                    or not 0 <= member.size <= 8*1024**2 or total > 128*1024**2):
                raise ValueError(f"Unerwarteter Archivinhalt {path}")
            seen.add(str(path).lower())
            target = dest / path
            target.parent.mkdir(parents=True, exist_ok=True)
            with target.open("xb") as out:
                shutil.copyfileobj(src.extractfile(member), out)
    print(len(seen), "Dateien")


def setup(archive, root=ROOT):
    if root.exists():
        raise FileExistsError(f"Lokale Änderungen bleiben erhalten in {root}")
    root.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=root.parent) as temp:
        stage = Path(temp) / "ignition"
        original = stage / "Original"
        unpack(archive, original)
        data = (original / "Blei_win.exe").read_bytes()
        tables = physics.parameters(data)
        grips = struct.unpack_from("<11d", data, physics.LAYOUTS[0][0])
        cars = [dict(grip=grips[i], mass=int(row[1]), turbo=int(row[2]), curves=list(map(int, row[3:])))
                for i, row in enumerate(struct.iter_unpack("<19f", tables[44:880]))]
        (stage / "Fahrwerte.json").write_text(json.dumps(cars, indent=2))
        moves = stage / "Bewegungen"
        moves.mkdir()
        tracks = levels.read_levels(archive)
        for name in levels.TRACKS:
            files = tracks[name]
            count, = struct.unpack_from("<I", files["plc"])
            with (moves / (name+".csv")).open("w", newline="") as out:
                writer = csv.writer(out)
                writer.writerow(("object", "frame", "x", "y", "z", "rx", "ry", "rz"))
                for i, data in levels.paths(files, count).items():
                    for j, frame in enumerate(struct.iter_unpack("<6i", data)):
                        writer.writerow((i, j, *frame))
        shutil.copytree(original, stage / "Spiel")
        stage.rename(root)


def tune(data, cars):
    physics.parameters(data)
    if len(cars) != 11:
        raise ValueError("11 Fahrzeuge erwartet")
    base, _ = physics.LAYOUTS[0]
    result = bytearray(data)
    for i, row in enumerate(cars):
        struct.pack_into("<d", result, base+8*i, row["grip"])
        struct.pack_into("<i", result, base+96+4*i, row["mass"])
        struct.pack_into("<i", result, base+144+4*i, row["turbo"])
        struct.pack_into("<16i", result, base+560+96*i, *row["curves"])
    physics.parameters(result, editable=True)
    return result


def motions(files, rows):
    data = bytearray(files["pos"])
    count, = struct.unpack_from("<I", files["plc"])
    for i, frames in levels.paths(files, count).items():
        offset, = struct.unpack_from("<i", data, 4*i)
        for frame in range(len(frames)//24):
            row = list(map(int, next(rows, ())))
            if len(row) != 8 or row[:2] != [i, frame] or max(map(abs, row[2:])) > 100000:
                raise ValueError(f"Ungültige Bewegung {i}/{frame}")
            struct.pack_into("<6i", data, 4*(offset+i)+8+24*frame, *row[2:])
    if next(rows, None) is not None:
        raise ValueError("Zusätzliche Bewegungen")
    return data


def classic(root):
    # Preserve the save file and any settings written by the original runtime.
    if not (root / "Klassik").exists():
        with tempfile.TemporaryDirectory(dir=root) as temp:
            clone = Path(temp) / "Klassik"
            shutil.copytree(root / "Original", clone)
            clone.rename(root / "Klassik")
    launcher = root / "Bleifuss-Fun"
    shutil.copyfile(Path(__file__).with_name("ignition.sh"), launcher)
    launcher.chmod(0o755)


def apply(root=ROOT, output=levels.OUTPUT):
    original = root / "Original"
    game = root / "Spiel"
    output.mkdir(parents=True, exist_ok=True)
    exe = tune((original / "Blei_win.exe").read_bytes(), json.loads((root / "Fahrwerte.json").read_text()))
    updates = {game / "Blei_win.exe": exe, output / "handling.vqh": physics.parameters(exe, editable=True)}
    updates.update(game_assets(original, output, root / "Bewegungen", game))
    for dest, data in updates.items():
        with tempfile.NamedTemporaryFile(dir=dest.parent, delete=False) as temp:
            temp.write(data)
        Path(temp.name).replace(dest)
    print("Arbeitskopie und Vollquer-Import aktualisiert")


def navigation(exe, name, track):
    """AI junction preferences, signed speed sectors and the second road column."""
    parts = [(k, g, v, list(f)) for k, g, v, f in levels.sections(track)]
    table = levels.RoadTable(parts)
    course = levels.TRACKS.index(name)
    slot = (1, 2, 3, 6, 4, 0, 5)[course]
    if not table.forks or len(exe) < 0x920f8+11*72:
        raise ValueError("Keine KI-Streckendaten")
    choices = list(struct.unpack_from("<12h", exe, 0x91f70+24*slot))
    # The flag at 0x41354b is read with the game index, unlike the weights.
    choices[2::3] = struct.unpack_from("<12h", exe, 0x91f70+24*course)[2::3]
    limits = struct.unpack_from("<16h", exe, 0x92018+32*slot)
    profiles = struct.unpack_from("<99d", exe, 0x920f8)
    drivers = profiles[4::9]
    lookahead = struct.unpack_from("<6h", exe, 0x91f60)
    if not (0 < lookahead[0] and lookahead[-1] <= 24
            and all(a < b for a, b in zip(lookahead, lookahead[1:]))
            and all(0 <= v <= 10 for v in profiles)):
        raise ValueError("Unbekannte KI-Vorausschau")
    if not (all(0 <= v <= 1 for v in drivers)
            and all(0 <= s < len(table.route) and 0 <= w <= 100 and flag in (0, 1)
                    for s, w, flag in zip(choices[::3], choices[1::3], choices[2::3]))
            and all((s, v) == (-999, 0) or (abs(s) < len(table.route) and 0 < v <= 500)
                    for s, v in zip(limits[::2], limits[1::2]))):
        raise ValueError("Unbekannte KI-Fahrwerte")
    data = bytearray(struct.pack("<4sII12i16i11f", b"VQI4", len(table.route), len(table.forks),
                                 *choices, *limits, *drivers))
    for start, end, branch in table.forks:
        data.extend(struct.pack("<3I", start, end, len(branch)))
        for i in branch:
            a, b = parts[i][1]
            data.extend(struct.pack("<3f", *((x+y)/2 for x, y in zip(a, b))))
    # The AI looks through the usable width of the gate, 18 units in
    # from each edge. Store a vector from the centre for edited/mirrored roads.
    data.extend(struct.pack("<6I99f", *lookahead, *profiles))
    for i in table.sections:
        a, b = parts[i][1]
        x, z = (b[0]-a[0])*0.5, (b[2]-a[2])*0.5
        width = (x*x+z*z)**0.5
        if width <= 18*levels.XZ:
            raise ValueError("KI-Tor zu schmal")
        scale = 1-18*levels.XZ/width
        surface = track["tri"][4+500*i]
        # 0x415215 copies the first TRI byte for the driver. The first
        # three groups share grip values. Keep the four exceptional
        # signed codes found on the seven courses for the steering model.
        if surface < 30:
            surface %= 10
        elif surface == 0xeb:
            surface = -21
        elif surface not in (79, 90, 97):
            surface = 0
        # The Windows AI reads the first TRI edge in the road table's
        # vertical coordinate system, including twice the MSH section origin.
        height = round(a[1]/levels.Y) + 2*table.centers[i][1]
        # TRI +109 splits the approach into two gates before a fork.
        # Other values at this offset (36, 46) do not select a half.
        split = track["tri"][4+500*i+109]
        middle = height + int(round((b[1]-a[1])/levels.Y)/2)
        data.extend(struct.pack("<3fiiB", x*scale, z*scale, surface,
                                height, middle, split if split in (1, 2) else 0))
    # High byte of the PLC road word, in the same order as the camera sectors.
    data.extend(track["plc"][11+20*i] for i in table.sections)
    return bytes(data)


def race_classes(profile):
    """Only import the selected class and the highest class available."""
    if profile.is_file() and profile.stat().st_size == 0x597:
        data = profile.read_bytes()
        if len(data) == 0x597 and struct.unpack_from("<I", data)[0] == 31:
            selected, = struct.unpack_from("<I", data, 12)
            unlocked, = struct.unpack_from("<I", data, 0x587)
            if selected <= unlocked <= 3:
                return bytes((selected, unlocked))
    return bytes(2)


def prop_sound(data):
    """Single 8-bit, delta-coded, non-looping XI sample at 0x429fee."""
    if len(data) < 339 or not data.startswith(b"Extended Instrument: "):
        raise ValueError("Unbekanntes Aufprallinstrument")
    count, size, start, length, _, _, mode = struct.unpack_from("<HIII3B", data, 296)
    if (count, start, length, mode) != (1, 0, 0, 0) or not 0 < size <= 262144 or len(data)-338 not in (size, size+1):
        raise ValueError("Ungültige XI-Aufpralldaten")
    pcm = bytes((value+128) % 256 for value in accumulate(data[338:338+size]))
    out = io.BytesIO()
    with wave.open(out, "wb") as stream:
        stream.setparams((1, 1, 22050, size, "NONE", ""))
        stream.writeframes(pcm)
    return out.getvalue()


def effect_sound(data):
    """One unsigned, unlooped GF1 sample from the collision or signal bank."""
    if len(data) <= 335 or not data.startswith(b"GF1PATCH110") or data[294]&7 != 2:
        raise ValueError("Unbekanntes Tonformat")
    size, start, end, rate = struct.unpack_from("<3IH", data, 247)
    if (size, start, end, rate) != (len(data)-335, 0, 0, 22050) or size > 262144:
        raise ValueError("Ungültige Tondaten")
    out = io.BytesIO()
    with wave.open(out, "wb") as stream:
        stream.setparams((1, 1, rate, size, "NONE", ""))
        stream.writeframes(data[335:])
    return out.getvalue()


ENGINE_FOLDERS = ("COOPER", "PORSCHE", "JEEP", "Cop", "Mustang", "School",
                  "Van", "VW", "Truck", "Dodge", "Nascar")


def engine_sample(data):
    """Signed 8-bit PCM. The Windows loader treats the two loop ends differently."""
    if data.startswith(b"RIFF"):
        with wave.open(io.BytesIO(data), "rb") as src:
            if (src.getnchannels(), src.getsampwidth(), src.getframerate()) != (1, 1, 22050):
                raise ValueError("Unbekanntes Motorformat")
            size = end = src.getnframes()
            pcm = src.readframes(size)
    elif data.startswith(b"GF1PATCH110") and len(data)>335 and data[294]&7 == 6:
        size, start, end, rate = struct.unpack_from("<3IH", data, 247)
        if (start, end, rate) != (0, size-1, 22050):
            raise ValueError("Unbekannte Motorschleife")
        pcm = data[335:]
    else:
        raise ValueError("Unbekanntes Motorinstrument")
    if len(pcm) != size or not 1 < size <= 65536:
        raise ValueError("Ungültige Motorlänge")
    return struct.pack("<II", size, end)+bytes(x ^ 128 for x in pcm)


def engine_bank(original):
    out = bytearray(b"VQM1")
    for folder in ENGINE_FOLDERS:
        source = original / "CARS" / folder / "SOUND"
        profile = (source / "ENGINE.INF").read_bytes()
        if len(profile) != 800 or max(profile) > 100:
            raise ValueError(f"Unbekannte Motorkurve {folder}")
        out.extend(profile)
        for mode in range(2):
            path, = source.glob(f"0{mode}_a.*")
            out.extend(engine_sample(path.read_bytes()))
    return bytes(out)


def tyre_sample(data):
    """Single signed 8-bit loop from a retail XI or GF1 instrument."""
    if len(data) > 65536:
        raise ValueError("Zu großes Reifeninstrument")
    if len(data) > 338 and data.startswith(b"Extended Instrument: "):
        count, size, start, length, _, _, mode = struct.unpack_from("<HIII3B", data, 296)
        if count != 1 or mode not in (1, 2):
            raise ValueError("Unbekanntes XI-Instrument")
        pcm = bytes(v % 256 for v in accumulate(data[338:]))
        end = start+length
    elif len(data) > 335 and data.startswith(b"GF1PATCH110") and data[294] in (102, 110):
        size, start, end, rate = struct.unpack_from("<3IH", data, 247)
        if rate != 22050:
            raise ValueError("Unbekannte GF1-Abtastrate")
        mode = 2 if data[294] & 8 else 1
        pcm = bytes(v ^ 128 for v in data[335:])
    else:
        raise ValueError("Unbekanntes Reifeninstrument")
    if size != len(pcm) or not 0 <= start < end <= size:
        raise ValueError("Ungültige Reifenschleife")
    return struct.pack("<4I", size, start, end, mode)+pcm


def tyre_bank(sounds, exe):
    """Rolling channels, skid instruments and the Windows surface tables."""
    tables = bytearray(b"VQR1")
    for address in (0x497468, 0x4973F0, 0x497418):
        offset = address-0x401800
        if len(exe) < offset+40:
            raise ValueError("Fehlende Reifentabelle")
        values = struct.unpack_from("<10I", exe, offset)
        if not values[0] or max(values) > (65536 if address == 0x497418 else 44100):
            raise ValueError("Unbekannte Reifentabelle")
        tables.extend(exe[offset:offset+40])
    for group, count in (("ROLL", 2), ("SKID", 5)):
        for slot in range(count):
            path, = (sounds / group).glob(f"{slot:02d}_*")
            tables.extend(tyre_sample(path.read_bytes()))
    return bytes(tables)


def course_sounds(track, folder):
    """0x41be55 uses PLC type minus 400, plus the first avalanche source."""
    plc = track["plc"]
    count, = struct.unpack_from("<I", plc)
    if not 0 < count <= 2048 or len(plc) != 4+20*count:
        raise ValueError("Ungültige Geräuschpositionen")
    motion = levels.paths(track, count)
    files = {int(p.name[:2]): p for p in folder.iterdir()
             if p.suffix.lower() in (".pat", ".wav") and p.name[:2].isdigit()}
    sources = []
    samples = {}
    avalanche = False
    for i, (_, flags, x, _, z) in enumerate(struct.iter_unpack("<5i", plc[4:])):
        kind = flags & 4095
        if kind == 357 and not avalanche:
            avalanche = True
            slot = 0
        elif 400 <= kind < 499:
            slot = kind-400
        else:
            continue
        if slot not in files:
            continue
        sources.append((slot, kind, i in motion, x*levels.XZ, z*levels.XZ))
        if slot in samples:
            continue
        data = files[slot].read_bytes()
        if data.startswith(b"RIFF"):
            with wave.open(io.BytesIO(data), "rb") as src:
                if src.getparams()[:3] != (1, 1, 11025):
                    raise ValueError("Unbekanntes Streckengeräusch")
                size = end = src.getnframes()
                pcm = src.readframes(size)
                mode = 1
        elif data.startswith(b"GF1PATCH110") and len(data)>335 and data[294] in (98, 110):
            size, start, end, rate = struct.unpack_from("<3IH", data, 247)
            if start or end not in (0, size-1) or rate != 11025:
                raise ValueError("Ungültige Geräuschschleife")
            mode = 2 if data[294] & 8 else 1
            end = end or size
            pcm = data[335:]
        else:
            raise ValueError("Ungültiges Streckengeräusch")
        if not 1 < size <= 524288 or size != len(pcm):
            raise ValueError("Unvollständiges Streckengeräusch")
        samples[slot] = struct.pack("<4I", slot, size, end, mode)+bytes(v ^ 128 for v in pcm)
    return (struct.pack("<4sII", b"VQA1", len(sources), len(samples))
            + b"".join(struct.pack("<3I2f", *s) for s in sources) + b"".join(samples.values()))


def nitro_sounds(folder):
    """Windows 0x443422 selects sample 4 + car ID, played at 22000 Hz."""
    for slot, title in enumerate(("honk", "cool", "jeep", "cop", "cruis", "schoo",
                                  "monst", "bug", "truck", "bad", "doggi")):
        path = folder / f"{slot+4:02}_{title}"
        if slot == 3:
            data = path.with_suffix(".pat").read_bytes()
            if len(data) <= 335 or not data.startswith(b"GF1PATCH110") or data[294]&7 != 2:
                raise ValueError("Unbekanntes Sirenenformat")
            size, start, end, rate = struct.unpack_from("<3IH", data, 247)
            if (size, start, end, rate) != (len(data)-335, 0, 0, 22100):
                raise ValueError("Ungültige Sirene")
            samples = data[335:]
        else:
            with wave.open(str(path.with_suffix(".wav")), "rb") as src:
                if src.getnchannels()!=1 or src.getsampwidth()!=1 or not 1<=src.getnframes()<=262144:
                    raise ValueError("Unbekannter Turboton")
                samples = src.readframes(src.getnframes())
                if len(samples) != src.getnframes():
                    raise ValueError("Unvollständiger Turboton")
        out = io.BytesIO()
        with wave.open(out, "wb") as stream:
            stream.setparams((1, 1, 22000, len(samples), "NONE", ""))
            stream.writeframes(samples+b"\x80"*(len(samples)%2))
        yield f"nitro_{slot:02}.wav", out.getvalue()


def track_maps(original):
    """The same seven transparent menu plates for the loose track build."""
    folder = original / "Baltazar/data"
    source = (folder / "Trk_spr.pic").read_bytes()
    palette = (folder / "Menu.col").read_bytes()[8:]
    if len(palette) != 768 or len(source) != 846+115*693 or struct.unpack_from("<HH", source, 6) != (115, 693):
        raise ValueError("Ungültige Streckenkarten")
    indices = source[846:]
    rgba = bytearray(len(indices)*4)
    for channel in range(3):
        rgba[channel::4] = indices.translate(palette[channel::3])
    rgba[3::4] = indices.translate(bytes([0])+bytes([255])*255)
    return bytes(rgba)


def cone_masks(light, exe):
    """Three frames selected at 0x42a6a1, packed side by side."""
    if len(light) != 65536 or len(exe) < 0x966e0:
        raise ValueError("Fehlende Warnlampen")
    masks = bytearray(192*64)
    for i in range(3):
        x, y, right, bottom = struct.unpack_from("<4I", exe, 0x96690+32*i)
        if right != x+64 or bottom != y+64 or max(right, bottom) > 256:
            raise ValueError("Ungültige Warnlampe")
        for j in range(64):
            start = (y+j)*256+x
            offset = j*192+i*64
            masks[offset:offset+64] = light[start:start+64]
    if set(masks) - {0, *range(129, 144)}:
        raise ValueError("Unbekannte Warnfarben")
    return bytes(masks)


def extra_sounds(original):
    """Optional effects with no confirmed placement in the Windows version."""
    for name in road_audio.MATERIALS:
        yield "roll_"+name+".wav", road_audio.roll(name)
    for name, file in (("scrape", "GENERAL/SOUND/COLL/02_gniss.pat"),
                       ("funnel", "LEVELS/USA/SOUND/08_tohit.pat"),
                       ("snowjet", "LEVELS/Austria/Sound/03_Kano.pat"),
                       ("bells", "LEVELS/Austria/Sound/06_bells.pat"),
                       ("rumble", "LEVELS/Austria/Sound/07_stenm.pat"),
                       ("yodel", "LEVELS/Austria/Sound/05_jodel.wav"),
                       ("city", "LEVELS/Japan/Sound/01_city.wav")):
        path = original / file
        if not path.is_file():
            continue
        data = path.read_bytes()
        if path.suffix == ".wav":
            with wave.open(io.BytesIO(data)) as src:
                if src.getparams()[:3] != (1, 1, 11025) or not 1 < src.getnframes() < 262144:
                    raise ValueError(f"Ungültiger Umgebungston {file}")
                if len(src.readframes(src.getnframes())) != src.getnframes():
                    raise ValueError(f"Verkürzter Umgebungston {file}")
            yield name+".wav", data
            continue
        if len(data) <= 335 or not data.startswith(b"GF1PATCH110") or data[294] not in (98, 110):
            raise ValueError(f"Unbekannter Effekt {file}")
        size, start, end, rate = struct.unpack_from("<3IH", data, 247)
        if size != len(data)-335 or size > 262144 or rate != (22050 if name == "scrape" else 11025) \
                or not 0 <= start <= end <= size:
            raise ValueError(f"Ungültiger Effekt {file}")
        out = io.BytesIO()
        with wave.open(out, "wb") as stream:
            stream.setparams((1, 1, rate, size, "NONE", ""))
            stream.writeframes(data[335:]+b"\x80"*(size%2))
        yield name+".wav", out.getvalue()


def game_assets(original, output, moves=None, game=None):
    """Read game data without launching or writing the Windows application."""
    updates = {}
    cars = {p.suffix[1:].lower(): p.read_bytes() for p in (original / "CARS").glob("Cars.*")}
    cars["col"] = (original / "sys.col").read_bytes()
    updates[output / "cars.vqc"] = import_cars.geometry(cars)
    updates[output / "panel.vqf"] = overlay(original)
    updates[output / "maps.vqa"] = track_maps(original)
    updates[output / "particles.vqa"] = particle_masks(original)
    exe = (original / "Blei_win.exe").read_bytes()
    updates[output / "instruments.vqa"] = instrument_data(original, exe, levels.TRACKS)
    light = (original / "GENERAL/LIGHT.TEX").read_bytes()
    updates[output / "splash.vqa"] = splash_frames(light, exe)
    updates[output / "cones.vqa"] = cone_masks(light, exe)
    updates[output / "bolt.vqb"] = physics.lightning(exe)
    updates[output / "class.vqa"] = race_classes(original / "fun_win.btz")
    updates[output / "steering.vqa"] = physics.steering(exe)
    updates[output / "grip.vqa"] = physics.rival_grip(exe)
    updates[output / "pull.vqa"] = physics.rival_pull(exe)
    updates[output / "places.vqa"] = physics.place_points(exe)
    updates[output / "order.vqa"] = physics.rival_order(exe)
    updates[output / "rivals.vqa"] = physics.rival_engine(exe)
    updates[output / "return.vqa"] = physics.return_curve(exe)
    profiles = []
    for line in (original / "CARS/TEST.AIS").read_text().splitlines():
        if line.strip():
            key, value = line.split()
            if key == "car":
                profiles.append({})
            elif key in ("acc", "aggr", "maintain", "curveinflu", "slopeinflu", "careother"):
                profiles[-1][key] = float(value)
    keys = ("acc", "aggr", "maintain", "curveinflu", "slopeinflu", "careother")
    values = [profile[key] for profile in profiles for key in keys]
    if len(values) != 42 or not all(0 <= v <= 1 for v in values):
        raise ValueError("Unbekannte KI-Profile")
    updates[output / "drivers.vqa"] = struct.pack("<42f", *values)
    sounds = original / "GENERAL" / "SOUND"
    updates[output / "motors.vqa"] = engine_bank(original)
    updates[output / "tyres.vqa"] = tyre_bank(sounds, exe)
    for name, data in extra_sounds(original):
        updates[output / name] = data
    updates[output / "boost.wav"] = (sounds / "Boost/00_boost.wav").read_bytes()
    for target, name in (("ready", "Boost/02_ok"), ("click", "Boost/01_klick"),
                         ("landing", "COLL/09_landa"), ("restart", "Div/03_Start"),
                         ("tiny", "COLL/08_tinye"), ("ghost", "Div/04_ghost")):
        updates[output / (target+".wav")] = (sounds / (name+".wav")).read_bytes()
    for name, data in nitro_sounds(sounds / "Boost"):
        updates[output / name] = data
    updates[output / "sparks.vqa"] = (original / "GENERAL/DIVSPR.TEX").read_bytes()
    for target, name in (("squash", "06_mos"), ("spring", "07_omos")):
        updates[output / (target+".wav")] = (sounds / "COLL" / (name+".wav")).read_bytes()
    smoke = (original / "GENERAL/DARKSMOK.TEX").read_bytes()
    if len(smoke) != 256*128 or set(smoke) - {0, *range(34, 45)}:
        raise ValueError("Unbekannte Rauchgrafik")
    # Eight 64 x 64 smoke sprites. Index zero is completely transparent.
    updates[output / "soot.vqa"] = bytes((45-pixel)*22 if pixel else 0 for pixel in smoke)
    prop = sounds / "COLL/01_ME_JO.XI"
    if prop.is_file():
        updates[output / "prop.wav"] = prop_sound(prop.read_bytes())
    updates[output / "bump.wav"] = effect_sound((sounds / "COLL/03_duns.pat").read_bytes())
    updates[output / "metal.wav"] = effect_sound((sounds / "COLL/00_me_me.pat").read_bytes())
    updates[output / "splash.wav"] = effect_sound((sounds / "COLL/05_wadea.pat").read_bytes())
    updates[output / "gear.wav"] = effect_sound((sounds / "Div/02_gear.pat").read_bytes())
    for signal in ("00_redye", "01_green"):
        updates[output / (signal+".wav")] = effect_sound((sounds / "Div" / (signal+".pat")).read_bytes())
    updates[output / "05_swosh.wav"] = (sounds / "Div/05_swosh.wav").read_bytes()
    updates[output / "crash.wav"] = (sounds / "COLL/04_EXPLO.wav").read_bytes()
    cubes = [p.read_bytes() for p in (original / "LEVELS").glob("*conv.tab") if p.stat().st_size == 64**3]
    intervals = struct.unpack_from("<7i", exe, 0x96c18)
    for name, interval in zip(levels.TRACKS, intervals):
        files = {p.suffix[1:].lower(): p for p in (original / "LEVELS").glob("*/*")
                 if p.stem.lower() == name and p.suffix[1:].lower() in levels.PARTS | levels.EXTRA}
        track = {part: p.read_bytes() for part, p in files.items()}
        if moves is not None:
            with (moves / (name+".csv")).open(newline="") as stream:
                rows = csv.reader(stream)
                next(rows)
                track["pos"] = motions(track, rows)
            updates[game / files["pos"].relative_to(original)] = track["pos"]
        folder = next(p for p in files["plc"].parent.iterdir() if p.name.lower()=="sound")
        updates[output / (name+".vqa")] = course_sounds(track, folder)
        # 0x41d08b selects two loops by road section, outside the PLC emitters.
        regional = {"canada": "00_rain.wav", "usa": "02_syrsa.wav"}.get(name)
        if regional:
            sample = next((p for p in folder.iterdir() if p.name.lower() == regional), None)
            if sample:
                updates[output / regional] = sample.read_bytes()
        layers, grid = [], []
        if "shd" in track and cubes:
            track["conv"] = levels.match_palette(track["col"], cubes)
        updates[output / (name+".vqt")] = levels.geometry(track, name, layers=layers, interval=interval, grid=grid)
        if grid:
            updates[output / (name+".vqh")] = grid[0]
        if layers:
            updates[output / (name+".vqs")] = layers[0]
        updates[output / (name+".vqi")] = navigation(exe, name, track)
    return updates


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", nargs="?", type=Path, help="Nur zur Ersteinrichtung angeben")
    args = parser.parse_args()
    if args.archive:
        setup(args.archive)
    classic(ROOT)
    apply()
