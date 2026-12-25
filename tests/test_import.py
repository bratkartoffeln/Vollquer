"""Import reproducibility and stale-copy detection without changing project data."""
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from tools import import_design


class ImportTests(unittest.TestCase):
    def test_committed_copy_is_current(self):
        with redirect_stdout(StringIO()):
            import_design.sync(check=True)

    def test_copy_is_byte_identical_and_repeatable(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "design").mkdir()
            for name in import_design.FILES:
                (root / "design" / name).write_bytes(b'{"name":"Gr\xc3\xb6\xc3\x9fe"}\r\n')
            with patch.object(import_design, "ROOT", root), redirect_stdout(StringIO()):
                import_design.sync()
                first = [(root / "game/data" / n).read_bytes() for n in import_design.FILES]
                import_design.sync()
                import_design.sync(check=True)
                self.assertEqual(first, [(root / "game/data" / n).read_bytes()
                                         for n in import_design.FILES])
                self.assertEqual(first, [(root / "design" / n).read_bytes()
                                         for n in import_design.FILES])

    def test_missing_and_stale_copy_fail_with_fix_command(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "design").mkdir()
            for name in import_design.FILES:
                (root / "design" / name).write_text('{}', encoding="utf-8")
            with patch.object(import_design, "ROOT", root), redirect_stdout(StringIO()):
                with self.assertRaisesRegex(SystemExit, "import_design.py"):
                    import_design.sync(check=True)
                import_design.sync()
                (root / "game/data/katalog.json").write_text('[]', encoding="utf-8")
                with self.assertRaisesRegex(SystemExit, "katalog.json"):
                    import_design.sync(check=True)
