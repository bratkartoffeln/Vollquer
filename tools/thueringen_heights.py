"""Reproject Copernicus GLO-30 onto the same metre grid as the Erfurt DTM."""
import gzip
from pathlib import Path
from shutil import copyfileobj
from tempfile import NamedTemporaryFile
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

if __package__:
    from . import erfurt_heights as city
else:
    import erfurt_heights as city


ORIGIN = (-90000, -80000)
SIZE = (210000, 170000)
STEP = city.STEP
SHAPE = tuple(int(metres/STEP)+1 for metres in SIZE[::-1])
# At these latitudes each degree in the AWS COG release has 2,400 columns
# (1.5 arc seconds per post) and 3,600 rows (1 arc second per post).
TILE = (2400, 3600)
WEST, NORTH = 9, 52
ATTRIBUTION = ("produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and "
               "© Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS "
               "by the European Union and ESA; all rights reserved.")


def _read(path, lon, lat):
    with Image.open(path, formats=["TIFF"]) as image:
        # GeoTIFF PixelIsPoint. (0,0) samples the NW corner itself.
        if (image.mode != "F" or image.size != TILE or
                image.tag_v2.get(33922) != (0, 0, 0, lon, lat+1, 0) or
                not np.allclose(image.tag_v2.get(33550, -1), (1/TILE[0], 1/TILE[1], 0))):
            raise ValueError(f"Unerwartetes Copernicus-Raster in {path}")
        values = np.asarray(image)
        if not (0 <= values.min() and values.max() < 1500):
            raise ValueError(f"Fehlende oder ungültige Höhen in {path}")
        return values


def _tile(cache, lon, lat):
    name = f"Copernicus_DSM_COG_10_N{lat:02}_00_E{lon:03}_00_DEM"
    path = cache / f"{name}.tif"
    if path.exists():
        return _read(path, lon, lat)
    url = f"https://copernicus-dem-30m.s3.amazonaws.com/{name}/{name}.tif"
    request = Request(url, headers={"User-Agent": "Vollquer-World (+https://github.com/bratkartoffeln/Vollquer)"})
    with NamedTemporaryFile(dir=cache, delete_on_close=False) as tmp:
        with urlopen(request, timeout=120) as response:
            copyfileobj(response, tmp)
        tmp.close()
        heights = _read(tmp.name, lon, lat)
        Path(tmp.name).replace(path)
        return heights


def _blend(height, x, z, local):
    # Keep every Erfurt sample exactly, except for a 500 m transition
    # inside its perimeter. Both models have the same 15.625 m alignment.
    u = (x-city.ORIGIN[0])/STEP
    v = (z-city.ORIGIN[1])/STEP
    w, h = local.shape[1]-1, local.shape[0]-1
    cols = np.flatnonzero((u >= 0) & (u <= w))
    rows = np.flatnonzero((v >= 0) & (v <= h))
    if not len(rows) or not len(cols):
        return
    u, v = u[cols].astype(int), v[rows].astype(int)
    edge = np.minimum(np.minimum(u, w-u), np.minimum(v, h-v)[:, None])
    t = np.minimum(edge * (STEP/500), 1)
    rect = np.ix_(rows, cols)
    height[rect] += (local[np.ix_(v, u)]*0.02-height[rect]) * (t*t*(3-2*t))


def build(cache: Path, target: Path, erfurt: Path):
    """Write north-to-south rows of absolute centimetres, little-endian int32."""
    cache.mkdir(parents=True, exist_ok=True)
    target.parent.mkdir(parents=True, exist_ok=True)
    local = np.frombuffer(gzip.decompress(erfurt.read_bytes()), dtype="<i2")
    local = local.reshape(tuple(int(m/STEP)+1 for m in city.SIZE[::-1]))
    width, height = TILE
    mosaic = np.empty((2*height, 4*width), dtype=np.float32)
    for row in range(2):
        for col in range(4):
            mosaic[row*height:(row+1)*height, col*width:(col+1)*width] = _tile(
                cache, WEST+col, NORTH-row-1)
    # The source records roofs and tree crowns. Smooth short spikes across
    # degree boundaries before sampling the common terrain and bridge grid.
    gaussian_filter(mosaic, sigma=1.2, output=mosaic)
    x = ORIGIN[0] + np.arange(SHAPE[1])*STEP
    z = ORIGIN[1] + np.arange(SHAPE[0])*STEP
    u = (city.CENTER + (x-1500)/city.EAST_SCALE - WEST)*width
    v = (NORTH - city.NORTH + z/city.METRES)*height
    # Stream bands to disk. A pair of full-size coordinate arrays alone
    # would need over 2 GiB of RAM.
    with NamedTemporaryFile(dir=target.parent, delete_on_close=False) as tmp:
        for start in range(0, SHAPE[0], 128):
            band = slice(start, start+128)
            samples = np.meshgrid(v[band], u, indexing="ij", copy=False)
            values = map_coordinates(mosaic, samples, order=1)
            _blend(values, x, z[band], local)
            (np.rint(values * 50).astype("<i4") * 2).tofile(tmp)
        tmp.close()
        Path(tmp.name).replace(target)
