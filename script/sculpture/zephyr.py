"""Seed clock. Each pod carries its launch slot and local radial direction."""

from math import cos, pi, sin, sqrt, tau

from studio import ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

COUNT = 112
GOLDEN = 2.399963229728653


def axis(i):
    # Also the rest frame for drifting seeds in zephyr.wgsl.
    y = 1 - 1.8 * (i + 0.5) / COUNT
    a = GOLDEN * i
    n = X * cos(a) + Z * sin(a)
    return n * sqrt(1 - y * y) + Y * y


def parachute(s, i, n, tip, radius):
    # Separate, tapered bristles leave open space to see through the head.
    # Their roots are buried in the narrow cup at the top of the beak.
    side = n.cross(Y).normalized()
    up = n.cross(side)
    verts, faces = [], []
    total = 10 if s.draft else 19
    for k in range(total):
        a = tau * k / total + i * 1.7
        reach = radius * (1 + 0.106 * cos(5 * a + i))
        arc = 0.051 + 0.013 * sin(3 * a + 0.93 * i)
        ray = cos(a) * side + sin(a) * up
        normal = ray.cross(n)
        j = len(verts)
        verts.append(tip + 0.008 * ray)
        for t, w in ((0.31, 0.0026), (0.73, 0.00191)):
            p = tip + t * reach * ray + n * arc * t * (1.61 - 0.61 * t)
            for m in range(3):
                b = tau * m / 3
                verts.append(p + w * (cos(b) * normal + sin(b) * n))
        verts.append(tip + reach * ray + arc * n)
        for m in range(3):
            a = j + 1 + m
            b = j + 1 + (m + 1) % 3
            faces.extend([[j, a, b], [a, a + 3, b + 3, b], [a + 3, j + 7, b + 3]])
    s.solid("Silk", verts, faces, SILVER, True)


def clock(s, i):
    n = axis(i)
    u = n.cross(Y).normalized()
    v = n.cross(u)
    height = 0.536 + 0.015 * sin(1.617 * i)
    radius = 0.128 + 0.017 * cos(2.97 * i)
    rims = [u * cos(tau * j / 6) + v * sin(tau * j / 6) for j in range(6)]

    def ring(t, width):
        return [n * t + r * width for r in rims] if width else [n * t]

    s.tag(1, i)
    s.loft(
        "Achene",
        [
            ring(0.103, 0),
            ring(0.153, 0.017),
            ring(0.195, 0.017),
            ring(0.247, 0.012),
            ring(0.267, 0),
        ],
        GOLD,
        True,
    )
    s.tag(2, i)
    s.loft(
        "Beak",
        [
            ring(0.234, 0.0051),
            ring(height - 0.041, 0.0034),
            ring(height - 0.008, 0.019),
            ring(height + 0.013, 0.021),
            ring(height + 0.021, 0),
        ],
        OPAL,
        True,
    )
    s.tag(3, i)
    parachute(s, i, n, n * height, radius)


def create(s):
    s.tag(0)
    s.lathe(
        "Receptacle",
        [
            (0, -0.158),
            (0.081, -0.133),
            (0.133, -0.061),
            (0.141, 0.017),
            (0.109, 0.083),
            (0.079, 0.127),
            (0, 0.147),
        ],
        INK,
        32,
    )
    path, radii = [], []
    for j in range(29):
        t = j / 28
        path.append(-1.161 * t * Y - (0.207 * t + 0.211 * t * t) * X - 0.191 * t * Z)
        radii.append(0.025 + 0.013 * t + 0.019 * cos(t * pi) ** 8)
    s.wire("Arching stem", path, radii, ENAMEL, 12)
    for k in range(11):
        a = k * tau / 11
        n = X * cos(a) + Z * sin(a)
        v = n.cross(Y)
        rows = []
        for j in range(11):
            u = j / 10
            center = n * (0.083 + 0.154 * u) - Y * (0.069 + 0.227 * u * u)
            rows.append(
                [
                    center
                    + sin(pi * u) * (0.037 * cos(tau * m / 6) * v + 0.013 * sin(tau * m / 6) * Y)
                    for m in range(6)
                ]
                if j in range(1, 10)
                else [center]
            )
        s.loft("Bract", rows, ENAMEL, True)
    for i in range(COUNT):
        clock(s, i)
