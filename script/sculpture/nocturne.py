"""A pin cylinder and singing comb. Pins are grouped by time, teeth by pitch."""

from math import cos, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z

HUB = 0.149 * Y + 0.041 * Z
PITCHES = 24
PITCH = 0.067
ROWS = 48


def ray(a):
    return cos(a) * Y + sin(a) * Z


def spindle(s, name, sections, finish, n=64):
    rings = [[HUB + x * X + r * ray(tau * i / n) for i in range(n)] for x, r in sections]
    return s.loft(name, rings, finish, True)


def oblong(p, u, v):
    return [p - u - v, p + u - v, p + u + v, p - u + v]


def pins(s):
    """A row of isolated studs rooted just beneath the enamel.
    Each stud carries a constant band number along its whole length.
    """
    for row in range(0, ROWS, 4 if s.draft else 1):
        s.tag(2, row)
        a = 2.732 - tau * row / ROWS
        out = ray(a)
        across = ray(a + tau / 4)
        points, faces = [], []
        for i in range(PITCHES):
            p = HUB + PITCH * (i - 11.5) * X
            start = len(points)
            faces.append([start + j for j in range(5)])
            for h, r in ((0.331, 0.016), (0.367, 0.012)):
                for j in range(5):
                    u = tau * j / 5
                    points.append(p + h * out + r * (cos(u) * X + sin(u) * across))
                    k, following = start + j, start + (j + 1) % 5
                    if h < 0.35:
                        faces.append([k, following, following + 5, k + 5])
                    else:
                        faces.append([k + 5, following + 5, start + 10])
            points.append(p + 0.385 * out)
        s.solid(f"Studs {row:02}", points, faces, OPAL, True)


def comb(s):
    s.tag(0)
    rails = [
        ("Plinth", 1.11, -0.673, 0.047, 0.082, 0.247, INK),
        ("Soundboard", 1.09, -0.607, 0.037, 0.086, 0.227, GOLD),
        ("Clamp", 0.848, -0.561, 0.051, 0.176, 0.061, LAPIS),
    ]
    for name, span, y, h, z, d, metal in rails:
        s.loft(
            name,
            [oblong(a * span * X + y * Y + z * Z, h * Y, d * Z) for a in (-1, 1)],
            metal,
            bevel=0.017,
        )
    for i in range(PITCHES):
        s.tag(3, i)
        p = PITCH * (i - 11.5) * X
        tongue = [
            (-0.601, 0.187, 0.026, 0.017),
            (-0.467, 0.194, 0.026, 0.019),
            (-0.311, 0.201, 0.022, 0.011),
            (-0.231, 0.206, 0.019, 0.009),
            (-0.207, 0.198, 0.012, 0.006),
        ]
        rings = [oblong(p + y * Y + z * Z, w * X, d * Z) for y, z, w, d in tongue]
        s.loft(f"Reed {i:02}", rings, SILVER, bevel=0.003)


def barrel(s):
    s.tag(1)
    spindle(
        s,
        "Barrel",
        [
            (-0.837, 0.293),
            (-0.823, 0.335),
            (-0.81, 0.339),
            (0.81, 0.339),
            (0.823, 0.335),
            (0.837, 0.293),
        ],
        ENAMEL,
    )
    spindle(
        s, "Arbor", [(-1.147, 0.043), (-1.112, 0.079), (1.112, 0.079), (1.147, 0.043)], GOLD, 32
    )
    for d in (-1, 1):
        spindle(
            s,
            f"Shoulder {d}",
            [
                (d * x, r)
                for x, r in (
                    (0.804, 0.331),
                    (0.814, 0.357),
                    (0.849, 0.357),
                    (0.858, 0.342),
                    (0.86, 0.267),
                    (0.887, 0.221),
                    (0.902, 0.087),
                )
            ],
            GOLD,
        )
    teeth = []
    for i in range(28):
        for k, r in ((0.0, 0.347), (0.24, 0.396), (0.58, 0.396), (0.77, 0.347)):
            teeth.append(r * ray(tau * (i + k) / 28))
    s.loft("Ratchet", [[HUB + x * X + p for p in teeth] for x in (0.879, 0.923)], GOLD, bevel=0.005)
    coil = [
        HUB - (0.854 + 0.093 * i / 144) * X + 0.304 * ray(tau * 3 * i / 144) for i in range(145)
    ]
    s.wire("Spring", coil, 0.012, SILVER, axis=X)
    spindle(
        s, "Escapement", [(-0.957, 0.079), (-0.947, 0.317), (-0.938, 0.317), (-0.933, 0.103)], GOLD
    )
    pins(s)


def bearings(s):
    for d in (-1, 1):
        s.tag(0)
        center = d * 0.997 * X
        foot = [
            (-0.598, 0.093, 0.17),
            (-0.541, 0.093, 0.17),
            (-0.484, 0.061, 0.123),
            (-0.13, 0.046, 0.087),
            (0.069, 0.057, 0.176),
            (0.202, 0.057, 0.161),
            (0.297, 0.043, 0.093),
            (0.327, 0.026, 0.036),
        ]
        rows = [oblong(center + Y * y + Z * 0.041, w * X, r * Z) for y, w, r in foot]
        s.loft(f"Bridge {d}", rows, ENAMEL, bevel=0.017)
        spindle(
            s,
            f"Bushing {d}",
            [
                (d * x, r)
                for x, r in (
                    (0.936, 0.121),
                    (0.945, 0.159),
                    (1.052, 0.159),
                    (1.09, 0.126),
                    (1.106, 0.091),
                )
            ],
            GOLD,
            40,
        )


def arabesques(s):
    s.tag(1)
    for i in range(-2, 3):
        x = i * 4 * PITCH
        s.wire(
            f"Meridian {i}",
            [HUB + x * X + 0.339 * ray(tau * j / 64) for j in range(64)],
            0.007,
            GOLD,
            sides=6,
            axis=X,
            closed=True,
        )
    for d in (-1, 1):
        s.gem(f"Bearing seal {d}", HUB + 1.139 * d * X, d * X, Y, (0.069, 0.043, 0.069), EMBER, 12)
        for i in range(14):
            path = HUB + d * 0.834 * X + 0.356 * ray(tau * i / 14)
            s.gem(f"Stud {d} {i:02}", path, ray(tau * i / 14), X, (0.011, 0.012, 0.031), INK, 6)
        s.tag(0)
        for k in (-1, 1):
            wave = []
            for i in range(35):
                u = i / 34
                a = 1.56 + tau * u * 0.87
                r = 0.113 - 0.085 * u
                pos = (1.087 + r * sin(a) - 0.158 * u * u) * X * d
                pos += (-0.348 + r * cos(a) + 0.191 * u * u) * Y
                wave.append(pos + k * 0.108 * Z + 0.041 * Z)
            s.wire(f"Scroll {d} {k}", wave, [0.023 - 0.012 * i / 34 for i in range(35)], GOLD)
            s.gem(f"Scroll seal {d} {k}", wave[0], k * Z, X, (0.029, 0.026, 0.041), EMBER)
            ribbon = [
                wave[0],
                d * 1.187 * X - 0.449 * Y + (0.041 + k * 0.113) * Z,
                d * 1.111 * X - 0.536 * Y + (0.041 + k * 0.136) * Z,
                d * 0.994 * X - 0.58 * Y + (0.041 + k * 0.139) * Z,
            ]
            s.wire(f"Fly brace {d} {k}", ribbon, [0.018, 0.022, 0.024, 0.028], GOLD)
        s.tag(1)
    s.tag(0)
    for k in (-1, 1):
        s.wire(f"Lip {k}", [x * X - 0.591 * Y + 0.234 * Z for x in (0.0, 0.851 * k)], 0.008, GOLD)
    for i in range(-4, 5):
        s.gem(
            f"Screw {i}",
            0.198 * i * X - 0.55 * Y + 0.227 * Z,
            Z,
            X,
            (0.029, 0.026, 0.029),
            GOLD,
            10,
        )
    for d in (1, -1):
        curve = []
        for i in range(129):
            u = i / 128
            curve.append(
                2.118 * (u - 0.5) * X + (-0.673 + 0.027 * d * cos(9 * tau * u)) * Y + 0.327 * Z
            )
        s.wire(f"Chain {d}", curve, 0.005, GOLD, sides=6)
    for i in range(-4, 5):
        s.gem(
            f"Foot seal {i}",
            0.2353 * i * X - 0.673 * Y + 0.331 * Z,
            Z,
            X,
            (0.034, 0.022, 0.017),
            EMBER,
        )


def create(s):
    barrel(s)
    comb(s)
    bearings(s)
    if not s.draft:
        arabesques(s)
