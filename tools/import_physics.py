"""Read numeric driving tables from a local retail installation without running it."""
import argparse
from pathlib import Path
import struct
import tempfile

OUTPUT = Path(__file__).resolve().parents[1] / "build" / "strecken"
# German Windows retail and German 3dfx release. Both contain identical data.
LAYOUTS = ((592624, 612968), (532872, 552288))


def lightning(data):
    """The German Windows build stores a small untextured mesh with two hit faces."""
    offset = 0x92488
    if len(data) < offset+8+17*12+22*20 or struct.unpack_from("<II", data, offset) != (17, 22):
        raise ValueError("Unbekanntes Blitzmodell")
    points = []
    for i in range(17):
        x, y, z = struct.unpack_from("<3i", data, offset+8+i*12)
        if max(abs(x), abs(y), abs(z)) > 2048:
            raise ValueError("Ungültiger Blitzpunkt")
        points.append(struct.pack("<3f", x*0.045, -y*0.021, z*0.045))
    out = bytearray()
    for i in range(22):
        kind, a, b, c, color = struct.unpack_from("<5I", data, offset+8+17*12+i*20)
        if max(a, b, c) >= 17 or (kind, color) != ((15, 251) if i < 20 else (20, 0)):
            raise ValueError("Ungültige Blitzfläche")
        out.extend(points[a]+points[b]+points[c])
    return bytes(out)


def return_curve(data):
    """Horizontal crash recovery, indexed by fractions of 1/200."""
    offset = 0x92C78
    if len(data) < offset+201*4:
        raise ValueError("Fehlende Rückkehrkurve")
    values = struct.unpack_from("<201i", data, offset)
    if values[0] != 0 or values[-1] != 199 or any(a > b for a, b in zip(values, values[1:])):
        raise ValueError("Ungültige Rückkehrkurve")
    return bytes(values)


def steering(data):
    """Steering rows per car, followed by the shared CPU gain parameters."""
    base = LAYOUTS[0][0]
    if len(data) < base+432:
        raise ValueError("Fehlende Lenkwerte")
    knees = struct.unpack_from("<12d", data, base+192)
    widths = struct.unpack_from("<12d", data, base+288)
    delays = struct.unpack_from("<12i", data, base+384)
    output = bytearray()
    for i in range(11):
        if not (0 < knees[i] <= 200 and 0 < widths[i] <= 500 and 2 <= delays[i] <= 100):
            raise ValueError("Ungültige Lenkwerte")
        output.extend(struct.pack("<3f", knees[i], widths[i], delays[i]))
    if not (0 < knees[11] <= 200 and 0 < widths[11] <= 500):
        raise ValueError("Ungültige KI-Lenkwerte")
    output.extend(struct.pack("<2f", knees[11], widths[11]))
    return bytes(output)


def place_points(data):
    """0x4224ee indexes six signed point awards by the one-based finish rank."""
    start = 0x911c0
    table = data[start:start+24]
    if len(table) != 24:
        raise ValueError("Unvollständige Meisterschaftspunkte")
    scores = struct.unpack("<6i", table)
    if not (100 >= scores[0] and scores[-1] >= 0 and
            all(a > b for a, b in zip(scores, scores[1:]))):
        raise ValueError("Ungültige Meisterschaftspunkte")
    return table


def rival_order(data):
    """Four ten-car permutations, including the substitutes for the player."""
    offset = 0x97F98
    if len(data) < offset+160:
        raise ValueError("Fehlende Startaufstellungen")
    entries = struct.unpack_from("<40i", data, offset)
    for i in range(0, 40, 10):
        if sorted(entries[i:i+10]) != list(range(10)):
            raise ValueError("Ungültige Startaufstellung")
    return bytes(entries)


def rival_pull(data):
    """The class corrections are indexed by rank, not car model."""
    if len(data) < 0x98248+44:
        raise ValueError("Fehlende Motorkorrekturen")
    ranks = struct.unpack_from("<11i", data, 0x98248)
    values = struct.unpack_from("<44i", data, 0x98038)
    if sorted(ranks) != list(range(11)) or any(abs(v) > 100 for v in values):
        raise ValueError("Ungültige Motorkorrekturen")
    return struct.pack("<44i", *(values[skill*11+rank] for skill in range(4) for rank in ranks))


def rival_grip(data):
    """CPU drivers use slot 11 for acceleration and a ranked lateral factor."""
    if len(data) < 0x98248+44:
        raise ValueError("Fehlende Gegnerhaftung")
    longitudinal, = struct.unpack_from("<d", data, LAYOUTS[0][0]+11*8)
    ranks = struct.unpack_from("<11i", data, 0x98248)
    lateral = struct.unpack_from("<44d", data, 0x980e8)
    if sorted(ranks) != list(range(11)) or not 0.25 <= longitudinal <= 3 \
            or not all(0.5 <= v <= 2 for v in lateral):
        raise ValueError("Ungültige Gegnerhaftung")
    return struct.pack("<45f", longitudinal, *(lateral[skill*11+rank] for skill in range(4) for rank in ranks))


def rival_engine(data):
    """The AI branch of the German Windows game selects the twelfth motor."""
    base = LAYOUTS[0][0]
    if len(data) < base+528+12*96+64:
        raise ValueError("Fehlender Gegnerantrieb")
    pulse, = struct.unpack_from("<i", data, base+144+11*4)
    curves = struct.unpack_from("<16i", data, base+560+11*96)
    scales = struct.unpack_from("<8d", data, base+528+12*96)
    if not (1 <= pulse <= 1000 and all(0.5 <= s <= 2 for s in scales)):
        raise ValueError("Ungültige Klassenwerte")
    for start in (0, 8):
        x0, y0, x1, y1, x2, y2, x3, y3 = curves[start:start+8]
        if not (x0 == 0 < x1 < x2 < x3 == 199 and 0 < y0 <= 250 and 0 < y1 <= 250
                and y2 == 0 and -100 <= y3 < 0):
            raise ValueError("Ungültiger Gegnerantrieb")
    return struct.pack("<25f", pulse, *curves, *scales)


def parameters(data, editable=False):
    for base, ground in LAYOUTS:
        if len(data) < ground+240:
            continue
        # The separate rival import handles the non-playable twelfth slot.
        grip = struct.unpack_from("<12d", data, base)
        mass = struct.unpack_from("<12i", data, base+96)
        pulse = struct.unpack_from("<12i", data, base+144)
        surface = struct.unpack_from("<30d", data, ground)
        if (not editable and (mass[0] != 500 or mass[5] != 1000)) or surface[:10] != surface[10:20] \
                or surface[:10] != surface[20:] or surface[9] != 0.01:
            continue
        if not all(0.01 <= x <= 10 for x in surface):
            continue
        out = bytearray(struct.pack("<4s10f", b"VQH2", *surface[:10]))
        for i in range(11):
            if not (0.25 <= grip[i] <= 3 and 100 <= mass[i] <= 4000 and 1 <= pulse[i] <= 1000):
                raise ValueError("Unplausible Fahrzeugwerte")
            # Keep the forward rows contiguous for the tuning tool.
            curves = struct.unpack_from("<16i", data, base+528+i*96+32)
            for k in (0, 8):
                x0, y0, x1, y1, x2, y2, x3, y3 = curves[k:k+8]
                if not (x0 == 0 < x1 < x2 < x3 == 199 and 0 < y0 <= 250
                        and 0 < y1 <= 250 and y2 == 0 and -100 <= y3 < 0):
                    raise ValueError("Ungültige Kennlinie")
            out.extend(struct.pack("<19f", grip[i], mass[i], pulse[i], *curves))
        # Reverse has its own knots. The last double column increments turbo charge.
        for i in range(11):
            reverse = struct.unpack_from("<8i", data, base+528+i*96)
            fill, = struct.unpack_from("<d", data, base+432+i*8)
            x0, y0, x1, y1, x2, y2, x3, y3 = reverse
            if not (x0 == 0 < x1 < x2 < x3 == 199 and 0 < y0 <= 250
                    and 0 < y1 <= 250 and y2 == 0 and -100 <= y3 < 0 and 0 < fill <= 5):
                raise ValueError("Ungültige Rückwärtskennlinie oder Turboladung")
            out.extend(struct.pack("<9f", *reverse, fill))
        return out
    raise ValueError("Unbekannte Tabellenfassung. Deutsche Windows- oder 3dfx-Version erforderlich.")


def convert(path, output=OUTPUT):
    if path.stat().st_size > 4*1024*1024:
        raise ValueError("Unerwartete Dateigröße")
    tables = parameters(path.read_bytes())
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        dest = Path(temp) / "handling.vqh"
        dest.write_bytes(tables)
        dest.replace(output / dest.name)
    print("11 Fahrzeuge, 33 Kennlinien, 10 Belagwerte |", output / "handling.vqh")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    convert(args.source, args.output)
