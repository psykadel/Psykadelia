"""The Whirler. Powder-blue silk, a veiled face and two open hands."""

from math import cos, sin, tau

from mathutils import Vector as V
from studio import (
    CRYSTAL,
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
    smooth,
)


def ray(a):
    return sin(a) * X + cos(a) * Z


def turn(p, a):
    x, y, z = p
    return V((x * cos(a) - y * sin(a), y * cos(a) + x * sin(a), z))


def robe(s):
    # The fold progressively trails its point at the waist. Its lining
    # follows the identical sweep inside to preserve a thin moving hem.
    rows = []
    n = 64 if s.draft else 192
    levels = 13 if s.draft else 37
    for sign in (1, -1):
        for j in range(levels + 1):
            t = (j if sign == 1 else levels - j) / levels
            row = []
            for i in range(n):
                a = tau * i / n
                fold = (
                    0.51 * sin(11 * a + 1.31 * t)
                    + 0.31 * sin(17 * a - 2.71 * t)
                    + 0.39 * sin(7 * a + 0.831)
                )
                wave = 0.719 * sin(2 * a + 0.71 * t) + 0.391 * cos(3 * a - 1.31 * t)
                h = 0.127 - 0.841 * t + 0.179 * t * t * t
                h += t**3 * (0.127 * wave + 0.043 * fold)
                width = 0.129 + 0.177 * t + 0.607 * t * t
                r = width * (1 + 0.073 * fold) + 0.051 * wave * t + 0.006 * sign * (1 - t)
                row.append(r * ray(a + 0.891 * t) + (h + 0.009 * t * sign) * Y)
            rows.append(row)
    s.tag(1)
    s.loft("Silk and lining", rows, NACRE, True, True)


def garb(s, title, profile, finish, flutes=0.0):
    rows = []
    sides = 16 if s.draft else 48
    for y, x, z, w, d in profile:
        p = y * Y + x * X + z * Z
        ring = []
        for i in range(sides):
            a = tau * i / sides
            layer = 1 + flutes * cos(9 * a + 13.71 * y)
            ring.append(p + layer * (sin(a) * w * X + cos(a) * d * Z))
        rows.append(ring)
    s.loft(title, rows, finish, True)


def body(s):
    s.tag(0)
    garb(
        s,
        "Jacket",
        [
            (0.079, 0.0, 0.0, 0.127, 0.093),
            (0.143, 0.0, 0.0, 0.119, 0.103),
            (0.181, 0.0, 0.0, 0.103, 0.089),
            (0.257, -0.011, 0.007, 0.121, 0.097),
            (0.377, -0.017, 0.011, 0.16, 0.103),
            (0.449, -0.027, 0.017, 0.177, 0.107),
            (0.497, -0.031, 0.013, 0.187, 0.081),
            (0.54, -0.033, 0.011, 0.107, 0.069),
            (0.563, -0.039, 0.003, 0.057, 0.053),
        ],
        LAPIS,
        0.053,
    )
    garb(
        s,
        "Girdle",
        [
            (0.093, 0.0, 0.0, 0.147, 0.14),
            (0.117, 0.0, 0.0, 0.151, 0.141),
            (0.171, 0.0, 0.0, 0.127, 0.113),
            (0.191, 0.0, 0.0, 0.121, 0.109),
        ],
        GOLD,
        0.031,
    )
    garb(
        s,
        "High collar",
        [
            (0.497, -0.03, 0.003, 0.093, 0.071),
            (0.557, -0.039, 0.003, 0.067, 0.063),
            (0.639, -0.061, 0.004, 0.061, 0.049),
        ],
        SILVER,
        0.041,
    )
    head(s)


def head(s):
    center = V((-0.081, 0.681, 0.031))
    rows = []
    sides = 17 if s.draft else 39
    for y, d, w, z in [
        (-0.117, 0.039, 0.029, 0.041),
        (-0.089, 0.073, 0.061, 0.024),
        (-0.041, 0.089, 0.079, 0.009),
        (0.019, 0.093, 0.081, 0.0),
        (0.091, 0.079, 0.069, -0.011),
        (0.121, 0.049, 0.051, -0.009),
        (0.133, 0.021, 0.019, -0.007),
    ]:
        row = []
        for i in range(sides):
            a = tau * i / sides
            tip = 0.017 * max(0, cos(a)) ** 53 * max(0.0, 1.0 - abs(y + 0.031) * 15)
            v = V((w * sin(a), y, z + d * cos(a) + tip))
            row.append(center + turn(v, 0.249))
        rows.append(row)
    s.loft("Onyx mask", rows, INK, True)
    garb(
        s,
        "Veil",
        [
            (0.47, -0.011, -0.151, 0.103, 0.041),
            (0.537, -0.069, -0.103, 0.109, 0.057),
            (0.649, -0.073, -0.033, 0.097, 0.073),
            (0.716, -0.087, -0.041, 0.093, 0.097),
            (0.771, -0.103, -0.013, 0.103, 0.091),
            (0.817, -0.113, -0.017, 0.093, 0.081),
            (0.853, -0.127, -0.021, 0.057, 0.061),
            (0.869, -0.133, -0.023, 0.019, 0.023),
        ],
        ENAMEL,
        0.031,
    )


def limbs(s):
    s.tag(0)
    for hand in (-1, 1):
        p = V((hand * 0.049, 0.133, 0.0))
        pivot = hand > 0
        s.tag(0 if pivot else 3)
        k = V((0.031, -0.349, 0.049) if pivot else (-0.191, -0.371, 0.081))
        foot = V((0.013, -0.797, 0.007) if pivot else (-0.17, -0.743, -0.167))
        path = [
            p,
            (p + k) * 0.5 - 0.017 * hand * X,
            k,
            k.lerp(foot, 0.29),
            k.lerp(foot, 0.73),
            foot,
        ]
        s.wire(
            "Folded trouser", path, [0.043, 0.063, 0.057, 0.069, 0.047, 0.043], LAPIS, 12, axis=X
        )
        heel = foot - 0.049 * Y
        step = V((0.059, -0.021, 0.171) if pivot else (-0.109, -0.067, 0.139))
        s.wire(
            "Slipper",
            [foot + 0.029 * Y, foot, heel, heel + 0.47 * step, heel + step],
            [0.034, 0.037, 0.053, 0.039, 0.019],
            INK,
            11,
            axis=X,
        )
    for side in (-1, 1):
        s.tag(2, int(side > 0))
        knots = (
            [
                (-0.167, 0.491, 0.009),
                (-0.33, 0.539, 0.011),
                (-0.431, 0.597, 0.041),
                (-0.519, 0.693, 0.083),
                (-0.637, 0.757, 0.111),
            ]
            if side < 0
            else [
                (0.111, 0.473, 0.013),
                (0.241, 0.439, 0.033),
                (0.369, 0.371, 0.059),
                (0.497, 0.317, 0.117),
                (0.641, 0.293, 0.157),
            ]
        )
        points = list(smooth(knots, 3 if s.draft else 7))
        rows = []
        n = 13 if s.draft else 31
        for i, p in enumerate(points):
            u = i / (len(points) - 1)
            d = (points[min(len(points) - 1, i + 1)] - points[max(0, i - 1)]).normalized()
            high = side * Z.cross(d).normalized()
            across = high.cross(d)
            radius = 0.069 - 0.059 * u + 0.097 * u**4
            row = []
            for j in range(n):
                a = tau * j / n
                fold = 1 + 0.091 * cos(7 * a + 3.71 * u)
                h = (radius * cos(a) - 0.081 * u**3) * fold
                row.append(p + high * h + across * (radius * sin(a) * 0.911 * fold))
            rows.append(row)
        s.loft("Sleeve", rows, SILVER, True)
        w = V(knots[-1])
        axis = V((-0.913, 0.391, 0.171) if side < 0 else (0.937, -0.341, 0.119)).normalized()
        if not s.draft:
            hand_pose(s, w, axis, side)
            s.wire("Cuff braid", rows[-1], 0.005, GOLD, 7, True, axis)
            s.wire("Sleeve piping", rows[-3], 0.003, GOLD, 6, True, axis)
            p = V(knots[0])
            s.gem("Shoulder", p, axis, axis.cross(Y), (0.073, 0.079, 0.071), LAPIS, 13)
            s.gem("Lapis brooch", p + 0.069 * Z, Z, Y, (0.031, 0.019, 0.029), GOLD, 11)
            s.gem("Button", p + 0.079 * Z, Z, Y, (0.019, 0.013, 0.017), OPAL, 9)


def hand_pose(s, w, d, side):
    # The upper palm receives the light, the other pours it out.
    high = d.cross(Z).normalized()
    across = high.cross(d)
    rows = []
    for k, r, h in [
        (-0.041, 0.033, 0.027),
        (0.009, 0.024, 0.019),
        (0.047, 0.039, 0.017),
        (0.071, 0.041, 0.014),
        (0.091, 0.037, 0.013),
    ]:
        palm = w + k * d
        rows.append(
            [
                palm + across * r * sin(tau * i / 13) + high * h * cos(tau * i / 13)
                for i in range(13)
            ]
        )
    s.loft("Palm", rows, GOLD, True)
    for i, length in enumerate([0.061, 0.079, 0.087, 0.081]):
        off = (i - 1.5) * 0.019
        start = w + 0.079 * d + off * across
        steps = []
        for u in (0, 0.227, 0.513, 0.819, 0.962, 1.0):
            curve = (0.031 * u * u - 0.017 * u) * high
            steps.append(start + d * u * length + u * off * 0.719 * across + curve)
        s.wire("Fingertip", steps, [0.009, 0.009, 0.008, 0.007, 0.005, 0.0], GOLD, 7, axis=high)
    thumb = w + 0.03 * d + 0.027 * across
    s.wire(
        "Thumb",
        [
            thumb,
            thumb + 0.019 * d + 0.021 * across,
            thumb + 0.042 * d + 0.031 * across + 0.007 * high,
            thumb + 0.063 * d + 0.041 * across + 0.011 * high,
        ],
        [0.014, 0.013, 0.009, 0.0],
        GOLD,
        8,
        axis=high,
    )


def jewelry(s):
    s.tag(0)
    c = V((-0.099, 0.763, 0.006))

    def brow(a):
        y = -0.039 * max(0, cos(a)) ** 4
        return c + turn(V((0.091 * sin(a), y, 0.091 * cos(a))), 0.207)

    band = [brow(tau * i / 71) for i in range(71)]
    s.wire("Brow", band, 0.007, GOLD, 7, True, Y)
    s.gem("Morning star", brow(0), Y, X, (0.017, 0.041, 0.019), OPAL, 11)
    for k in range(2):
        rim = [
            0.142 * sin(tau * i / 89) * X + (0.117 + k * 0.041) * Y + 0.133 * cos(tau * i / 89) * Z
            for i in range(89)
        ]
        s.wire("Braiding", rim, 0.007, GOLD, 7, True, Y)
    for i in range(25):
        u = tau * i / 25
        s.gem("Belt", 0.14 * ray(u) + 0.133 * Y, Y, ray(u), (0.013, 0.026, 0.011), OPAL, 7)
    for hand in (-1, 1):
        points = [
            V((hand * 0.059 - 0.037, 0.539, 0.057)),
            V((hand * 0.073 - 0.031, 0.449, 0.113)),
            V((hand * 0.059 - 0.017, 0.381, 0.103)),
            V((-0.011, 0.273, 0.103)),
            V((-hand * 0.069, 0.159, 0.087)),
        ]
        s.wire("Lapel", list(smooth(points, 6)), 0.007, GOLD, 7)
    s.gem("Seal", V((-0.011, 0.273, 0.107)), Y, X, (0.033, 0.051, 0.019), GOLD, 11)
    s.gem("Sapphire", V((-0.011, 0.273, 0.119)), Y, X, (0.019, 0.033, 0.013), EMBER, 9)


def create(s):
    body(s)
    limbs(s)
    robe(s)
    if not s.draft:
        jewelry(s)
        streamers(s)


def streamers(s):
    for i, start in enumerate([V((-0.637, 0.757, 0.111)), V((0.641, 0.293, 0.157))]):
        for j in range(7):
            s.tag(4 + j, i)
            points, radii = [], []
            lane = (j - 3) / 3
            for k in range(86):
                u = k / 85
                a = -u * (1.317 + 0.079 * j)
                scale = 1 + 0.31 * u + 0.21 * u * u + 0.027 * lane
                x = scale * (start.x * cos(a) - start.z * sin(a))
                z = scale * (start.z * cos(a) + start.x * sin(a))
                y = start.y - 0.021 - 0.293 * u * u + lane * (0.011 + 0.217 * u)
                points.append(V((x, y, z)))
                radii.append((0.004 + 0.003 * (j % 3)) * (1 - 0.83 * u))
            obj = s.wire("Streamer", points, radii, CRYSTAL, 5, axis=Y)
            attr = obj.data.attributes.new("path_u", "FLOAT", "POINT")
            for idx, val in enumerate(attr.data):
                val.value = (idx // 5) / 85
