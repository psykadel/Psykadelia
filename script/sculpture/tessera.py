"""An inlaid relief made of the two Penrose rhombs, free to move in Z."""

from cmath import phase, rect
from math import pi, sqrt

from studio import ENAMEL, LAPIS, X, Y, Z


def subdivide(depth):
    """Deflate Robinson triangles starting at a fivefold sun. Orient
    every other wedge in reverse to agree along the shared radii.
    """
    phi = (1 + sqrt(5)) / 2
    cells = []
    for i in range(10):
        b = rect(1.861, (2 * i - 1) * pi / 10)
        c = rect(1.861, (2 * i + 1) * pi / 10)
        if i % 2 == 0:
            b, c = c, b
        cells.append((False, 0j, b, c))
    for _ in range(depth):
        smaller = []
        for fat, a, b, c in cells:
            if fat:
                q = b + (a - b) / phi
                r = b + (c - b) / phi
                smaller.extend(((True, r, c, a), (True, q, r, b), (False, r, q, a)))
            else:
                p = a + (b - a) / phi
                smaller.extend(((False, c, p, b), (True, p, c, a)))
        cells = smaller
    return cells


def rhombs(depth):
    """Pair along the base. Leave the clipped half stones at the
    outside edge out of the model rather than filling with triangles.
    """
    remaining = {}
    for fat, a, b, c in subdivide(depth):
        center = (b + c) * 0.5
        key = round(1e6 * center.real), round(1e6 * center.imag)
        if key not in remaining:
            remaining[key] = fat, a, b, c
            continue
        kind, d, f, g = remaining.pop(key)
        assert fat == kind and abs(a + d - 2 * center) < 1e-6
        assert min(abs(b - f), abs(b - g)) < 1e-6
        yield fat, center, (a, b, d, c)
    assert all(abs(b + c) * 0.5 > 1.74 for _, _, b, c in remaining.values())


def create(s):
    for fat, center, points in rhombs(3 if s.draft else 5):
        diagonal = points[1 if fat else 0] - center
        heading = round(10 * phase(diagonal) / pi) % 10
        assert abs((diagonal * rect(1.0, -heading * pi / 10)).imag) < 1e-6
        # Ten bits per center coordinate keep the fine inlay inside
        # even a thin tile. The high nibble is its long diagonal.
        x = round(511.5 + 256 * center.real)
        y = round(511.5 + 256 * center.imag)
        s.tag(16 * heading + 4 * (x % 4) + y % 4, x // 4, y // 4)
        profile = [(0.969, -0.191), (0.969, 0.039)]
        if not s.draft:
            profile.extend(((0.853, 0.046), (0.809, 0.051)))
        rows = []
        for width, height in profile:
            row = []
            for corner in points:
                p = center + width * (corner - center)
                row.append(X * p.real + Y * p.imag + Z * height)
            rows.append(row)
        s.loft("Thick" if fat else "Thin", rows, LAPIS if fat else ENAMEL)
