"""Funambule. Cylinder movement, singing comb and a wire-walking automaton."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z, block, smooth

AXES = X, Y, Z
DRUM = -0.613 * Y + 0.021 * Z
RADIUS = 0.311
GRIP = 0.227 * X + 0.804 * Y
HIP = 0.667


def oval(s, title, profile, finish, count=14, steps=2):
    """A stack of ellipses. Height, center X, fore-aft radius and width."""
    rows = []
    for y, x, radius, width in smooth(profile, steps):
        c = y * Y + x * X
        if radius > 0:
            rows.append(
                [
                    c + cos(tau * i / count) * radius * X + sin(tau * i / count) * width * Z
                    for i in range(count)
                ]
            )
        else:
            rows.append([c])
    s.loft(title, rows, finish, True)


def brass(s, title, center, axis, spoke, finish, sections, count=18):
    rows = []
    for x, radius in sections:
        c = center + x * axis
        rows.append(
            [
                c + radius * (cos(tau * i / count) * spoke + sin(tau * i / count) * axis.cross(spoke))
                for i in range(count)
            ]
        )
    s.loft(title, rows, finish, True)


def movement(s):
    s.tag(0)
    block(s, "Plinth", -1.013 * Y, AXES, (1.639, 0.091, 0.763), LAPIS, 0.037)
    block(s, "Leaf", -0.951 * Y, AXES, (1.641, 0.009, 0.761), GOLD, 0.006)
    block(s, "Comb block", -0.817 * Y + 0.677 * Z, AXES, (1.356, 0.113, 0.077), ENAMEL, 0.014)
    s.tag(1)
    brass(s, "Roll", DRUM, X, Y, GOLD, [(-1.256, RADIUS), (1.256, RADIUS)], 84)
    brass(s, "Axis", DRUM, X, Y, INK, [(-1.584, 0.103), (1.584, 0.103)], 20)
    for sign in (1, -1):
        s.tag(1)
        c = DRUM + 1.322 * sign * X
        brass(
            s, "Flange", c, sign * X, Y, GOLD,
            [(-0.076, 0.317), (-0.059, 0.346), (-0.027, 0.346), (-0.021, 0.289),
             (0.021, 0.227), (0.077, 0.219)], 49,
        )
        brass(s, "Collar", c, sign * X, Y, ENAMEL, [(-0.029, 0.307), (-0.013, 0.307)], 49)
        for i in range(32):
            a = tau * i / 32
            y = Y * cos(a) + Z * sin(a)
            x = X.cross(y)
            block(s, "Ratchet", c + y * 0.255 + X * 0.033 * sign, (x, y, X), (0.013, 0.031, 0.019), GOLD)
        s.tag(0)
        base = sign * 1.469 * X + 0.021 * Z
        block(s, "End", base - 0.709 * Y, AXES, (0.061, 0.237, 0.307), LAPIS, 0.031)
        block(s, "Boss", base - 0.719 * Y, AXES, (0.031, 0.221, 0.311), GOLD, 0.013)
        profile = [
            (-0.513, 0.137), (-0.361, 0.107), (-0.311, 0.067),
            (-0.291, 0.053), (-0.043, 0.047), (-0.033, 0.081),
            (0.039, 0.081), (0.057, 0.063), (0.147, 0.031),
        ]
        brass(s, "Tower", base, Y, X, GOLD, profile)
        brass(s, "Post", base, Y, X, ENAMEL, [(-0.241, 0.061), (-0.101, 0.057)])
        s.gem("Spike", base + 0.137 * Y, Y, X, (0.067, 0.137, 0.067), NACRE)
    for i in range(32):
        lane = (i - 15.5) * 0.077
        s.tag(2, i)
        tip = lane * X - 0.621 * Y + 0.344 * Z
        stem = -0.237 * Y + 0.971 * Z
        block(s, "Tongue", tip + 0.19 * stem, (X, stem.cross(X), stem), (0.029, 0.011, 0.191), SILVER)
        block(s, "Tooth", tip, AXES, (0.029, 0.017, 0.023), GOLD)
        s.gem("Rivet", tip + 0.351 * stem + 0.013 * Y, Y, X, (0.019, 0.017, 0.019), GOLD, 6)


def mask(s):
    s.tag(11)
    oval(
        s, "Mask",
        [
            (1.095, 0.054, 0, 0),
            (1.117, 0.039, 0.049, 0.041),
            (1.163, 0.011, 0.083, 0.073),
            (1.219, 0.005, 0.087, 0.077),
            (1.263, 0.001, 0.07, 0.06),
            (1.284, 0, 0, 0),
        ],
        SILVER, 21, 3,
    )
    s.gem("Bridge", X * 0.095 + Y * 1.162, Y, X, (0.019, 0.039, 0.017), GOLD)
    for sign in (1, -1):
        side = sign * Z
        path = [X * 0.096 + Y * 1.183, X * 0.087 + Y * 1.19 + side * 0.037, X * 0.047 + Y * 1.212 + side * 0.071]
        s.wire("Brow", list(smooth(path, 3)), [0, 0.007, 0.009, 0.01, 0.007, 0.004, 0], INK, 7, axis=Y)
        s.gem("Temple", Y * 1.187 + side * 0.077, side, X, (0.034, 0.017, 0.034), GOLD)
    s.gem("Cap", -0.034 * X + 1.233 * Y, Y, X, (0.111, 0.087, 0.091), INK, 17)
    for i in range(7):
        a = 0.151 - 1.337 * i / 6
        axis = Y * cos(a) + X * sin(a)
        p = -0.031 * X + 1.239 * Y
        ray = p + axis * (0.16 + 0.029 * (i % 2))
        s.gem("Coronet", ray, axis, Z, (0.011, 0.107, 0.016), GOLD, 5)
        s.gem("Jet", ray, axis, Z, (0.013, 0.059, 0.019), OPAL, 5)


def torso(s):
    s.tag(10)
    oval(
        s, "Cuirass",
        [
            (0.591, 0, 0, 0),
            (0.661, 0, 0.077, 0.093),
            (0.763, 0, 0.053, 0.067),
            (0.891, 0, 0.073, 0.103),
            (0.961, 0.019, 0.083, 0.113),
            (1.013, 0, 0.067, 0.127),
            (1.057, 0, 0.043, 0.043),
            (1.14, 0, 0.041, 0.041),
        ],
        LAPIS, 20, 3,
    )
    s.gem("Heart", 0.099 * X + 0.947 * Y, Y, Z, (0.027, 0.053, 0.017), OPAL)
    for i in range(12):
        a = tau * i / 12
        d = X * cos(a) + Z * sin(a)
        q = X * cos(a) + Z * sin(a) * 1.23
        line = [q * 0.061 + Y * 0.766, q * 0.071 + Y * 0.843, q * 0.091 + Y * 0.96 + 0.014 * X]
        s.wire("Flute", list(smooth(line, 3)), 0.0047, GOLD, 5)
        axis = (0.31 * d - Y).normalized()
        s.gem("Peplum", Y * 0.683 + d * 0.091, axis, d.cross(Y), (0.031, 0.107, 0.017), NACRE)
    s.belt("Girdle", 0.077, 0.761, 0.009, GOLD, 32, 6)
    s.belt("Ruff", 0.061, 1.063, 0.011, GOLD, 32, 6)
    mask(s)


def limbs(s, sign):
    side = int(sign > 0)
    axis = sign * Z
    s.tag(12, side)
    shoulder = Y * 1.007 + axis * 0.133
    elbow = X * 0.027 + Y * 0.813 + axis * 0.171
    hand = GRIP + axis * 0.141
    for p, r in [(shoulder, 0.044), (elbow, 0.029), (hand, 0.031)]:
        s.gem("Swivel", p, axis, X, (r,) * 3, GOLD, 10)
    for a, b in [(shoulder, elbow), (elbow, hand)]:
        path = [a.lerp(b, t) for t in (0.04, 0.243, 0.71, 0.93)]
        s.wire("Arm", path, [0.029, 0.034, 0.021, 0.017], SILVER, 10)
    for i, y in enumerate([HIP, HIP - 0.318]):
        s.tag(13 + i, side)
        joint = y * Y + 0.047 * axis
        s.gem("Trunnion", joint, axis, X, (0.037,) * 3, GOLD, 12)
        path = [joint - Y * t for t in (0.019, 0.061, 0.117, 0.181, 0.261, 0.301)]
        radii = [0.037, 0.044, 0.051, 0.047, 0.027, 0.026] if i == 0 else [
            0.031, 0.039, 0.041, 0.031, 0.021, 0.023
        ]
        s.wire("Shin" if i else "Thigh", path, radii, SILVER if i else ENAMEL, 12)
        s.wire("Gilt", [p + axis * r for p, r in zip(path, radii)], 0.0047, GOLD, 5)
    s.tag(15, side)
    ankle = (HIP - 0.636) * Y + 0.047 * axis
    s.gem("Cog", ankle, axis, X, (0.027,) * 3, GOLD, 8)
    path = [ankle + x * X - y * Y for x, y in ((-0.041, 0.031), (-0.02, 0.027), (0.027, 0.029), (0.079, 0.039), (0.12, 0.041))]
    s.wire("Shoe", path, [0.003, 0.03, 0.027, 0.017, 0], NACRE, 10)
    block(s, "Sole", ankle + 0.027 * X - 0.059 * Y, AXES, (0.067, 0.004, 0.019), GOLD)
    end = GRIP + axis * 1.281 - Y * 0.121
    s.tag(12, side)
    s.gem("Counterweight", end, Z, X, (0.049, 0.077, 0.049), GOLD)
    s.gem("Lens", end, Y, X, (0.039, 0.067, 0.039), OPAL)


def create(s):
    movement(s)
    torso(s)
    limbs(s, -1)
    limbs(s, 1)
    s.tag(12)
    s.wire("Balance", [GRIP + i * 0.04 * Z - 0.121 * (i / 32) ** 2 * Y for i in range(-32, 33)], 0.0083, GOLD, 8, axis=Y)
