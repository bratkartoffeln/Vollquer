from pathlib import Path
import runpy
import tempfile
import unittest


shared_music = runpy.run_path(str(Path(__file__).resolve().parents[1] /
                                  "packaging/windows/install.py"))["shared_music"]


class WindowsMusic(unittest.TestCase):
    def test_existing_tracks_survive_updates(self):
        with tempfile.TemporaryDirectory() as temp:
            base = Path(temp)
            shared_music(base)
            shared = base / "Music"
            self.assertEqual(list(shared.iterdir()), [])
            old = base / "0.0.183/Spiel/Music"
            old.mkdir(parents=True)
            for i in range(1, 9):
                (old / f"Track{i:02}.mp3").write_bytes(bytes([i]))
            (shared / "Track02.mp3").write_bytes(b"custom")
            shared_music(base)
            (old / "Track03.mp3").write_bytes(b"changed")
            shared_music(base)
            self.assertEqual(len(list(shared.iterdir())), 6)
            self.assertEqual((shared / "Track02.mp3").read_bytes(), b"custom")
            self.assertEqual((old / "Track02.mp3").read_bytes(), bytes([2]))
            for i in range(3, 8):
                self.assertEqual((shared / f"Track{i:02}.mp3").read_bytes(), bytes([i]))
