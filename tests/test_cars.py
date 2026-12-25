"""Exercise the local vehicle importer with generated components."""
from io import BytesIO
from pathlib import Path
import struct
import tarfile
import tempfile
import unittest

from tools import import_cars


def fixture():
    plc = bytearray(struct.pack("<I", 55))
    msh = bytearray()
    # Deliberately store wheels before shells, and cars in descending order.
    for car in reversed(range(11)):
        for part in (1, 2, 3, 4, 0):
            x = 25 if part < 3 else -25
            z = -18 if part % 2 else 18
            plc.extend(struct.pack("<5i", len(msh)//4, 10*car+part, x if part else 0,
                                   0 if part else 12, z if part else 0))
            msh.extend(struct.pack("<2I9i", 3, 1, 0, 0, 0, 0, -5, 0, 2, 0, 1))
            msh.extend(struct.pack("<10IHH", 0, 0, 1, 2, 0, 0, 0, 256, 256, 0, 0, 0))
    return {"msh": msh, "plc": plc, "col": bytes(776), "tex": bytes(6*65536)}


class CarTests(unittest.TestCase):
    def test_components_and_axes(self):
        data = import_cars.geometry(fixture())
        self.assertEqual(len(data), 8+55*76+1024*512*4)
        self.assertEqual(struct.unpack_from("<4sI", data), (b"VQC1", 2))
        self.assertAlmostEqual(struct.unpack_from("<f", data, 12)[0], 0.54)
        x, y, z = struct.unpack_from("<3f", data, 8+76)
        self.assertAlmostEqual(x, -0.81)
        self.assertAlmostEqual(z, -1.125)
        self.assertAlmostEqual(y, 0)

    def test_reject_duplicate_parts_and_invalid_texture_page(self):
        data = fixture()
        struct.pack_into("<i", data["plc"], 8, 102)
        with self.assertRaises(ValueError):
            import_cars.geometry(data)
        data = fixture()
        struct.pack_into("<H", data["msh"], 86, 6)
        with self.assertRaises(ValueError):
            import_cars.geometry(data)

    def test_only_read_needed_assets(self):
        files = fixture()
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "vehicles.tar.gz"
            with tarfile.open(path, "w:gz") as archive:
                for part, content in {**files, "ais": b"unused"}.items():
                    name = "sys.col" if part == "col" else f"CARS/Cars.{part}"
                    member = tarfile.TarInfo(name)
                    member.size = len(content)
                    archive.addfile(member, BytesIO(content))
            self.assertEqual(import_cars.read_cars(path), files)
