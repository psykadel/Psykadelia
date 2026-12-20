"""Light held in a hanging cage. The cup stays level beneath the flame."""

from math import cos, pi, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, bearing


def leaf(s, a, side, i):
    s.tag(1, i, int(side > 0))
    ribs, seam, edge = [], [], []
    for j in range(17):
        t = j / 16
        angle = a + side * (0.081 * sin(pi * t) + 0.33 * t * t)
        alt = 0.071 + 1.421 * t
        ring = cos(alt)
        half = 0.093 + 0.181 * sin(2 * pi * t) ** 2
        if side > 0:
            half *= 0.61
        else:
            half *= 1.13

        def stem(theta, radius):
            return radius * (bearing(angle + theta) * ring + side * Y * sin(alt))

        row = [
            stem(-half, 0.498),
            stem(0, 0.542),
            stem(half, 0.498),
            stem(half, 0.471),
            stem(0, 0.457),
            stem(-half, 0.471),
        ]
        ribs.append(row)
        seam.append(row[1])
        edge.append(row[0])
    s.loft("Pierced leaf", ribs, ENAMEL if side < 0 else INK, True)
    if s.draft:
        return
    s.wire("Foil", seam, 0.0071, GOLD, 6, axis=bearing(a + pi / 2))
    s.wire("Hairline", edge, 0.0053, GOLD, 5, axis=bearing(a + pi / 2))
    peak = seam[4]
    axis = (seam[6] - seam[2]).normalized()
    normal = peak.normalized()
    flank = normal.cross(axis).normalized()
    s.gem("Pear setting", peak, axis, flank, (0.033, 0.063, 0.019), GOLD, 6)
    s.gem(
        "Ancient glass",
        peak + normal * 0.014,
        axis,
        flank,
        (0.023, 0.046, 0.018),
        OPAL if side < 0 else EMBER,
        7,
    )
    s.gem(
        "Point",
        seam[11],
        (seam[12] - seam[10]).normalized(),
        bearing(a + pi / 2),
        (0.013, 0.029, 0.013),
        SILVER,
        5,
    )


def create(s):
    s.tag(1)
    s.lathe(
        "Divided belt",
        [
            (0.453, -0.053),
            (0.511, -0.053),
            (0.517, -0.039),
            (0.517, 0.039),
            (0.511, 0.053),
            (0.453, 0.053),
        ],
        INK,
        72,
        closed=True,
    )
    for i in range(10):
        for side in (-1, 1):
            leaf(s, tau * (i + 0.5) / 10, side, i)
    s.tag(1)
    for side in (-1, 1):
        s.lathe(
            "Crown",
            [
                (0.053, 0.461 * side),
                (0.174, 0.489 * side),
                (0.137, 0.525 * side),
                (0.077, 0.546 * side),
                (0.053, 0.579 * side),
            ],
            GOLD,
            32,
            closed=True,
        )
    s.gem("Plumb", -0.677 * Y, Y, X, (0.065, 0.181, 0.065), CRYSTAL)
    for j in range(4):
        u = bearing(tau * (j + 0.5) / 4)
        start = 0.596 * u
        s.wire("Mount", [0.492 * u, start], 0.026, GOLD, axis=Y)
        s.wire("Suspension", [start, 1.43 * Y + u * 0.038], 0.009, GOLD, axis=u)
        s.gem("Attachment", start, u, Y, (0.057, 0.074, 0.057), GOLD, 8)
    s.lathe("Yoke", [(0.026, 1.388), (0.081, 1.415), (0.056, 1.463), (0, 1.561)], GOLD, 24)
    if not s.draft:
        s.wire("Hanging rod", [1.463 * Y, 1.942 * Y], 0.013, GOLD, 8, axis=X)
        for side in (-1, 1):
            s.belt("Repousse", 0.516, 0.041 * side, 0.0091, GOLD)
            s.belt("Torsade", 0.132, 0.528 * side, 0.008, ENAMEL, 48, 5)
            s.belt("Corm", 0.077, 0.549 * side, 0.007, GOLD, 40, 6)
            for j in range(2):
                braid = [
                    bearing(tau * i / 144) * 0.5167
                    + Y * (0.024 * side * sin(20 * tau * i / 144 + j * pi * 0.39))
                    for i in range(144)
                ]
                s.wire("Woven band", braid, 0.0036, GOLD, 5, True, Y)
        for i in range(20):
            u, v = bearing(tau * i / 20), bearing(tau * i / 20 + pi / 2)
            s.tag(1, i % 12, i // 12)
            s.gem("Stud", 0.521 * u, Y, v, (0.017, 0.02, 0.011), OPAL, 6)
        s.tag(1)
        for j in range(4):
            u = bearing(tau * (j + 0.5) / 4)
            start = 0.596 * u
            end = 1.43 * Y + u * 0.038
            s.gem("Clasp", start + 0.053 * u, u, Y, (0.036, 0.031, 0.041), OPAL)
            for k in range(9):
                center = start.lerp(end, 0.111 * k + 0.071)
                s.gem(
                    "Chain knot",
                    center,
                    end - start,
                    bearing(tau * (j + 1.5) / 4),
                    (0.013, 0.031, 0.013),
                    SILVER,
                    5,
                )
        s.belt("Lotus base", 0.058, -0.609, 0.009, OPAL, 32, 6)
    s.tag(2)
    s.lathe(
        "Free cup",
        [
            (0, -0.263),
            (0.144, -0.244),
            (0.279, -0.187),
            (0.333, -0.11),
            (0.311, -0.101),
            (0.23, -0.16),
            (0, -0.161),
        ],
        GOLD,
    )
    s.belt("Lip", 0.33, -0.108, 0.011, EMBER, 64, 6)
    for side in (-1, 1):
        # Pair of trunnions along the axis normal to the plane of swing.
        s.wire(
            "Journal",
            [0.49 * side * Z, 0.369 * side * Z, 0.291 * side * Z - 0.153 * Y],
            0.017,
            SILVER,
            8,
            axis=X,
        )
    s.tag(3)
    s.lathe(
        "Light",
        [(0, -0.181), (0.117, -0.113), (0.151, 0.016), (0.089, 0.149), (0.046, 0.213), (0, 0.367)],
        EMBER,
        40,
    )
