"""A dew-laden Venus flytrap. The lobes have opposed, staggered cilia."""

from math import cos, pi, sin, sqrt, tau

from mathutils import Vector as V
from studio import EMBER, ENAMEL, GOLD, LAPIS, NACRE, OPAL, X, Y, Z, smooth

OPEN = 0.493


def hinge(side, p):
    x, y, z = p
    return V((x, side * (0.019 + y * cos(OPEN) - z * sin(OPEN)), z * cos(OPEN) + y * sin(OPEN)))


def leaf(side, a, t, face=1):
    # The lobe is corrugated and slightly convex from below.
    # Each slice is closed along both long edges.
    s = cos(a)
    x = 0.791 * sin(a)
    high = 0.537 * s * (1.0 - 0.093 * sin(a) + 0.027 * sin(13 * a + side))
    y = high * t
    thickness = min(0.021, high * 0.139) * 2 * sqrt(max(0.0, t * (1 - t)))
    z = high * t * (0.119 - 0.451 * (1.0 - t) + 0.021 * sin(31.0 * a + 0.731 * side))
    return hinge(side, V((x, y, z + face * thickness)))


def half(s, side):
    s.tag(1, side > 0)
    steps, span = (7, 32) if s.draft else (24, 96)
    bands = []
    for i in range(span + 1):
        a = pi * (i / span - 0.5)
        if i in (0, span):
            bands.append([leaf(side, a, 0.0)])
            continue
        top = [leaf(side, a, k / steps) for k in range(steps + 1)]
        back = [leaf(side, a, k / steps, -1) for k in range(steps - 1, 0, -1)]
        bands.append(top + back)
    s.loft(f"Lobe {side}", bands, NACRE, True)
    margin = [leaf(side, pi * (i / span - 0.5), 1.0) for i in range(span + 1)]
    radius = [0.009 + 0.014 * sqrt(sin(pi * i / span)) for i in range(span + 1)]
    s.wire(f"Margin {side}", margin, radius, ENAMEL, 8)
    for i in range(17):
        a = (i - 8 + 0.251 * side) * 0.171
        base = leaf(side, a, 1.0)
        h = 0.719 + 0.273 * sin(4.71 * a + 1.291 * side) ** 2
        out = V((0.73 * sin(a), cos(a), 0.0)).normalized()
        stations = [(-0.013, -0.003), (0.063, 0.043), (0.139, 0.11), (0.191, 0.231)]
        spine = [
            base + hinge(side, h * (reach * out + k * Z)) - hinge(side, V((0.0, 0.0, 0.0)))
            for reach, k in stations
        ]
        s.wire(f"Cilium {side} {i:02}", spine, [0.019, 0.016, 0.009, 0.0], GOLD, 7, axis=X)


def dew(s, p, r, name):
    rows = [[p - r * Z]]
    for j in range(1, 6):
        a = pi * j / 6
        point = p - r * cos(a) * Z
        rows.append(
            [point + r * sin(a) * (cos(tau * i / 8) * X + sin(tau * i / 8) * Y) for i in range(8)]
        )
    s.loft(name, rows + [[p + r * Z]], OPAL, True)


def detail(s, side):
    # Three trigger hairs. Offsets to either side of the midrib are
    # deliberately different, so opposed surfaces can pass each other.
    rise = -sin(OPEN) * side * Y + cos(OPEN) * Z
    lip = cos(OPEN) * side * Y + sin(OPEN) * Z
    for i in range(3):
        a = (i - 1) * 0.391 + 0.093 * side
        pos = leaf(side, a, 0.59 if i != 1 else 0.43)
        path = [
            pos - 0.011 * rise,
            pos + 0.039 * rise,
            pos + 0.077 * rise + 0.013 * lip,
            pos + 0.107 * rise + 0.031 * lip,
        ]
        s.wire(f"Trigger {side} {i}", path, [0.011, 0.008, 0.005, 0.0], LAPIS, axis=X)
    for i in range(1, 16):
        angle = (i - 8 + 0.251 * side) * 0.171
        v = cos(1.931 * i + side)

        def path(t, drift):
            a = angle * (0.891 + 0.109 * t) + 0.071 * sin(t * pi) * v + drift
            return leaf(side, a, t)

        rib = [path(t / 24, 0) for t in range(25)]
        s.wire(
            f"Vessel {side} {i}", rib, [0.003 + 0.003 * t / 24 for t in range(25)], EMBER, 5, axis=Z
        )
        for k in (-1, 1):
            start = 0.339 + 0.119 * k * v
            branch = [path(start + 0.391 * t / 8, 0.079 * k * t / 8) for t in range(9)]
            s.wire(
                f"Fork {side} {i} {k}",
                branch,
                [0.004 * (1.0 - t / 9) for t in range(9)],
                EMBER,
                5,
                axis=Z,
            )
        if i % 2 or abs(v) > 0.71:
            pos = path(0.669 + 0.199 * v, 0.039)
            r = 0.009 + 0.017 * (0.5 + 0.5 * v)
            dew(s, pos + 0.329 * r * rise, r, f"Nectar {side} {i}")
    margin = [leaf(side, pi * (i / 72 - 0.5), 0.889) for i in range(3, 70)]
    s.wire(f"Throat {side}", margin, 0.009, GOLD, 6)


def petiole(s):
    s.tag(0)
    x = [-0.817, -0.731, -0.571, -0.19, 0.47, 0.671, 0.781, 0.811]
    s.wire(
        "Hinge",
        [u * X - 0.003 * Z for u in x],
        [0.041, 0.047, 0.043, 0.039, 0.037, 0.037, 0.029, 0.0],
        ENAMEL,
        14,
    )
    knots = [
        (-0.767, 0.001, -0.019, 0.057, 0.067),
        (-0.921, -0.087, -0.093, 0.039, 0.049),
        (-0.97, -0.231, -0.129, 0.077, 0.047),
        (-0.893, -0.419, -0.161, 0.141, 0.039),
        (-0.719, -0.597, -0.231, 0.203, 0.043),
        (-0.503, -0.739, -0.191, 0.161, 0.051),
        (-0.213, -0.883, -0.163, 0.069, 0.053),
        (0.111, -0.907, -0.171, 0.051, 0.031),
    ]
    rows = []
    steps = 3 if s.draft else 6
    axes = list(smooth([k[:4] for k in knots], steps))
    radii = list(smooth([k[3:] for k in knots], steps))
    spine = []
    for i, (x, y, z, w) in enumerate(axes):
        r = radii[i].y
        direction = axes[min(len(axes) - 1, i + 1)] - axes[max(0, i - 1)]
        normal = V((direction.y, -direction.x, 0.0)).normalized()
        p = V((x, y, z))
        rows.append(
            [p + w * cos(a * tau / 20) * normal + r * sin(a * tau / 20) * Z for a in range(20)]
        )
        spine.append(p + r * Z)
    s.loft("Petiole", rows, ENAMEL, True)
    s.wire("Rib", spine, 0.019, GOLD)
    if not s.draft:
        for i in (11, 13, 16, 19, 23, 26, 31, 37):
            p = spine[i] + 0.039 * sin(17.1 * i) * X
            dew(s, p + 0.013 * Z, 0.019 + 0.013 * (0.5 + 0.5 * cos(4.17 * i)), f"Dew {i}")
        for i in range(7):
            a = (i - 3) * 0.221
            line = []
            for j in range(14):
                u = j / 13
                p = spine[-1] - 0.017 * Z
                p += (
                    X * (0.191 * u + 0.27 * u * sin(2 * a))
                    - 0.139 * u * Y
                    + u * 0.13 * cos(3.0 * a) * Z
                )
                line.append(p)
            s.wire(f"Whorl {i}", line, [0.027 * (1.0 - j / 13) for j in range(14)], ENAMEL, 6)


def create(s):
    petiole(s)
    for side in (-1, 1):
        half(s, side)
        if not s.draft:
            detail(s, side)
