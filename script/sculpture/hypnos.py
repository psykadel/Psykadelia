"""A winged head at rest. The same profile bounds both sides of a vessel."""

from functools import lru_cache
from math import cos, exp, pi, sin, tau

from mathutils import Vector
from studio import ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

# Height, front and back of each section, half-width, projection of the
# midsagittal ridge (nose / lip / chin), angular width of that feature.
SECTIONS = [
    (-0.621, -0.298, -0.210, 0.059, 0.022, 0.55),
    (-0.607, -0.337, -0.105, 0.113, 0.057, 0.55),
    (-0.568, -0.366, 0.036, 0.173, 0.089, 0.53),
    (-0.529, -0.380, 0.123, 0.220, 0.081, 0.52),
    (-0.483, -0.397, 0.173, 0.264, 0.049, 0.50),
    (-0.446, -0.409, 0.194, 0.291, 0.027, 0.49),
    (-0.412, -0.412, 0.216, 0.313, 0.037, 0.40),
    (-0.389, -0.413, 0.236, 0.325, 0.084, 0.31),
    (-0.368, -0.417, 0.259, 0.334, 0.091, 0.32),
    (-0.349, -0.421, 0.279, 0.346, 0.047, 0.42),
    (-0.343, -0.421, 0.286, 0.349, 0.043, 0.42),
    (-0.325, -0.422, 0.304, 0.358, 0.102, 0.36),
    (-0.308, -0.424, 0.321, 0.365, 0.095, 0.35),
    (-0.277, -0.429, 0.362, 0.378, 0.062, 0.34),
    (-0.244, -0.433, 0.404, 0.392, 0.059, 0.29),
    (-0.225, -0.434, 0.425, 0.399, 0.083, 0.24),
    (-0.201, -0.437, 0.453, 0.412, 0.134, 0.21),
    (-0.186, -0.439, 0.466, 0.418, 0.182, 0.18),
    (-0.162, -0.442, 0.483, 0.426, 0.195, 0.17),
    (-0.143, -0.445, 0.496, 0.434, 0.189, 0.16),
    (-0.088, -0.448, 0.525, 0.457, 0.170, 0.15),
    (-0.028, -0.447, 0.550, 0.463, 0.139, 0.14),
    (0.041, -0.453, 0.567, 0.468, 0.096, 0.15),
    (0.099, -0.466, 0.575, 0.470, 0.059, 0.17),
    (0.165, -0.484, 0.578, 0.469, 0.036, 0.29),
    (0.232, -0.492, 0.570, 0.462, 0.023, 0.54),
    (0.326, -0.486, 0.550, 0.460, 0.021, 0.71),
    (0.439, -0.454, 0.510, 0.445, 0.011, 0.71),
    (0.534, -0.387, 0.455, 0.392, 0.000, 0.71),
    (0.617, -0.304, 0.351, 0.294, 0.000, 0.71),
    (0.676, -0.180, 0.208, 0.182, 0.000, 0.71),
    (0.702, -0.065, 0.099, 0.074, 0.000, 0.71),
]


def gaussian(x):
    return exp(-x * x)


@lru_cache(None)
def section(y):
    # Interpolate at a given height so that chased contours can use the
    # identical relief as the face, even across nonuniform lip and lid rows.
    i = next(i for i in range(1, len(SECTIONS)) if y <= SECTIONS[i][0])
    b, c = SECTIONS[i - 1 : i + 1]
    t = (y - b[0]) / (c[0] - b[0])
    a, d = SECTIONS[max(0, i - 2)], SECTIONS[min(len(SECTIONS) - 1, i + 1)]
    result = []
    for j in range(1, 6):
        start = (c[j] - a[j]) * (c[0] - b[0]) / (c[0] - a[0])
        end = (d[j] - b[j]) * (c[0] - b[0]) / (d[0] - b[0])
        bend = (1 - t) * start - t * end
        result.append(b[j] + t * t * (3 - 2 * t) * (c[j] - b[j]) + t * (1 - t) * bend)
    return result


def profile(y, a):
    front, back, width, ridge, spread = section(y)
    x = 0.5 * ((1 + cos(a)) * front + (1 - cos(a)) * back)
    angle = abs(a)
    x -= ridge * gaussian(a / spread)
    # Brow, orbit, lid, zygomatic arch, nasal wing and the hollow of the cheek.
    eye = gaussian((angle - 0.49) / 0.315)
    cheek = gaussian((angle - 0.79) / 0.41)
    x += eye * (
        0.069 * gaussian((y - 0.057) / 0.113)
        - 0.036 * gaussian((y - 0.163) / 0.074)
        - 0.077 * gaussian((y - 0.051) / 0.048)
    )
    x -= cheek * (0.047 * gaussian((y + 0.087) / 0.102) - 0.019 * gaussian((y + 0.30) / 0.135))
    x -= gaussian((angle - 0.164) / 0.121) * 0.072 * gaussian((y + 0.177) / 0.047)
    return Vector((x, y, width * sin(a)))


def head(s):
    s.tag(0)
    count = 68 if s.draft else 128
    rows = [[Vector((-0.272, -0.627, 0))]]
    # Densely sample the face in front, broadly curved occiput behind.
    angles = [tau * i / count - pi for i in range(count)]
    angles = [a - 0.481 * sin(a) for a in angles]
    for b, c in zip(SECTIONS, SECTIONS[1:]):
        n = max(1, round((c[0] - b[0]) / (0.039 if s.draft else 0.019)))
        for i in range(n):
            y = b[0] + (c[0] - b[0]) * i / n
            rows.append([profile(y, a) for a in angles])
    rows.append([profile(SECTIONS[-1][0], a) for a in angles])
    # Buff the specular surface over the wide cheek. Preserve the narrow
    # lip and nostril creases, which carry the silhouette in profile.
    for _ in range(5):
        polished = rows.copy()
        for i in range(2, len(rows) - 1):
            prev, row, after = rows[i - 1 : i + 2]
            weight = (row[0].y - prev[0].y) / (after[0].y - prev[0].y)
            polished[i] = [
                pt.lerp(lo.lerp(hi, weight), 0.594 * (1 - gaussian(a / 0.48)))
                for pt, lo, hi, a in zip(row, prev, after, angles)
            ]
        rows = polished
    rows.append([Vector((0.017, 0.709, 0))])
    s.loft("Sleep", rows, SILVER, True)


def features(s, side):
    s.tag(1)
    for name, radius, finish, first, length, line in (
        (
            "Closed lid",
            0.014,
            GOLD,
            0.209,
            0.652,
            lambda t: 0.042 + 0.037 * t - 0.026 * sin(pi * t),
        ),
        ("Lid fold", 0.017, INK, 0.21, 0.711, lambda t: 0.032 + 0.046 * t - 0.029 * sin(pi * t)),
        (
            "Arched brow",
            0.019,
            GOLD,
            0.191,
            0.817,
            lambda t: 0.133 + 0.019 * t + 0.057 * sin(pi * t),
        ),
        ("Naris", 0.016, INK, 0.10, 0.184, lambda t: -0.193 + 0.013 * sin(pi * t)),
        ("Mouth", 0.007, INK, 0.0, 0.450, lambda t: -0.346 + 0.005 * sin(tau * t) - 0.004 * t),
    ):
        path, radii = [], []
        for i in range(17):
            t = i / 16
            a = side * (first + length * t)
            p = profile(line(t), a)
            path.append(p)
            radii.append(radius * (0.153 + 0.847 * sin(pi * t)))
        s.wire(name, path, radii, finish, 7, axis=Y)


def wings(s, side):
    for k in range(8):
        s.tag(2, k)
        u = k / 7
        rows, shafts = [], []
        pivot = Vector((-0.037, 0.147, side * 0.477))
        axis = Vector((0.140 + 0.551 * sin(u * 1.67), 0.828 - 0.681 * u, -0.087 * side))
        across = Vector((-axis.y, axis.x, 0)).normalized()
        for i in range(13):
            t = i / 12
            p = pivot + t * axis + across * (0.087 * sin(pi * t))
            p.z += side * (0.107 * sin(pi * t) - 0.013 * k)
            if i in (0, 12):
                rows.append([p])
            else:
                width = (0.067 + 0.061 * t) * sin(pi * t) ** 0.83
                shafts.append(p + side * 0.33 * width * Z)
                rows.append(
                    [
                        p + width * (cos(a) * across + 0.33 * sin(a) * Z)
                        for a in [tau * j / 8 for j in range(8)]
                    ]
                )
        s.loft("Temple feather", rows, ENAMEL, True)
        if not s.draft:
            s.wire("Feather keel", shafts, [0.012 - i * 0.00083 for i in range(11)], GOLD, sides=6)
    s.tag(3)
    s.gem(
        "Rosette",
        Vector((0.032, 0.151, side * 0.529)),
        side * Z,
        X,
        (0.147, 0.107, 0.151),
        GOLD,
        16,
    )


def hair(s):
    # A rolled crown swept up from the nape. Each lock rises across the
    # same shell toward a smaller orbit of the hidden pole.
    s.tag(4)
    for k in range(10):
        u = k / 10
        lock = []
        chase = []
        for i in range(72):
            a = tau * (i / 72 - 0.5)
            phase = 0.06 * sin(11 * a + 4 * u)
            y0 = 0.041 + 0.313 * cos(a) + 0.039 * sin(4 * abs(a))
            y = y0 + (0.699 - y0) * (u + 0.11 * u * (1 - u) + phase * u * (1 - u))
            n = (-X * cos(a) + Z * sin(a) + Y * (0.36 + u)).normalized()
            pt = profile(y, a) + 0.024 * n
            lock.append(pt)
            chase.append(pt + (0.037 + 0.023 * (1 - u)) * n)
        s.wire("Rolled crown", lock, 0.065 - 0.024 * u, ENAMEL if k else GOLD, 8, True, Y)
        if k in (0, 1, 3, 6, 9):
            s.wire("Gilt thread", chase, 0.011, GOLD, 6, True, Y)
    s.gem("Crown jewel", Y * 0.704, Y, X, (0.165, 0.069, 0.157), OPAL, 15)


def earrings(s, side):
    s.tag(3)
    center = Vector((0.032, 0.151, side * 0.614))
    for i in range(9):
        a = tau * i / 9
        at = center + 0.116 * (X * cos(a) + Y * sin(a)) - Z * side * 0.030
        s.gem("Rosette inlay", at, side * Z, X, (0.029, 0.027, 0.026), OPAL)
    s.gem("Moon", center, side * Z, X, (0.077, 0.047, 0.077), INK, 16)
    s.gem("Star", center + 0.033 * side * Z, side * Z, X, (0.035, 0.033, 0.048), OPAL)
    loop = []
    at = center - 0.195 * Y - 0.081 * side * Z
    for i in range(28):
        a = tau * i / 28
        loop.append(at + 0.043 * X * cos(a) + 0.089 * Y * sin(a))
    s.wire("Loop", loop, 0.012, GOLD, 7, True)
    s.gem("Drop", at - 0.151 * Y, Y, X, (0.036, 0.091, 0.036), OPAL)


def create(s):
    head(s)
    if not s.draft:
        hair(s)
    for side in (-1, 1):
        features(s, side)
        wings(s, side)
        if not s.draft:
            earrings(s, side)
