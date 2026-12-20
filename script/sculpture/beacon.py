"""The tidal observatory. A gapped crown suspended over basalt."""

from math import cos, pi, sin, tau

from studio import CRYSTAL, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, bearing


def fin(s, a, i):
    s.tag(1, i)
    u, v = bearing(a), bearing(a + pi / 2)
    rows, fillet = [], []
    for j in range(14):
        t = j / 13
        r = 0.149 + 0.083 * (1 - t) ** 3 + 0.071 * sin(2 * pi * t - 0.39) + 0.066 * t
        h = 0.919 + 0.177 * cos(2 * a) + 0.036 * sin(5 * a)
        y = -0.681 + t * h
        base = r * u + y * Y
        half = 0.046 * (1.0 - t) + 0.017
        w = 0.051 * (1 - t) + 0.009
        fillet.append(base + half * u)
        rows.append([base + half * u, base + w * v, base - 0.79 * half * u, base - w * v])
    s.loft("Spire", rows, ENAMEL if i % 2 == 0 else INK)
    if not s.draft:
        s.wire("Vein", fillet, 0.008, OPAL if i % 3 == 1 else GOLD, 6, axis=v)
        s.wire("Light well", [row[1] for row in rows], 0.004, GOLD, 5, axis=v)
        s.gem("Lock", fillet[7], Y, v, (0.021, 0.116, 0.017), GOLD)
        s.gem("Opal", fillet[7] + 0.014 * u, Y, v, (0.013, 0.057, 0.012), OPAL)
    s.gem("Breaker", fillet[-1] - 0.017 * u, Y, v, (0.019, 0.066, 0.021), GOLD, 5)


def create(s):
    s.tag(0)
    s.lathe(
        "Basalt",
        [
            (0.233, -0.705),
            (0.189, -0.641),
            (0.127, -0.451),
            (0.107, -0.176),
            (0.163, -0.139),
            (0.131, -0.117),
        ],
        INK,
        12,
        False,
    )
    for i in range(8):
        fin(s, tau * (i + 0.5) / 8, i)
    s.tag(2)
    s.gem("Lens", 0 * X, Y, X, (0.091, 0.127, 0.093), OPAL, 8)
    s.tag(3)
    s.lathe("Tip", [(0.031, 0.133), (0.073, 0.16), (0.039, 0.263), (0.0, 0.537)], CRYSTAL, 8, False)
    s.belt("Ray", 0.141, 0.0, 0.009, GOLD, 72, 5)
    if s.draft:
        return
    s.tag(0)
    for j in range(24):
        a = tau * j / 24
        u = bearing(a)
        v = bearing(a + pi / 2)
        dist = 0.188 + 0.037 * (1 + cos(3 * a))
        size = 0.103 + 0.108 * (1 + sin(j * 31.211))
        base = u * dist - 0.579 * Y
        axis = (Y + u * 0.193 + 0.117 * sin(1.732 * j) * v).normalized()
        s.gem("Basalt crystal", base, axis, v, (0.051, size, 0.044), INK if j % 4 else ENAMEL, 5)
        s.gem("Fissure", base + u * 0.041, axis, v, (0.013, size * 0.729, 0.011), GOLD, 5)
    for i, y in enumerate([-0.531, -0.461, -0.411, -0.279, -0.171]):
        s.belt("Seam", 0.093 - 0.139 * y, y, 0.009, OPAL if i % 3 == 0 else GOLD, 48, 5)
    for i in range(2):
        s.tag(4, i)
        for k, finish in [(0, GOLD), (1, ENAMEL)]:
            radius = 0.267 + 0.061 * i + 0.016 * k
            arc = [
                radius * (X * cos(a) + sin(a) * (Z * 0.927 + Y * 0.374 * (i * 2 - 1)))
                for a in (tau * j / 88 for j in range(88))
            ]
            s.wire("Disc of fire", arc, 0.006 if not k else 0.009, finish, 6, True, Y)
            if not k:
                for j in range(8):
                    s.gem("Lenslet", arc[j * 11], Y, X, (0.013, 0.026, 0.013), OPAL, 5)
    for j in range(20):
        s.tag(5, j % 12)
        a = tau * j / 20
        u, v = bearing(a), bearing(a + pi / 2)
        h = 0.081 + 0.081 * abs(cos(a))
        s.gem("Shutter", 0.123 * u, Y, v, (0.013, h, 0.011), SILVER if j % 3 else GOLD, 5)
        s.gem("Light guide", 0.137 * u, Y, v, (0.008, h * 0.89, 0.009), OPAL, 5)
    s.tag(3)
    for y in (0.189, 0.199, 0.207):
        s.belt("Bearing", 0.069, y, 0.003, GOLD, 44, 5)
    s.gem("Zenith", 0.513 * Y, Y, X, (0.013, 0.066, 0.013), OPAL)
