"""One bay of a telescoping procession of ribbed stone portals."""

from math import pi, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, bearing, polar

# Radii and feet share the same spring line even when the portal leans.
SPRING = 0.109
SILL = -0.967


def shaft(s, center, radius, base, top, name, finish, n=12):
    rows = []
    for r, y in [
        (1.17, 0),
        (1.17, 0.046),
        (1, 0.077),
        (0.886, 0.853),
        (0.93, 0.886),
        (1.23, 0.923),
        (1.23, 1),
    ]:
        origin = center + Y * (base + y * (top - base))
        rows.append([origin + radius * r * bearing((j + 0.5) * tau / n) for j in range(n)])
    s.loft(name, rows, finish)


def rib(s, name, radius, thickness, z, depth, finish, start, end, count):
    sections = []
    for j in range(count + 1):
        a = pi * (start + (end - start) * j / count)
        radial = polar(a)
        p = radial * radius + Y * SPRING + z * Z
        sections.append(
            [
                p + radial * thickness * k + depth * Z * side
                for k, side in [(-1, -1), (-1, 0.73), (-0.69, 1), (0.77, 1), (1, 0.76), (1, -1)]
            ]
        )
    s.loft(name, sections, finish)


def create(s):
    for i, sign in enumerate((-1, 1)):
        s.tag(0, i)
        x = X * sign * 0.763
        shaft(s, x, 0.093, SILL, SPRING, "Dark basalt", INK)
        shaft(s, sign * X * 0.631 + 0.031 * Z, 0.039, SILL, SPRING, "Inner column", ENAMEL)
        shaft(s, sign * X * 0.901 - 0.027 * Z, 0.049, SILL, SPRING, "Outer column", INK)
        shaft(s, x, 0.201, SPRING - 0.061, SPRING + 0.011, "Transom", INK, 8)
        shaft(s, x, 0.219, SILL, SILL + 0.147, "Foot", INK, 8)
    s.tag(1)
    rib(s, "Carved vault", 0.764, 0.109, 0.0, 0.132, INK, 0.0, 1.0, 38)
    rib(s, "Clerestory", 0.927, 0.041, -0.084, 0.083, ENAMEL, 0.0, 1.0, 38)
    rib(s, "Reveal", 0.621, 0.026, 0.021, 0.073, GOLD, 0.0, 1.0, 38)
    s.gem("Keystone", 0.886 * Y + 0.119 * Z, Y, X, (0.091, 0.241, 0.108), GOLD, 8)

    if s.draft:
        return
    for i, sign in enumerate((-1, 1)):
        s.tag(0, i)
        x = sign * X
        c = x * 0.763
        for r, y in [(0.184, SPRING - 0.034), (0.126, SPRING - 0.091), (0.126, SILL + 0.161)]:
            path = [c + Y * y + bearing(tau * j / 20) * r for j in range(20)]
            s.wire("Collar", path, 0.013, GOLD, 6, True, Y)
        for j in range(7):
            phase = pi * (j - 3) / 7
            points = []
            for k in range(12):
                u = k / 11
                a = phase + 0.317 * sin(pi * u)
                points.append(c + Y * (SILL + 0.139 + u * 0.863) + (0.091 - 0.011 * u) * bearing(a))
            s.wire("Solomonic inlay", points, 0.006, GOLD, 5, axis=X)
        s.wire(
            "Cantilever",
            [x * 0.861 + 0.099 * Y - 0.091 * Z, x * 1.116 + 0.099 * Y - 0.091 * Z],
            0.029,
            INK,
            7,
            axis=Z,
        )
        s.wire(
            "Bracket",
            [
                x * 0.879 - 0.161 * Y - 0.071 * Z,
                x * 0.969 - 0.013 * Y - 0.089 * Z,
                x * 1.093 + 0.109 * Y - 0.091 * Z,
            ],
            [0.027, 0.021, 0.014],
            GOLD,
            6,
        )
        for j in range(4):
            root = x * (0.721 + 0.117 * j) + Y * (SPRING - 0.069) - Z * 0.091
            h = 0.853 - 0.189 * j
            s.gem("Buttress fin", root + 0.451 * h * Y, Y, X, (0.069, 0.549 * h, 0.096), INK, 6)
            s.gem(
                "Ember vein",
                root + 0.527 * h * Y + Z * 0.077,
                Y,
                X,
                (0.013, 0.359 * h, 0.019),
                EMBER,
                5,
            )
        s.gem("Horn", c + Z * 0.171 + Y * 0.057, Y, X, (0.077, 0.167, 0.06), ENAMEL)
        s.gem("Sconce", c + Z * 0.227 + Y * 0.093, Y, X, (0.047, 0.129, 0.047), OPAL)
        s.wire(
            "Shaft of light",
            [0.634 * x - 0.801 * Y + 0.074 * Z, 0.634 * x + Y * 0.049 + 0.074 * Z],
            0.009,
            OPAL,
            6,
            axis=X,
        )
    s.tag(1)
    for r, z, finish in [(0.666, 0.124, GOLD), (0.874, 0.098, SILVER), (0.61, 0.089, OPAL)]:
        path = [r * polar(pi * j / 48) + Y * SPRING + Z * z for j in range(49)]
        s.wire("Bead", path, 0.009, finish, 6)
    for i in range(24):
        s.tag(2, i // 2, i % 2)
        a = (i + 0.5) * pi / 24
        u, v = polar(a), polar(a + pi / 2)
        c = Y * SPRING + u * 0.764 + Z * 0.134
        s.gem("Voussoir", c, u, v, (0.047, 0.093, 0.027), GOLD, 6)
        s.gem("Star", c + Z * 0.024, u, v, (0.027, 0.061, 0.013), EMBER if i % 2 == 0 else INK, 5)
        top = 0.143 + 0.117 * sin((i + 0.5) * pi / 8) ** 2
        s.gem("Crochet", u * 0.991 + Y * SPRING - 0.071 * Z, u, v, (0.051, top, 0.044), ENAMEL, 5)
    s.tag(3)
    s.gem("Watchfire", 0.863 * Y + 0.21 * Z, Y, X, (0.051, 0.134, 0.041), OPAL, 8)
