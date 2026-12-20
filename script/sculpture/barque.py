"""Narrow-hulled sun ship. The stern rises much higher than the deck."""

from math import pi, tau

from studio import EMBER, ENAMEL, GOLD, INK, OPAL, X, Y, Z, polar


def sheer(x):
    return 0.079 + 0.218 * x * x + 0.021 * x


def create(s):
    s.tag(0)
    sections, rail, waterline, middle = [], [], [], []
    for j in range(41):
        x = 1.019 * (j / 20 - 1)
        y = sheer(x)
        depth = 0.191 - 0.104 * x * x
        width = 0.181 - 0.132 * x * x
        center = X * x + Y * y
        sections.append(
            [
                center + w * width * Z - h * depth * Y
                for w, h in [
                    (-0.91, 0),
                    (0.91, 0),
                    (1, 0.091),
                    (0.73, 0.714),
                    (0.37, 0.964),
                    (0, 1),
                    (-0.37, 0.964),
                    (-0.73, 0.714),
                    (-1, 0.091),
                ]
            ]
        )
        rail.append(sections[-1][2])
        waterline.append(sections[-1][4])
        middle.append(sections[-1][2].lerp(sections[-1][3], 0.71))
    s.loft("Night hull", sections, INK, True)
    # Fine turned stem opposite a heavy stern and slanted canopy.
    stem = [
        X * x + Y * y
        for x, y in [
            (-0.986, 0.208),
            (-0.941, 0.291),
            (-0.911, 0.369),
            (-0.918, 0.451),
            (-0.951, 0.509),
            (-1.021, 0.557),
            (-1.161, 0.604),
        ]
    ]
    s.wire("Hooked stem", stem, [0.065, 0.053, 0.036, 0.029, 0.024, 0.031, 0.017], GOLD)
    prow = []
    for x, y, w, z in [
        (0.883, 0.186, 0.139, 0.091),
        (0.876, 0.353, 0.141, 0.096),
        (0.898, 0.409, 0.127, 0.093),
        (0.921, 0.498, 0.093, 0.067),
        (0.904, 0.671, 0.067, 0.061),
    ]:
        prow.append(
            [
                X * (x + dx * w) + Y * y + Z * dz * z
                for dx, dz in [
                    (-1, 0),
                    (-0.89, 0.79),
                    (-0.71, 1),
                    (0.763, 1),
                    (1, 0.69),
                    (1, -0.69),
                    (0.763, -1),
                    (-0.71, -1),
                    (-0.89, -0.79),
                ]
            ]
        )
    s.loft("Set of the sun", prow, ENAMEL, bevel=0.006)
    for side in (-1, 1):
        z = Z * 0.074 * side
        s.wire("Shelter", [X * 0.569 + Y * 0.359 + z, X * 0.788 + Y * 0.418 + z], 0.019, GOLD)
        for j in range(3):
            x = 0.581 + 0.081 * j
            s.wire(
                "Aft post",
                [X * x + Y * sheer(x) + z, X * x + Y * (0.361 + 0.021 * j) + z],
                0.013,
                GOLD,
                axis=X,
            )
    if not s.draft:
        for side in (-1, 1):

            def mirror(row):
                return [p - (1 - side) * p.z * Z for p in row]

            s.wire("Gilded sheer", mirror(rail), 0.012, GOLD, 7, axis=Z)
            s.wire("Lunar band", mirror(middle), 0.006, OPAL, 6, axis=Z)
            s.wire("Keel", mirror(waterline), 0.011, ENAMEL, 6, axis=Z)
            for i in range(1, 40):
                a = rail[i]
                b = middle[i]
                center = a.lerp(b, 0.51)
                center.z = side * (center.z + 0.003)
                normal = Y + X * (0.31 * center.x)
                s.gem(
                    "Inlay",
                    center,
                    normal,
                    Z.cross(normal).normalized(),
                    (0.012, 0.046 - 0.027 * a.x * a.x, 0.006),
                    GOLD if i % 3 == 0 else ENAMEL,
                    5,
                )
            for j in (0, 1, 2, 3):
                path = [row[2].lerp(row[3], 0.011 + 0.327 * j) for row in prow]
                s.wire("Gilded fin", mirror(path), 0.007, GOLD, 6, axis=Z)
            s.gem(
                "Stern eye",
                X * 0.909 + Y * 0.457 + Z * 0.083 * side,
                Y,
                X,
                (0.051, 0.076, 0.017),
                OPAL,
            )
            s.wire(
                "Bollard",
                [X * 0.851 + Y * 0.681 + Z * 0.049 * side, X * 0.97 + Y * 0.681 + Z * 0.042 * side],
                0.017,
                GOLD,
                8,
            )
        s.gem("Prow light", stem[-1], -X, Y, (0.032, 0.061, 0.031), OPAL)
        s.gem(
            "Feather",
            stem[4] + Y * 0.052,
            (-X + Y * 3).normalized(),
            Z,
            (0.029, 0.118, 0.019),
            ENAMEL,
        )
        for j in range(12):
            x = 0.461 - 0.097 * j
            y = sheer(x) + 0.017
            for side in (-1, 1):
                p = X * x + Y * y + Z * 0.164 * side
                s.wire("Rowlock", [p - Y * 0.053 - Z * 0.091 * side, p], 0.014, GOLD, 6, axis=X)
                s.gem("Pivot", p, Z, Y, (0.026, 0.033, 0.026), GOLD, 6)
    s.tag(2)
    center = -0.135 * X + 0.636 * Y
    s.gem("Solar seal", center, Z, X, (0.239, 0.054, 0.239), EMBER, 40)
    s.tag(3)
    path = [center + 0.271 * polar(tau * j / 72) for j in range(72)]
    s.wire("Circle of hours", path, 0.017, GOLD, closed=True)
    if not s.draft:
        for side in (-1, 1):
            s.tag(2)
            shadow = center + Z * 0.056 * side + 0.035 * X + 0.023 * Y
            s.gem("Eclipsed center", shadow, Z, X, (0.201, 0.041, 0.201), INK, 32)
            orbit = [shadow + Z * 0.011 * side + 0.192 * polar(tau * j / 72) for j in range(72)]
            s.wire("Corona", orbit, 0.003, GOLD, 6, True)
            for j in range(12):
                s.tag(3, j)
                a = tau * j / 12
                u, v = polar(a), polar(a + pi / 2)
                s.gem(
                    "Ray",
                    center + 0.293 * u + Z * 0.009 * side,
                    u,
                    v,
                    (0.021, 0.067, 0.011),
                    GOLD,
                    6,
                )
                s.gem(
                    "Hour",
                    center + 0.269 * u + Z * 0.023 * side,
                    u,
                    v,
                    (0.012, 0.019, 0.011),
                    OPAL,
                    5,
                )
                s.gem(
                    "Spear",
                    center + 0.309 * u + Z * 0.009 * side,
                    u,
                    v,
                    (0.017, 0.095 if j % 3 == 0 else 0.079, 0.009),
                    ENAMEL,
                    5,
                )
            # The tips lift away from the disc in answer to the chord.
            for j in range(8):
                s.tag(4, j, int(side > 0))
                length = 0.501 + 0.047 * j
                height = 0.053 * j - 0.219
                start = center + X * side * 0.253 + Y * (0.017 * j - 0.081)
                mid = center + X * side * 0.441 + Y * (height * 0.65 - 0.073) + Z * 0.014
                end = center + X * side * length + Y * (height + 0.131 * j / 7)
                s.wire(
                    "Flight",
                    [start, mid, end],
                    [0.006, 0.019, 0.001],
                    ENAMEL if j % 2 == 0 else GOLD,
                    7,
                )
    for index in range(24):
        j = index % 12
        side = 1 if index < 12 else -1
        s.tag(1, j, int(side > 0))
        x = 0.461 - 0.097 * j
        pivot = X * x + Y * (sheer(x) + 0.017) + Z * 0.164 * side
        s.wire(
            "Oar",
            [pivot + Y * 0.093 - Z * 0.039 * side, pivot - Y * 0.337 + Z * 0.143 * side],
            0.009,
            GOLD,
            axis=X,
        )
        s.gem(
            "Paddle",
            pivot - Y * 0.303 + Z * 0.128 * side,
            -Y + Z * 0.423 * side,
            X,
            (0.029, 0.097, 0.01),
            OPAL,
            6,
        )
