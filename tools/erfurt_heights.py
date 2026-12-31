"""Reproject Mapterhorn's Terrarium tiles onto the Erfurt driving grid."""
import gzip
from io import BytesIO
import math
from pathlib import Path
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

NORTH, CENTER = 50.98578, 11.0302734375
METRES = 40075016.6856 / 360
EAST_SCALE = METRES * math.cos(math.radians(50.97455))
ORIGIN = (-11500, -11000)
SIZE = (24000, 22000)
STEP = 250 / 16
ZOOM, PIXELS = 13, 512


def _tile(cache, x, y):
    path = cache / f"dem-{ZOOM}-{x}-{y}.webp"
    if path.exists():
        data = path.read_bytes()
    else:
        url = f"https://tiles.mapterhorn.com/{ZOOM}/{x}/{y}.webp"
        request = Request(url, headers={"User-Agent": "Vollquer-Erfurt-Map (+https://github.com/bratkartoffeln/Vollquer)"})
        with urlopen(request, timeout=60) as response:
            data = response.read()
    with Image.open(BytesIO(data), formats=["WEBP"]) as image:
        if image.size != (PIXELS, PIXELS):
            raise ValueError(f"Ungültige Höhenkachel {path}")
        r, g, b = np.asarray(image.convert("RGB"), dtype=np.float32).transpose(2, 0, 1)
    if not path.exists():
        path.write_bytes(data)
    # Decode before filtering, including pixels spanning a carry.
    return (r - 128) * 256 + g + b / 256


def build_heights(cache: Path, output: Path):
    cache.mkdir(parents=True, exist_ok=True)
    # Include the last sample on both axes to share exact tile-edge heights.
    x = ORIGIN[0] + np.arange(0, SIZE[0] + STEP, STEP)
    z = ORIGIN[1] + np.arange(0, SIZE[1] + STEP, STEP)
    lon = CENTER + (x - 1500) / EAST_SCALE
    lat = NORTH - z / METRES
    # The first Web Mercator pixel is centred at 0.5. Compute the nonlinear
    # latitude transform per row to keep the outer districts aligned.
    width = PIXELS * (1 << ZOOM)
    u = (lon + 180) * width / 360 - 0.5
    v = (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) * width / 2 - 0.5
    left, top = int(u[0] // PIXELS), int(v[0] // PIXELS)
    mosaic = np.block([[_tile(cache, i, j) for i in range(left, int(u[-1] // PIXELS) + 1)]
                       for j in range(top, int(v[-1] // PIXELS) + 1)])
    # Smooth curbs and embankments across tile boundaries before downsampling.
    gaussian_filter(mosaic, sigma=1.7, output=mosaic)
    samples = np.meshgrid(v - top * PIXELS, u - left * PIXELS, indexing="ij")
    height = map_coordinates(mosaic, samples, order=1)
    if not np.all((100 < height) & (height < 600)):
        raise ValueError("Unplausible Höhe im Erfurter Geländemodell")
    # Centimetre pairs, absolute height, little-endian, X running fastest.
    raw = np.rint(height * 50).astype("<i2").tobytes()
    output.mkdir(parents=True, exist_ok=True)
    with gzip.GzipFile(output / "erfurt.dem", "wb", mtime=0) as stream:
        stream.write(raw)
    return height.astype(np.float64)
