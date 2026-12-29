"""A carnelian heart and an ostrich feather on a jewelled balance.

Each tray hangs on a single pivot. Keep the two stones, trays and
beam separate so the load can swing after the beam comes to rest.
"""

from math import cos, pi, sin, tau

from studio import ENAMEL, GOLD, LAPIS, NACRE, OPAL, SILVER, X, Y, Z, bearing, block, polar

HEIGHT = 0.461
ARM = 1.071
ROOT = HEIGHT * Y
RADIUS = 0.351
LIP = -0.357


def circle(s, name, center, radius, wire, metal, count=32):
    loop = [center + radius * polar(i * tau / count) for i in range(count)]
    return s.wire(name, loop, wire, metal, 7, True)


def column(s):
    s.tag(0)
    profile = [
        (0, -0.83), (0.373, -0.83), (0.373, -0.793),
        (0.357, -0.761), (0.319, -0.751), (0.301, -0.687),
        (0.24, -0.671), (0.173, -0.619), (0.127, -0.577),
        (0.101, -0.51), (0.073, 0.251), (0.099, 0.321),
        (0.117, 0.341), (0.119, HEIGHT), (0, HEIGHT),
    ]
    # Blender +Y points away from the viewer.
    pillar = s.lathe("Faience column", profile, ENAMEL, 32)
    pillar.location.y = 0.151
    for radius, y in [(0.361, -0.761), (0.307, -0.696), (0.127, -0.571),
                      (0.107, -0.507), (0.081, 0.203), (0.117, 0.34)]:
        ring = s.belt("Collar", radius, y, 0.013, GOLD, 28, 6)
        ring.location.y = 0.151
    for i in range(16):
        n = bearing(tau * i / 16)
        obj = s.gem("Lotus ribs", n * 0.091 - Y * 0.147, Y, n,
                    (0.013, 0.344, 0.014), [GOLD, OPAL][i % 2], 5)
        obj.location.y = 0.151
    s.wire("Axle", [ROOT - Z * 0.22, ROOT + Z * 0.131], 0.047, GOLD, 16, axis=Y)
    circle(s, "Sun frame", ROOT + Z * 0.089, 0.129, 0.023, GOLD)
    s.gem("Sun", ROOT + Z * 0.093, Z, X, (0.119, 0.053, 0.119), OPAL, 24)
    for i in range(16):
        ray = polar(i * pi / 16)
        a = ROOT + ray * 0.137 + Z * 0.089
        b = a + ray * (0.067 + 0.093 * ray.y)
        s.wire("Sun ray", [a, b], [0.013, 0.003], GOLD, 6)


def beam(s):
    s.tag(1)
    block(s, "Beam", ROOT, (X, Y, Z), (ARM, 0.051, 0.041), LAPIS, 0.009)
    for side in (-1, 1):
        x = ARM * side
        block(s, "Gold rail", ROOT + Y * (0.049 * side),
              (X, Y, Z), (ARM, 0.009, 0.047), GOLD, 0.004)
        circle(s, "End bearing", ROOT + X * x, 0.053, 0.019, GOLD, 21)
        s.gem("End bearing stone", ROOT + X * x, Z, X, (0.043, 0.053, 0.043), NACRE)
        for i in range(16):
            c = ROOT + X * ((0.141 + i * 0.057) * side)
            s.gem("Cloison", c + Z * 0.043, Y, X,
                  (0.027, 0.043, 0.011), [OPAL, GOLD, ENAMEL, GOLD][i % 4], 5)
    block(s, "Plummet", ROOT - Y * 0.151,
          (X, Y, Z), (0.011, 0.149, 0.011), GOLD)
    s.gem("Pointer", ROOT - Y * 0.307, Y, X, (0.053, 0.11, 0.035), NACRE)


def basket(s, side):
    s.tag(2, side)
    x = (2 * side - 1) * ARM
    pan = [(0, -0.477), (0.117, -0.477), (0.213, -0.45),
           (0.317, -0.401), (RADIUS, LIP), (RADIUS - 0.021, LIP),
           (0.291, -0.396), (0.173, -0.443), (0, -0.453)]
    bowl = s.lathe("Bowl", pan, LAPIS, 40)
    bowl.location.x = x
    for y, radius in [(LIP, RADIUS), (-0.403, 0.313), (-0.468, 0.151)]:
        bead = s.belt("Gilded lip", radius, y, 0.012, GOLD, 40, 6)
        bead.location.x = x
    high = ROOT + X * x
    for a in (0.451 * pi, -0.451 * pi, pi):
        n = bearing(a)
        base = X * x + Y * LIP + n * RADIUS
        s.wire("Cord", [base, high], 0.0057, GOLD, 7, axis=Z)
        s.gem("Knot", base, Y, n, (0.023, 0.029, 0.023), GOLD, 6)
    for i in range(28):
        n = bearing(i * tau / 28)
        b = X * x + Y * -0.379 + n * 0.337
        s.gem("Lip inlay", b, Y, n, (0.017, 0.027, 0.037), [ENAMEL, OPAL][i % 2], 5)
    s.gem("Tassel", X * x - Y * 0.511, Y, Z, (0.047, 0.079, 0.047), GOLD)

def heart(s):
    s.tag(3)
    center = -X * ARM - Y * 0.151
    profile = []
    for i in range(40):
        a = tau * i / 40
        u = 0.227 * sin(a) ** 3
        v = 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a)
        profile.append(u * X + 0.0147 * v * Y)
    rows = []
    for z, r in [(-0.113, 0), (-0.091, 0.51), (-0.051, 0.837),
                 (0, 1), (0.047, 0.887), (0.1, 0.47), (0.131, 0)]:
        p = center + z * Z
        rows.append([p + d * r for d in profile] if r else [p])
    s.loft("Carnelian heart", rows, NACRE)
    s.wire("Heart bezel", [center + d for d in profile], 0.009, GOLD, 6, True)
    circle(s, "Heart pendant", center + 0.171 * Y, 0.034, 0.009, GOLD, 18)
    s.gem("Drop", center - 0.247 * Y, Y, Z, (0.023, 0.043, 0.023), GOLD, 6)


def rachis(u):
    return (ARM + 0.061 * sin(u * 4.1 - 1.1)) * X + (-0.447 + u * 0.647) * Y


def plume(s):
    s.tag(4, 1)
    path = [rachis(i / 36) for i in range(37)]
    s.wire("Quill", path, [0.013 - i * 0.00031 for i in range(37)], GOLD, 7)
    for side in (-1, 1):
        for i in range(26):
            s.tag(4, 1, 1 + 2 * i + (side > 0))
            t = i / 26
            u = 0.119 + 0.827 * t
            reach = 0.109 * sin(pi * (0.13 + 0.869 * t)) ** 0.63
            rise = 0.031 + 0.109 * (1 - t)
            rows = []
            for j in range(6):
                a = j / 5
                tip = rachis(u) + X * (a * reach * side) + Y * (a * rise)
                tip += 0.051 * sin(pi * a) * Z - 0.029 * a * a * Y
                if j == 5:
                    rows.append([tip])
                else:
                    w = 0.0131 * (1.19 - a * a)
                    rows.append([tip - Y * w, tip + Z * 0.007, tip + Y * w, tip - Z * 0.007])
            s.loft("Ostrich barb", rows, OPAL if i in (2, 14, 22) else SILVER)


def create(s):
    column(s)
    beam(s)
    basket(s, 0)
    basket(s, 1)
    heart(s)
    plume(s)
