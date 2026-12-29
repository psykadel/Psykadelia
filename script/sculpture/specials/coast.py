"""A signed distance to the coast for Meridian's globe.

Made with Natural Earth. Public domain 1:110m land polygons, no borders.
https://www.naturalearthdata.com/about/terms-of-use/
https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson
The app needs only the baked map. No downloads at build or run time.
"""

import argparse
import hashlib
import json
from math import ceil, sqrt
from pathlib import Path

SOURCE = "9e0729ee253ca7d7a5c4ae9395fb1902264c5377c52e224d13dd85010e2835d9"
WIDTH, HEIGHT, REACH = 768, 384, 6


def coast(source):
    cuts = [[] for _ in range(HEIGHT)]
    nearest = [REACH**2] * (WIDTH*HEIGHT)

    def edge(x, y, u, v):
        dx, dy = u-x, v-y
        # Each scan line samples the centres of the texels. A lower
        # vertex belongs to one edge only, and holes use the same parity.
        for j in range(ceil(min(y, v)), ceil(max(y, v))):
            cuts[j].append(x + (j-y)*dx/dy)
        # Closing edges of the chart at the pole and the date line
        # describe a cut in the paper, not a shoreline.
        d = dx*dx+dy*dy
        if d == 0 or x == u in (-0.5, WIDTH-0.5) or y == v == -0.5:
            return
        for j in range(max(0, ceil(min(y, v))-REACH), min(HEIGHT, ceil(max(y, v))+REACH)):
            for i in range(ceil(min(x, u))-REACH, ceil(max(x, u))+REACH):
                t = max(0., min(1., ((i-x)*dx+(j-y)*dy)/d))
                r = (i-x-t*dx)**2 + (j-y-t*dy)**2
                k = j*WIDTH+i % WIDTH
                nearest[k] = min(nearest[k], r)

    for feature in source["features"]:
        polygon = feature["geometry"]
        assert polygon["type"] == "Polygon"
        for ring in polygon["coordinates"]:
            points = [((lon+180)*WIDTH/360-0.5, (lat+90)*HEIGHT/180-0.5) for lon, lat in ring]
            for a, b in zip(points, points[1:]):
                edge(*a, *b)
    for j, row in enumerate(cuts):
        # Even-odd fill across all the disjoint landmasses.
        row.sort()
        assert len(row) % 2 == 0
        for left, right in zip(row[::2], row[1::2]):
            for i in range(ceil(left), ceil(right)):
                k = j*WIDTH+i
                nearest[k] = -nearest[k]
    return bytes(round(127.5 + (-1 if d > 0 else 1)*sqrt(abs(d))*127.5/REACH)
                 for d in nearest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("--export", action="store_true")
    args = parser.parse_args()
    data = args.source.read_bytes()
    if hashlib.sha256(data).hexdigest() != SOURCE:
        raise ValueError("Expected the Natural Earth 110m land GeoJSON listed in coast.py")
    target = Path(__file__).resolve().parents[3]/"engine/src/sculptures/coast.r8"
    baked = coast(json.loads(data))
    if args.export:
        target.write_bytes(baked)
    elif target.read_bytes() != baked:
        raise ValueError(f"{target.name} differs from the map")
