"""Oculus. Carved pockets in a contemporary eightfold vault.

An Ammann-Beenker floor plan. Project a four-dimensional integer
lattice onto two perpendicular planes. Keep points whose second
projection lies inside the octagonal window; the edges of the
surviving unit squares are the ribs of the vault.
"""

from itertools import combinations, product
from math import sqrt

from studio import ENAMEL, LAPIS, X, Y, Z

UNIT = 0.157
C = sqrt(0.5)
ALONG = (1, complex(C, C), 1j, complex(-C, C))
ACROSS = (1, complex(-C, C), -1j, complex(C, C))


def project(v, axes):
    return sum(x * axis for x, axis in zip(v, axes))


def window(v):
    q = project(v, ACROSS)
    a, b = abs(q.real), abs(q.imag)
    return max(a, b, C * (a + b)) < 0.5 + C


def cells():
    vertices = {v for v in product(range(-7, 8), repeat=4) if window(v)}
    for v in sorted(vertices):
        for a, b in combinations(range(4), 2):
            steps = ((), (a,), (a, b), (b,))
            box = [tuple(x + (i in step) for i, x in enumerate(v)) for step in steps]
            if not all(corner in vertices for corner in box):
                continue
            p = [project(t, ALONG) for t in box]
            center = (p[0] + p[2]) * 0.5
            if abs(center) < 10.:
                yield v, a, b, center, p


def create(s):
    for v, a, b, center, corners in cells():
        # Keep the lattice address with the stone. It is exact even
        # after the carved coordinates have been packed to 16 bits.
        x, y, z, w = (t + 8 for t in v)
        s.tag(a * 4 + b, x * 16 + y, z * 16 + w)
        square = b - a == 2
        # Alternate a high point and a low arch. The quarter steps
        # turn a flat border into a faceted niche under raking light.
        def section(radius, bottom, rim=0.):
            points = []
            for i, corner in enumerate(corners):
                nxt = corners[(i + 1) % 4]
                for j, p in enumerate([corner, 0.5 * (corner + nxt)]):
                    q = (center + radius * (p - center)) * UNIT
                    points.append(X * q.real + Y * q.imag + Z * (bottom + j * rim))
            return points

        rise = 0.017 if square else 0.031
        layers = [section(0.993, -0.091), section(0.993, 0.),
                  section(0.901, rise, -0.73 * rise), section(0.709, 0.003, -0.029),
                  section(0.471, -0.037), section(0.199, -0.041)]
        s.loft("Coffer" if square else "Petal", layers, LAPIS if square else ENAMEL)
