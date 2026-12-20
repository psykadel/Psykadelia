"""A gilded stag. Each branch of its crown carries a separate note."""

from math import cos, pi, sin, tau

from mathutils import Vector as V
from studio import EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, smooth


def vessel(s, name, profile, finish):
    rows = []
    count = 16 if s.draft else 32
    for y, width, back, front in smooth(profile, 1 if s.draft else 3):
        center = (front + back) * 0.5
        r = 0.5 * (front - back)
        rows.append(
            [
                V((sin(tau * i / count) * width, y, center + r * cos(tau * i / count)))
                for i in range(count)
            ]
            if width > 0
            else [V((0, y, center))]
        )
    s.loft(name, rows, finish, True)


def sprig(s, side, name, path, finish=GOLD):
    pts, radii = [], []
    for x, y, z, r in smooth(path, 2 if s.draft else 5):
        pts.append(V((side * x, y, z)))
        radii.append(max(0, r))
    s.wire(name, pts, radii, finish, 7 if s.draft else 11)


def crown(s, side):
    # The brow tine turns forward above the ear. The long main beam
    # then sweeps into depth and curves back toward the center.
    s.tag(1, 0, side > 0)
    knots = [
        (0.099, 0.066, -0.012, 0.058),
        (0.137, 0.168, -0.052, 0.062),
        (0.237, 0.242, -0.115, 0.051),
        (0.43, 0.311, -0.199, 0.045),
        (0.596, 0.376, -0.322, 0.047),
        (0.716, 0.541, -0.392, 0.041),
        (0.709, 0.716, -0.386, 0.034),
        (0.59, 0.887, -0.327, 0.018),
        (0.578, 1.009, -0.236, 0),
    ]
    sprig(s, side, "Main beam", knots)
    branches = [
        [
            (0.141, 0.167, -0.052, 0.041),
            (0.228, 0.256, 0.076, 0.032),
            (0.232, 0.372, 0.243, 0.024),
            (0.177, 0.482, 0.307, 0),
        ],
        [
            (0.333, 0.278, -0.161, 0.039),
            (0.434, 0.373, -0.074, 0.031),
            (0.424, 0.541, 0.044, 0.017),
            (0.337, 0.649, 0.163, 0),
        ],
        [
            (0.584, 0.369, -0.319, 0.039),
            (0.763, 0.415, -0.183, 0.034),
            (0.937, 0.408, -0.051, 0.021),
            (1.07, 0.489, 0.084, 0),
        ],
        [
            (0.71, 0.53, -0.389, 0.036),
            (0.854, 0.641, -0.461, 0.029),
            (0.925, 0.809, -0.44, 0.015),
            (1.029, 0.889, -0.291, 0),
        ],
        [
            (0.714, 0.691, -0.394, 0.031),
            (0.821, 0.803, -0.255, 0.023),
            (0.803, 0.936, -0.137, 0.013),
            (0.867, 1.019, -0.081, 0),
        ],
        [
            (0.709, 0.711, -0.384, 0.029),
            (0.627, 0.734, -0.226, 0.024),
            (0.533, 0.829, -0.084, 0.014),
            (0.474, 0.947, 0.063, 0),
        ],
    ]
    for j, path in enumerate(branches):
        s.tag(1, 1 + j, side > 0)
        path = [(x, y + k * 0.013 * sin(7 * j + side), z, r) for k, (x, y, z, r) in enumerate(path)]
        sprig(s, side, "Tine", path)


def ear(s, side):
    s.tag(2, 0, side > 0)
    o = V((side * 0.141, -0.018, -0.074))
    u, v = V((side, 0.359, -0.143)), V((-0.322 * side, 0.94, 0))
    rows = []
    n = 16 if s.draft else 32
    shape = [(0, 0.031), (0.099, 0.066), (0.183, 0.077), (0.281, 0.054), (0.36, 0)]
    for x, r in smooth(shape, 2 if s.draft else 5):
        p = o + x * u
        rows.append(
            [
                p + r * (v * sin(a) + Z * (0.419 * cos(a) + 0.83 * sin(a) ** 2))
                for a in (tau * i / n for i in range(n))
            ]
            if r
            else [p]
        )
    s.loft("Ear cup", rows, SILVER, True)


def pendants(s, side):
    # Six bells per side. The pivot height and index travel with the metal,
    # so the wire and socket follow the exact same arc as the stone.
    hooks = [
        (0.423, 0.308, -0.197, 0.067),
        (0.561, 0.361, -0.281, 0.127),
        (0.667, 0.453, -0.373, 0.282),
        (0.761, 0.415, -0.186, 0.421),
        (0.861, 0.407, -0.108, 0.304),
        (0.952, 0.414, -0.027, 0.207),
    ]
    for i, (x, y, z, size) in enumerate(hooks):
        height = round(y * 255)
        a = V((side * x, height / 255, z))
        b = a - (size + 0.031 * sin(2 * i + side)) * Y
        s.tag(3, i + (6 if side > 0 else 0), height)
        s.wire("Suspend", [a, b - Y * 0.073], 0.0041, GOLD, 6)
        s.gem("Bell ferrule", b + 0.036 * Y, Y, X, (0.021, 0.026, 0.021), GOLD)
        s.gem("Pendant", b, Y, X, (0.023, 0.058, 0.022), OPAL, 6)
        s.gem("Teardrop", b - Y * 0.076, Y, X, (0.01, 0.014, 0.008), GOLD, 6)


def filigree(s, side):
    s.tag(0)
    # Eye in a swept bezel, with a second brow above the iris.
    outward = V((0.714 * side, 0, 0.7)).normalized()
    u = V((0.7 * side, 0.243, -0.714)).normalized()
    v = outward.cross(u).normalized() * side
    origin = V((0.141 * side, -0.084, 0.167))
    for radius, finish in ((1.14, GOLD), (0.85, INK)):
        lid = []
        for i in range(24):
            a = tau * i / 24
            lid.append(
                origin
                + u * (0.091 * radius * cos(a))
                + v * (0.039 * radius * sin(a) ** 3)
                + outward * (0.027 - 0.029 * cos(a) ** 2)
            )
        s.wire("Eyelid", lid, 0.011, finish, 7, True, outward)
    s.gem("Iris", origin + 0.038 * outward, outward, u, (0.028, 0.014, 0.021), EMBER)
    s.gem("Pupil", origin + 0.052 * outward, outward, u, (0.018, 0.006, 0.006), INK)
    s.gem(
        "Catchlight", origin + 0.048 * outward + 0.011 * v, outward, u, (0.007, 0.009, 0.006), OPAL
    )
    sprig(
        s,
        side,
        "Brow ridge",
        [
            (0.179, -0.03, 0.067, 0),
            (0.147, -0.013, 0.141, 0.017),
            (0.1, -0.024, 0.189, 0.022),
            (0.062, -0.113, 0.261, 0.012),
            (0.051, -0.259, 0.385, 0),
        ],
    )
    sprig(
        s,
        side,
        "Lacrimal",
        [
            (0.168, -0.096, 0.148, 0.009),
            (0.135, -0.145, 0.217, 0.023),
            (0.086, -0.223, 0.328, 0.011),
            (0.042, -0.309, 0.427, 0),
        ],
        ENAMEL,
    )
    sprig(
        s,
        side,
        "Naris",
        [(0.079, -0.416, 0.482, 0.003), (0.069, -0.395, 0.501, 0.008), (0.039, -0.382, 0.507, 0)],
    )
    # Locks give the breast a scalloped silhouette that survives turning.
    for i in range(10):
        f = i / 9
        x = 0.103 + 0.174 * sin(f * 1.87)
        y = -0.071 - 0.507 * f
        z = -0.067 - 0.121 * f
        tip = 0.441 - 0.119 * f
        sprig(
            s,
            side,
            "Mane",
            [
                (x - 0.08, y, z, 0.029),
                (x, y - 0.087, z - 0.038, 0.071),
                (x + 0.108 + 0.03 * sin(4 * f), y - 0.204, z + 0.037, 0.037),
                (x + 0.077 + 0.108 * sin(pi * f), y - tip * 0.923, z + 0.081, 0),
            ],
            GOLD if i % 3 == 0 else ENAMEL,
        )
    for j in range(5):
        u = j * 0.053
        sprig(
            s,
            side,
            "Bib",
            [
                (0.014 + 0.61 * u, -0.514 + 0.81 * u, -0.031, 0.022),
                (0.043 + 0.91 * u, -0.677 + 0.728 * u, 0.078 - 0.393 * u, 0.067),
                (0.057 + 1.23 * u, -0.811 + 0.78 * u, 0.131 - 0.741 * u, 0.042),
                (0.022 + 1.81 * u, -0.993 + 1.04 * u, 0.117 - 0.65 * u, 0),
            ],
            SILVER if j % 2 == 0 else GOLD,
        )
    s.tag(2, 0, side > 0)
    sprig(
        s,
        side,
        "Concha",
        [
            (0.173, -0.015, -0.034, 0.01),
            (0.262, 0.013, -0.057, 0.037),
            (0.359, 0.06, -0.075, 0.028),
            (0.493, 0.109, -0.124, 0),
        ],
        ENAMEL,
    )


def diadem(s):
    s.tag(0)
    s.gem("Diadem", V((0, 0.003, 0.209)), Y, X, (0.063, 0.113, 0.044), GOLD)
    s.gem("Moonstone", V((0, 0, 0.239)), Y, X, (0.039, 0.076, 0.047), OPAL)
    for i in range(7):
        y = -0.151 - 0.029 * i
        s.gem(
            "Gilt rivet",
            V((0, y, 0.31 + i * 0.023)),
            Y,
            X,
            (0.021 - 0.002 * i, 0.017, 0.021),
            GOLD,
            6,
        )


def create(s):
    s.tag(0)
    vessel(
        s,
        "Ruff",
        [
            (0.03, 0, -0.213, -0.213),
            (-0.053, 0.133, -0.294, -0.039),
            (-0.279, 0.185, -0.38, 0.022),
            (-0.476, 0.249, -0.36, 0.047),
            (-0.613, 0.315, -0.271, 0.091),
            (-0.733, 0.181, -0.183, 0.122),
            (-0.916, 0, 0.037, 0.037),
        ],
        ENAMEL,
    )
    vessel(
        s,
        "Brow and muzzle",
        [
            (0.143, 0, -0.026, -0.026),
            (0.114, 0.111, -0.167, 0.097),
            (0.029, 0.174, -0.231, 0.183),
            (-0.072, 0.186, -0.201, 0.253),
            (-0.16, 0.161, -0.125, 0.318),
            (-0.249, 0.112, 0.052, 0.387),
            (-0.329, 0.086, 0.181, 0.457),
            (-0.409, 0.087, 0.297, 0.497),
            (-0.45, 0.069, 0.36, 0.472),
            (-0.481, 0, 0.403, 0.403),
        ],
        SILVER,
    )
    vessel(
        s,
        "Nose pad",
        [
            (-0.351, 0, 0.448, 0.448),
            (-0.365, 0.064, 0.416, 0.498),
            (-0.396, 0.098, 0.416, 0.516),
            (-0.431, 0.081, 0.437, 0.513),
            (-0.45, 0, 0.47, 0.47),
        ],
        INK,
    )
    for side in (-1, 1):
        s.tag(0)
        s.gem("Eye", V((side * 0.151, -0.077, 0.164)), X * side, Y, (0.039, 0.044, 0.061), INK, 12)
        crown(s, side)
        ear(s, side)
        if not s.draft:
            filigree(s, side)
            pendants(s, side)
    if not s.draft:
        diadem(s)
