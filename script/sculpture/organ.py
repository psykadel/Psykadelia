"""Five octaves of speaking pipes. The pipe and key share the same note."""

from math import cos, pi, sin, tau

from studio import EMBER, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z


def rail(s, name, x, y, z, rx, ry, rz, finish, edge=0):
    rows = []
    for side in (-1, 1):
        center = x * X + y * Y + (z + side * rz) * Z
        u, v = X * rx, Y * ry
        rows.append([center - u - v, center + u - v, center + u + v, center - u + v])
    s.loft(name, rows, finish, bevel=edge)


def speak(s, group, x, z, r, high, note):
    s.tag(1, note, round((high + 0.347) * 100))
    base = x * X + z * Z
    width = r * 1.67
    lip = -0.347 + r * (3.11 + 0.17 * sin(0.91 * note))
    steps = 10 if s.draft else 16
    profile = [(-0.369, 0.33), (lip - r, 0.87), (lip, 1.0), (high, 1.0)]
    if not s.draft:
        profile = [
            (-0.369, 0.33),
            (lip - r * 0.31, 0.891),
            (lip, 0.987),
            (lip + 0.31 * width, 1.0),
            (lip + width, 1.0),
            (high - r * 0.431, 1.0),
            (high - r * 0.217, 1.093),
            (high, 1.071),
            (high, 0.871),
            (high - r * 1.61, 0.81),
        ]
    rows = []
    for y, w in profile:
        row = []
        for j in range(steps):
            a = tau * j / steps
            front = cos(a)
            if lip - r * 0.79 < y <= lip + width:
                front = min(0.751, front)
            row.append(base + y * Y + w * r * (sin(a) * X + front * Z))
        rows.append(row)
    s.loft(f"{group} {note:02}", rows, SILVER, True)
    if s.draft:
        return
    rail(s, "Lip", x, lip + 0.217 * r, z + 0.743 * r, r * 0.591, r * 0.281, 0.079 * r, INK)
    point = base + (lip + 0.431 * r) * Y + 0.779 * r * Z
    rows = []
    for t, w in ((0.0, 0.593), (0.469, 0.427), (0.791, 0.093)):
        c = point + t * r * Y
        rows.append(
            [c - w * r * X - 0.091 * r * Z, c + 0.139 * r * Z, c + w * r * X - 0.091 * r * Z]
        )
    s.loft("Gilded face", rows, EMBER)


def rank(s, side):
    offset = int(side > 0)
    for k in range(7):
        u = (k - 3) / 3
        speak(
            s,
            "Tower",
            side * (1.319 + 0.096 * k),
            0.087 - 0.173 * u * u,
            0.046,
            1.273 - 0.319 * abs(u),
            2 * abs(k - 3) * 2 - (2 if k < 3 else 0) + offset,
        )
    for k in range(12):
        u = k / 11
        speak(
            s,
            "Principal",
            side * (0.321 + 0.083 * k),
            -0.231 + 0.079 * sin(pi * u),
            0.039,
            0.213 + 0.617 * u + 0.191 * sin(u * 3 * pi),
            14 + (11 - k) * 2 + offset,
        )
    for k in range(7):
        u = (k - 3) / 3
        speak(
            s,
            "Choir",
            side * (0.517 + 0.111 * k),
            0.211 - 0.131 * u * u,
            0.053,
            0.641 - 0.317 * abs(u),
            38 + 2 * (6 - k) + offset,
        )
    for k in range(4):
        speak(
            s,
            "Echo",
            side * (0.059 + 0.101 * k),
            0.111 - 0.057 * k,
            0.047,
            0.01 + 0.041 * k,
            52 + 2 * (3 - k) + offset,
        )


def manual(s):
    s.tag(0)
    for name, y, ry, rz, finish in [
        ("Plinth", -0.733, 0.13, 0.391, INK),
        ("Border", -0.603, 0.039, 0.417, GOLD),
        ("Case", -0.489, 0.093, 0.369, LAPIS),
        ("Windchest", -0.391, 0.047, 0.379, GOLD),
    ]:
        rail(s, name, 0, y, -0.019, 1.943, ry, rz, finish, 0.017)
    rail(s, "Rocker", 0, -0.561, 0.479, 1.019, 0.024, 0.23, INK, 0.013)
    whites = 0
    for k in range(60):
        s.tag(2, k)
        black = k % 12 in (1, 3, 6, 8, 10)
        x = 0.057 * (whites - 17.5 + (0 if black else 0.5))
        if black:
            rail(s, "Accidental", x, -0.427, 0.441, 0.017, 0.023, 0.113, INK, 0.004)
        else:
            rail(s, "Natural", x, -0.487, 0.509, 0.027, 0.021, 0.181, NACRE, 0.005)
            whites += 1


def create(s):
    manual(s)
    for side in (-1, 1):
        rank(s, side)
    if not s.draft:
        crowns(s)


def crowns(s):
    s.tag(0)
    for hand in (-1, 1):
        for j in range(9):
            a = pi * j / 8
            c = hand * (1.097 + 0.097 * j) * X - 0.507 * Y + 0.357 * Z
            s.gem("Stop", c, Z, X, (0.035, 0.049, 0.031 + 0.016 * sin(a)), GOLD, 7)
        for x, y in ((0.419, 0.411), (1.239, 1.041), (1.953, 1.073)):
            end = x * hand * X + y * Y + 0.289 * Z
            rail(
                s,
                "Pilaster",
                hand * x,
                (y - 0.313) / 2,
                0.289,
                0.027,
                (y + 0.407) / 2,
                0.057,
                LAPIS,
                0.009,
            )
            s.wire("Fillet", [end - (y + 0.417) * Y + 0.053 * Z, end + 0.053 * Z], 0.014, GOLD, 6)
            for k in range(3):
                s.gem(
                    "Pilaster crown",
                    end + (0.079 * k - 0.047) * Y,
                    Y,
                    X,
                    (0.041 - 0.009 * k, 0.15, 0.063 - 0.013 * k),
                    GOLD if k != 1 else EMBER,
                    8,
                )
    for i, (x, w, y, h) in enumerate(
        [
            (-1.596, 0.357, 0.997, 0.417),
            (-0.829, 0.41, 0.391, 0.449),
            (0.0, 0.419, 0.199, 0.1),
            (0.829, 0.41, 0.391, 0.449),
            (1.596, 0.357, 0.997, 0.417),
        ]
    ):
        s.tag(3, i)
        for side in (-1, 1):

            def course(t):
                return (x + side * w * (1 - t)) * X + (y + h * t * (1.53 - 0.53 * t)) * Y + 0.31 * Z

            b = course(1)
            spine = [course(j / 16) for j in range(17)]
            s.wire("Crown", spine, 0.024, GOLD, 8)
            s.wire("Shadow moulding", [p + 0.019 * Y - 0.011 * Z for p in spine], 0.023, LAPIS, 8)
            for j in range(9):
                p = course((j + 0.5) / 9)
                length = 0.047 + 0.093 * sin(pi * (j + 0.5) / 9) ** 2
                q = p + 0.031 * Z
                r = [0.011, 0.013, 0.006, 0.0]
                s.wire(
                    "Fringe", [p, q - 0.029 * Y, q - length * 0.79 * Y, q - length * Y], r, GOLD, 6
                )
        s.gem("High brass", b + 0.029 * Y, Y, X, (0.049, 0.173, 0.043), GOLD, 8)
        s.gem("High fire", b - 0.013 * Y + 0.037 * Z, Y, X, (0.027, 0.057, 0.021), OPAL, 9)
        rail(s, "Foot", x, -0.309, 0.299, w, 0.024, 0.043, LAPIS, 0.007)
        for j in range(5):
            p = (x + w * 0.419 * (j - 2)) * X - 0.307 * Y + 0.341 * Z
            s.gem("Cameo", p, Z, Y, (0.029, 0.029, 0.037), OPAL if j == 2 else GOLD, 7)
