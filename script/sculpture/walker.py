"""A walking observatory. Rest positions match the two-link gait in walker.wgsl."""

from math import cos, sin, sqrt, tau

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, bearing


def azimuth(s, name, p, profile, material, n, stretch=1.0, flutes=0):
    rows = []
    for y, r in profile:
        row = []
        for i in range(n):
            a = tau * i / n
            q = bearing(a) * (1.0 + 0.043 * cos(flutes * a) if flutes else 1.0)
            q.x *= stretch
            row.append(p + y * Y + q * r)
        rows.append(row if r else [p + y * Y])
    s.loft(name, rows, material, True)


def knee(hip, foot):
    arm = foot - hip
    d = arm.length
    u = arm.normalized()
    along = (0.551**2 - 0.989**2 + d * d) / (2 * d)
    return hip + u * along + (Y - u * u.y).normalized() * sqrt(0.551**2 - along * along)


def leg(s, i):
    side, k = (-1 if i < 3 else 1), i % 3 - 1
    hip = 0.353 * k * X + 0.017 * Y + 0.209 * side * Z
    ankle = 0.813 * k * X - 0.773 * Y + side * (0.859 - 0.307 * abs(k)) * Z
    bend = knee(hip, ankle)
    s.tag(0)
    s.gem(f"Shoulder {i}", hip, Z, X, (0.073, 0.079, 0.081), LAPIS, 12)
    for j, (a, b) in enumerate(((hip, bend), (bend, ankle))):
        s.tag(j + 1, i)
        normal = (b - a).normalized()
        out = normal.cross(X).normalized()
        width = normal.cross(out).normalized()
        sections = [
            (0.0, 0.039),
            (0.14, 0.051),
            (0.27, 0.031),
            (0.67, 0.019),
            (0.74, 0.029),
            (0.89, 0.021),
            (1.0, 0.029),
        ]
        if j:
            sections = [
                (0.0, 0.043),
                (0.13, 0.037),
                (0.57, 0.016),
                (0.81, 0.011),
                (0.91, 0.021),
                (0.97, 0.013),
                (1.0, 0.023),
            ]
        rings = []
        for t, r in sections:
            p = a.lerp(b, t)
            rings.append(
                [p + r * (out * cos(tau * k / 8) + width * sin(tau * k / 8)) for k in range(8)]
            )
        s.loft(f"Strut {i} {j}", rings, ENAMEL if j else GOLD)
        if s.draft:
            continue
        for n in (1, 3, 4, 5):
            t, r = sections[n]
            q = a.lerp(b, t)
            circle = [
                q + r * (out * cos(k * tau / 12) + width * sin(k * tau / 12)) for k in range(12)
            ]
            s.wire(
                f"Cuff {i} {j} {n}",
                circle,
                0.007,
                GOLD if j else LAPIS,
                5,
                closed=True,
                axis=normal,
            )
        for k in (-1, 1):
            wire = [a.lerp(b, t) + r * 0.971 * k * width for t, r in sections]
            s.wire(f"Fillet {i} {j} {k}", wire, 0.006, GOLD if j else SILVER, 5)
        if j:
            s.gem(f"Beam {i}", bend + side * 0.057 * Z, Z, X, (0.029, 0.031, 0.027), OPAL)
    s.tag(1, i)
    s.gem(f"Knee {i}", bend, Y, X, (0.061, 0.067, 0.061), GOLD, 10)
    s.tag(3, i)
    azimuth(
        s,
        f"Foot {i}",
        ankle,
        [(-0.057, 0.057), (-0.041, 0.061), (-0.017, 0.033), (0.009, 0.029), (0.041, 0.017)],
        GOLD,
        12,
        1.23,
    )


def palanquin(s):
    s.tag(0)
    azimuth(
        s,
        "Lower hull",
        0 * Y,
        [(-0.101, 0.119), (-0.033, 0.199), (0.029, 0.241), (0.131, 0.241), (0.157, 0.226)],
        LAPIS,
        16,
        2.03,
    )
    azimuth(
        s,
        "Cornice",
        0 * Y,
        [(0.107, 0.217), (0.121, 0.261), (0.148, 0.261), (0.163, 0.233)],
        GOLD,
        16,
        2.03,
    )
    azimuth(
        s,
        "Drum",
        0 * Y,
        [
            (0.149, 0.171),
            (0.191, 0.193),
            (0.211, 0.163),
            (0.431, 0.163),
            (0.483, 0.186),
            (0.491, 0.141),
        ],
        INK,
        32,
    )
    azimuth(
        s,
        "Crown",
        0 * Y,
        [
            (0.453, 0.151),
            (0.507, 0.207),
            (0.567, 0.193),
            (0.639, 0.149),
            (0.711, 0.041),
            (0.749, 0.013),
        ],
        ENAMEL,
        16 if s.draft else 72,
        flutes=0 if s.draft else 18,
    )
    for i in range(4):
        p = 0.343 * X * (1 if i % 2 else -1) + 0.101 * Z * (1 if i > 1 else -1)
        azimuth(
            s,
            f"Tower {i}",
            p,
            [(0.141, 0.069), (0.203, 0.059), (0.391, 0.039), (0.437, 0.049), (0.51, 0.041)],
            LAPIS,
            12,
        )
        azimuth(
            s,
            f"Spire {i}",
            p,
            [(0.491, 0.039), (0.531, 0.061), (0.599, 0.037), (0.673, 0.007), (0.717, 0.0)],
            GOLD,
            12,
        )
    azimuth(
        s,
        "Stand",
        0 * Y,
        [(0.697, 0.041), (0.731, 0.057), (0.767, 0.023), (0.914, 0.014)],
        GOLD,
        16,
    )
    s.tag(4)
    s.ring("Solstice", 0.171, 0.0, 0.011, GOLD, 64).location.z = 0.911
    s.gem("Hour", 0.911 * Y, Y, X, (0.057, 0.071, 0.057), EMBER, 16)


def cap(s):
    s.tag(4)
    center = 0.911 * Y
    for i, (r, tilt) in enumerate(((0.157, 0.711), (0.131, -0.931), (0.103, 1.471))):

        def project(a):
            return center + r * (X * cos(a) + (Z * cos(tilt) + Y * sin(tilt)) * sin(a))

        rail = [project(tau * j / 48) for j in range(48)]
        axis = Z * sin(tilt) - Y * cos(tilt)
        s.wire(f"Ecliptic {i}", rail, 0.008, GOLD, 6, closed=True, axis=axis)
        stone = project(1.17 + 2.0 * i)
        s.gem(f"Moon {i}", stone, axis, X, (0.023, 0.031, 0.023), OPAL, 10)
    s.wire("Pin", [center - 0.171 * X, center + 0.171 * X], 0.009, SILVER)


def skyline(s):
    s.tag(0)
    for i in range(3):
        h = (0.209, 0.434, 0.491)[i]
        r = (0.179, 0.177, 0.2)[i]
        s.belt(f"Entablature {i}", r, h, 0.019, GOLD, 48, 6)
    for i in range(18):
        a = tau * i / 18
        p = 0.173 * bearing(a)
        azimuth(
            s,
            f"Column {i}",
            p,
            [
                (0.201, 0.019),
                (0.233, 0.019),
                (0.251, 0.011),
                (0.391, 0.011),
                (0.411, 0.02),
                (0.433, 0.017),
            ],
            GOLD,
            8,
        )
        capline = [
            Y * y + r * bearing(a)
            for y, r in (
                (0.481, 0.187),
                (0.507, 0.214),
                (0.567, 0.201),
                (0.639, 0.153),
                (0.711, 0.043),
            )
        ]
        s.wire(f"Flute {i}", capline, 0.006, GOLD, 6, axis=bearing(a + tau / 4))
        s.tag(5, i)
        s.gem(
            f"Glass {i}",
            0.323 * Y + 0.161 * bearing(a + tau / 36),
            Y,
            bearing(a + tau / 36),
            (0.019, 0.117, 0.026),
            EMBER,
            8,
        )
        s.tag(0)
    for i in range(4):
        p = 0.343 * X * (1 if i % 2 else -1) + 0.101 * Z * (1 if i > 1 else -1)
        for j, h in enumerate((0.191, 0.401, 0.491)):
            path = [
                p + h * Y + (0.061 if j == 0 else 0.049) * bearing(tau * k / 16) for k in range(16)
            ]
            s.wire(f"Balcony {i} {j}", path, 0.013, GOLD, 6, True, Y)
        for j in range(8):
            normal = bearing(tau * j / 8)
            s.wire(
                f"Pier {i} {j}",
                [p + 0.199 * Y + 0.057 * normal, p + 0.391 * Y + 0.041 * normal],
                0.007,
                SILVER,
                5,
                axis=normal,
            )
            s.tag(5, j, i + 1)
            s.gem(
                f"Window {i} {j}",
                p + 0.447 * Y + 0.041 * normal,
                Y,
                normal,
                (0.013, 0.047, 0.013),
                OPAL,
            )
            s.tag(0)
        s.gem(f"Lamp {i}", p + 0.691 * Y, Y, X, (0.023, 0.049, 0.023), EMBER)
    for j in range(24):
        a = tau * j / 24
        normal = bearing(a)
        delta = X * 2.03 * normal.x + Z * normal.z
        s.wire(
            f"Pier {j}",
            [delta * 0.23 + 0.149 * Y, delta * 0.23 + 0.213 * Y],
            0.005,
            GOLD,
            sides=6,
            axis=normal,
        )
    for h, r in ((0.211, 0.23), (0.059, 0.239), (-0.021, 0.211)):
        path = [
            X * 2.03 * r * sin(tau * j / 48) + Y * h + Z * r * cos(tau * j / 48) for j in range(48)
        ]
        s.wire(f"Rail {h}", path, 0.009, GOLD, 6, True, Y)
    azimuth(
        s,
        "Undercroft",
        0 * Y,
        [(-0.169, 0.017), (-0.133, 0.091), (-0.079, 0.131), (-0.04, 0.161)],
        GOLD,
        24,
        1.417,
        12,
    )
    s.gem("Pendulum", -0.181 * Y, Y, X, (0.049, 0.081, 0.049), EMBER, 12)


def create(s):
    for i in range(6):
        leg(s, i)
    palanquin(s)
    if not s.draft:
        skyline(s)
        cap(s)
