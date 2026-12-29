"""Sounding. Six closed carving blocks for a breaching orca.
The cut between each paddle and the body lets it rotate at the shoulder.
"""

from math import cos, sin, tau

from studio import INK, X, Y, Z, smooth


def sections(knots, along, up, width, depth, count=20):
    for x, y, a, b in smooth(knots, 4):
        p = x * along + y * up
        if not a:
            yield [p]
            continue
        yield [
            p + a * cos(tau * j / count) * width + b * sin(tau * j / count) * depth
            for j in range(count)
        ]


def create(s):
    # Body length, centre of the section, height and half-beam.
    body = [
        (-0.919, 0.010, 0, 0),
        (-0.903, 0.009, 0.018, 0.037),
        (-0.841, 0.008, 0.037, 0.051),
        (-0.748, 0.003, 0.060, 0.034),
        (-0.604, 0.003, 0.082, 0.050),
        (-0.346, 0.012, 0.124, 0.086),
        (-0.132, 0.031, 0.170, 0.131),
        (0.062, 0.035, 0.198, 0.155),
        (0.261, 0.027, 0.215, 0.181),
        (0.458, 0.014, 0.212, 0.194),
        (0.613, 0.006, 0.194, 0.186),
        (0.760, -0.006, 0.164, 0.153),
        (0.864, -0.025, 0.127, 0.121),
        (0.919, -0.050, 0.087, 0.089),
        (0.946, -0.067, 0.051, 0.060),
        (0.959, -0.071, 0, 0),
    ]
    s.tag(0)
    s.loft("Melon to peduncle", list(sections(body, X, Y, Y, Z, 40)), INK, True)

    # Scimitar dorsal with a long fillet at its root.
    dorsal = [
        (0.113, 0.021, 0.279, 0.073),
        (0.188, 0.053, 0.185, 0.049),
        (0.240, 0.063, 0.127, 0.034),
        (0.326, 0.034, 0.086, 0.023),
        (0.448, -0.017, 0.054, 0.014),
        (0.548, -0.064, 0.031, 0.009),
        (0.590, -0.096, 0.015, 0.006),
        (0.599, -0.109, 0, 0),
    ]
    s.tag(1)
    s.loft("Dorsal", list(sections(dorsal, Y, X, X, Z)), INK, True)
    paddle = [
        (0.095, 0.443, 0.118, 0.041),
        (0.177, 0.405, 0.096, 0.038),
        (0.257, 0.350, 0.108, 0.031),
        (0.344, 0.266, 0.130, 0.022),
        (0.419, 0.201, 0.105, 0.016),
        (0.455, 0.181, 0.060, 0.011),
        (0.470, 0.183, 0, 0),
    ]
    fluke = [
        (0.000, -0.822, 0.077, 0.027),
        (0.053, -0.844, 0.106, 0.026),
        (0.127, -0.878, 0.096, 0.020),
        (0.210, -0.922, 0.070, 0.015),
        (0.292, -0.966, 0.040, 0.009),
        (0.346, -1.014, 0.014, 0.005),
        (0.358, -1.030, 0, 0),
    ]
    for i, side in enumerate([-1, 1]):
        s.tag(2, i)
        fin = sections(paddle, side * Z * 0.818 - Y * 0.575, X, X, side * Z * 0.575 + Y * 0.818)
        s.loft(f"Pectoral {i}", [list(p - 0.019 * Y for p in r) for r in fin], INK, True)
        s.tag(3, i)
        tail = sections(fluke, side * Z, X, X, Y)
        rows = [[p + Y * (0.007 - 0.245 * p.z**2) for p in r] for r in tail]
        s.loft(f"Fluke {i}", rows, INK, True)
