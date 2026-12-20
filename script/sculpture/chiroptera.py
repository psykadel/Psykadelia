"""The red eclipse. A continuous, cambered flight membrane on each side."""

from math import cos, pi, sin, sqrt, tau

from mathutils import Vector as V
from studio import EMBER, GOLD, INK, LAPIS, NACRE, SILVER, X, Y, Z

WRIST = 0.63
# X station, height of the rearmost digit. Between pairs of digits the
# free edge draws inwards. Thumb and second digit follow the leading edge.
SCALLOPS = [
    (0.057, -0.191),
    (0.163, -0.383),
    (0.587, -0.398),
    (0.976, -0.309),
    (1.343, -0.163),
    (1.617, 0.093),
]
CURVE = [0.011, 0.139, 0.119, 0.106, 0.051]


def edge(x, upper):
    if upper:
        if x < WRIST:
            v = (x - 0.057) / (WRIST - 0.057)
            return 0.133 + 0.263 * v - 0.117 * sin(pi * v)
        v = (x - WRIST) / (SCALLOPS[-1][0] - WRIST)
        return 0.396 - 0.303 * v + 0.147 * sin(pi * v)
    for i, ((a, y), (b, z)) in enumerate(zip(SCALLOPS, SCALLOPS[1:])):
        if x <= b:
            t = (x - a) / (b - a)
            return y + (z - y) * t + CURVE[i] * sin(pi * t)
    return SCALLOPS[-1][1]


def web(sign, x, u, face=1):
    start = edge(x, True)
    chord = max(0.0, start - edge(x, False))
    y = start - u * chord
    arc = 0.083 * sin(x * 2.37) - 0.023 * x
    camber = 0.291 * u * (1.0 - u) * chord
    thick = min(0.009, chord * 0.17) * 2.0 * sqrt(max(0.0, u * (1.0 - u)))
    return V((sign * x, y, arc + camber + face * thick))


def wing(s, side):
    s.tag(1, side > 0)
    cut, points = (4, 5) if s.draft else (16, 16)
    rows = []
    for (x0, _), (x1, _) in zip(SCALLOPS, SCALLOPS[1:]):
        for j in range(cut):
            x = x0 + (x1 - x0) * j / cut
            upper = [web(side, x, k / points) for k in range(points + 1)]
            lower = [web(side, x, k / points, -1) for k in range(points - 1, 0, -1)]
            rows.append(upper + lower)
    tip = web(side, SCALLOPS[-1][0], 0.0)
    rows.append([tip])
    s.loft(f"Membrane {side}", rows, NACRE, True)
    shoulder = web(side, 0.067, 0.103)
    elbow = web(side, 0.341, 0.381)
    wrist = web(side, WRIST, 0.031)
    for name, a, b in (("Arm", shoulder, elbow), ("Forearm", elbow, wrist)):
        path = []
        for j in range(13):
            u = j / 12
            x = abs((1 - u) * a.x + u * b.x)
            y = (1 - u) * a.y + u * b.y
            top = edge(x, True)
            path.append(web(side, x, (top - y) / (top - edge(x, False))))
        s.wire(f"{name} {side}", path, [0.031 - 0.009 * i / 12 for i in range(13)], GOLD)
    front = []
    for i in range(39):
        x = 0.057 + (1.617 - 0.057) * i / 38
        front.append(web(side, x, 0.0))
    s.wire(f"Leading {side}", front, [0.017 - 0.014 * i / 38 for i in range(39)], GOLD)
    for i in range(2, 6):
        end = SCALLOPS[i][0]
        line = []
        for k in range(27):
            u = k / 26
            x = WRIST + (end - WRIST) * u
            if i == 2:
                x -= 0.079 * sin(pi * u)
            y = (1 - u) * wrist.y + u * SCALLOPS[i][1] + 0.091 * (i - 3) * sin(pi * u)
            chord = edge(x, True) - edge(x, False)
            along = min(1.0, max(0.003, (edge(x, True) - y) / chord)) if chord > 0.0001 else 1.0
            line.append(web(side, x, along))
        radius = [0.015 - 0.011 * k / 26 for k in range(27)]
        s.wire(f"Digit {side} {i}", line, radius, GOLD)
        if not s.draft:
            s.gem(f"Joint {side} {i}", line[12], Z, X, (0.016, 0.017, 0.023), LAPIS)
            s.gem(f"Pen {side} {i}", line[-1], Y, X, (0.009, 0.021, 0.011), SILVER)
    if not s.draft:
        for i in range(1, 5):
            x0, x1 = SCALLOPS[i][0], SCALLOPS[i + 1][0]
            for j in (0, 1):
                fillet = []
                for k in range(17):
                    u = k / 16
                    x = x0 + (x1 - x0) * u
                    fillet.append(web(side, x, 1.0 - j * 0.093 * sin(pi * u)))
                s.wire(
                    f"Hem {side} {i} {j}",
                    fillet,
                    0.007 if not j else 0.003,
                    GOLD if not j else SILVER,
                    6,
                )
    claw = [
        wrist,
        wrist + V((0.007 * side, 0.061, 0.019)),
        wrist + V((0.049 * side, 0.103, 0.031)),
        wrist + V((0.093 * side, 0.117, 0.011)),
    ]
    s.wire(f"Thumb {side}", claw, [0.029, 0.023, 0.011, 0.0], SILVER)
    s.gem(f"Carpus {side}", wrist, Z, X, (0.041, 0.047, 0.043), EMBER, 10)


def axial(s, name, sections, finish):
    rings = []
    for y, r, h, z in sections:
        center = y * Y + z * Z
        ring = [center + r * cos(tau * i / 24) * X + h * sin(tau * i / 24) * Z for i in range(24)]
        rings.append(ring if r else [center])
    s.loft(name, rings, finish, True)


def body(s):
    s.tag(0)
    axial(
        s,
        "Mantle",
        [
            (-0.291, 0, 0, -0.017),
            (-0.21, 0.069, 0.051, -0.013),
            (-0.071, 0.117, 0.071, 0.013),
            (0.073, 0.159, 0.093, 0.041),
            (0.119, 0.137, 0.091, 0.051),
            (0.177, 0.081, 0.069, 0.053),
            (0.181, 0, 0, 0.049),
        ],
        INK,
    )
    axial(
        s,
        "Skull",
        [
            (0.067, 0, 0, 0.139),
            (0.11, 0.091, 0.063, 0.137),
            (0.161, 0.131, 0.099, 0.129),
            (0.239, 0.109, 0.091, 0.113),
            (0.281, 0.071, 0.057, 0.097),
            (0.297, 0, 0, 0.093),
        ],
        LAPIS,
    )
    tail = [
        [
            -0.069 * X - 0.187 * Y,
            0.069 * X - 0.187 * Y,
            0.071 * X - 0.187 * Y + 0.039 * Z,
            -0.071 * X - 0.187 * Y + 0.039 * Z,
        ],
        [
            -0.163 * X - 0.361 * Y,
            0.163 * X - 0.361 * Y,
            0.163 * X - 0.381 * Y + 0.037 * Z,
            -0.163 * X - 0.381 * Y + 0.037 * Z,
        ],
        [Y * (-0.543) - 0.031 * Z],
    ]
    s.loft("Tail vane", tail, NACRE)
    s.wire(
        "Spine",
        [
            V((0.0, -0.161, 0.037)),
            V((0.0, -0.337, 0.031)),
            V((0.0, -0.486, 0.006)),
            V((0.0, -0.577, -0.037)),
        ],
        [0.029, 0.021, 0.013, 0.0],
        GOLD,
        axis=X,
    )
    for side in (-1, 1):
        leg = [
            V((0.061 * side, -0.129, 0.019)),
            V((0.101 * side, -0.247, 0.071)),
            web(side, 0.163, 1.0),
        ]
        s.wire(f"Hind leg {side}", leg, [0.029, 0.021, 0.017], LAPIS)
        ear = [
            (0.171, 0.063, 0.033, 0.027),
            (0.247, 0.121, 0.067, 0.014),
            (0.311, 0.153, 0.061, -0.009),
            (0.451, 0.197, 0.029, -0.021),
            (0.503, 0.209, 0.0, -0.037),
        ]
        rows = []
        for y, x, r, z in ear:
            p = x * side * X + y * Y + z * Z
            rows.append(
                [p + r * (cos(tau * k / 14) * X + 0.351 * sin(tau * k / 14) * Z) for k in range(14)]
                if r
                else [p]
            )
        s.loft(f"Pinna {side}", rows, LAPIS, True)
        eye = V((side * 0.063, 0.191, 0.211))
        s.gem(f"Eye {side}", eye, Z, X, (0.023, 0.019, 0.017), EMBER, 10)
        nose = V((0.017 * side, 0.151, 0.237))
        s.gem(f"Muzzle {side}", nose, Z, X, (0.031, 0.041, 0.031), INK)


def face(s, d):
    # Tall ribbed ears and paired cheek vanes, with a separate tragus.
    def path(name, knots, widths, metal, sides=8, axis=Z):
        points = [V((d * x, y, z)) for x, y, z in knots]
        s.wire(f"{name} {d}", points, widths, metal, sides, axis=axis)

    path(
        "Ear ridge",
        [
            (0.041, 0.229, 0.061),
            (0.057, 0.267, 0.021),
            (0.097, 0.341, 0.004),
            (0.169, 0.439, -0.011),
            (0.209, 0.503, -0.037),
        ],
        [0.017, 0.013, 0.011, 0.009, 0.0],
        GOLD,
    )
    path(
        "Ear lobe",
        [
            (0.102, 0.171, 0.059),
            (0.17, 0.251, 0.009),
            (0.211, 0.317, -0.009),
            (0.219, 0.436, -0.016),
            (0.209, 0.503, -0.037),
        ],
        [0.023, 0.019, 0.014, 0.009, 0.0],
        GOLD,
    )
    path(
        "Tragus",
        [(0.113, 0.211, 0.043), (0.131, 0.288, 0.033), (0.163, 0.391, 0.017)],
        [0.027, 0.019, 0.0],
        NACRE,
        12,
    )
    for i in range(5):
        y = 0.287 + i * 0.021
        offset = i * 0.013
        path(
            f"Rib {i}",
            [
                (0.119 + offset, y, 0.029 - 0.007 * i),
                (0.171 + 0.006 * i, y + 0.021, 0.017 - 0.007 * i),
                (0.203 + 0.003 * i, y + 0.057, -0.007 - 0.004 * i),
            ],
            0.004,
            SILVER,
            6,
        )
    path(
        "Brow",
        [
            (0.009, 0.191, 0.223),
            (0.061, 0.217, 0.197),
            (0.113, 0.219, 0.159),
            (0.149, 0.281, 0.119),
        ],
        [0.009, 0.021, 0.017, 0.0],
        GOLD,
    )
    path(
        "Cheek",
        [
            (0.037, 0.147, 0.209),
            (0.091, 0.153, 0.187),
            (0.131, 0.167, 0.149),
            (0.151, 0.217, 0.131),
        ],
        [0.019, 0.024, 0.017, 0.0],
        LAPIS,
    )
    path(
        "Fang",
        [(0.039, 0.141, 0.231), (0.041, 0.119, 0.247), (0.034, 0.101, 0.239)],
        [0.011, 0.009, 0.0],
        SILVER,
    )
    path(
        "Nostril",
        [(0.007, 0.169, 0.251), (0.021, 0.131, 0.257), (0.033, 0.166, 0.243)],
        [0.007, 0.01, 0.008],
        GOLD,
    )
    for i in range(6):
        anchor = V((d * (0.077 - 0.007 * i), 0.081 - 0.047 * i, 0.109 - 0.019 * i))
        s.gem(f"Guard {d} {i}", anchor, Y, X, (0.051 - 0.003 * i, 0.067, 0.037), LAPIS)
        path(
            f"Breast {i}",
            [
                (0.0, 0.039 - 0.043 * i, 0.131 - 0.019 * i),
                (0.073 - 0.006 * i, 0.061 - 0.043 * i, 0.133 - 0.019 * i),
                (0.127 - 0.009 * i, 0.107 - 0.047 * i, 0.089 - 0.017 * i),
            ],
            [0.011, 0.009, 0.0],
            GOLD,
            7,
        )
    for i in range(3):
        path(
            f"Talon {i}",
            [
                (0.163, -0.377, 0.029),
                (0.139 + 0.021 * i, -0.409, 0.057),
                (0.139 + 0.027 * i, -0.419, 0.079),
                (0.141 + 0.029 * i, -0.399, 0.087),
            ],
            [0.011, 0.008, 0.006, 0.0],
            GOLD,
            axis=X,
        )


def create(s):
    body(s)
    if not s.draft:
        for side in (-1, 1):
            face(s, side)
        s.gem("Leaf", V((0.0, 0.223, 0.233)), Y, X, (0.031, 0.111, 0.027), GOLD)
        s.gem("Glabella", V((0.0, 0.23, 0.259)), Y, X, (0.017, 0.051, 0.019), EMBER)
        s.gem("Sternum", V((0.0, 0.021, 0.143)), Y, X, (0.031, 0.079, 0.023), EMBER)
    for side in (-1, 1):
        wing(s, side)
