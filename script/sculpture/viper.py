"""A temple viper, carved in basalt and inlaid with electrum scales."""

from math import cos, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

# Axial station, bottom and top of the skull, and half width.
SECTIONS = [
    (-1.183, -0.141, 0.116, 0.137),
    (-0.931, -0.213, 0.189, 0.194),
    (-0.697, -0.307, 0.309, 0.339),
    (-0.414, -0.39, 0.396, 0.532),
    (-0.143, -0.391, 0.373, 0.56),
    (0.103, -0.383, 0.314, 0.479),
    (0.279, -0.361, 0.287, 0.391),
    (0.511, -0.317, 0.224, 0.313),
    (0.718, -0.239, 0.171, 0.269),
    (0.923, -0.18, 0.13, 0.233),
    (1.021, -0.079, 0.069, 0.137),
]


def section(x):
    for a, b in zip(SECTIONS, SECTIONS[1:]):
        if x <= b[0]:
            u = (x - a[0]) / (b[0] - a[0])
            return [p + u * (q - p) for p, q in zip(a[1:], b[1:])]
    raise ValueError(x)


def skin(x, theta):
    bottom, top, radius = section(x)

    def curve(k):
        return k * max(0.00001, abs(k)) ** -0.21

    height = 0.5 * ((top + bottom) + curve(sin(theta)) * (top - bottom))
    return X * x + Y * height + Z * (radius * curve(cos(theta)))


def crown(s, side):
    out = side * Z
    c = 0.289 * X + 0.131 * Y + 0.349 * out
    s.tag(1, 0)
    s.gem("Deep socket", c, out, X, (0.194, 0.079, 0.179), INK, 16)
    s.gem("Iris", c + 0.063 * out, out, X, (0.126, 0.041, 0.121), EMBER, 16)
    s.gem("Narrow pupil", c + 0.101 * out, out, X, (0.021, 0.014, 0.107), INK, 10)
    for i in range(2):
        root = c + (0.041 - 0.151 * i) * X + 0.103 * Y
        axis = (Y - (0.31 + 0.29 * i) * X + 0.091 * out).normalized()
        s.gem("Horn scale", root + 0.079 * axis, axis, out, (0.061, 0.179, 0.081), GOLD, 6)
    brow = [
        c + x * X + y * Y + z * out
        for x, y, z in [
            (0.257, 0.016, -0.033),
            (0.116, 0.081, 0.061),
            (-0.089, 0.151, 0.093),
            (-0.273, 0.207, 0.131),
            (-0.479, 0.269, 0.147),
        ]
    ]
    s.wire("Heavy brow", brow, [0.011, 0.049, 0.056, 0.061, 0.011], ENAMEL, 8)
    s.gem("Lateral pit", X * 0.561 + 0.043 * Y + out * 0.287, out, X, (0.081, 0.037, 0.054), INK)
    s.gem("Naris", X * 0.819 + 0.043 * Y + out * 0.239, out, X, (0.039, 0.027, 0.021), INK)


def create(s):
    s.tag(0)
    n = 24
    sections = [[skin(x, tau * j / n) for j in range(n)] for x, *_ in SECTIONS]
    s.loft("Basalt skull", sections, ENAMEL, True)
    for side in (-1, 1):
        crown(s, side)
    if not s.draft:
        carving(s)


def shield(s, x, a, span, reach, lift, finish):
    # The thin tip laps backwards over the next band.
    rows = []
    for u, width, h in [
        (1, 0.19, -0.027),
        (0.71, 0.759, 0.002),
        (0.19, 1, 0.531),
        (-0.41, 0.837, 0.921),
        (-1, 0.069, 1.167),
    ]:
        points = []
        for v, z in [(-1, -0.711), (-1, 0.11), (0.03, 1.0), (1, 0.11), (1, -0.711), (0.0, -0.811)]:
            t = a + reach * width * v
            n = Y * sin(t) + Z * cos(t)
            p = skin(x + u * span, t)
            points.append(p + n * (0.019 * z + lift * h - 0.003))
        rows.append(points)
    s.loft("Overlapping scale", rows, finish, bevel=0.0023)


def carving(s):
    for i in range(10):
        x = -0.897 + i * 0.179
        n = 14
        for k in range(n):
            a = tau * (k + 0.5 * (i % 2)) / n
            if x > 0.137 and -0.201 < sin(a) < 0.91:
                continue
            if x > 0.033 and 0.31 < sin(a) < 0.89:
                continue
            s.tag(2, i, k)
            finish = ENAMEL if k % 3 else INK
            if abs(sin(a) + 0.43) < 0.117:
                finish = GOLD if i % 2 else SILVER
            if sin(a) > 0.91:
                finish = GOLD if i in (2, 5, 8) else CRYSTAL
            shield(s, x, a, 0.129 if i < 7 else 0.097, 0.26, 0.047 if i < 6 else 0.021, finish)

    for side in (-1, 1):
        out = side * Z
        s.tag(1)
        center = X * 0.289 + Y * 0.131 + out * 0.439
        path = [
            center + 0.134 * cos(tau * j / 28) * X + 0.129 * sin(tau * j / 28) * Y
            for j in range(28)
        ]
        s.wire("Outer iris", path, 0.0091, GOLD, 6, True)
        for j in range(3):
            s.tag(3, j)
            a = -0.373 + 0.51 * j
            root = X * (-0.217 - 0.103 * j) + 0.529 * a * Y + out * 0.474
            flight = (-X + Y * (0.474 + 0.213 * j) + 0.33 * out).normalized()
            path = []
            for t in [0.0, 0.19, 0.53, 0.81, 1.0]:
                path.append(root + 0.631 * t * flight + 0.117 * t * t * Y)
            s.wire("Temple spur", path, [0.011, 0.099, 0.057, 0.026, 0.002], INK, 8)
            s.wire(
                "Spur edge",
                [p + z * out for p, z in zip(path, (0.021, 0.091, 0.057, 0.027, 0.002))],
                [0.009, 0.019, 0.014, 0.009, 0.001],
                GOLD,
                6,
            )
            s.gem(
                "Temple flare",
                root + 0.109 * flight + out * 0.096,
                flight,
                out,
                (0.013, 0.11, 0.017),
                OPAL,
                6,
            )
