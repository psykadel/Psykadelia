"""A stair whose two ends meet in projection after climbing twenty-four steps."""

from math import cos, sin, tau

from studio import (
    CRYSTAL,
    ENAMEL,
    GOLD,
    INK,
    LAPIS,
    NACRE,
    OPAL,
    SILVER,
    X,
    Y,
    Z,
    block,
)

A = 0.103 * X + 0.057 * Y - 0.083 * Z
B = -0.103 * X + 0.057 * Y - 0.083 * Z
RISE = 0.0285 * Y + 0.021 * Z
START = 0.309 * X - 0.221 * Y - 0.077 * Z
WIDTH = 2.19


def stair(s, c, u, v, w, number, landing):
    half = w * 0.5
    side = WIDTH * 0.5
    s.tag(0, round(number * 2), int(landing))
    axes = u, v, RISE
    block(s, "Cap", c - 0.53 * RISE, axes, (half, side, 0.53), GOLD, 0.003)
    block(s, "Wall", c - 4.11 * RISE, axes, (half + 0.011, side * 0.997, 3.17), LAPIS)
    if s.draft:
        return
    tone = SILVER if landing else ENAMEL
    block(s, "Tread", c + 0.043 * RISE, axes, (half - 0.043, side - 0.081, 0.101), tone, 0.001)
    for k in (-1, 1):
        p = c + k * side * v
        block(s, "Lip", p - 0.417 * RISE, axes, (half - 0.031, 0.019, 0.137), OPAL)
        block(s, "Casement", p - 4.029 * RISE, axes, (half - 0.131, 0.043, 1.917), INK)
        block(s, "Window", p - 3.931 * RISE, axes, (half - 0.217, 0.053, 1.537), NACRE)
        block(s, "Lead", p - 4.031 * RISE, axes, (0.051, 0.063, 1.971), GOLD)
        block(
            s,
            "Marker",
            c + k * (side - 0.193) * v + 0.117 * RISE,
            axes,
            (half * 0.571, 0.031, 0.09),
            GOLD,
        )
    lower = c - 7.49 * RISE
    block(s, "Skirting", lower, axes, (half, side, 0.43), GOLD)
    shaft = 0.071 + 0.047 * cos(number * 3.71)
    if landing:
        shaft = 0.231
        block(s, "Plinth", c + 0.101 * RISE, axes, (0.531, 0.531, 0.117), INK, 0.001)
        block(s, "Inlay", c + 0.181 * RISE, axes, (0.339, 0.339, 0.113), OPAL)
    down = -RISE.normalized()
    for k in (-1, 1):
        p = lower + k * 0.73 * v
        m = shaft * (1 + 0.23 * sin(number + k))
        s.gem("Chime", p + down * m * 0.31, down, X, (0.039, 0.61 * m, 0.039), CRYSTAL)
        s.gem("Star", p + down * m * 0.91, down, X, (0.013, 0.021, 0.013), OPAL, 7)


def create(s):
    c = START
    n = 0
    for u, v, count in ((A, B, 3), (B, -A, 3), (-A, -B, 9), (-B, A, 9)):
        stair(s, c, u, v, WIDTH, n, True)
        for i in range(count):
            step = c + (WIDTH * 0.5 + i + 0.5) * u + (i + 1) * RISE
            stair(s, step, u, v, 1, n + i + 1.5, False)
        n += count + 2
        c += (count + WIDTH) * u + count * RISE
    assert (c - START).xy.length < 1e-6
    stair(s, c, A, B, WIDTH, 0, True)
    assert n == 32
    s.tag(1)
    traveler = c + 0.079 * Y
    s.gem("Traveler", traveler, Z, Y, (0.069, 0.069, 0.069), OPAL, 16)
    s.wire(
        "Equator",
        [traveler + 0.069 * (X * cos(i * tau / 40) + Z * sin(i * tau / 40)) for i in range(40)],
        0.006,
        GOLD,
        6,
        True,
        Y,
    )
