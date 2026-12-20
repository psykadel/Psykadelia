"""A fluted, backlit bonnet mushroom. The younger caps open at runtime."""

from math import cos, sin, tau

from studio import ENAMEL, NACRE, OPAL, SILVER, X, Y, Z, smooth


def meridian(a, r, y):
    turn = a + 0.047 * sin(6 * r + 3 * a)
    flute = 0.041 * sin(5 * turn + 0.51) + 0.027 * cos(9 * turn - 1.31)
    offset = r * (0.093 * cos(turn) + 0.089 * sin(2 * turn)) + r * r * 1.53 * flute
    offset += r * r * (0.159 * r * r + 0.027 * sin(20 * a + 2.41 * r))
    radius = r * (1 + r * (flute + 0.103 * cos(3 * turn + 0.91)))
    return radius * (cos(turn) * X + sin(turn) * Z) + (y + offset) * Y


def create(s):
    s.tag(0)
    stem = [
        (-1.13, 0.139, -0.044, 0.087),
        (-0.97, 0.103, -0.051, 0.061),
        (-0.63, -0.011, -0.091, 0.054),
        (-0.31, -0.049, -0.053, 0.043),
        (-0.03, -0.029, 0.021, 0.041),
        (0.167, 0.009, 0.017, 0.037),
        (0.363, 0.019, -0.017, 0.039),
        (0.519, 0.0, 0.0, 0.053),
        (0.562, 0.0, 0.0, 0.087),
        (0.585, 0.0, 0.0, 0.091),
    ]
    rows = []
    sides = 8 if s.draft else 13
    for y, x, z, width in smooth(stem, 1 if s.draft else 3):
        ring = []
        for i in range(sides):
            a = tau * i / sides + 0.31 * y
            ring.append(x * X + z * Z + y * Y + width * (cos(a) * X + sin(a) * Z))
        rows.append(ring)
    s.loft("Stipe", rows, SILVER, True)
    s.tag(1)
    profile = [
        (0.0, 0.749),
        (0.061, 0.731),
        (0.14, 0.694),
        (0.279, 0.613),
        (0.427, 0.519),
        (0.583, 0.359),
        (0.679, 0.291),
        (0.721, 0.277),
        (0.709, 0.251),
        (0.661, 0.249),
        (0.563, 0.303),
        (0.419, 0.407),
        (0.281, 0.511),
        (0.157, 0.559),
        (0.067, 0.565),
        (0.0, 0.563),
    ]
    rows = []
    circle = 32 if s.draft else 80
    for r, y in profile:
        band = [meridian(tau * i / circle, r, y) for i in range(circle)] if r else [y * Y]
        rows.append(band)
    s.loft("Pileus", rows, NACRE, True)
    count = 18 if s.draft else 40
    for i in range(count):
        s.tag(2, i)
        a = tau * (i + 0.17) / count
        rows = []
        rib = [
            (0.057, 0.537, 0.039),
            (0.151, 0.511, 0.081),
            (0.281, 0.433, 0.113),
            (0.417, 0.331, 0.109),
            (0.563, 0.257, 0.077),
            (0.643, 0.231, 0.041),
            (0.694, 0.251, 0.019),
        ]
        for r, y, h in rib[(1 + i % 3 if i % 2 else 0) :]:
            arc = a + 0.023 * sin(4 * a + 6.31 * r)
            w = 0.059 - 0.021 * r
            rows.append(
                [
                    meridian(arc + w * dx, r, y + h * dy * (0.987 + 0.119 * sin(i * 5.7 + 3 * r)))
                    for dx, dy in ((0.0, 1.0), (1.0, 0.319), (0.239, -1.0), (-0.93, 0.009))
                ]
            )
        s.loft("Lamella", rows, OPAL if i % 2 == 0 else ENAMEL, True)

    if s.draft:
        return
    s.tag(3)
    for i in range(11):
        a = tau * (i + 0.17 * sin(3 * i)) / 11
        center = meridian(a, 0.697, 0.254)
        size = 0.007 + 0.017 * (0.5 + 0.5 * sin(2.41 * i)) ** 2
        s.gem("Dew", center - 0.51 * size * Y, Y, X, (size, 1.47 * size, size), SILVER, 6)
