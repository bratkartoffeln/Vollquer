"""Read the car bodies, wheels and colour atlas from a supplied archive."""
import argparse
from pathlib import Path
import struct
import tarfile
import tempfile

if __package__:
    from .import_levels import OUTPUT, XZ, Y, atlas, sections
else:
    from import_levels import OUTPUT, XZ, Y, atlas, sections


def read_cars(path):
    files = {}
    with tarfile.open(path, "r:gz") as archive:
        for member in archive:
            file = Path(member.name.lower())
            part = file.suffix[1:]
            if not (file.name == "sys.col" or (file.parent.name == "cars" and
                    file.stem == "cars" and part in ("msh", "plc", "tex"))):
                continue
            if part in files or not member.isfile() or not 0 < member.size <= 1024**2:
                raise ValueError(f"Ungültiger oder doppelter Eintrag {file}")
            files[part] = archive.extractfile(member).read()
    if len(files) != 4:
        raise ValueError("Cars.msh, Cars.plc, Cars.tex und sys.col erforderlich")
    return files


def geometry(files):
    # The tens digit selects the car. Part 0 is the shell, 1..4 are wheels.
    parts = {}
    for i, (code, _, points, faces) in enumerate(sections(files)):
        if code in parts or not points:
            raise ValueError("Doppeltes oder leeres Bauteil")
        px, py, pz = struct.unpack_from("<3i", files["plc"], 12+i*20)
        # +X is the nose. Unlike the slopes, vehicles retain a uniform scale.
        local = [(z-pz*XZ, (y/Y-py)*XZ, px*XZ-x) for x, y, z in points]
        parts[code] = ((pz*XZ, py*XZ, -px*XZ), local, list(faces))
    if set(parts) != {car*10+p for car in range(11) for p in range(5)}:
        raise ValueError("Elf Karosserien mit je vier Rädern erwartet")
    rows, pixels = atlas(files, 6)
    result = bytearray(struct.pack("<4sI", b"VQC1", rows))
    for code, (center, points, faces) in sorted(parts.items()):
        if not code % 10:
            axles = [parts[code+i][0] for i in range(1, 5)]
            origin = tuple(sum(axis)/4 for axis in zip(*axles))
        offset = tuple(a-b for a, b in zip(center, origin))
        if not 1 <= len(faces) <= 512 or max(map(abs, offset)) > 8:
            raise ValueError("Ungültige Bauteilgröße")
        result.extend(struct.pack("<3fI", *offset, len(faces)))
        for _, i, j, k, u, v, s, t, w, h, _, page in faces:
            if max(i, j, k) >= len(points) or page >= 6 or max(u, v, s, t, w, h) > 65536:
                raise ValueError("Ungültiges Fahrzeugdreieck")
            for idx, a, b in ((i, u, v), (j, s, t), (k, w, h)):
                result.extend(struct.pack("<5f", *points[idx], (page%4+a/65536)/4,
                                          (page//4+b/65536)/rows))
    return result + pixels


def convert(path, output=OUTPUT):
    data = geometry(read_cars(path))
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output) as temp:
        staged = Path(temp) / "cars.vqc"
        staged.write_bytes(data)
        staged.replace(output / staged.name)
    print("11 Fahrzeuge mit 44 Rädern |", output / "cars.vqc")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args()
    convert(args.archive, args.output)
