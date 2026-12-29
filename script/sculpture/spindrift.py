"""Spindrift. A three-masted clipper with individual pieces of type for canvas."""

from itertools import product
from math import ceil, pi, sin

from mathutils import Vector

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, block

YARD = Vector((0.453, 0.0, -0.891)).normalized()
WIND = YARD.cross(Y)
MASTS = ((-0.596, 1.139), (-0.043, 1.411), (0.537, 1.257))
SPAR = Vector((1.519, 0.379, 0))


def sheer(x):
    return 0.133 + 0.087 * x * x * x * x - 0.013 * x


def beam(x):
    return 0.179 * (1.0 - 0.109 * x - 0.71 * x * x - 0.153 * x**4 + 0.031 * x**3)


def hull(s):
    s.tag(0)
    # Cross sections flare above the water line and lift near the ends.
    sections, brass, rail = [], [], []
    for i in range(41):
        x = i / 20 - 1
        y = sheer(x)
        w = beam(x)
        keel = -0.197 + 0.187 * x**4
        port = [
            (x + 0.051 * x**3, y, 0.89 * w),
            (x + 0.021 * x**3, y * 0.63, w),
            (x, 0.0, 0.98 * w),
            (x - 0.047 * x**3, 0.81 * keel, 0.649 * w),
            (x - 0.123 * x**3, keel, 0.123 * w),
        ]
        sections.append(port + [(a, b, -c) for a, b, c in reversed(port)])
        rail.append(Vector(port[0]))
        brass.append(Vector(port[1]))
    s.loft("Clipper hull", sections, INK)
    for side in (-1, 1):
        s.tag(1)
        for line, radius in ((brass, 0.0061), (rail, 0.0093)):
            edge = [Vector((p.x, p.y, side * p.z)) for p in line]
            s.wire("Gunwale", edge, radius, GOLD, 5, axis=Y)
        for i in range(19):
            x = (i - 9) * 0.094
            p = x * X + (sheer(x) - 0.021) * Y + side * beam(x) * 0.957 * Z
            s.tag(4, i)
            block(s, "Light", p, (X, Y, Z), (0.015, 0.013, 0.007), EMBER)
    s.tag(1)
    block(s, "Quarterdeck", -0.829 * X + 0.193 * Y, (X, Y, Z), (0.15, 0.049, 0.071), ENAMEL)
    block(s, "Stern gallery", -0.83 * X + 0.243 * Y, (X, Y, Z), (0.16, 0.009, 0.079), GOLD)
    s.wire("Bowsprit", [X * 0.807 + Y * 0.137, SPAR], [0.019, 0.007], GOLD, 7)


def canvas(s, number, title, surface, height, width):
    # One quad per glyph. Its four corners, including its own ink
    # coordinates, survive when the wind tears it away from the sail.
    rows = max(2, round(height / 0.037))
    for j in range(rows):
        v = (j + 0.5) / rows
        columns = max(1, min(63, ceil(width(v) / 0.0267)))
        vertices, faces, labels = [], [], []
        for i in range(columns):
            column = int(64 * (i + 0.5) / columns)
            start = len(vertices)
            for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                vertices.append(surface((i + a) / columns, (j + b) / rows))
                labels.append((4 * column + 2 * b + a) / 255)
            faces.append([start, start + 1, start + 2, start + 3])
        s.tag(16 + round(v * 239), number)
        obj = s.solid(f"{title} {number:02d}.{j:02d}", vertices, faces, SILVER)
        path = obj.data.attributes.new("path_u", "FLOAT", "POINT")
        path.data.foreach_set("value", labels)


def mast(x, y):
    return Vector((x - 0.051 * y, y, 0))


def square_sail(s, number, x, bottom, top, width):
    # On a square rig the top is laced to a yard and the foot
    # curves upwards. The yards are braced round to catch the wind.
    def sheet(u, v):
        across = 2 * u - 1
        foot = (1 - v) * (1 - across**2)
        camber = sin(pi * v)
        taper = 1.031 - 0.061 * v - 0.067 * camber
        billow = 0.083 * camber * (1 - 0.77 * across**2) + 0.031 * foot
        y = bottom + (top - bottom) * v + 0.043 * foot
        return mast(x, y) + width * across * taper * YARD + (0.019 + billow) * WIND

    s.tag(2)
    center = mast(x, top)
    reach = 1.091 * width * YARD
    s.wire("Yard", [center - reach, center, center + reach], [0.005, 0.009, 0.005], GOLD, 6)
    s.tag(3)
    for end in (-1, 1):
        p = center + end * reach
        stay = mast(x, min(top + 0.177, 1.413))
        s.wire("Lift", [p, stay], 0.0023, LAPIS, 4, axis=Y)
    canvas(s, number, "Square", sheet, top - bottom, lambda _: width * 2)


def quadrilateral(s, number, corners):
    a, b, c, d = corners

    def sheet(u, v):
        edge = a.lerp(d, v).lerp(b.lerp(c, v), u)
        return edge + 0.073 * sin(pi * u) * sin(pi * v) * Z

    def width(v):
        return (a.lerp(d, v) - b.lerp(c, v)).length

    canvas(s, number, "Fore and aft", sheet, d.y - a.y, width)


def create(s):
    hull(s)
    for i, (x, height) in enumerate(MASTS):
        s.tag(2)
        s.wire(
            "Mast",
            [mast(x, h) for h in (0.117, 0.59 * height, height)],
            [0.021, 0.013, 0.006], ENAMEL, 8,
        )
        s.gem("Finial", mast(x, height), Y, X, (0.013, 0.021, 0.013), GOLD, 6)
        s.tag(3)
        for side, dx in product((-1, 1), (-0.107, 0.107)):
            cleat = (x + dx) * X + 0.139 * Y + side * 0.147 * Z
            s.wire("Shroud", [cleat, mast(x, 0.771 * height)], 0.0027, LAPIS, 4)
        if i > 0:
            old, last = MASTS[i - 1]
            for top in (0.677, 0.891):
                s.wire("Stay", [mast(old, last * top), mast(x, height * (top - 0.21))],
                       0.0021, LAPIS, 4)
    layout = (
        ((0.327, 0.579, 0.253), (0.59, 0.799, 0.237), (0.809, 0.95, 0.179), (0.96, 1.069, 0.127)),
        ((0.229, 0.567, 0.371), (0.579, 0.837, 0.337), (0.849, 1.059, 0.299),
         (1.071, 1.227, 0.213), (1.239, 1.361, 0.157)),
        ((0.239, 0.527, 0.317), (0.539, 0.771, 0.297), (0.783, 0.97, 0.247),
         (0.982, 1.119, 0.197), (1.131, 1.219, 0.131)),
    )
    number = 0
    for (x, _), sails in zip(MASTS, layout):
        for bottom, top, width in sails:
            square_sail(s, number, x, bottom, top, width)
            number += 1
    # Two headsails on stays, and the spanker of the aftermost mast.
    s.tag(3)
    for f, h in ((0.63, 0.941), (1.0, 1.183)):
        head = mast(MASTS[2][0], h)
        end = Vector((0.849, 0.181, 0)).lerp(SPAR, f)
        s.wire("Jibstay", [head, end], 0.0029, LAPIS, 4)
    quadrilateral(s, 14, [Vector(p) for p in (
        (0.647, 0.289, 0.031), (1.237, 0.319, 0.031),
        (0.623, 0.857, 0.031), (0.61, 0.857, 0.031))])
    quadrilateral(s, 15, [Vector(p) for p in (
        (1.05, 0.391, 0.021), (1.471, 0.391, 0.021),
        (0.657, 1.031, 0.021), (0.643, 1.031, 0.021))])
    quadrilateral(s, 16, [Vector(p) for p in (
        (-1.091, 0.261, -0.023), (-0.639, 0.261, -0.023),
        (-0.663, 0.713, -0.023), (-1.03, 0.57, -0.023))])
