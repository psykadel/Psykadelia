"""A pear-shaped lacquer deck and an articulated tracking arm."""

from math import acos, atan2, tau

from studio import (
    EMBER,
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
    polar,
    smooth,
)

DISC = -0.217 * X - 0.027 * Y
PIVOT = 0.835 * X + 0.693 * Y
NEEDLE = 0.379 * X - 0.389 * Y


def drum(s, title, c, profile, finish, n=48):
    rows = [[c + z * Z + r * polar(tau * i / n) for i in range(n)] for z, r in profile]
    s.loft(title, rows, finish, True)


def outline(h, expand):
    arm = PIVOT - DISC
    a = atan2(arm.y, arm.x)
    b = acos((1.091 - 0.307) / arm.length)
    return [
        c + Z * h + (r + expand) * polar(a + start + arc * i / n)
        for c, r, start, arc, n in (
            (DISC, 1.091, b, tau - 2 * b, 93),
            (PIVOT, 0.307, -b, 2 * b, 36),
        )
        for i in range(n + 1)
    ]


def deck(s):
    s.tag(0)
    s.loft(
        "Base",
        [outline(h, r) for h, r in ((-0.319, -0.037), (-0.291, 0), (-0.147, 0), (-0.119, -0.027))],
        ENAMEL,
        True,
    )
    drum(
        s,
        "Bearing",
        PIVOT,
        [
            (-0.127, 0.203),
            (-0.069, 0.219),
            (-0.043, 0.209),
            (0.023, 0.147),
            (0.081, 0.099),
            (0.092, 0.091),
        ],
        GOLD,
    )
    if not s.draft:
        for h in (-0.269, -0.179):
            s.wire("Gold edge", outline(h, 0.001), 0.013, GOLD, 7, True)
        drum(s, "Pivot collar", PIVOT, [(-0.097, 0.221), (-0.069, 0.225)], INK)
        drum(s, "Dial", PIVOT, [(-0.049, 0.203), (-0.033, 0.201)], OPAL)
        for i in range(36):
            a = tau * i / 36
            c = PIVOT + 0.213 * polar(a)
            s.wire("Bearing grip", [c - 0.081 * Z, c - 0.041 * Z], 0.009, GOLD, 6, axis=X)
    s.tag(1)
    drum(
        s,
        "Turntable",
        DISC,
        [(-0.133, 0.931), (-0.109, 1.019), (-0.037, 1.017), (-0.017, 0.989)],
        SILVER,
        144,
    )
    drum(
        s, "Record", DISC, [(-0.019, 0.984), (-0.011, 1.0), (0.003, 1.0), (0.009, 0.993)], INK, 160
    )
    drum(s, "Label", DISC, [(0.008, 0.311), (0.013, 0.311)], NACRE, 96)
    drum(s, "Spindle", DISC, [(0.01, 0.033), (0.073, 0.033), (0.091, 0.019)], GOLD)
    if not s.draft:
        for i in range(72):
            s.tag(1, i)
            h = DISC + 1.017 * polar(tau * i / 72) - 0.071 * Z
            s.gem("Cadence", h, polar(tau * i / 72), Z, (0.017, 0.011, 0.021), OPAL, 6)


def arm(s):
    s.tag(2)
    c = PIVOT + Z * 0.153
    drum(s, "Yoke", PIVOT, [(0.089, 0.091), (0.131, 0.119), (0.181, 0.119), (0.229, 0.081)], SILVER)
    path = [
        p + 0.151 * Z
        for p in smooth(
            [
                PIVOT + 0.353 * Y,
                PIVOT,
                PIVOT - 0.241 * Y,
                0.781 * X + 0.251 * Y,
                0.649 * X + 0.123 * Y,
                0.571 * X - 0.051 * Y,
                0.527 * X - 0.211 * Y,
            ],
            5,
        )
    ]
    s.wire("Arm", path, 0.031, SILVER, 16)
    s.wire("Weight", [c + 0.171 * Y, c + 0.33 * Y], 0.093, INK, 20)
    f = (0.61 * X + 0.79 * Y).normalized()
    left = Z.cross(f)
    block(
        s,
        "Headshell",
        NEEDLE + 0.103 * f + 0.149 * Z,
        (f, left, Z),
        (0.171, 0.073, 0.019),
        GOLD,
        0.011,
    )
    block(
        s,
        "Cartridge",
        NEEDLE + 0.068 * f + 0.101 * Z,
        (f, left, Z),
        (0.101, 0.057, 0.037),
        EMBER,
        0.013,
    )
    s.wire("Cantilever", [NEEDLE + 0.107 * f + 0.071 * Z, NEEDLE + 0.019 * Z], 0.009, SILVER, 8)
    s.gem("Diamond", NEEDLE + 0.02 * Z, Z, f, (0.011, 0.011, 0.011), OPAL, 7)
    if s.draft:
        return
    top = NEEDLE + 0.179 * Z
    for i in (-1, 1):
        h = top + 0.091 * f + 0.041 * i * left
        s.wire("Hex bolt", [h - 0.019 * Z, h], 0.018, SILVER, 6, axis=X)
    s.wire(
        "Lift",
        [
            top + 0.089 * f - 0.061 * left - 0.02 * Z,
            top + 0.097 * f - 0.171 * left,
            top + 0.091 * f - 0.213 * left + 0.047 * Z,
        ],
        0.013,
        SILVER,
        10,
    )
    s.wire("Nut", [top - 0.031 * Z + 0.207 * f, top - 0.031 * Z + 0.279 * f], 0.051, INK, 12)
    for h in (0.23, 0.26):
        g = top - 0.031 * Z + h * f
        s.wire("Ring", [g - 0.007 * f, g + 0.007 * f], 0.053, GOLD, 16)
    drum(s, "Guide", PIVOT, [(0.207, 0.079), (0.239, 0.081), (0.251, 0.053)], LAPIS)
    s.gem("Eye", PIVOT + 0.249 * Z, Z, X, (0.047, 0.029, 0.047), EMBER, 16)
    for i in (-1, 1):
        p = c + i * 0.147 * X
        s.wire("Gimbal", [c, p], 0.059, GOLD, 16)
        s.wire("Gimbal bolt", [p - 0.013 * i * X, p + 0.011 * i * X], 0.039, INK, 8)
    for k in range(6):
        p = c + (0.177 + 0.03 * k) * Y
        s.wire("Weight grip", [p, p + 0.011 * Y], 0.097, GOLD, 24)


def create(s):
    deck(s)
    arm(s)
