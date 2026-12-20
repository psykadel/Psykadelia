"""Five singing storeys on one shaft. Corners rise along a square hip."""

from math import tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, X, Y, Z, bearing

SIDES = (Z, X, -Z, -X)
SILLS = (-0.681, -0.389, -0.121, 0.133, 0.373)


def square(s, name, foot, head, half_width, finish, origin=0 * X):
    shape = (X + Z, X - Z, -X - Z, -X + Z)
    rows = [[origin + y * Y + half_width * v for v in shape] for y in (foot, head)]
    s.loft(name, rows, finish)


def hip(k, side, u, r):
    width = 0.591 - 0.061 * k
    crown = 0.067 - 0.006 * k if k < 4 else 0.147
    height = SILLS[k] + 0.139 - 0.009 * k
    edge = (0.101 - 0.009 * k) * r**3 * abs(u) ** 3
    y = height + crown * (1 - r) ** 2 + 0.017 * (1 - r) + edge
    return width * r * (SIDES[side] + u * SIDES[(side + 1) % 4]) + y * Y


def roof(s, k):
    s.tag(1, k)
    samples = 6 if s.draft else 12
    count = 4 if s.draft else 8
    rows = []
    for sign in (-1, 1):
        for j in range(count + 1):
            u = j if sign == -1 else count - j
            r = (u + 0.211) / (count + 0.211)
            edge = [
                hip(k, side, 2 * i / samples - 1, r) + sign * 0.013 * Y
                for side in range(4)
                for i in range(samples)
            ]
            rows.append(edge)
    s.loft("Blue tiles", rows, LAPIS, True)
    if s.draft:
        return

    for i in range(4):
        s.tag(1, k)
        for u in (-1.0, -0.5, 0.0, 0.5):
            rib = [hip(k, i, u, 0.127 + 0.881 * j / 8) + 0.009 * Y for j in range(9)]
            if u == -1.0:
                tip = rib[-1]
                rib += [tip + (tip.x * X + tip.z * Z) * 0.031 + 0.047 * Y]
                s.wire("Crest", rib, [0.011] * 8 + [0.017, 0.005], GOLD, 6, axis=Y)
            else:
                s.wire("Ridge", rib, 0.009, ENAMEL, 5, axis=Y)
        line = [hip(k, i, j / 6 - 1, 1.0) for j in range(13)]
        s.wire("Eave band", line, 0.014, GOLD, 6, axis=Y)
        corner = hip(k, i, -1, 1.0)
        s.tag(4, k, i)
        s.wire("Chain", [corner, corner - 0.069 * Y], 0.0039, GOLD, 5, axis=X)
        chime = []
        for h, r in [
            (0.047, 0.006),
            (0.06, 0.019),
            (0.079, 0.023),
            (0.087, 0.031),
            (0.091, 0.027),
            (0.091, 0.011),
            (0.063, 0.008),
        ]:
            chime.append([corner - h * Y + r * bearing(tau * j / 8) for j in range(8)])
        s.loft("Wind bell", chime, GOLD, True)
        s.gem("Tongue", corner - 0.099 * Y, Y, X, (0.009, 0.041, 0.009), OPAL, 6)


def gallery(s, k, span):
    base = SILLS[k]
    y = base + 0.139 - 0.009 * k
    for i, normal in enumerate(SIDES):
        h = SIDES[(i + 1) % 4]
        s.tag(1, k)
        corner = (normal + h) * span
        square(s, "Capital", y - 0.027, y + 0.039, 0.036, ENAMEL, corner)
        square(s, "Collar", y - 0.029, y - 0.017, 0.031, GOLD, corner)
        for v in (-1, 1):
            square(s, "Brace", y + 0.003, y + 0.022, 0.021, GOLD, corner + v * h * 0.043)
        for lift, radius in [(0.029, 0.006), (0.049, 0.007), (0.093, 0.011)]:
            h0 = base + lift * (1.0 - 0.041 * k)
            v = normal * span + Y * h0
            s.wire(
                "Crossbeam",
                [v - h * span, v + h * span],
                radius,
                GOLD if lift == 0.049 else INK,
                4,
                axis=Y,
            )
        for j in range(3):
            s.tag(5, k, 3 * i + j)
            root = span * (normal + (j - 1) * 0.489 * h)
            half = 0.019 - 0.001 * k
            square(s, "Glazed screen", base + 0.021, y - 0.011, half, OPAL, root)
            square(s, "Lamp shoe", base + 0.003, base + 0.026, half + 0.005, GOLD, root)
        s.tag(1, k)
        for j in range(4):
            root = span * (normal * 0.647 + (j - 1.5) * 0.411 * h)
            square(s, "Mullion", base, y + 0.022, 0.011, INK, root)


def pinnacle(s):
    s.tag(2)
    for r, y in [(0.153, -0.921), (0.251, -0.803), (0.297, -0.763)]:
        s.belt("Heel", r, y, 0.013, GOLD, 8, 6)
    for i in range(8):
        a = bearing(i * tau / 8)
        s.wire(
            "Skep",
            [
                r * a + y * Y
                for r, y in [(0.017, -1.119), (0.157, -0.929), (0.251, -0.819), (0.341, -0.743)]
            ],
            0.009,
            ENAMEL,
            5,
            axis=bearing((i + 2) * tau / 8),
        )
    s.gem("Pendant", -1.133 * Y, Y, X, (0.043, 0.079, 0.043), OPAL)
    s.tag(3)
    s.gem("Cloud", 0.691 * Y, Y, X, (0.089, 0.049, 0.089), ENAMEL, 12)
    s.gem("Jewel", 1.053 * Y, Y, X, (0.039, 0.071, 0.039), OPAL, 8)
    for i in range(9):
        s.tag(6, i)
        r = 0.099 - 0.0069 * i
        y = 0.741 + i * 0.031
        s.lathe(
            "Wheel",
            [
                (0.003, y - 0.001),
                (0.73 * r, y - 0.007),
                (r, y - 0.003),
                (r, y + 0.007),
                (0.371 * r, y + 0.001),
                (0.003, y + 0.009),
            ],
            GOLD,
            16,
            True,
        )


def create(s):
    s.tag(0)
    s.lathe("Axle", [(0.047, -0.863), (0.047, 0.697)], ENAMEL, 12)
    s.tag(2)
    s.lathe(
        "Keel",
        [(0.0, -1.117), (0.151, -0.936), (0.247, -0.819), (0.337, -0.747), (0.291, -0.697)],
        CRYSTAL,
        8,
    )
    for k, base in enumerate(SILLS):
        s.tag(1, k)
        span = 0.251 - 0.031 * k
        square(s, "Platform", base - 0.041, base + 0.009, span + 0.079, ENAMEL)
        square(s, "Lantern", base, base + 0.153 - 0.009 * k, span * 0.631, EMBER)
        for i, v in enumerate(SIDES):
            tip = v + SIDES[(i + 1) % 4]
            square(s, "Pier", base, base + 0.169 - 0.009 * k, 0.023, GOLD, tip * span)
        if not s.draft:
            gallery(s, k, span)
        roof(s, k)
    s.tag(3)
    s.lathe(
        "Finial",
        [(0.081, 0.594), (0.051, 0.681), (0.017, 0.731), (0.013, 1.031), (0.0, 1.141)],
        GOLD,
        12,
    )
    if not s.draft:
        pinnacle(s)
