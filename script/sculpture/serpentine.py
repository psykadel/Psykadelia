"""Serpentine. A masked flame dancer, baton in each hand, over a taper."""

from math import cos, pi, sin, tau

from studio import EMBER, GOLD, INK, OPAL, SILVER, X, Y, Z, smooth

SHOULDER = 0.327
PIVOT = 0.137
ELBOW = 0.348
WRIST = 0.547
TIP = 0.997


def profile(s, name, knots, finish, count=20, steps=2):
    """Horizontal sections of a turned form. Y, width, depth, forward shift."""
    rings = []
    for y, radius, depth, offset in smooth(knots, steps):
        center = y * Y + offset * Z
        if radius > 0 and depth > 0:
            rings.append(
                [
                    center + radius * cos(i * tau / count) * X + depth * sin(i * tau / count) * Z
                    for i in range(count)
                ]
            )
        else:
            rings.append([center])
    s.loft(name, rings, finish, True)


def head(s):
    # An enamel theatre mask with a scalloped border and carved eyelids.
    s.tag(1)
    profile(s, "Mask", [
        (0.401, 0, 0, 0.049),
        (0.416, 0.033, 0.047, 0.033),
        (0.451, 0.066, 0.069, 0.016),
        (0.493, 0.073, 0.089, 0.003),
        (0.533, 0.067, 0.083, 0),
        (0.57, 0.051, 0.063, 0),
        (0.591, 0, 0, 0),
    ], SILVER)
    s.gem("Nose", 0.469 * Y + 0.089 * Z, Y, X, (0.013, 0.037, 0.014), SILVER, 6)
    s.gem("Chignon", 0.543 * Y - 0.079 * Z, Y, X, (0.057, 0.061, 0.063), INK, 12)
    for side in (-1, 1):
        d = side * X
        for title, h, size, mat in (("Eyelid", 0, 0.0067, INK), ("Paint", 0.01, 0.0031, GOLD)):
            path = [
                0.009 * d + (0.479 + h) * Y + 0.092 * Z,
                0.037 * d + (0.477 + h) * Y + 0.083 * Z,
                0.069 * d + (0.491 + h) * Y + 0.043 * Z,
            ]
            s.wire(title, list(smooth(path, 2)), [0, size, size, size * 0.79, 0], mat, 6, axis=Y)
        s.gem("Ear", 0.074 * d + 0.471 * Y, Y, Z, (0.021, 0.033, 0.014), GOLD)
        s.gem("Drop", 0.079 * d + 0.417 * Y, Y, Z, (0.009, 0.039, 0.011), OPAL)
    s.gem("Seal", Y * 0.529 + 0.087 * Z, Y, X, (0.014, 0.027, 0.01), EMBER)
    for j in range(-5, 6):
        a = j * 0.171
        stem = X * sin(a) + Y * cos(a)
        leaf = X * cos(a) - Y * sin(a)
        base = Y * 0.461 + stem * 0.087 + Z * (0.071 - 0.067 * a**2)
        length = 0.161 - 0.013 * abs(j) - 0.024 * (j % 2)
        tip = base + stem * length - Z * (0.037 + length * 0.31)
        arc = [base, base + stem * length * 0.53 - 0.019 * Z, tip]
        s.wire("Flame", list(smooth(arc, 2)), [0.013, 0.011, 0.009, 0.006, 0], GOLD, 6, axis=leaf)
        s.gem("Spark", tip, stem, leaf, (0.007, 0.021, 0.009), OPAL, 5)


def arm(s, side):
    # The batons start inside the gold cuffs. Shoulder and elbow
    # pivots match the centres of the two overlapping sleeves.
    arm_id = int(side > 0)
    d = X * side

    def at(x):
        return d * x + Y * SHOULDER

    s.tag(2, arm_id)
    s.gem("Shoulder", at(PIVOT), d, Y, (0.043, 0.049, 0.043), GOLD)
    s.wire("Sleeve", [at(x) for x in (PIVOT, 0.209, 0.257, ELBOW)],
           [0.041, 0.039, 0.033, 0.023], INK, 11)
    s.wire("Bangle", [at(0.219), at(0.237)], 0.04, GOLD, 12)
    s.tag(3, arm_id)
    s.gem("Elbow", at(ELBOW), d, Y, (0.025, 0.027, 0.025), GOLD)
    s.wire("Glove", [at(x) for x in (ELBOW, 0.393, 0.429, WRIST)],
           [0.023, 0.031, 0.027, 0.016], SILVER, 10)
    for i in range(3):
        x = WRIST - 0.017 * i
        s.wire("Bracelet", [at(x - 0.009), at(x)], 0.021 + i * 0.002, GOLD)
    s.tag(4, arm_id)
    s.gem("Hand", at(WRIST + 0.027), d, Y, (0.019, 0.049, 0.023), SILVER)
    for i in range(4):
        c = at(WRIST + 0.047 + 0.009 * (i - 1.5)) + 0.011 * Z
        s.gem("Grip", c, Y, d, (0.0047, 0.017, 0.009), GOLD, 6)
    s.wire("Wand", [at(WRIST + 0.037), at(TIP)], [0.0071, 0.0039], GOLD, 6)
    s.gem("Ferrule", at(TIP), d, Y, (0.011, 0.031, 0.011), EMBER)


def gown(s):
    s.tag(0)
    profile(s, "Bodice", [
        (-0.081, 0.131, 0.1, 0),
        (0.031, 0.113, 0.093, 0),
        (0.127, 0.079, 0.071, 0),
        (0.257, 0.131, 0.091, 0.013),
        (SHOULDER, 0.143, 0.074, 0),
        (0.367, 0.051, 0.041, 0),
        (0.386, 0.037, 0.041, 0),
        (0.439, 0.041, 0.043, 0),
    ], INK, 27)
    for i in range(13):
        a = (i - 6) * 0.231
        direction = X * sin(a) + Z * cos(a)
        across = X * cos(a) - Z * sin(a)
        p = direction * 0.097 + Y * 0.264
        s.gem("Flute", p, Y, across, (0.013, 0.107 - abs(a) * 0.021, 0.017), GOLD, 6)
    s.belt("Collar", 0.051, 0.369, 0.011, GOLD, 24)
    s.belt("Sash", 0.091, 0.129, 0.019, GOLD, 31)
    s.gem("Jewel", 0.109 * Z + 0.249 * Y, Y, X, (0.029, 0.053, 0.021), OPAL)
    s.tag(5)
    pleats = []
    for j in range(27):
        t = j / 26
        radius = 0.111 + 0.147 * sin(pi * t) - 0.096 * t
        path = []
        for i in range(96):
            a = i * tau / 96
            r = radius * (1 + 0.173 * cos(16 * a))
            angle = a + t * 0.71
            path.append((0.081 - 0.811 * t) * Y + r * (cos(angle) * X + sin(angle) * Z))
        pleats.append(path)
    s.loft("Train", pleats, OPAL, True)


def create(s):
    s.tag(6)
    profile(s, "Taper", [
        (-1.611, 0.093, 0.093, 0),
        (-0.839, 0.093, 0.093, 0),
        (-0.807, 0.089, 0.089, 0),
        (-0.803, 0.077, 0.077, 0),
        (-0.821, 0.053, 0.053, 0),
        (-0.831, 0, 0, 0),
    ], SILVER, 31, 1)
    s.wire("Wick", [-0.831 * Y, -0.749 * Y, 0.019 * X - 0.729 * Y], 0.0073, INK)
    s.belt("Collar", 0.097, -0.933, 0.009, GOLD)
    gown(s)
    head(s)
    arm(s, 1)
    arm(s, -1)
