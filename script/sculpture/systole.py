"""A glass anatomical heart, with flaring tubular vessels and coronary tracery."""

from math import cos, exp, pi, sin, tau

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
    X,
    Y,
    Z,
    smooth,
)


def muscle(a, u):
    x = 0.303 * u * u - 0.047
    z = 0.183 * u * u - 0.069 * u
    girth = sin(pi * (0.481 + 0.519 * u)) ** 0.561 * (1 + 0.059 * sin(6.17 * u))
    scar = 1.0 - cos(a - 0.413 + 0.511 * u + 0.113 * sin(5.13 * u))
    groove = 0.047 * exp(-111 * scar) + 0.021 * exp(59 * (scar - 2))
    reach = girth * (1 - groove + 0.023 * cos(3 * a + 2 * u) + 0.037 * cos(2 * a + 2.93 * u))
    y = 0.19 - 1.03 * u + (0.167 - 0.097 * u) * cos(a - 1.171) * (1 - u)
    return V((x + 0.571 * sin(a) * reach, y, z + 0.493 * cos(a) * reach))


def chamber(s):
    steps, count = (15, 27) if s.draft else (41, 73)
    rows = [[V((0.021, 0.379, -0.091))]]
    for u in (0.269, 0.571, 0.91):
        rows.append(
            [
                muscle(tau * i / count, 0.0) * u + rows[0][0] * (1 - u) + 0.051 * sin(pi * u) * Y
                for i in range(count)
            ]
        )
    for k in range(steps):
        rows.append([muscle(tau * i / count, k / steps) for i in range(count)])
    rows.append([V((0.256, -0.84, 0.114))])
    s.loft("Ventricles", rows, NACRE, True)


def lobe(s, title, center, size, tilt, finish):
    c = V(center)
    steps, count = (9, 13) if s.draft else (17, 37)
    high = cos(tilt) * Y + sin(tilt) * X
    side = cos(tilt) * X - sin(tilt) * Y
    rows = [[c - size[1] * high]]
    for i in range(1, steps):
        v = pi * i / steps
        ring = []
        for j in range(count):
            a = tau * j / count
            w = sin(v) * (1 + 0.113 * sin(3 * a + 1.3 * v) + 0.031 * cos(9 * a - v))
            p = size[0] * cos(a) * side + size[2] * sin(a) * Z
            ring.append(c + w * p - size[1] * cos(v) * high)
        rows.append(ring)
    rows.append([c + size[1] * high])
    s.loft(title, rows, finish, True)


def vessel(s, title, nodes, r, finish, axis=Z):
    pts = list(smooth(nodes, 2 if s.draft else 5))
    if s.draft:
        s.wire(title, pts, r, finish, 10, axis=axis)
        return
    # A transported frame keeps the true lumen open through tight bends.
    direction = (pts[1] - pts[0]).normalized()
    u = direction.cross(axis).normalized()
    rings = []
    for i, p in enumerate(pts):
        d = (pts[min(len(pts) - 1, i + 1)] - pts[max(i - 1, 0)]).normalized()
        u = (direction.rotation_difference(d) @ u).normalized()
        v = d.cross(u)
        direction = d
        q = i / (len(pts) - 1)
        width = r * (1.017 + 0.031 * sin(11 * q) - 0.073 * q)
        rings.append((p, width, u, v))
    p, w, u, v = rings[-1]
    layers = rings[:-1] + [(p, w * 1.031, u, v), (p + 0.081 * w * direction, 0.93 * w, u, v)]
    layers += [(x, rad * 0.731, a, b) for x, rad, a, b in reversed(rings)]
    rows = [
        [x + rad * (cos(tau * i / 18) * a + sin(tau * i / 18) * b) for i in range(18)]
        for x, rad, a, b in layers
    ]
    s.loft(title, rows, finish, True, True)


def great_vessels(s):
    s.tag(1)
    vessel(
        s,
        "Aortic arch",
        [
            (-0.101, 0.171, 0.137),
            (-0.161, 0.489, 0.081),
            (-0.107, 0.67, 0.013),
            (0.063, 0.743, -0.047),
            (0.227, 0.677, -0.109),
            (0.297, 0.511, -0.161),
            (0.213, 0.279, -0.291),
            (0.139, -0.049, -0.431),
            (0.113, -0.297, -0.491),
        ],
        0.121,
        EMBER,
    )
    for i, (p, q, end, r) in enumerate(
        [
            ((-0.109, 0.61, 0.017), (-0.133, 0.811, 0.093), (-0.263, 0.937, 0.107), 0.063),
            ((0.019, 0.71, -0.011), (0.031, 0.86, -0.017), (-0.011, 1.009, 0.061), 0.051),
            ((0.157, 0.689, -0.059), (0.197, 0.841, -0.097), (0.327, 0.93, -0.061), 0.061),
        ]
    ):
        vessel(s, "Arch branch " + str(i), [p, q, end], r, EMBER)
    s.tag(2)
    vessel(
        s,
        "Pulmonary trunk",
        [
            (-0.093, 0.133, 0.319),
            (0.011, 0.297, 0.319),
            (0.173, 0.453, 0.199),
            (0.37, 0.483, 0.047),
            (0.623, 0.469, -0.051),
        ],
        0.117,
        ENAMEL,
    )
    vessel(
        s,
        "Right pulmonary artery",
        [
            (0.21, 0.479, 0.163),
            (0.019, 0.519, 0.031),
            (-0.291, 0.477, -0.153),
            (-0.633, 0.419, -0.161),
        ],
        0.077,
        ENAMEL,
        Y,
    )
    vessel(
        s,
        "Superior cava",
        [
            (-0.353, 0.221, 0.037),
            (-0.379, 0.473, 0.029),
            (-0.391, 0.589, 0.061),
            (-0.379, 0.69, 0.097),
        ],
        0.113,
        LAPIS,
    )
    vessel(
        s,
        "Inferior cava",
        [(-0.373, 0.173, -0.179), (-0.431, 0.019, -0.307), (-0.409, -0.203, -0.311)],
        0.101,
        LAPIS,
    )
    for side in (-1, 1):
        for i in range(2):
            h = 0.211 + i * 0.131
            vessel(
                s,
                "Pulmonary vein",
                [
                    (side * 0.177, h, -0.219),
                    (side * 0.413, h - 0.011, -0.273),
                    (side * 0.581, h + 0.047, -0.351),
                ],
                0.061,
                EMBER,
                Y,
            )


def create(s):
    s.tag(0)
    chamber(s)
    lobe(s, "Right atrium", (-0.41, 0.183, 0.031), (0.207, 0.319, 0.289), 0.27, LAPIS)
    lobe(s, "Left atrium", (0.137, 0.261, -0.179), (0.361, 0.221, 0.307), -0.13, INK)
    lobe(s, "Right auricle", (-0.311, 0.281, 0.291), (0.249, 0.121, 0.107), -0.31, LAPIS)
    lobe(s, "Left auricle", (0.383, 0.327, 0.179), (0.231, 0.113, 0.111), 0.51, CRYSTAL)
    great_vessels(s)
    if not s.draft:
        coronary(s)


def coronary(s):
    # Draw the branching networks in the ventricle's own coordinates.
    # Both root and capillaries therefore inherit the twist at runtime.
    def track(a0, u, a1, v, seed):
        def path(t):
            u1 = u + (v - u) * t
            a = (
                a0
                + (a1 - a0) * t
                + 0.037 * min(1, abs(v - u) * 3.97) * sin(3.1 * seed + 8.91 * t) * sin(pi * t)
            )
            return a, u1

        return path

    def lay(curve, r, kind, detail, name):
        pts, radii = [], []
        for i in range(detail + 1):
            t = i / detail
            a, u = curve(t)
            rho = r * (1 - 0.69 * t)
            p = muscle(a, u)
            radial = sin(a) * X + cos(a) * Z
            pts.append(p + rho * 0.37 * radial)
            radii.append(rho if i != detail else 0.0)
        axis = Y if detail <= 9 else Z
        s.wire(name, pts, radii, kind, 9 if detail > 30 else 6, axis=axis)

    for i, (base, end, span, r, kind) in enumerate(
        [
            (0.411, -0.051, 0.959, 0.021, GOLD),
            (0.543, 0.079, 0.929, 0.016, OPAL),
            (-1.19, -1.651, 0.74, 0.015, EMBER),
            (1.51, 1.199, 0.83, 0.017, EMBER),
            (3.53, 3.177, 0.93, 0.019, OPAL),
            (3.39, 3.053, 0.91, 0.017, GOLD),
        ]
    ):
        s.tag(3, i)
        stem = track(base, 0.009, end, span, i)
        lay(stem, r, kind, 62, "Coronary")
        for j in range(7):
            t = 0.069 + 0.119 * j
            a, u = stem(t)
            hand = (1 if i in (1, 5) else -1) if i in (0, 1, 4, 5) else (-1) ** j
            width = (0.839 + 0.231 * sin(3 * j + i)) * (1 - 0.279 * u)
            v = u + (0.293 + 0.101 * cos(2 * j + i)) * (1 - 0.613 * u)
            v = min(0.973, v)
            b = a + width * hand
            branch = track(a, u, b, v, i + j)
            lay(branch, 0.493 * r * (1 - 0.41 * t), kind, 17, "Anastomosis")
            for k in range(2):
                c, h = branch(0.31 + 0.31 * k)
                fork = track(
                    c, h, c + 0.519 * width * hand, min(0.98, h + 0.029 + 0.039 * k), 2 * i + j + k
                )
                lay(fork, 0.207 * r, kind, 9, "Capillary")

    s.tag(3, 6)
    for i in range(2):
        rim = [
            muscle(tau * j / 144, 0.011 + 0.051 * i + 0.007 * sin(11 * tau * j / 144))
            for j in range(144)
        ]
        s.wire("Coronary sulcus", rim, 0.019 - 0.007 * i, GOLD if i else EMBER, 8, True, Y)
