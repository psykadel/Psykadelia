"""A pair of counter-rotating cities, stationary thermal vanes and a dock."""

from math import cos, pi, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, block, polar


def shaft(s, title, profile, finish, n=18):
    rows = [[z * Z + r * polar(tau * i / n) for i in range(n)] for z, r in profile]
    s.loft(title, rows, finish, True)


def axis(s):
    s.tag(0)
    shaft(
        s,
        "Axle",
        [
            (-1.09, 0.037),
            (-1.031, 0.067),
            (-0.873, 0.079),
            (-0.857, 0.117),
            (-0.41, 0.103),
            (-0.391, 0.131),
            (0.419, 0.131),
            (0.493, 0.091),
            (0.717, 0.089),
            (0.791, 0.137),
            (0.901, 0.137),
            (0.957, 0.089),
        ],
        INK,
    )
    shaft(
        s,
        "Drydock",
        [(0.937, 0.09), (0.989, 0.103), (1.011, 0.079), (1.011, 0.053), (0.971, 0.047)],
        SILVER,
        24,
    )
    for i in range(4):
        a = i * tau / 4 + pi * 0.25
        d, t = polar(a), polar(a + pi * 0.5)
        p = 0.617 * Z
        s.wire("Boom", [p + 0.07 * d, p + 0.631 * d], 0.013, GOLD, 7)
        for k in range(3):
            center = p + (0.257 + 0.151 * k) * d
            block(s, "Collector", center, (d, t, Z), (0.069, 0.119, 0.011), LAPIS)
    if s.draft:
        return
    for i in range(7):
        z = -0.859 + 0.043 * i
        shaft(s, "Nozzle radiator", [(z, 0.137), (z + 0.019, 0.143)], SILVER)
    for i in range(14):
        a = i * tau / 14
        d = polar(a)
        line = 0.129 * d
        s.wire("Conduit", [line - 0.219 * Z, line + 0.137 * Z], 0.009, GOLD, 6, axis=X)
        s.wire("Hatch light", [line + 0.799 * Z, line + 0.901 * Z], 0.014, OPAL, 6, axis=Y)
    s.ring("Dock light", 0.069, 1.011, 0.007, OPAL, 48, 6)


def city(s, k, z, r, number, pylons):
    s.tag(k)
    s.ring("Torus", r, z, 0.047, INK, 96, 8)
    shaft(
        s,
        "Bearing",
        [(z - 0.111, 0.153), (z - 0.071, 0.183), (z + 0.079, 0.183), (z + 0.111, 0.153)],
        SILVER,
        24,
    )
    for i in range(pylons):
        a = i * tau / pylons + k * pi * 0.171
        d, t = polar(a), polar(a + pi * 0.5)
        for y in (-1, 1):
            rail = [
                z * Z + u * r * d + w * y * t
                for u, w in ((0.13, 0.049), (0.719, 0.019), (1.0, 0.073))
            ]
            s.wire("Stringer", rail, 0.017, ENAMEL, 7)
            if not s.draft:
                s.wire(
                    "Tension cable", [z * Z + 0.147 * d + y * 0.079 * Z, rail[1]], 0.007, GOLD, 5
                )
        block(s, "Shuttle", z * Z + 0.651 * r * d, (d, t, Z), (0.089, 0.043, 0.031), GOLD)
    for i in range(number):
        a = i * tau / number
        d, t = polar(a), polar(a + pi * 0.5)
        half = r * pi / number
        center = z * Z + r * d
        s.tag(k, i)
        span = 0.093 + 0.017 * cos(5 * a)
        thickness = 0.059 + 0.017 * sin(3 * a)
        axes = (d, t, Z)
        block(s, "Habitation", center, axes, (thickness, 0.91 * half, span), SILVER, 0.013)
        if s.draft:
            continue
        for y in (-1, 1):
            point = center + span * y * Z
            block(s, "Windows", point, axes, (thickness * 0.639, half * 0.711, 0.006), ENAMEL)
            point += 0.009 * y * Z
            block(s, "Spine", point, axes, (0.009, 0.69 * half, 0.009), LAPIS)
        if i % 3 == 1:
            p = center + thickness * d
            block(s, "Carriage", p, axes, (0.031, 0.67 * half, span * 0.71), INK)
            s.wire("Mast", [p, p + 0.16 * d], 0.009, GOLD, 6)
            s.gem("Beacon", p + 0.159 * d, d, Z, (0.011, 0.023, 0.011), EMBER, 6)


def create(s):
    axis(s)
    city(s, 1, -0.327, 0.997, 36, 7)
    city(s, 2, 0.243, 0.677, 24, 5)
