"""An ancient sea turtle, dorsal side up. Individual shell plates and long algae."""

from math import cos, pi, sin, tau

from mathutils import Vector as V
from studio import ENAMEL, GOLD, INK, LAPIS, OPAL, X, Y, Z, smooth


def dome(u, v, offset=0):
    # Broader at the shoulders, narrower toward the rear of the shell.
    radial = max(0, 1 - u * u - v * v)
    return V((0.657 * u - 0.011, v * (0.483 + 0.073 * u), 0.247 * radial**0.67 + offset))


def signed_power(x):
    return abs(x) ** 0.49 * (-1 if x < 0 else 1)


def shell(s):
    s.tag(0)
    count = 40 if s.draft else 72
    rows = [[V((0, 0, -0.187))]]
    for r, z in ((0.44, -0.164), (0.76, -0.117), (0.91, -0.087), (1, -0.039)):
        ring = []
        for j in range(count):
            p = dome(r * cos(tau * j / count), r * sin(tau * j / count))
            ring.append(V((p.x, p.y, z)))
        rows.append(ring)
    for r in (1, 0.989, 0.957, 0.89, 0.821, 0.71, 0.59, 0.434, 0.289, 0.131):
        rows.append(
            [dome(r * cos(tau * j / count), r * sin(tau * j / count)) for j in range(count)]
        )
    rows.append([dome(0, 0)])
    s.loft("Carapace", rows, INK, True)
    if s.draft:
        return
    for j in range(6):
        for side in (-1, 1):
            leaf = []
            for factor, z in ((0.85, -0.031), (1.0, 0.002), (0.831, 0.019), (0.37, 0.023)):
                row = []
                for i in range(20):
                    a = tau * i / 20
                    u = (j - 2.5) * 0.267 + 0.127 * factor * signed_power(cos(a))
                    v = (0.325 + 0.319 * factor * signed_power(sin(a))) * (1.0 - u * u) ** 0.54
                    p = dome(u, side * v)
                    p.z = -0.183 + 0.109 * (u * u + v * v) - z
                    row.append(p)
                leaf.append(row)
            s.loft("Plastron", leaf, LAPIS, True)
    path = [dome(cos(tau * k / 96), sin(tau * k / 96), -0.017) for k in range(96)]
    s.wire("Rim", path, 0.012, GOLD, 6, True)


def shield(s, name, points, finish):
    center = sum(points, V((0, 0))) / len(points)
    if name == "Costal":
        center *= 0.79
    path = []
    for a, b in zip(points, points[1:] + points[:1]):
        steps = max(1, round((a - b).length * (5 if s.draft else 17)))
        path.extend([a.lerp(b, (i + 0.091) / steps) for i in range(steps)])
    rows = []
    for scale, z in ((0.89, -0.029), (0.963, 0.011), (0.921, 0.021), (0.59, 0.029)):
        ring = []
        for p in path:
            u, v = center.lerp(p, scale)
            ring.append(dome(u, v, z))
        rows.append(ring)
    rows.append([dome(*center, 0.035)])
    s.loft(name, rows, finish, True)
    if s.draft or name == "Marginal":
        return
    # Round the vertex joins of the enamel cells before inlaying them.
    for scale, z, thickness, color in (
        (0.83, 0.024, 0.009, GOLD),
        (0.51, 0.032, 0.005, OPAL),
    ):
        pts = []
        for k, p in enumerate(path):
            q = 0.21 * path[k - 1] + 0.58 * p + 0.21 * path[(k + 1) % len(path)]
            point = dome(*center.lerp(q, scale), z)
            if not pts or (pts[-1] - point).length > 2.31 * thickness:
                pts.append(point)
        if (pts[-1] - pts[0]).length < 2.31 * thickness:
            pts.pop()
        s.wire("Chased shield", pts, thickness, color, 7, True)


def scutes(s):
    # One shared planar partition gives the five vertebral and eight costal
    # plates common boundaries. Shrink on the plane, then emboss on the dome.
    sites = [V((x, 0)) for x in (-0.653, -0.329, 0, 0.329, 0.653)]
    sites.extend([V((x, y)) for x in (-0.471, -0.181, 0.181, 0.471) for y in (0.433, -0.433)])
    for k, home in enumerate(sites):
        cell = [0.841 * V((cos(tau * i / 56), sin(tau * i / 56))) for i in range(56)]
        for other in sites:
            if home == other:
                continue
            axis = other - home
            mid = (other + home) / 2
            section = []
            for a, b in zip(cell, cell[1:] + cell[:1]):
                da, db = (a - mid).dot(axis), (b - mid).dot(axis)
                if da <= 0:
                    section.append(a)
                if da * db < 0:
                    section.append(a.lerp(b, da / (da - db)))
            cell = section
        s.tag(1, k)
        shield(s, "Vertebral" if k < 5 else "Costal", cell, LAPIS if k < 5 else ENAMEL)
    for i in range(24):
        s.tag(2, i)
        a, b = tau * i / 24, tau * (i + 1) / 24
        points = [r * V((cos(t), sin(t))) for r, t in ((0.842, a), (1.0, a), (1.0, b), (0.842, b))]
        shield(s, "Marginal", points, GOLD if i % 3 else LAPIS)


def skull(s):
    # Continuous upper and lower planes, hooked beak and a low neck.
    s.tag(3)
    knots = [
        (0.319, 0.063, -0.107, 0.041),
        (0.479, 0.137, -0.127, 0.039),
        (0.639, 0.097, -0.097, 0.061),
        (0.731, 0.119, -0.083, 0.137),
        (0.814, 0.123, -0.057, 0.17),
        (0.881, 0.093, -0.037, 0.153),
        (0.934, 0.057, -0.018, 0.113),
        (0.961, 0.026, -0.023, 0.063),
        (0.987, 0, 0.009, 0.009),
    ]
    rings = []
    count = 16 if s.draft else 32
    for x, width, lower, upper in smooth(knots, 2 if s.draft else 4):
        y, z = (upper + lower) / 2, (upper - lower) / 2
        rings.append(
            [
                V((x, width * cos(tau * i / count), y + z * sin(tau * i / count)))
                for i in range(count)
            ]
            if width > 0
            else [V((x, 0, y))]
        )
    s.loft("Skull", rings, ENAMEL, True)
    for sign in (-1, 1):
        # The pupil sits behind a thin amber lip. Its position follows
        # the side of the skull, with a slight forward cant.
        eye = V((0.841, sign * 0.109, 0.082))
        s.gem("Eye", eye, sign * Y, X, (0.037, 0.022, 0.031), INK, 16)
        if s.draft:
            continue
        for reach, depth, radius in ((0.037, 0.001, 0.007), (0.023, 0.013, 0.003)):
            rim = [
                eye
                + depth * sign * Y
                + reach * (cos(tau * j / 24) * X + 0.871 * sin(tau * j / 24) * Z)
                for j in range(24)
            ]
            s.wire("Eyering", rim, radius, GOLD, 7, True, Y)
        s.gem(
            "Eye light",
            eye + V((0.007, 0.017 * sign, 0.007)),
            sign * Y,
            X,
            (0.006, 0.007, 0.006),
            OPAL,
        )
        s.gem("Nostril", V((0.933, sign * 0.026, 0.106)), Z, X, (0.013, 0.009, 0.008), INK)
        jaw = [
            (0.784, 0.098, -0.019),
            (0.851, 0.098, -0.001),
            (0.914, 0.061, 0.004),
            (0.947, 0.037, 0.011),
            (0.97, 0, 0.008),
        ]
        pts = [V((x, y * sign, z)) for x, y, z in smooth(jaw, 4)]
        s.wire("Tomium", pts, 0.006, GOLD, 7, axis=Z)


def flipper(s, side, front):
    # Span, leading and trailing edge, height. Foil twist rolls off toward
    # the tip. There is a pronounced elbow on each long foreflipper.
    wing = (
        [
            (0.151, 0.53, 0.347, -0.049),
            (0.277, 0.579, 0.321, -0.066),
            (0.391, 0.621, 0.352, -0.091),
            (0.537, 0.619, 0.329, -0.113),
            (0.669, 0.544, 0.231, -0.141),
            (0.816, 0.401, 0.147, -0.149),
            (0.961, 0.224, 0.043, -0.151),
            (1.041, 0.067, -0.031, -0.117),
            (1.067, -0.053, -0.053, -0.086),
        ]
        if front
        else [
            (0.141, -0.303, -0.507, -0.071),
            (0.221, -0.391, -0.637, -0.087),
            (0.303, -0.457, -0.733, -0.114),
            (0.379, -0.547, -0.723, -0.121),
            (0.421, -0.683, -0.683, -0.093),
        ]
    )
    s.tag(4 if front else 5, 0, side > 0)
    count = 12 if s.draft else 20
    rows = []
    for y, leading, trailing, z in smooth(wing, 2 if s.draft else 4):
        u = (y - wing[0][0]) / (wing[-1][0] - wing[0][0])
        width = (leading - trailing) * 0.5
        p = V(((leading + trailing) * 0.5, side * y, z))
        row = []
        for j in range(count):
            a = tau * j / count
            thick = (0.061 - 0.047 * u) * (1 + 0.24 * cos(a))
            twist = (0.047 - 0.31 * u) * width * cos(a)
            row.append(p + width * cos(a) * X + (twist + thick * sin(a)) * Z)
        rows.append(row if width > 0 else [p])
    s.loft("Foreflipper" if front else "Hindflipper", rows, ENAMEL, True)
    if not s.draft:
        for ridge, finish in ((1, GOLD), (3, LAPIS)):
            line = [row[ridge] for row in rows[:-1]]
            radii = [0.009 * (1.0 - 0.47 * i / len(line)) for i in range(len(line))]
            s.wire("Swept edge", line, radii, finish, 6)


def moss(s):
    for i in range(8):
        s.tag(6, i)
        lane = (i - 3.5) / 3.5
        path, radius = [], []
        for k in range(27):
            u = k / 26
            x = -0.439 - u * (1.157 + 0.237 * cos(2.37 * i))
            y = lane * (0.211 + 0.203 * u) + 0.163 * sin(7.31 * u + lane) * u
            z = 0.091 + 0.093 * cos(2.31 * i) * u + 0.091 * sin(4.71 * u - 0.171 * i) * u
            path.append(V((x, y, z)))
            radius.append((0.021 + 0.007 * cos(3.19 * i)) * (1.0 - u**1.33))
        s.wire("Mantle", path, radius, LAPIS if i % 3 == 1 else ENAMEL, 8)
        if not s.draft:
            dots = [p + r * Z for p, r in zip(path, radius)]
            s.wire("Vein", dots, [0.32 * r for r in radius], OPAL, 6)
            for j in (9, 14, 19):
                sign = 1 if (i + j) % 2 else -1
                start = path[j]
                branch = [
                    start + V((-0.171 * u, sign * 0.039 * sin(u * pi / 2), 0.097 * u))
                    for u in (0, 0.2, 0.4, 0.6, 0.8, 1.0)
                ]
                s.wire("Tendrils", branch, [0.006, 0.008, 0.014, 0.021, 0.011, 0], GOLD, 6)


def create(s):
    shell(s)
    scutes(s)
    skull(s)
    for side in (-1, 1):
        flipper(s, side, True)
        flipper(s, side, False)
    moss(s)
