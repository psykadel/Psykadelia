"""The tide rider. Faceted cuirass, lacquered coronet and a flexible scroll."""

from math import cos, pi, sin, tau

from studio import (
    CRYSTAL,
    EMBER,
    ENAMEL,
    GOLD,
    INK,
    LAPIS,
    NACRE,
    OPAL,
    X,
    Y,
    Z,
    polar,
    smooth,
)

# Height, swept center, front to back half-width, lateral half-width
TORSO = [
    (0.723, 0.013, 0.061, 0.057),
    (0.637, 0.059, 0.119, 0.111),
    (0.493, 0.121, 0.127, 0.103),
    (0.367, 0.077, 0.137, 0.111),
    (0.213, -0.033, 0.191, 0.137),
    (0.043, -0.079, 0.219, 0.153),
    (-0.131, -0.043, 0.211, 0.161),
    (-0.269, 0.051, 0.161, 0.127),
    (-0.357, 0.121, 0.117, 0.103),
    (-0.419, 0.151, 0.09, 0.079),
    (-0.473, 0.179, 0.069, 0.057),
]


def section(y, x, w, h, n=16):
    return [
        y * Y + x * X + (0.97 + 0.03 * cos(6 * a)) * (cos(a) * w * X + sin(a) * h * Z)
        for i in range(n)
        for a in [tau * i / n]
    ]


def mask(s):
    s.tag(1)
    rows = []
    for x, y, w, d in smooth(
        [
            (-0.573, 0.459, 0.043, 0.049),
            (-0.559, 0.473, 0.067, 0.061),
            (-0.497, 0.511, 0.043, 0.047),
            (-0.373, 0.603, 0.057, 0.059),
            (-0.229, 0.651, 0.119, 0.117),
            (-0.093, 0.643, 0.163, 0.129),
            (0.019, 0.641, 0.117, 0.109),
            (0.073, 0.633, 0.079, 0.07),
        ],
        4,
    ):
        rows.append(
            [
                X * x + Y * y + w * Y * cos(tau * i / 20) + d * Z * sin(tau * i / 20)
                for i in range(20)
            ]
        )
    s.loft("Skull", rows, LAPIS, True)
    for side in (-1, 1):
        eye = -0.246 * X + 0.663 * Y + 0.103 * side * Z
        s.gem("Orbit", eye, side * Z, Y, (0.069, 0.041, 0.071), GOLD, 14)
        s.gem("Iris", eye + 0.027 * side * Z, side * Z, Y, (0.045, 0.023, 0.045), INK, 16)
        if s.draft:
            continue
        normal = side * Z
        for j in range(3):
            a = 0.65 + j * 0.8
            p = eye + 0.047 * polar(a)
            s.wire("Brow barb", [p, p + 0.077 * polar(a) + 0.029 * normal], [0.021, 0], GOLD, 6)
        s.gem("Focus", eye + 0.041 * normal, normal, Y, (0.019, 0.017, 0.031), OPAL, 14)
        s.gem("Slit", eye + 0.053 * normal, normal, Y, (0.017, 0.011, 0.009), INK, 8)
        for j in range(3):
            cheek = (-0.161 + 0.039 * j) * X + 0.603 * Y + 0.109 * normal
            s.wire(
                "Operculum",
                [
                    cheek + 0.069 * Y,
                    cheek + 0.019 * normal - 0.017 * X,
                    cheek - 0.063 * Y + 0.029 * X,
                ],
                [0.013, 0.019, 0.005],
                GOLD,
                8,
            )
        for j in range(4):
            p = -0.379 * X + 0.603 * Y + 0.055 * normal
            q = -0.511 * X + 0.503 * Y + 0.046 * normal
            s.gem("Spot", p.lerp(q, j * 0.31), normal, Y, (0.011, 0.011, 0.011), OPAL, 6)
    if not s.draft:
        lip = -0.573 * X + 0.459 * Y
        s.wire("Muzzle", [lip + 0.009 * X, lip - 0.017 * X], 0.041, GOLD, 16, axis=Y)
        s.wire("Mouth", [lip - 0.011 * X, lip - 0.021 * X], 0.031, INK, 16, axis=Y)
    for i in range(5):
        a = tau * i / 5
        p = -0.11 * X + 0.743 * Y + 0.061 * (X * cos(a) + Z * sin(a))
        tip = p + 0.181 * Y + 0.079 * X + 0.043 * (X * cos(a) + Z * sin(a))
        s.wire("Coronet", [p, (p + tip) * 0.5, tip], [0.043, 0.029, 0], GOLD, 7)


def trunk(s):
    s.tag(0)
    rows = []
    for y, x, w, h in smooth(TORSO, 4):
        rows.append(section(y, x, w, h))
    s.loft("Cuirass", rows, ENAMEL, True)

    if s.draft:
        return
    bands = list(smooth(TORSO, 2))[2:20]
    for i, (y, x, w, h) in enumerate(bands):
        s.tag(0, i)
        ring = section(y, x, w, h)
        s.wire("Plate edge", ring, 0.009, GOLD, 4, True, Y)
        for k in (2, 4, 12, 14):
            a = tau * k / 16
            p = ring[k]
            d = X * cos(a) + Z * sin(a)
            tip = p + d * (0.051 + 0.019 * sin(i)) + X * 0.039 + Y * (0.037 if i < 7 else -0.021)
            s.wire("Plate spine", [p - 0.023 * d, p, tip], [0.017, 0.022, 0], NACRE, 5, axis=Y)
        if i < 8 or i > 14:
            p = ring[0] - 0.017 * X
            s.wire(
                "Thorn", [p, p + 0.043 * X, p + 0.127 * X + 0.029 * Y], [0.037, 0.023, 0], GOLD, 8
            )
        for k in (5, 11):
            p = ring[k]
            side = 1 if k == 5 else -1
            s.gem("Bead", p, side * Z, X, (0.019, 0.021, 0.027), OPAL, 5)
    for k in (2, 4, 5, 11, 12, 14):
        s.tag(0, k)
        path = [section(*b)[k] for b in bands]
        s.wire("Keel", path, 0.009, LAPIS, 4, axis=X)


def coil(u):
    a = 0.671 - 8.53 * u
    c = -0.117 * X - 0.627 * Y
    r = 0.337 - 0.291 * u
    w = 0.081 - 0.069 * u
    return c + r * polar(a), polar(a), w


def tail(s):
    s.tag(2)
    n = 96
    rows = []
    for i in range(n + 1):
        u = i / n
        c, v, w = coil(u)
        rows.append(
            [
                c + w * (1 - 0.079 * cos(4 * a)) * (v * cos(a) + Z * sin(a))
                for j in range(8)
                for a in [tau * j / 8]
            ]
        )
    obj = s.loft("Scroll", rows, ENAMEL, True)
    attr = obj.data.attributes.new("path_u", "FLOAT", "POINT")
    for idx, val in enumerate(attr.data):
        val.value = (idx // 8) / n

    if s.draft:
        return
    for i in range(33):
        u = (i + 0.53) / 33
        s.tag(2, i, round(255 * u))
        c, v, w = coil(u)
        ring = [
            c + w * (1 - 0.079 * cos(4 * a)) * (v * cos(a) + Z * sin(a))
            for j in range(8)
            for a in [tau * j / 8]
        ]
        axis = v.cross(Z)
        s.wire("Vertebra", ring, 0.137 * w, GOLD, 4, True, axis)
        if i < 17:
            p = c + 0.79 * w * v
            s.wire("Spur", [p, p + 0.89 * w * v + 0.27 * w * axis], [0.31 * w, 0], NACRE, 6)
        for side in (-1, 1):
            s.gem(
                "Lucent",
                c + side * 0.93 * w * Z,
                side * Z,
                v,
                (0.23 * w, 0.19 * w, 0.19 * w),
                OPAL,
                4,
            )


def dorsal(s):
    s.tag(3)
    rows = []
    for i in range(25):
        u = i / 24
        p = 0.109 * X + (0.139 - 0.371 * u) * Y
        d = (0.129 + 0.147 * sin(pi * u)) * X + (0.11 - 0.193 * u) * Y
        rows.append(
            [
                p + d * v + Z * (sign * 0.009 + v * 0.021 * cos(9 * pi * u))
                for v, sign in [(0, 1), (1, 1), (1, -1), (0, -1)]
            ]
        )
    s.loft("Dorsal fin", rows, CRYSTAL, True)
    if s.draft:
        return
    for i, row in enumerate(rows):
        s.tag(3, i)
        s.wire("Ray", [row[0], row[1]], 0.006, GOLD, 6)
    for side in (-1, 1):
        s.tag(4, 0 if side < 0 else 1)
        root = 0.079 * X + 0.521 * Y + 0.061 * side * Z
        for i in range(9):
            tip = (0.161 + 0.089 * cos(0.4 * i)) * X + (0.47 - 0.019 * i) * Y + 0.231 * side * Z
            p = root - 0.061 * (i / 8) * Y
            s.wire(
                "Frond", [p, (p + tip) * 0.5 + 0.027 * Y, tip], [0.009, 0.013, 0.003], CRYSTAL, 7
            )
            s.gem("Bud", tip, Z, Y, (0.011, 0.011, 0.017), EMBER, 4)


def create(s):
    trunk(s)
    mask(s)
    tail(s)
    dorsal(s)
