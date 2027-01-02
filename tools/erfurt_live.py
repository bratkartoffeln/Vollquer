"""Local on-demand tile producer for the World Erfurt grid.

Feed the complete ways of an OSM XML or PBF extract to the same graph pass
as the offline pack. Build and compress the actual surfaces only on demand.
"""
import argparse
from functools import lru_cache
import gzip
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory
import time

import numpy as np

from world_tunnels import dynamic
from erfurt import (CENTER, COLS, EAST_SCALE, METRES, NORTH, ORIGIN, OUTPUT,
                    ROWS, TILE, cell_bytes, encode, extract, prepare, read_features)

X0, Z0 = (v//TILE for v in ORIGIN)
FULL = X0, Z0, COLS, ROWS


def inside(window, x, z):
    a, b, w, h = window
    return a <= x < a+w and b <= z < b+h


def read_window(source, window):
    if tuple(window) == FULL:
        return read_features(source)
    x, z, w, h = window
    # Keep neighbouring junctions, the other bank and width observations.
    # smart also keeps all nodes of selected ways and multipolygons.
    margin = 500
    west = CENTER+(x*TILE-1500-margin)/EAST_SCALE
    east = CENTER+((x+w)*TILE-1500+margin)/EAST_SCALE
    south = NORTH-((z+h)*TILE+margin)/METRES
    north = NORTH-(z*TILE-margin)/METRES
    with TemporaryDirectory() as folder:
        part = Path(folder)/"window.osm.pbf"
        subprocess.run(["osmium", "extract", "--bbox", f"{west},{south},{east},{north}",
                        "--strategy", "smart", "-o", str(part), str(source)], check=True)
        return read_features(part)


def handler(prepared, window, tunnels=None):
    # A running game pins one graph. Never join cached and newly edited
    # pieces of a live way when the producer restarts mid-drive.
    version = str(time.time_ns())
    header = encode({"format": 5, "window": window, "session": version, "grades": prepared[-1]})

    @lru_cache(maxsize=256)
    def generate(x, z):
        return cell_bytes(prepared, (z-Z0)*COLS+x-X0, tunnels)

    class Tiles(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path == "/world":
                data = header
            else:
                match = re.fullmatch(rf"/world/{version}/(-?\d{{1,3}})/(-?\d{{1,3}})", self.path)
                if not match or not inside(window, int(match[1]), int(match[2])):
                    self.send_error(404)
                    return
                data = generate(int(match[1]), int(match[2]))
            self.send_response(200)
            self.send_header("Content-Type", "application/gzip")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

    return Tiles


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--osm", type=Path, help="Local XML or PBF covering the requested region and its surroundings")
    source.add_argument("--cache", type=Path, help="Download missing Geofabrik data to this cache")
    parser.add_argument("--window", type=int, nargs=4, default=FULL, metavar=("X", "Z", "COLS", "ROWS"))
    args = parser.parse_args()
    x, z, w, h = args.window
    if min(w, h) <= 0 or not inside(FULL, x, z) or not inside(FULL, x+w-1, z+h-1):
        parser.error("Fenster liegt außerhalb des Erfurter Rasters")
    path = args.osm or extract(args.cache)[0]
    features = read_window(path, args.window)
    # The game samples the same offline DEM. Avoid a second elevation download.
    raw = gzip.decompress((OUTPUT/"erfurt.dem").read_bytes())
    heights = np.frombuffer(raw, dtype="<i2").reshape(16*ROWS+1, 16*COLS+1)/50
    graph = prepare(features, heights)
    if not any(graph[0][(j-Z0)*COLS+i-X0][0] for j in range(z, z+h) for i in range(x, x+w)):
        parser.error("Keine Straßen im gewählten Fenster")
    tunnels = dynamic(features[3], features[6], args.window)
    print(len(tunnels[0]), "Tunnelröhren in", len(tunnels[1]), "Kacheln", flush=True)
    with HTTPServer(("127.0.0.1", 8946), handler(graph, args.window, tunnels)) as server:
        print("World bereit auf 127.0.0.1:8946", args.window, features[1], flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
