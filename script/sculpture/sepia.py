"""A cuttlefish with paired travelling fin skirts and eight mobile arms."""

from math import cos, sin, sqrt, tau

from mathutils import Vector

from studio import CRYSTAL, ENAMEL, GOLD, NACRE, OPAL, SILVER, X, Y, Z, smooth

# X, centre height, half height and half breadth. Both fins follow the
# same cross sections as the mantle all the way to its posterior end.
PROFILE = [
    (-1.107, 0.003, 0., 0.),
    (-1.079, 0.012, 0.041, 0.079),
    (-0.971, 0.037, 0.119, 0.171),
    (-0.753, 0.061, 0.213, 0.287),
    (-0.471, 0.071, 0.269, 0.369),
    (-0.151, 0.053, 0.281, 0.371),
    (0.091, 0.017, 0.247, 0.331),
    (0.173, 0.011, 0.217, 0.297),
    (0.217, 0.009, 0.223, 0.301),
    (0.229, 0.007, 0.191, 0.247),
]


def mantle(s, profile):
    s.tag(0)
    steps = 20 if s.draft else 36
    rows = []
    for x, y, h, d in profile:
        centre = X * x + Y * y
        ring = []
        for i in range(steps):
            a = tau * i / steps
            ring.append(centre + Y * (h * cos(a)) + Z * (d * sin(a)))
        rows.append(ring if h else [centre])
    s.loft("Mantle", rows, NACRE, True)


def skirt(s, profile, sign):
    # The point attribute goes across the width. A zero displacement
    # at the inner edge means the moving fin stays attached at all times.
    s.tag(1, int(sign > 0))
    rows, edge = [], []
    section = [(0, -1), (0.43, -1), (0.83, -1), (1, 0), (0.83, 1), (0.43, 1), (0, 1)]
    for x, y, _, d in profile:
        if x < -1.092 or x > 0.171:
            continue
        u = (x + 1.11) / 1.34
        width = 0.047 + 0.153 * sqrt(max(0, sin(0.5 * tau * u)))
        center = X * x + Y * (y - 0.039 * u) + Z * (sign * (d - 0.019))
        point = center + Z * sign * width
        row = [center.lerp(point, v) + Y * (0.009 * side) for v, side in section]
        rows.append(row)
        edge.append(point)
    fin = s.loft("Fin skirt", rows, CRYSTAL, True)
    across = fin.data.attributes.new("path_u", "FLOAT", "POINT")
    for i, v in enumerate(across.data):
        v.value = section[i % len(section)][0]
    s.tag(1, int(sign > 0), 255)
    s.wire("Luminous margin", edge, 0.0057, OPAL, 6, axis=Y)


def oval(s, name, origin, size, finish):
    rows = []
    count = 10 if s.draft else 18
    steps = 16 if s.draft else 28
    for k in range(count + 1):
        a = tau * 0.5 * k / count
        c = origin + Y * (size[1] * cos(a))
        row = []
        for i in range(steps):
            angle = tau * i / steps
            r = X * (size[0] * cos(angle)) + Z * (size[2] * sin(angle))
            row.append(c + sin(a) * r)
        rows.append(row if 0 < k < count else [c])
    s.loft(name, rows, finish, True)


def eye(s, sign):
    s.tag(2)
    out = sign * Z
    c = Vector((0.387, 0.083, 0.231 * sign))
    oval(s, "Orbit", c, (0.173, 0.139, 0.107), NACRE)
    iris = c + 0.069 * out
    oval(s, "Iris", iris, (0.127, 0.091, 0.061), GOLD)
    brow = [c + 0.053 * out + X * (0.159 * cos(a)) + Y * (0.117 * sin(a))
            for a in (tau * (i / 51 - 0.057) for i in range(33))]
    s.wire("Brow", brow, 0.013, ENAMEL, 8)
    # The pupil and radial muscles are shaded on the corneal dome.
    oval(s, "Catchlight", iris + 0.058 * out + 0.031 * Y + 0.041 * X,
         (0.011, 0.0091, 0.007), SILVER)

# Dorsal pair first. Two longer feeding tentacles are retracted between
# the arms, as in a quiet swim. Each pair separates in depth.
ARMS = [
    [(0.47, 0.087, 0.057), (0.61, 0.119, 0.061), (0.73, 0.23, 0.11),
     (0.881, 0.257, 0.137), (0.957, 0.183, 0.119), (0.911, 0.127, 0.107), (0.861, 0.151, 0.111)],
    [(0.51, 0.039, 0.131), (0.73, 0.063, 0.19), (0.909, 0.031, 0.231),
     (1.081, 0.091, 0.191), (1.119, 0.179, 0.149), (1.083, 0.207, 0.131)],
    [(0.51, -0.021, 0.163), (0.719, -0.033, 0.207), (0.919, -0.103, 0.251),
     (1.073, -0.093, 0.291), (1.159, -0.017, 0.319), (1.137, 0.031, 0.327)],
    [(0.457, -0.099, 0.071), (0.639, -0.171, 0.081), (0.759, -0.237, 0.109),
     (0.853, -0.323, 0.211), (0.939, -0.309, 0.249), (0.953, -0.241, 0.257),
     (0.917, -0.223, 0.251)],
]


def arm(s, index, sign):
    s.tag(3, 2 * index + int(sign > 0))
    curve = list(smooth(ARMS[index], 4 if s.draft else 8))
    points, radii = [], []
    for i, (x, y, z) in enumerate(curve):
        u = i / (len(curve) - 1)
        points.append(Vector((x, y, sign * z)))
        radii.append(0.004 + 0.079 * (1 - u) ** 1.23)
    sides = 10 if s.draft else 14
    obj = s.wire("Arm", points, radii, ENAMEL, sides)
    u = obj.data.attributes.new("path_u", "FLOAT", "POINT")
    for j, value in enumerate(u.data):
        value.value = (j // sides) / (len(points) - 1)


def create(s):
    profile = list(smooth(PROFILE, 5 if s.draft else 11))
    mantle(s, profile)
    oval(s, "Head", Vector((0.331, 0., 0.)), (0.303, 0.217, 0.253), NACRE)
    for sign in (-1, 1):
        skirt(s, profile, sign)
        eye(s, sign)
        for i in range(len(ARMS)):
            arm(s, i, sign)
