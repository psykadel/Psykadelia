"""Raised Indian cobra. The neck, head and tongue have separate joints."""

from math import cos, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, NACRE, X, Y, Z, smooth


def coils(s):
    s.tag(0)
    # A low loose loop leads to an elevated inner turn. The neck
    # climbs from behind the inner turn, leaving room for its sway.
    knots = [
        (-1.13, -0.697, 0.19),
        (-0.97, -0.771, 0.39),
        (-0.93, -0.757, 0.21),
        (-1.03, -0.749, -0.21),
        (-0.81, -0.733, -0.47),
        (-0.33, -0.717, -0.53),
        (0.41, -0.731, -0.61),
        (0.891, -0.729, -0.31),
        (0.917, -0.709, 0.013),
        (0.59, -0.697, 0.391),
        (-0.077, -0.731, 0.671),
        (-0.673, -0.713, 0.441),
        (-0.757, -0.617, 0.073),
        (-0.517, -0.517, -0.317),
        (0.017, -0.509, -0.457),
        (0.591, -0.491, -0.351),
        (0.67, -0.497, 0.017),
        (0.351, -0.531, 0.303),
        (-0.149, -0.513, 0.391),
        (-0.473, -0.483, 0.19),
        (-0.427, -0.471, -0.077),
        (-0.19, -0.481, -0.173),
        (0., -0.491, -0.187),
    ]
    spine = list(smooth(knots, 4 if s.draft else 9))
    n = len(spine)
    girth = [0.009 + 0.099 * min(1, 4.1 * i / (n - 1)) for i in range(n)]
    coil = s.wire("Coils", spine, girth, ENAMEL, 12 if s.draft else 24, axis=Y)
    phase = coil.data.attributes.new("path_u", "FLOAT", "POINT")
    sides = len(coil.data.vertices) // n
    for i, key in enumerate(phase.data):
        key.value = (i // sides) / (n - 1)


# Height, depth of the spine, rib span, thickness. The paired ribs
# sweep forward at their tips. The central column stays round.
NECK = [
    (-0.577, -0.187, 0.101, 0.107),
    (-0.453, -0.191, 0.117, 0.109),
    (-0.273, -0.139, 0.129, 0.117),
    (-0.139, -0.083, 0.177, 0.119),
    (0.043, -0.057, 0.289, 0.113),
    (0.213, -0.031, 0.393, 0.119),
    (0.371, 0.003, 0.441, 0.127),
    (0.497, 0.041, 0.407, 0.131),
    (0.569, 0.079, 0.317, 0.117),
    (0.621, 0.113, 0.169, 0.111),
    (0.639, 0.153, 0.119, 0.101),
]


def hood(s):
    s.tag(1)
    rows = []
    for y, z, w, h in smooth(NECK, 2 if s.draft else 5):
        row = []
        n = 32 if s.draft else 64
        for i in range(n):
            angle = tau * i / n
            u = sin(angle)
            x = w * u
            mantle = min(1, max(0, (w - 0.131) * 4.3))
            curl = mantle * (0.089 * u * u)
            thickness = 1 - 0.63 * mantle * min(1, (x / 0.183) ** 2)
            depth = z + curl + h * cos(angle) * thickness
            spine = 0.13 * sin(4.73 * (y + 0.5)) * max(0., min(1., (0.41 - y) * 1.43))
            row.append(X * (x + spine) + Y * y + Z * depth)
        rows.append(row)
    s.loft("Rib mantle", rows, ENAMEL, True)


def skull(s):
    # Snout sections perpendicular to the gaze. Lower jaw and crown
    # meet along the same labial seam.
    s.tag(2)
    profile = [
        (0.031, 0.081, 0.577, 0.063),
        (0.123, 0.141, 0.593, 0.109),
        (0.203, 0.163, 0.579, 0.111),
        (0.301, 0.147, 0.563, 0.089),
        (0.397, 0.093, 0.551, 0.061),
        (0.439, 0.051, 0.549, 0.037),
        (0.45, 0.013, 0.547, 0.013),
    ]
    n = 20 if s.draft else 36
    for jaw, name, material in [(False, "Head", ENAMEL), (True, "Chin", INK)]:
        rows = []
        for z, w, y, h in smooth(profile, 2 if s.draft else 4):
            row = []
            for i in range(n):
                angle = tau * i / n
                x = cos(angle)
                u = sin(angle)
                seam = y - 0.31 * h
                if jaw:
                    rise = seam + h * min(0.71 * u, 0.053 * u)
                else:
                    rise = seam + h * max(1.31 * u, 0.053 * u)
                row.append(X * (w * x * (0.93 if jaw else 1)) + Y * rise + Z * z)
            rows.append(row)
        s.loft(name, rows, material, True)
    for side in (-1, 1):
        flank = side * X
        eye = flank * 0.133 + 0.599 * Y + 0.289 * Z
        axis = (flank + 0.239 * Y + 0.489 * Z).normalized()
        tangent = Y.cross(axis).normalized()
        s.gem("Orbit", eye, axis, tangent, (0.043, 0.017, 0.037), INK, 16)
        s.gem("Iris", eye + 0.011 * axis, axis, tangent, (0.027, 0.017, 0.025), EMBER, 16)
        s.gem("Pupil", eye + 0.021 * axis, axis, tangent, (0.019, 0.011, 0.019), INK, 16)
        s.gem("Naris", flank * 0.089 + Y * 0.569 + Z * 0.393, axis, tangent, (0.011, 0.006, 0.007), INK)
        s.wire(
            "Brow",
            [x * flank + y * Y + z * Z for x, y, z in [
                (0.143, 0.633, 0.197),
                (0.151, 0.641, 0.253),
                (0.131, 0.633, 0.301),
                (0.103, 0.601, 0.361),
            ]],
            [0.004, 0.013, 0.011, 0.003], GOLD, 8, axis=Y,
        )


def fork(s):
    s.tag(3)
    path = [Y * 0.541 + Z * 0.439, Y * 0.491 + Z * 0.523, Y * 0.397 + Z * 0.567]
    stem = list(smooth(path, 5))
    s.wire("Tongue", stem, 0.007, NACRE, 8, axis=X)
    for side in (-1, 1):
        pos = [path[-1], X * (0.017 * side) + Y * 0.357 + Z * 0.591, X * (0.047 * side) + Y * 0.293 + Z * 0.64]
        s.wire("Fork", list(smooth(pos, 4)), [0.006 - 0.00057 * i for i in range(9)], NACRE, 8, axis=X)


def create(s):
    coils(s)
    hood(s)
    skull(s)
    fork(s)
