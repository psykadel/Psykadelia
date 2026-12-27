"""Fixed-gear pursuit bike and rider. Metres relative to the bottom bracket."""

from math import acos, cos, sin, sqrt, tau

from mathutils import Vector

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, NACRE, OPAL, SILVER
from studio import X, Y, Z, polar, smooth


REAR = Vector((-0.4, 0.057, 0))
FRONT = Vector((0.58, 0.057, 0))
HIP = Vector((-0.167, 0.754, 0))
# Spin, crank, and the three links on each side share the same rest pose.
CRANK = 0.169
PEDAL = 0.109
OFFSET = Vector((-0.117, 0.093, 0))


def foil(s, name, a, b, profile, finish, normal=Z, sides=16):
    """Airfoil or limb sections (position, planar radius, depth, camber)."""
    u = (b - a).normalized()
    v = normal.cross(u).normalized()
    w = u.cross(v)
    rows = []
    for t, r, d, shift in profile:
        c = a.lerp(b, t) + shift * v
        rows.append([
            c + r * v * cos(tau * i / sides) + d * w * sin(tau * i / sides)
            for i in range(sides)
        ] if r > 0.00001 else [c])
    s.loft(name, rows, finish, True)


def blade(s, name, a, b, width, depth, finish, bend=0):
    foil(s, name, a, b, [
        (-0.02, 0, 0, 0),
        (0.01, 0.81 * width, 0.89 * depth, 0),
        (0.22, width, depth, 0.71 * bend),
        (0.59, 0.81 * width, 0.91 * depth, bend),
        (0.96, 0.69 * width, 0.87 * depth, 0),
        (1.01, 0, 0, 0),
    ], finish, sides=12)


def roller(s, name, c, profile, finish, steps=96, closed=False):
    rows = []
    for z, r in profile:
        p = c + z * Z
        rows.append([p + r * polar(tau * i / steps) for i in range(steps)] if r else [p])
    s.loft(name, rows, finish, True, closed)


def wheel(s, index, c):
    s.tag(1, index)
    s.wire("Slick", [c + 0.325 * polar(tau * i / 96) for i in range(96)],
           0.012, INK, 10, True)
    roller(s, "Deep rim", c, [
        (-0.013, 0.315), (-0.009, 0.324), (0.009, 0.324), (0.013, 0.315),
        (0.012, 0.303), (0.008, 0.28), (0, 0.271), (-0.008, 0.28), (-0.012, 0.303),
    ], ENAMEL, closed=True)
    for side in (-1, 1):
        s.wire("Pursuit stripe", [
            c + 0.013 * side * Z + 0.309 * polar(tau * i / 96) for i in range(96)
        ], 0.0021, OPAL, 6, True)
    roller(s, "Through axle", c, [
        (-0.054, 0), (-0.054, 0.012), (-0.047, 0.018), (0.047, 0.018),
        (0.054, 0.012), (0.054, 0),
    ], GOLD, 20)
    if index:
        for k in range(3):
            a = tau * k / 3 + 0.47
            blade(s, "Tri spoke", c - polar(a) * 0.01, c + polar(a) * 0.296,
                  0.047, 0.014, LAPIS, 0.027)
    else:
        roller(s, "Lenticular disc", c, [
            (-0.023, 0), (-0.019, 0.083), (-0.011, 0.217), (0, 0.293),
            (0.011, 0.217), (0.019, 0.083), (0.023, 0),
        ], LAPIS)


def drive(s):
    s.tag(2)
    roller(s, "Chainwheel", Z * 0.053, [
        (-0.009, 0), (-0.009, 0.091), (-0.003, 0.103),
        (0.003, 0.103), (0.009, 0.091), (0.009, 0),
    ], GOLD, 48)
    for side in (-1, 1):
        edge = Z * side * 0.071
        pedal = CRANK * side * X
        blade(s, "Crank", edge, edge + pedal, 0.021, 0.011, SILVER)
        roller(s, "Cleat", pedal + side * 0.093 * Z, [
            (-0.031, 0.011), (0.031, 0.011)
        ], GOLD, 12)
    s.tag(1)
    roller(s, "Fixed sprocket", REAR + Z * 0.053, [
        (-0.004, 0.103 / 3), (0.004, 0.103 / 3)
    ], GOLD, 24)
    # External tangents between the chainring and its smaller sprocket.
    s.tag(0)
    axis = -REAR.normalized()
    top = Z.cross(axis)
    spread = acos((0.103 / 3 - 0.103) / REAR.length)
    path = []
    for c, radius, a, b in [(Vector(), 0.103, -spread, spread),
                            (REAR, 0.103 / 3, spread, tau - spread)]:
        for i in range(27):
            angle = a + (b - a) * i / 26
            path.append(c + Z * 0.053 + radius * (cos(angle) * axis + sin(angle) * top))
    s.wire("Chain", path, 0.0047, SILVER, 6, True)


def frame(s):
    s.tag(0)
    seat = Vector((-0.131, 0.517, 0))
    head = Vector((0.417, 0.507, 0))
    crown = Vector((0.441, 0.417, 0))
    bar = Vector((0.512, 0.511, 0))
    blade(s, "Top tube", head, seat, 0.029, 0.021, EMBER, -0.011)
    blade(s, "Down tube", Vector(), crown, 0.047, 0.029, EMBER, 0.051)
    blade(s, "Head tube", head + 0.039 * Y, crown - 0.031 * Y, 0.039, 0.026, NACRE)
    blade(s, "Seat mast", Vector(), seat, 0.041, 0.021, NACRE, -0.023)
    blade(s, "Aero seatpost", seat - 0.051 * Y, HIP - 0.071 * Y, 0.029, 0.017, INK)
    blade(s, "Stem", head, bar, 0.023, 0.017, SILVER)
    roller(s, "Bottom bracket", Vector(), [(-0.039, 0.037), (0.039, 0.037)], ENAMEL, 20)
    foil(s, "Saddle", Vector((-0.281, 0.669, 0)), Vector((-0.027, 0.669, 0)), [
        (0, 0, 0, 0.009), (0.071, 0.011, 0.054, 0.007),
        (0.31, 0.017, 0.069, 0), (0.57, 0.019, 0.049, 0),
        (0.91, 0.013, 0.027, -0.004), (1, 0, 0, -0.006),
    ], INK)
    for side in (-1, 1):
        v = side * Z
        tail = REAR + v * 0.037
        blade(s, "Stay", tail, v * 0.029, 0.017, 0.009, SILVER)
        blade(s, "Seat stay", tail, seat - 0.034 * Y + v * 0.021, 0.013, 0.009, NACRE)
        blade(s, "Fork blade", crown + v * 0.023, FRONT + v * 0.041,
              0.031, 0.009, EMBER, -0.011)
        pad = Vector((0.423, 0.514, side * 0.121))
        grip = Vector((0.727, 0.631, side * 0.093))
        s.wire("Base bar", [bar, bar + v * 0.117, bar + v * 0.193,
                            bar + v * 0.199 + X * 0.081], 0.013, INK, axis=Y)
        blade(s, "Forearm support", pad - X * 0.037, pad + X * 0.069, 0.011, 0.041, GOLD)
        s.wire("Extension", [pad, bar + v * 0.117, grip - 0.063 * (X + Y),
                              grip, grip + Y * 0.033], 0.011, SILVER)


def leg(s, side):
    z = side * PEDAL
    number = int(side < 0)
    hip = HIP + Z * z
    pedal = X * side * CRANK + Z * z
    ankle = pedal + OFFSET
    delta = ankle - hip
    uu = delta.length_squared
    t = (0.434**2 - 0.433**2 + uu) / (2 * uu)
    knee = hip + t * delta + Z.cross(delta) * sqrt(0.434**2 / uu - t * t)
    s.tag(3, number)
    foil(s, "Quadriceps", hip, knee, smooth([
        (-0.21, 0, 0, -0.009), (-0.15, 0.064, 0.06, -0.009),
        (0.03, 0.093, 0.079, -0.009), (0.23, 0.091, 0.073, -0.003),
        (0.59, 0.078, 0.066, 0.003), (0.83, 0.061, 0.053, 0.009),
        (1, 0.051, 0.049, 0.007), (1.09, 0.033, 0.031, 0.011),
        (1.12, 0, 0, 0.011),
    ], 3), NACRE, sides=24)
    foil(s, "Hem", hip, knee, [(0.54, 0.081, 0.069, 0.003),
                               (0.61, 0.079, 0.067, 0.003)], GOLD)
    s.tag(4, number)
    foil(s, "Calf", knee, ankle, smooth([
        (-0.117, 0, 0, 0), (-0.081, 0.033, 0.033, 0),
        (0, 0.048, 0.047, 0), (0.17, 0.051, 0.047, -0.009),
        (0.33, 0.067, 0.051, -0.019), (0.49, 0.059, 0.043, -0.019),
        (0.71, 0.039, 0.031, -0.007), (0.91, 0.031, 0.028, 0),
        (1, 0.033, 0.03, 0), (1.07, 0, 0, 0),
    ], 3), LAPIS, sides=20)
    foil(s, "Cuff", knee, ankle, [(0.681, 0.043, 0.035, -0.009),
                                 (0.731, 0.039, 0.031, -0.006)], OPAL)
    s.tag(5, number)
    foil(s, "Overshoe", ankle, pedal + X * 0.079 + Y * 0.031, smooth([
        (-0.27, 0, 0, -0.023), (-0.19, 0.039, 0.031, -0.019),
        (0, 0.057, 0.037, -0.013), (0.21, 0.061, 0.043, -0.009),
        (0.57, 0.037, 0.049, -0.017), (0.83, 0.027, 0.047, 0),
        (0.93, 0.019, 0.036, 0.005), (1, 0, 0, 0.013),
    ], 3), SILVER, sides=16)


def pilot(s):
    s.tag(0)
    shoulder = Vector((0.343, 0.879, 0))
    foil(s, "Skinsuit", HIP, shoulder, smooth([
        (-0.227, 0, 0, 0.027), (-0.17, 0.073, 0.101, 0.019),
        (-0.091, 0.1, 0.143, 0.019), (0.091, 0.131, 0.157, 0.007),
        (0.27, 0.111, 0.134, 0.003), (0.41, 0.113, 0.131, 0),
        (0.63, 0.129, 0.167, -0.003), (0.79, 0.139, 0.191, -0.009),
        (0.93, 0.123, 0.19, -0.009), (1.03, 0.093, 0.164, 0.003),
        (1.11, 0.059, 0.091, 0.009), (1.16, 0, 0, 0.017),
    ], 4), EMBER, sides=28)
    blade(s, "Collar", shoulder, Vector((0.493, 0.913, 0)), 0.089, 0.069, INK)
    for sign in (-1, 1):
        joint = shoulder + 0.171 * sign * Z
        elbow = Vector((0.419, 0.579, 0.123 * sign))
        hand = Vector((0.723, 0.631, 0.093 * sign))
        foil(s, "Sleeve", joint, elbow, smooth([
            (-0.269, 0, 0, 0.003), (-0.191, 0.054, 0.047, 0.003),
            (-0.041, 0.079, 0.066, 0.003), (0.21, 0.07, 0.053, -0.003),
            (0.49, 0.063, 0.051, 0.003), (0.66, 0.061, 0.047, 0.003),
            (0.99, 0.047, 0.039, -0.006), (1.141, 0, 0, -0.013),
        ], 3), EMBER, sides=16)
        foil(s, "Forearm", elbow, hand, smooth([
            (-0.157, 0, 0, 0), (-0.093, 0.039, 0.031, 0),
            (0.11, 0.053, 0.047, 0.004), (0.27, 0.054, 0.047, 0.003),
            (0.63, 0.036, 0.031, 0), (0.87, 0.029, 0.026, 0),
            (1, 0, 0, 0.003),
        ], 3), NACRE)
        foil(s, "Mitts", hand - X * 0.069, hand + X * 0.047, smooth([
            (0, 0, 0, 0), (0.17, 0.031, 0.031, 0.003),
            (0.61, 0.047, 0.039, 0.006), (0.87, 0.041, 0.031, 0.003),
            (1, 0, 0, 0.017),
        ], 3), INK)
    tail = Vector((0.241, 1.003, 0))
    nose = Vector((0.669, 0.971, 0))
    foil(s, "Pursuit helmet", tail, nose, smooth([
        (0, 0, 0, 0), (0.17, 0.031, 0.043, 0.004),
        (0.39, 0.073, 0.083, 0.009), (0.59, 0.117, 0.113, 0),
        (0.739, 0.124, 0.119, 0), (0.91, 0.093, 0.079, -0.004),
        (1, 0, 0, -0.013),
    ], 4), SILVER, sides=32)
    foil(s, "Visor", Vector((0.467, 0.914, 0)), Vector((0.671, 0.919, 0)), smooth([
        (0, 0, 0, 0), (0.21, 0.077, 0.091, -0.021),
        (0.39, 0.093, 0.109, -0.023), (0.67, 0.079, 0.103, -0.013),
        (0.91, 0.049, 0.061, 0), (1, 0, 0, 0.011),
    ], 4), ENAMEL, sides=28)


def create(s):
    wheel(s, 0, REAR)
    wheel(s, 1, FRONT)
    drive(s)
    frame(s)
    pilot(s)
    for side in (-1, 1):
        leg(s, side)
