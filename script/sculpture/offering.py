"""Paired astronomical cuffs with two outstretched hands."""

from math import cos, sin, tau

from mathutils import Vector as V
from studio import CRYSTAL, ENAMEL, GOLD, OPAL, SILVER, X, Y, Z

# Each line follows a metacarpal out of the palm to the distal pad.
# Local X runs through the hand, Z is the normal on the palm side.
FINGERS = [
    (
        (0.511, -0.214, 0.017),
        (0.659, -0.283, 0.092),
        (0.751, -0.315, 0.187),
        (0.803, -0.323, 0.283),
        0.048,
    ),
    (
        (0.569, -0.079, 0.013),
        (0.753, -0.109, 0.071),
        (0.873, -0.137, 0.184),
        (0.967, -0.146, 0.343),
        0.057,
    ),
    (
        (0.586, 0.061, 0.013),
        (0.793, 0.064, 0.057),
        (0.971, 0.067, 0.161),
        (1.089, 0.067, 0.301),
        0.063,
    ),
    (
        (0.549, 0.186, 0.032),
        (0.773, 0.223, 0.063),
        (0.957, 0.259, 0.127),
        (1.122, 0.283, 0.207),
        0.061,
    ),
    (
        (0.241, 0.231, 0.061),
        (0.276, 0.343, 0.131),
        (0.413, 0.462, 0.213),
        (0.557, 0.469, 0.287),
        0.081,
    ),
]


class Hand:
    def __init__(self, studio, sign):
        self.s = studio
        self.sign = sign
        self.points = []
        self.faces = []
        # The lower hand offers its palm, the upper turns the wrist over.
        self.o = V((-1.156, -0.651, -0.061)) * sign
        self.x = V((1, 0.091, 0)).normalized() * sign
        self.y = V((-0.091, 1, -0.617)).normalized() * sign
        self.z = self.x.cross(self.y) * sign
        self.s.tag(0, 0, sign == 1)

    def place(self, p):
        return self.o + self.x * p[0] + self.y * p[1] + self.z * p[2]

    def push(self, point):
        self.points.append(self.place(point))
        return len(self.points) - 1

    def strip(self, lower, upper, skip=None):
        n = len(lower)
        for i in range(n):
            if i != skip:
                j = (i + 1) % n
                self.faces.append((lower[i], lower[j], upper[j], upper[i]))

    def palm(self):
        # Shared vertical seams in the two skins become the finger
        # webs. A fifth opening on the thumb side runs back to the wrist.
        section = [
            (-0.199, 0.189, 0.127),
            (-0.161, 0.187, 0.123),
            (0.041, 0.163, 0.113),
            (0.108, 0.194, 0.119),
            (0.179, 0.232, 0.126),
            (0.241, 0.247, 0.129),
            (0.319, 0.259, 0.121),
            (0.381, 0.267, 0.107),
            (0.429, 0.271, 0.099),
            (0.519, 0.269, 0.081),
            (0.575, 0.263, 0.057),
        ]
        rings = []
        for j, (x, width, depth) in enumerate(section):

            def surface(i, side):
                v = i / 8 - 1
                y = v * width
                # Staggered knuckles, an arched palm and raised thenar pad.
                tip = 0.586 - 0.059 * v * v + 0.021 * v
                u = x + max(0.0, (x - 0.319) / 0.256) * (tip - 0.575)
                pad = max(0.0, 1 - ((x - 0.247) / 0.207) ** 2) * max(0.0, v)
                z = depth * (1 - 0.739 * v**4) * side + 0.046 * v**2
                if side > 0:
                    z += 0.11 * pad - 0.036 * sin(x * 5.7) * (1 - v**2)
                if j >= 8 and side < 0:
                    z += 0.013 * cos(0.25 * tau * i)
                return self.push((u, y, z))

            row = [surface(i, 1) for i in range(17)]
            row += [surface(i, -1) for i in range(16, -1, -1)]
            if rings:
                self.strip(rings[-1], row, 16 if 4 <= j <= 7 else None)
            else:
                self.faces.append(row)
            rings.append(row)
        for digit in range(4):
            i = 4 * digit
            base = rings[-1][i : i + 5] + rings[-1][29 - i : 34 - i]
            self.finger(digit, base)
        thumb = [r[16] for r in rings[3:8]] + [r[17] for r in reversed(rings[3:8])]
        self.finger(4, thumb)
        obj = self.s.solid(
            "Palm" if self.sign > 0 else "Dorsum", self.points, self.faces, SILVER, True
        )
        smoothing = obj.modifiers.new("Sculpted joints", "SUBSURF")
        smoothing.levels = smoothing.render_levels = 1

    def finger(self, digit, ring):
        a, b, c, d, radius = FINGERS[digit]
        a, b, c, d = map(V, (a, b, c, d))
        if self.sign < 0 and digit < 3:
            d += V((-0.041, 0.024 * (digit - 2), 0.037))
            c.z += 0.027
        line = [
            (a.lerp(b, 0.23), 1.16),
            (a.lerp(b, 0.62), 0.91),
            (a.lerp(b, 0.91), 0.99),
            (b.lerp(c, 0.13), 0.981),
            (b.lerp(c, 0.57), 0.821),
            (b.lerp(c, 0.91), 0.854),
            (c.lerp(d, 0.12), 0.813),
            (c.lerp(d, 0.561), 0.777),
            (c.lerp(d, 0.811), 0.671),
            (d, 0.27),
        ]
        for i, (center, r) in enumerate(line):
            along = (line[min(i + 1, len(line) - 1)][0] - (line[i - 1][0] if i else a)).normalized()
            across = Z.cross(along).normalized()
            normal = along.cross(across)
            if digit == 4:
                across = -across
            row = []
            for k in range(10):
                angle = tau * (k + 0.5) / 10
                top = sin(angle)
                pad = top * (0.87 if top < 0 and i > 5 else 1.033)
                row.append(self.push(center + r * radius * (pad * normal - cos(angle) * across)))
            self.strip(ring, row)
            ring = row
        self.faces.append(ring)
        if not self.s.draft:
            self.ring_and_nail(a, b, c, d, radius, digit)
            self.s.tag(0, 0, self.sign == 1)

    def cuff(self):
        self.s.tag(1, 0, self.sign == 1)
        sections = [
            (-0.231, 0.219),
            (-0.186, 0.251),
            (-0.104, 0.243),
            (-0.041, 0.211),
            (0.011, 0.203),
            (0.057, 0.213),
            (0.083, 0.187),
        ]
        rows = [
            [
                self.place((x, r * cos(a), r * 0.81 * sin(a)))
                for a in (tau * i / 32 for i in range(32))
            ]
            for x, r in sections
        ]
        self.s.loft("Cuff", rows, ENAMEL, True)

    def jewelry(self):
        self.s.tag(1, 0, self.sign == 1)
        for x, width, radius in [
            (-0.211, 0.241, 0.021),
            (-0.166, 0.249, 0.012),
            (-0.051, 0.219, 0.017),
            (0.057, 0.208, 0.019),
        ]:
            loop = [
                self.place((x, width * cos(a), width * 0.81 * sin(a)))
                for a in (tau * i / 48 for i in range(48))
            ]
            self.s.wire("Chased cuff", loop, radius, GOLD, 7, True, self.x)
        for wave in (-1, 1):
            scroll = []
            for j in range(96):
                a = tau * j / 96
                x = -0.113 + wave * 0.043 * sin(12 * a)
                r = 0.241 - 0.331 * (x + 0.109)
                scroll.append(self.place((x, r * cos(a), r * 0.81 * sin(a))))
            self.s.wire("Lattice", scroll, 0.007, GOLD, 7, True, self.x)
        for j in range(24):
            a = tau * (j + 0.5) / 24
            self.s.tag(1, j % 12, self.sign == 1)
            radial = self.y * cos(a) + self.z * sin(a)
            node = self.place((-0.112, 0.241 * cos(a), 0.197 * sin(a)))
            self.s.gem("Sapphire", node, self.x, radial, (0.023, 0.031, 0.024), OPAL, 6)
            edge = self.place((-0.006, 0.207 * cos(a), 0.169 * sin(a)))
            self.s.gem("Pearl", edge, self.x, radial, (0.017, 0.027, 0.017), SILVER, 6)
            if j % 2:
                self.s.tag(1, j // 2, self.sign == 1)
                end = self.place((-0.237, 0.181 * cos(a), 0.147 * sin(a)))
                self.s.gem("Petal", end, radial, self.x, (0.037, 0.101, 0.033), GOLD)
        self.s.tag(1, 0, self.sign == 1)
        self.s.gem(
            "Terminal", self.place((-0.23, 0, 0)), self.x, self.z, (0.113, 0.061, 0.154), ENAMEL, 12
        )

    def seal(self):
        # Each hand carries a raised setting. It sits on the visible side
        # of the palm or metacarpals, away from the flexing finger roots.
        self.s.tag(4, 0, self.sign == 1)
        center = self.place((0.267, -0.041, 0.073 * self.sign))
        u, v, n = self.x, self.y, self.z * self.sign
        self.s.gem("Bezel", center, u, v, (0.111, 0.157, 0.047), GOLD, 12)
        self.s.gem("Seal", center + 0.039 * n, u, v, (0.074, 0.119, 0.041), ENAMEL, 12)
        self.s.gem("Heart", center + 0.067 * n, u, v, (0.034, 0.071, 0.031), OPAL)
        for j in range(8):
            a = tau * j / 8
            r = 0.109 + 0.021 * cos(2 * a)
            base = center + (u * cos(a) + v * sin(a)) * r
            self.s.gem("Star point", base, n, u, (0.021, 0.047, 0.018), GOLD)

    def ring_and_nail(self, a, b, c, d, radius, digit):
        self.s.tag(3, digit, self.sign == 1)
        tip = (self.place(d) - self.place(c)).normalized()
        along = self.z.cross(tip).normalized()
        normal = tip.cross(along)
        base = self.place(c.lerp(d, 0.521)) - 0.53 * radius * normal
        length = (d - c).length * 0.411
        sections = []
        for s, size in [
            (-1, 0),
            (-0.813, 0.71),
            (-0.493, 1.0),
            (0.571, 0.911),
            (0.917, 0.619),
            (1, 0),
        ]:
            point = base + s * length * tip + 0.19 * s * s * radius * normal
            row = [
                point + radius * size * (0.579 * cos(t) * along + 0.217 * sin(t) * normal)
                for t in (tau * j / 12 for j in range(12))
            ]
            sections.append(row if size else [point])
        self.s.loft("Nail", sections, GOLD, True)
        if digit == 4:
            return
        axis = (self.place(b) - self.place(a)).normalized()
        u = self.z.cross(axis).normalized()
        v = axis.cross(u)
        p = self.place(a.lerp(b, 0.683))
        row = [
            p + radius * 0.916 * (cos(t) * u + sin(t) * v)
            for t in (tau * j / 24 for j in range(24))
        ]
        self.s.wire("Fillet", row, 0.007, GOLD, 6, True, axis)
        if digit == 1:
            self.s.gem(
                "Ring stone", p + v * self.sign * radius, axis, u, (0.047, 0.051, 0.037), ENAMEL
            )
            self.s.gem(
                "Garnet", p + v * self.sign * (radius + 0.023), axis, u, (0.024, 0.031, 0.026), OPAL
            )


def create(s):
    for sign in (1, -1):
        hand = Hand(s, sign)
        hand.palm()
        hand.cuff()
        if not s.draft:
            hand.jewelry()
            hand.seal()
    s.tag(2)
    s.gem("Seed", V((0, 0, 0)), Y, X, (0.131, 0.162, 0.126), CRYSTAL, 8)
    if not s.draft:
        for side in (-1, 1):
            s.gem("Pole", side * 0.13 * Y, Y, X, (0.047, 0.047, 0.047), GOLD, 8)
        s.ring("Equator", 0.124, 0.0, 0.007, GOLD, 40)
