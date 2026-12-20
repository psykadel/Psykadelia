"""Black lacquer concertina with a single folding leaf and an oculus pivot."""

from math import cos, sin, tau

from studio import CRYSTAL, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, polar

COUNT = 40
SPAN = 1.27


def rib(i):
    a = SPAN * (2 * i / COUNT - 1)
    return sin(a) * X + cos(a) * Y


def leaf_radius(i):
    return 1.439 + 0.037 * cos(tau * i / 8)


def crease(i, r):
    return r * (rib(i) + (0.022 if i % 2 == 0 else -0.022) * Z)


def create(s):
    s.tag(1)
    # Every row in this loft is a section through the folded paper,
    # joining both surfaces with a particularly fine sealed margin.
    rows = []
    for i in range(COUNT + 1):
        top = leaf_radius(i)
        rows.append(
            [
                crease(i, radius) + z * Z
                for radius, z in [(0.583, 0.004), (top, 0.004), (top, -0.004), (0.583, -0.004)]
            ]
        )
    s.loft("Infinite night", rows, LAPIS)
    for i in range(0, COUNT + 1, 2):
        axis = rib(i)
        cross = axis.cross(Z)
        outer = i in (0, COUNT)
        s.tag(2, i)
        length = 1.517 if outer else 0.661
        rail = []
        for r, w in [
            (0.077, 0.005),
            (0.213, 0.008),
            (0.433, 0.013),
            (0.503, 0.017),
            (length, 0.027 if outer else 0.013),
        ]:
            c = crease(i, r) + (0.016 if outer else -0.011) * Z
            rail.append(
                [c + x * w * cross + y * 0.009 * Z for x, y in [(-1, -1), (-1, 1), (1, 1), (1, -1)]]
            )
        s.loft("Lacquer guard" if outer else "Carved stay", rail, ENAMEL, bevel=0.0027)
    s.tag(0)
    s.ring("Eye of the hinge", 0.127, 0.017, 0.029, GOLD, 32, 8)
    s.gem("Bearing", Z * 0.013, Z, X, (0.103, 0.04, 0.103), CRYSTAL, 16)
    if s.draft:
        return
    for i in range(16):
        axis = polar(tau * i / 16)
        s.gem(
            "Rosette",
            axis * 0.127 + 0.043 * Z,
            axis,
            Z,
            (0.013, 0.03, 0.017),
            OPAL if i % 2 == 0 else INK,
            6,
        )
    s.ring("Palladium pupil", 0.067, 0.052, 0.008, SILVER, 48, 6)
    for i in range(0, COUNT + 1, 2):
        s.tag(2, i)
        axis = rib(i)
        cross = axis.cross(Z)
        guard = i in (0, COUNT)
        post = 0.036 if guard else 0.013
        top = leaf_radius(i)
        line = [crease(i, r) + post * Z for r in [0.173, 0.227, 0.49, 0.604, top]]
        s.wire("Gilt spine", line, [0.004, 0.005, 0.008, 0.009, 0.004], GOLD, 6)
        s.gem(
            "Lance",
            crease(i, 0.56) + Z * (post + 0.003),
            axis,
            cross,
            (0.026, 0.117, 0.021),
            GOLD,
            6,
        )
        s.gem(
            "Rivet",
            crease(i, 0.56) + Z * (post + 0.021),
            axis,
            cross,
            (0.016, 0.031, 0.014),
            OPAL,
            6,
        )
        if guard:
            s.wire(
                "Guard rail",
                [crease(i, r) + 0.016 * Z for r in (0.151, 1.517)],
                [0.013, 0.027],
                GOLD,
                8,
            )
        s.tag(3, i // 2)
        length = 0.107 + 0.049 * cos(tau * i / 8)
        tip = crease(i, top - 0.041) + post * Z
        s.gem("Gilded comet", tip, axis, cross, (0.037, length, 0.018), GOLD, 6)
        s.gem(
            "Falling star",
            tip + 0.016 * Z,
            axis,
            cross,
            (0.021, length * 0.71, 0.011),
            OPAL if i % 4 == 0 else ENAMEL,
            7,
        )
    s.tag(1)
    for i, radius in enumerate((0.59, 0.713, 1.351, 1.417)):
        path = [
            crease(j, radius if i < 2 else leaf_radius(j) - 1.43 + radius) + Z * 0.0081
            for j in range(COUNT + 1)
        ]
        s.wire("Sewn hem", path, 0.0057, GOLD if i in (0, 3) else SILVER, 6)
