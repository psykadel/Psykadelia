"""Vitreous. A single smoked glass pane cut into numbered, bevelled cells."""

from math import cos, hypot, pi, sin
from random import Random

from studio import CRYSTAL, OPAL, X, Y, Z


def centers():
    # Quantize *before* cutting so the pivot used by the shader belongs
    # to the cell at every scale. Small splinters near the point of impact
    # give way to much larger, heavier ones along the frame.
    rng = Random(1796)
    sites = [(0., 0.)]

    def add(x, y):
        sites.append((round(64*x)/64, round(112*y)/112))

    for circle, count in [(0.059, 8), (0.151, 13), (0.287, 17), (0.469, 19)]:
        for j in range(count):
            theta = 2*pi*(j + rng.uniform(-0.33, 0.33))/count
            radius = circle*rng.uniform(0.81, 1.17)
            add(radius*cos(theta), radius*sin(theta))
    while len(sites) < 241:
        x, y = rng.uniform(-1.881, 1.881), rng.uniform(-1.061, 1.061)
        if hypot(x, y) < 0.55:
            continue
        if all(hypot(x-a, y-b) > 0.116 for a, b in sites):
            add(x, y)
    return sites


def clip(path, nx, ny, distance):
    """Keep the side of a perpendicular bisector containing the pivot."""
    out = []
    x, y = path[-1]
    gap = x*nx + y*ny - distance
    for a, b in path:
        d = a*nx + b*ny - distance
        if (gap > 0) != (d > 0):
            u = gap/(gap-d)
            out.append((x + (a-x)*u, y + (b-y)*u))
        if d <= 0:
            out.append((a, b))
        x, y, gap = a, b, d
    return out


def create(s):
    sites = centers()
    area = 0.
    w, h = 1.95, 1.11
    for index, (x, y) in enumerate(sites):
        path = [(-w, -h), (w, -h), (w, h), (-w, h)]
        for u, v in sites:
            if (x, y) != (u, v):
                path = clip(path, u-x, v-y, 0.5*(u*u+v*v - x*x-y*y))
        # Check the uncut area before grinding down the edges.
        area += 0.5*sum(a*d-b*c for (a, b), (c, d) in zip(path, path[1:]+path[:1]))
        path = [p for i, p in enumerate(path)
                if hypot(p[0]-path[i-1][0], p[1]-path[i-1][1]) > 0.00029]
        assert len(path) >= 3
        s.tag(128 + int(64*x), 128 + int(112*y), index)
        pivot = x*X + y*Y
        rows = [[pivot + shrink*(a*X + b*Y - pivot) + z*Z for a, b in path]
                for z, shrink in [(-0.017, 0.961), (-0.013, 0.994),
                                  (0.013, 0.994), (0.017, 0.961)]]
        s.loft("Prism", rows, OPAL if index % 7 else CRYSTAL)
    assert abs(area - 4*w*h) < 1.e-5
