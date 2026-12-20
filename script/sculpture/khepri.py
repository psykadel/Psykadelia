"""Dawn pectoral. A paired fan of cloisonné flight feathers and a solar jewel."""

from math import cos, pi, sin, tau

from mathutils import Vector as V
from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, X, Y, Z, polar


def shield(s, name, sections, finish):
    """Follow the crown of each plate with transverse, slightly flattened ovals."""
    rows = []
    n = 12 if s.draft else 28
    for x, y, z, width, rise in sections:
        c = V((x, y, z))
        row = []
        for i in range(n):
            a = tau * i / n
            row.append(c + X * width * cos(a) + Z * rise * sin(a))
        rows.append(row if width else [c])
    s.loft(name, rows, finish, True)


def body(s):
    s.tag(0)
    shield(
        s,
        "Sternum",
        [
            (0, -0.425, -0.019, 0, 0),
            (0, -0.35, -0.03, 0.15, 0.074),
            (0, -0.17, -0.018, 0.241, 0.127),
            (0, 0.049, 0.003, 0.23, 0.131),
            (0, 0.19, 0.024, 0.17, 0.071),
            (0, 0.253, 0.034, 0, 0),
        ],
        INK,
    )
    shield(
        s,
        "Thoracic shield",
        [
            (0, -0.023, 0.049, 0.061, 0.09),
            (0, -0.007, 0.049, 0.222, 0.13),
            (0, 0.071, 0.073, 0.245, 0.132),
            (0, 0.183, 0.079, 0.201, 0.097),
            (0, 0.232, 0.061, 0.132, 0.077),
            (0, 0.241, 0.064, 0.073, 0.053),
        ],
        ENAMEL,
    )
    shield(
        s,
        "Clypeus",
        [
            (0, 0.192, 0.023, 0.123, 0.071),
            (0, 0.254, 0.058, 0.159, 0.092),
            (0, 0.319, 0.083, 0.127, 0.051),
            (0, 0.338, 0.079, 0.092, 0.037),
        ],
        LAPIS,
    )
    for side in (-1, 1):
        shield(
            s,
            "Elytron",
            [
                (side * x, y, z, w, r)
                for x, y, z, w, r in [
                    (0.026, -0.44, 0, 0, 0),
                    (0.058, -0.42, 0.014, 0.052, 0.033),
                    (0.098, -0.35, 0.062, 0.087, 0.093),
                    (0.122, -0.199, 0.083, 0.118, 0.143),
                    (0.122, -0.071, 0.092, 0.119, 0.123),
                    (0.099, -0.019, 0.097, 0.099, 0.084),
                    (0.041, 0.012, 0.073, 0.041, 0.062),
                ]
            ],
            LAPIS,
        )
        for i in range(3):
            x = 0.019 + 0.041 * i
            c = V((side * x, 0.33 - 0.007 * i, 0.083))
            s.wire(
                "Crown tooth",
                [c - 0.021 * Y, c, c + 0.038 * Y + 0.007 * side * X],
                [0.023, 0.018, 0],
                GOLD,
                7,
            )
        s.gem("Black diamond", V((0.131 * side, 0.263, 0.11)), Y, X, (0.027, 0.049, 0.034), INK)
        if not s.draft:
            s.gem("Kohl rim", V((0.131 * side, 0.263, 0.102)), Y, X, (0.031, 0.055, 0.027), GOLD, 9)
            s.gem("Catseye", V((0.139 * side, 0.274, 0.134)), Y, X, (0.009, 0.017, 0.011), OPAL)
            # Several recessed flutes follow the swept edge of the shell.
            for i, u in enumerate((0.36, 0.72, 0.907)):
                path = []
                for x, y, z, w, r in (
                    (0.053, -0.424, 0.021, 0.05, 0.026),
                    (0.098, -0.35, 0.062, 0.087, 0.093),
                    (0.122, -0.199, 0.083, 0.118, 0.143),
                    (0.122, -0.071, 0.092, 0.119, 0.123),
                    (0.099, -0.019, 0.097, 0.099, 0.084),
                    (0.046, -0.006, 0.085, 0.053, 0.076),
                ):
                    path.append(V((side * (x + w * u), y, z + r * (1 - u * u) ** 0.5)))
                s.wire(
                    "Wing case chased flute",
                    path,
                    [0, 0.005, 0.007, 0.005, 0.005, 0],
                    GOLD if i != 1 else OPAL,
                    6,
                )
            s.wire(
                "Collar",
                [
                    V((x * side, y, z))
                    for x, y, z in [
                        (0, 0.009, 0.185),
                        (0.093, 0.034, 0.181),
                        (0.168, 0.069, 0.165),
                        (0.194, 0.123, 0.12),
                        (0.166, 0.19, 0.112),
                    ]
                ],
                [0.018, 0.011, 0.012, 0.008, 0],
                GOLD,
                8,
            )
    if not s.draft:
        s.wire(
            "Suture",
            [
                V((0, y, z))
                for y, z in [
                    (-0.431, 0.007),
                    (-0.359, 0.073),
                    (-0.21, 0.142),
                    (-0.061, 0.159),
                    (0.016, 0.177),
                    (0.067, 0.193),
                ]
            ],
            [0.007, 0.014, 0.015, 0.011, 0.021, 0.017],
            GOLD,
            8,
        )
        s.gem("Collar setting", 0.116 * Y + 0.194 * Z, Y, X, (0.081, 0.11, 0.032), GOLD, 10)
        s.gem("Throat turquoise", 0.116 * Y + 0.207 * Z, Y, X, (0.056, 0.084, 0.035), OPAL, 10)
    s.tag(1)
    disk = Y * 0.545 + 0.061 * Z
    rows = []
    for r, z in (
        (0, -0.06),
        (0.132, -0.034),
        (0.161, 0),
        (0.149, 0.043),
        (0.108, 0.077),
        (0, 0.102),
    ):
        rows.append(
            [disk + z * Z + r * polar(tau * i / 40) for i in range(40)] if r else [disk + z * Z]
        )
    s.loft("Solar carnelian", rows, EMBER, True)
    s.wire(
        "Sun bezel", [disk + 0.16 * polar(tau * i / 60) for i in range(60)], 0.014, GOLD, 8, True
    )
    if not s.draft:
        for i in range(19):
            a = pi * (0.063 + 0.874 * i / 18)
            n = polar(a)
            size = 0.026 + 0.017 * (i % 2) + 0.036 * sin(a) ** 4
            s.gem(
                "Solar tooth",
                disk + n * (0.159 + size * 0.67),
                n,
                polar(a + pi / 2),
                (0.012, size, 0.013),
                GOLD if i % 2 else EMBER,
                6,
            )


def feet(s, side):
    # Two broad shovels reach upward. The two rear pairs fold back on themselves.
    legs = [
        [
            (0.13, 0.115, 0.014),
            (0.312, 0.286, 0.019),
            (0.248, 0.446, 0.062),
            (0.174, 0.508, 0.074),
            (0.155, 0.576, 0.071),
        ],
        [
            (0.181, -0.011, -0.044),
            (0.322, 0.011, 0.029),
            (0.396, -0.149, 0.067),
            (0.433, -0.256, 0.067),
            (0.406, -0.349, 0.079),
        ],
        [
            (0.166, -0.189, -0.041),
            (0.313, -0.298, -0.016),
            (0.22, -0.429, 0.041),
            (0.116, -0.486, 0.031),
            (0.077, -0.467, 0.057),
        ],
    ]
    for i, path in enumerate(legs):
        s.tag(2, i, int(side > 0))
        p = [V((x * side, y, z)) for x, y, z in path]
        s.wire("Femur", [p[0], p[0].lerp(p[1], 0.53), p[1]], [0.031, 0.042, 0.019], ENAMEL, 9)
        s.wire(
            "Tibia",
            [p[1], p[1].lerp(p[2], 0.31), *p[2:]],
            [0.023, 0.028, 0.043 - 0.007 * i, 0.016, 0],
            GOLD,
            9,
        )
        if not s.draft:
            s.gem("Knee", p[1], Y, X, (0.036, 0.04, 0.033), GOLD)
            s.gem("Pin", p[1] + 0.032 * Z, Z, X, (0.014, 0.011, 0.014), OPAL)
            if i == 0:
                for j in range(4):
                    d = p[1].lerp(p[2], 0.37 + j * 0.208)
                    vec = V((side, 0.59, 0)).normalized()
                    s.gem("Shovel tooth", d + 0.039 * vec, vec, Z, (0.014, 0.037, 0.017), GOLD, 6)


def wing(s, side):
    def point(x, y, z):
        return V((x * side, y, z))

    s.tag(3, 0, int(side > 0))
    bar = [
        point(0.153, 0.074, -0.052),
        point(0.378, 0.165, -0.072),
        point(0.547, 0.303, -0.103),
        point(0.762, 0.409, -0.131),
        point(0.986, 0.463, -0.141),
        point(1.17, 0.579, -0.136),
        point(1.33, 0.73, -0.143),
    ]
    s.wire("Shoulder bow", bar, [0.079, 0.073, 0.072, 0.057, 0.047, 0.034, 0], GOLD, 10)
    if not s.draft:
        s.wire(
            "Bow inlay",
            [pt + h * Z for pt, h in zip(bar, (0.067, 0.067, 0.07, 0.053, 0.043, 0.031, 0))],
            [0.022, 0.041, 0.047, 0.033, 0.027, 0.014, 0],
            ENAMEL,
            8,
        )
        for i in range(13):
            a = i * 0.4
            j = int(a)
            root = bar[j].lerp(bar[j + 1], a - j)
            tip = root + point(0.244 - 0.008 * i, -0.164 + 0.011 * i, -0.081)
            mid = root.lerp(tip, 0.39) + point(0.014, -0.031, 0.031)
            s.wire("Overlapping covert", [root, mid, tip], [0.029, 0.047 - 0.0013 * i, 0], GOLD, 8)
            s.wire(
                "Covert enamel",
                [root + 0.03 * Z, mid + 0.041 * Z, tip + 0.013 * Z],
                [0.014, 0.029 - 0.0011 * i, 0],
                EMBER if i % 3 == 2 else OPAL,
                7,
            )
    for i in range(14):
        k = i / 13
        s.tag(4, i, int(side > 0))
        root = point(0.235 + 0.63 * k, 0.091 + 0.31 * k, -0.138)
        elbow = point(0.47 + 0.55 * k, 0.033 + 0.309 * k, -0.19 + 0.09 * k)
        tip = point(0.608 + 0.713 * sin(1.71 * k), -0.361 + 0.998 * k**1.5, -0.05 + 0.087 * k)
        spine, widths = [], []
        for j in range(11):
            u = j * 0.1
            bend = root.lerp(elbow, u).lerp(elbow.lerp(tip, u), u)
            spine.append(bend - Z * (0.096 * sin(pi * u)))
            widths.append(0.008 + 0.051 * sin(pi * (0.19 + 0.81 * u)) ** 0.63 if j < 10 else 0)
        finish = (LAPIS, ENAMEL, LAPIS, OPAL)[i % 4]
        s.wire("Primary", spine, widths, finish, 10)
        if not s.draft:
            keel = [p + w * Z for p, w in zip(spine, widths)]
            s.wire("Gilded keel", keel, [0.176 * w for w in widths], GOLD, 6)
            # A second fine line following only one edge exposes the stagger.
            edge = []
            for j, pt in enumerate(spine):
                d = (spine[min(j + 1, 10)] - spine[max(j - 1, 0)]).normalized()
                edge.append(pt + widths[j] * (0.533 * Z + 0.809 * side * Z.cross(d)))
            s.wire("Distal edge", edge, [0.131 * w for w in widths], GOLD, 5)


def create(s):
    body(s)
    for side in (-1, 1):
        feet(s, side)
        wing(s, side)
