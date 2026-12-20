"""Concentric, independently turning wheels set with cabochon eyes."""

from math import cos, sin, tau

from studio import EMBER, ENAMEL, GOLD, NACRE, OPAL, X, Y, Z, polar

# (wheel radius, eye half length, eye half height). Keep the spherical
# shells disjoint so that any two wheels may tilt past one another.
TIERS = [
    (0.0, 0.391, 0.211),
    (0.541, 0.117, 0.061),
    (0.777, 0.151, 0.073),
    (1.031, 0.189, 0.081),
]


def panel(s, tier):
    r, _, h = TIERS[tier]
    n = 72 if s.draft else 168
    # A turned channel of beryl, with two rounded gold beads on the rims.
    profile = [
        (-1.0, -0.019),
        (-1.0, 0.019),
        (-0.81, 0.047),
        (0.81, 0.047),
        (1.0, 0.019),
        (1.0, -0.019),
        (0.81, -0.047),
        (-0.81, -0.047),
    ]
    if s.draft:
        profile = profile[::2]
    rows = [[polar(i * tau / n) * (r + w * h) + z * Z for i in range(n)] for w, z in profile]
    s.tag(tier)
    s.loft("Beryl", rows, ENAMEL, True, True)
    if s.draft:
        return
    for side in (-1, 1):
        s.ring("Rim", r + side * h * 0.873, 0.039, 0.011, GOLD, 120, 6)
        s.ring("Lip", r + side * h * 0.873, -0.039, 0.008, GOLD, 96, 5)


def eye(s, tier, index):
    r, w, h = TIERS[tier]
    a = tau * index / 12
    u, v = (X, Y) if not tier else (Z.cross(polar(a)), polar(a))
    center = r * v + 0.053 * Z
    n = (10 if s.draft else 16) if tier else 42
    sides = (6 if s.draft else 10) if tier else 36
    s.tag(tier, index)
    rows = []
    for i in range(n + 1):
        d = 2 * i / n - 1
        p = center + u * w * d
        if i in (0, n):
            rows.append([p])
            continue
        rows.append(
            [
                p + h * (1 - d * d) * (cos(tau * j / sides) * v + 0.691 * sin(tau * j / sides) * Z)
                for j in range(sides)
            ]
        )
    s.loft("Lens", rows, OPAL, True)

    # A bezel follows the taper of the glass all the way to both tips.
    def outline(scale, z):
        return [
            center + w * scale * x * u + side * h * scale * (1 - x * x) * v + z * Z
            for side in (-1, 1)
            for j in range(n)
            for x in [side * (2 * j / n - 1)]
        ]

    profile = [(0.921, -0.011), (0.921, 0.003), (1.011, 0.014), (1.119, 0.004), (1.119, -0.013)]
    s.loft("Eyelid", [outline(scale, z) for scale, z in profile], GOLD, True, True)


def diadem(s):
    # Fluted rays emerge between the two long tips, from the bezel.
    for side in (-1, 1):
        for i in range(-7, 8):
            a = tau / 4 - i * 0.137
            d = polar(side * a)
            u = Z.cross(d)
            # Intersection with the parabolic almond outline.
            x, y = abs(d.x), abs(d.y)
            r = 2.0 / (y / 0.211 + ((y / 0.211) ** 2 + 4 * (x / 0.391) ** 2) ** 0.5)
            width = 0.017 if i % 2 else 0.023
            top = 0.421 - 0.013 * abs(i) - 0.033 * (i % 2)
            s.tag(0, i % 12)
            s.gem(
                "Flame",
                0.047 * Z + 0.5 * (top + r) * d,
                d,
                u,
                (width, 0.5 * (top - r), width),
                GOLD,
                6,
            )
            if not i % 2:
                s.gem(
                    "Bloodstone",
                    0.061 * Z + 0.5 * (top + r) * d,
                    d,
                    u,
                    (0.013, 0.031, 0.011),
                    NACRE,
                    6,
                )


def spikes(s, tier):
    r, _, h = TIERS[tier]
    for i in range(12):
        s.tag(tier, i)
        d = polar(tau * (i + 0.5) / 12)
        u = Z.cross(d)
        s.gem("Pivot", d * r + 0.051 * Z, d, u, (0.021, h * 0.91, 0.027), EMBER, 7)
        if tier != 3:
            continue
        for j in range(-3, 4):
            p = polar(tau * (i + j / 7) / 12)
            wing = Z.cross(p)
            length = 0.23 - 0.036 * abs(j) - 0.049 * (j % 2)
            root = p * (r + 0.059)
            s.gem("Thorn", root + 0.5 * length * p, p, wing, (0.027, 0.5 * length, 0.017), GOLD, 6)
            if j == 0:
                s.gem(
                    "Splinter",
                    root + 0.5 * length * p + 0.013 * Z,
                    p,
                    wing,
                    (0.011, 0.077, 0.009),
                    NACRE,
                    6,
                )


def create(s):
    eye(s, 0, 0)
    if not s.draft:
        diadem(s)
    for tier in (1, 2, 3):
        panel(s, tier)
        if not s.draft:
            spikes(s, tier)
        for i in range(12):
            eye(s, tier, i)
