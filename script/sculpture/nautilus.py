"""Section through the logarithmic chambers of a luminous shell."""

from math import cos, exp, pi, sin, tau

from studio import ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, polar

ORIGIN = -0.253 * X + 0.289 * Y
LIP = -0.39
SPAN = 2.83 * tau
GROWTH = 0.188
INNER = exp(-GROWTH * tau)


def spiral(angle):
    return 1.59 * exp(GROWTH * (angle - LIP))


def section(angle, t, inset=0):
    radius = spiral(angle)
    big = 0.5 * (1.0 + INNER)
    small = 0.5 * (1.0 - INNER) - 0.013 + inset
    # Roll the inner end of the aperture forward before it meets the lip.
    u = min(1.0, max(0.0, 1.0 + (angle - LIP) / 0.91))
    roll = u * u * (3 - 2 * u) * (0.317 * sin(t) + 0.151 * (1 - cos(t)))
    offset = polar(angle + roll) * (big + small * cos(t)) - Z * small * sin(t)
    return ORIGIN + radius * offset


def shell(studio):
    n = 148 if studio.draft else 264
    m = 9 if studio.draft else 17
    rows = []
    for i in range(n + 1):
        angle = LIP - SPAN * (1 - i / n)
        inner = [section(angle, pi * j / m) for j in range(m + 1)]
        outer = [section(angle, pi * j / m, 0.011) for j in range(m, -1, -1)]
        rows.append(inner + outer)
    studio.tag(0)
    studio.loft("Spiral shell", rows, ENAMEL, True)


def partition(studio, i, angle):
    def edge(t):
        a = angle - 0.144 * sin(pi * t) + 0.071 * t
        x = 0.5 * (1.0 + INNER) + (0.5 * (1.0 - INNER) - 0.014) * cos(pi * t)
        return a, spiral(a) * x

    n = 9 if studio.draft else 15
    rows = []
    for j in range(n + 1):
        u = (j + 0.5) / (n + 1)
        a, r = edge(u)
        depth = spiral(a) * 0.331 * sin(u * pi)
        z = spiral(a) * 0.021
        rows.append(
            [
                ORIGIN + polar(a + w) * r + Z * h
                for w, h in [(-0.017, -depth), (-0.011, z), (0.011, z), (0.017, -depth)]
            ]
        )
    studio.tag(1, i)
    studio.loft("Bowed septum", rows, SILVER, True)
    if not studio.draft:
        light = []
        for j in range(n + 1):
            a, r = edge(j / n)
            light.append(ORIGIN + polar(a) * r + Z * (0.023 * spiral(a)))
        studio.tag(2, i)
        studio.wire("Gilt suture", light, 0.011 * spiral(angle), GOLD, 6)
        radius = spiral(angle)
        if i >= 15:
            studio.tag(3, i)
            pivot = light[1]
            studio.gem(
                "Chamber light",
                pivot + Z * 0.003 * radius,
                Z,
                polar(angle),
                (0.021 * radius, 0.023 * radius, 0.031 * radius),
                OPAL,
                9,
            )


def create(studio):
    shell(studio)
    for i in range(44):
        partition(studio, i, LIP - SPAN + 0.397 + 0.343 * i)
    if not studio.draft:
        polish(studio)


def polish(studio):
    n = 283
    for side in [0.0, pi]:
        studio.tag(4)
        angles = [LIP - SPAN * (1 - i / n) for i in range(n + 1)]
        path = [section(a, side, 0.007) + Z * 0.004 * spiral(a) for a in angles]
        radii = [0.0091 * spiral(a) for a in angles]
        studio.wire("Spiral lip", path, radii, GOLD, 7)
    studio.tag(5)
    for i in range(3):
        a = LIP - i * 0.027
        lip = [section(a, pi * j / 71) - Z * 0.001 for j in range(72)]
        studio.wire(
            "Aperture",
            lip,
            [0.009, 0.017, 0.006][i],
            [OPAL, GOLD, INK][i],
            9,
            axis=polar(a + pi / 2),
        )
    for i in range(18):
        t = pi * (i + 0.5) / 18
        p = section(LIP - 0.027, t)
        studio.gem("Water drop", p, polar(LIP), Z, (0.024, 0.021, 0.024), GOLD, 7)
