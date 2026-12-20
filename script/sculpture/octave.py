"""A pelagic octopus with eight swept arms in a single continuous current."""

from math import cos, pi, sin, tau

from mathutils import Vector as V
from studio import ENAMEL, GOLD, INK, NACRE, OPAL, X, Y, Z

# Each curve leaves the web at a different depth. Reach, reversal and coil
# are individually drawn, including the foreshortened pair at the front.
PATHS = (
    (
        (-0.19, 0.117, -0.087),
        (-0.39, 0.123, -0.17),
        (-0.58, 0.313, -0.217),
        (-0.57, 0.553, -0.23),
        (-0.71, 0.747, -0.167),
        (-0.961, 0.778, -0.031),
        (-1.107, 0.627, 0.13),
        (-1.039, 0.439, 0.189),
        (-0.861, 0.413, 0.169),
        (-0.789, 0.541, 0.087),
        (-0.853, 0.62, 0.049),
        (-0.943, 0.56, 0.033),
    ),
    (
        (-0.211, 0.057, 0.041),
        (-0.503, 0.037, -0.016),
        (-0.789, 0.186, -0.111),
        (-1.096, 0.149, -0.151),
        (-1.313, -0.037, -0.071),
        (-1.329, -0.26, 0.113),
        (-1.13, -0.391, 0.171),
        (-0.946, -0.31, 0.109),
        (-0.954, -0.136, 0.061),
        (-1.06, -0.097, 0.038),
        (-1.15, -0.171, 0.053),
        (-1.121, -0.26, 0.103),
    ),
    (
        (-0.167, 0.041, 0.151),
        (-0.411, -0.083, 0.187),
        (-0.683, -0.096, 0.231),
        (-0.841, -0.28, 0.171),
        (-0.849, -0.547, 0.141),
        (-0.961, -0.659, 0.03),
        (-1.127, -0.611, 0.009),
        (-1.241, -0.627, -0.041),
        (-1.312, -0.731, -0.071),
        (-1.389, -0.773, -0.023),
    ),
    (
        (-0.064, 0.031, 0.171),
        (-0.239, -0.143, 0.267),
        (-0.509, -0.299, 0.347),
        (-0.583, -0.581, 0.337),
        (-0.391, -0.763, 0.291),
        (-0.137, -0.697, 0.219),
        (-0.09, -0.487, 0.271),
        (-0.23, -0.394, 0.331),
        (-0.369, -0.47, 0.391),
        (-0.338, -0.59, 0.42),
        (-0.239, -0.583, 0.426),
    ),
    (
        (0.041, 0.041, 0.143),
        (0.101, -0.139, 0.343),
        (0.337, -0.261, 0.403),
        (0.383, -0.49, 0.361),
        (0.279, -0.641, 0.261),
        (0.287, -0.796, 0.13),
        (0.423, -0.89, 0.061),
        (0.56, -0.807, 0.113),
        (0.533, -0.679, 0.211),
        (0.441, -0.691, 0.27),
    ),
    (
        (0.091, 0.051, 0.031),
        (0.291, -0.054, 0.14),
        (0.527, -0.11, 0.25),
        (0.669, -0.3, 0.287),
        (0.787, -0.582, 0.237),
        (0.981, -0.663, 0.171),
        (1.169, -0.51, 0.137),
        (1.21, -0.377, 0.141),
        (1.071, -0.27, 0.191),
        (0.937, -0.331, 0.237),
        (0.953, -0.433, 0.257),
        (1.046, -0.422, 0.261),
    ),
    (
        (0.081, 0.106, -0.071),
        (0.353, 0.091, -0.117),
        (0.611, 0.287, -0.219),
        (0.987, 0.351, -0.287),
        (1.219, 0.267, -0.209),
        (1.324, 0.116, -0.113),
        (1.289, -0.074, 0.014),
        (1.115, -0.153, 0.145),
        (0.914, -0.083, 0.191),
        (0.813, 0.031, 0.239),
        (0.719, 0.037, 0.271),
        (0.669, -0.067, 0.213),
    ),
    (
        (0.017, 0.124, -0.107),
        (0.234, 0.221, -0.213),
        (0.253, 0.48, -0.287),
        (0.43, 0.716, -0.233),
        (0.691, 0.771, -0.084),
        (0.881, 0.699, 0.103),
        (0.937, 0.556, 0.19),
        (0.804, 0.449, 0.267),
        (0.649, 0.487, 0.303),
        (0.563, 0.589, 0.29),
        (0.469, 0.533, 0.227),
        (0.524, 0.426, 0.199),
    ),
)


def path_fraction(u):
    # Keep the spacing tight along the coiled tips.
    return u * (1.37 - 0.37 * u)


def sample_curve(path, count):
    line = list(map(V, path))
    curve = []
    for i in range(len(line) - 1):
        a, b, c, d = (line[min(max(k, 0), len(line) - 1)] for k in range(i - 1, i + 3))
        for j in range(16):
            u = j / 16
            curve.append(
                b
                + 0.5 * u * (c - a + u * (2 * a - 5 * b + 4 * c - d + u * (3 * b - a - 3 * c + d)))
            )
    curve.append(line[-1])
    lengths = [0]
    for a, b in zip(curve, curve[1:]):
        lengths.append(lengths[-1] + (b - a).length)
    i = 1
    for j in range(count + 1):
        u = j / count
        at = min(lengths[-1], path_fraction(u) * lengths[-1])
        while i < len(curve) - 1 and lengths[i] < at:
            i += 1
        yield curve[i - 1].lerp(curve[i], (at - lengths[i - 1]) / (lengths[i] - lengths[i - 1]))


def body(s):
    s.tag(0)
    sections = [
        (-0.049, -0.067, 0.023, 0, 0),
        (-0.041, -0.03, 0.063, 0.14, 0.09),
        (-0.071, 0.039, 0.039, 0.254, 0.147),
        (-0.077, 0.103, 0.041, 0.271, 0.174),
        (-0.077, 0.163, 0.033, 0.216, 0.167),
        (-0.069, 0.227, 0.039, 0.187, 0.176),
        (-0.083, 0.281, 0.047, 0.206, 0.164),
        (-0.09, 0.33, 0.017, 0.203, 0.164),
        (-0.117, 0.38, -0.047, 0.181, 0.217),
        (-0.146, 0.453, -0.079, 0.207, 0.237),
        (-0.207, 0.561, -0.134, 0.259, 0.227),
        (-0.241, 0.67, -0.193, 0.221, 0.197),
        (-0.25, 0.746, -0.237, 0.129, 0.134),
        (-0.261, 0.79, -0.257, 0.061, 0.071),
        (-0.266, 0.801, -0.263, 0, 0),
    ]
    rows = []
    steps = 16 if s.draft else 48
    for j, (x, y, z, w, h) in enumerate(sections):
        c = V((x, y, z))
        ring = []
        for i in range(steps):
            a = tau * i / steps
            web = 1 + (0.069 * cos(a * 8 + 0.11 * j) if j < 5 else 0.011 * sin(7 * a + j))
            ring.append(c + web * (w * cos(a) * X + h * sin(a) * Z))
        rows.append(ring if w else [c])
    s.loft("Mantle and web", rows, NACRE, True)
    if not s.draft:
        # Two branchial folds descend from each side of the mantle.
        for i in (2, 6, 16, 19):
            ridge = [rows[j][i] for j in range(7, 14)]
            s.wire("Mantle ridge", ridge, [0, 0.019, 0.023, 0.017, 0.013, 0.008, 0], NACRE, 8)
        for j in range(8, 13):
            for i in range(0, steps, 4):
                a = (i + 3 * j) % steps
                p = rows[j][a]
                n = V((cos(tau * a / steps), 0.17 * (j - 9), sin(tau * a / steps))).normalized()
                r = 0.013 + 0.007 * cos(3.73 * i + 4.31 * j)
                s.gem(
                    "Papilla",
                    p + 0.28 * r * n,
                    n,
                    Y.cross(n),
                    (0.71 * r, 1.31 * r, 1.05 * r),
                    ENAMEL if a % 5 else OPAL,
                    6,
                )
        tube = [
            V(p)
            for p in [
                (0.03, 0.17, 0.111),
                (0.119, 0.153, 0.164),
                (0.164, 0.12, 0.189),
                (0.199, 0.101, 0.194),
                (0.236, 0.091, 0.197),
            ]
        ]
        s.wire("Siphon", tube, [0.039, 0.036, 0.033, 0.029, 0.023], NACRE, 10)
        s.gem("Vent", tube[-1], (tube[-1] - tube[-2]).normalized(), Z, (0.017, 0.006, 0.017), INK)
    for side in (-1, 1):
        center = V((-0.066 + 0.153 * side, 0.271 + 0.013 * side, 0.146))
        out = V((0.59 * side, 0.081, 0.847)).normalized()
        across = Y.cross(out).normalized()
        curves = []
        for w, d in (
            (0, -0.089),
            (0.091, -0.033),
            (0.116, 0.009),
            (0.107, 0.047),
            (0.081, 0.083),
            (0.063, 0.097),
            (0, 0.109),
        ):
            c = center + d * out
            ring = [
                c + w * (across * cos(tau * k / 19) + 0.739 * Y * sin(tau * k / 19))
                for k in range(19)
            ]
            curves.append(ring if w else [c])
        s.loft("Orbital mound", curves, NACRE, True)
        rim = []
        for j in range(13):
            a = pi * j / 12
            rim.append(
                center + out * 0.079 + Y * (0.013 + 0.037 * sin(a)) + across * (0.091 * cos(a))
            )
        s.wire(
            "Brow",
            rim,
            [0.041 * sin(pi * i / 12) if 0 < i < 12 else 0 for i in range(13)],
            NACRE,
            9,
            axis=out,
        )

        if not s.draft:
            s.tag(2, int(side > 0))
            mid = center + out * 0.084
            # Long lateral fold and a second, tighter collar around the iris.
            for k in range(2):
                lip = []
                for i in range(29):
                    a = tau * i / 29
                    u = (1 + k * 0.17) * cos(a)
                    h = (0.037 + k * 0.011) * sin(a) + 0.011 * side * cos(a)
                    p = mid + u * across * 0.076 + h * Y
                    lip.append(p + out * (0.013 - 0.029 * u * u - 0.013 * k))
                s.wire(
                    "Socket fold", lip, 0.012 - 0.003 * k, ENAMEL if k == 0 else NACRE, 7, True, out
                )
            for name, offset, color, rx, ry, depth in [
                ("Iris", 0.004, GOLD, 0.079, 0.05, 0.023),
                ("Slit pupil", 0.026, INK, 0.069, 0.015, 0.008),
            ]:
                rings = []
                for j in range(9):
                    a = pi * j / 8
                    c = mid + out * (offset + depth * cos(a))
                    ring = []
                    for i in range(24):
                        phi = tau * i / 24
                        dx = sin(a) * cos(phi)
                        curve = 0.013 * dx * dx if color == INK else 0
                        ring.append(c + rx * dx * across + ry * sin(a) * sin(phi) * Y - curve * out)
                    rings.append(ring if 0 < j < 8 else [c])
                s.loft(name, rings, color, True)
            s.gem(
                "Eye glint",
                mid + out * 0.024 + 0.011 * Y + 0.029 * across,
                out,
                across,
                (0.009, 0.007, 0.007),
                OPAL,
            )
            for k in range(3):
                a = center + (0.051 - 0.041 * k) * X * side + 0.06 * Y + 0.034 * out
                s.wire(
                    "Fringed horn",
                    [a, a + 0.057 * Y, a + side * 0.046 * X + Y * (0.163 - 0.031 * k)],
                    [0.029, 0.023, 0],
                    NACRE,
                    8,
                )
            s.tag(0)


def cup(s, index, u, base, direction, across, size):
    # A shared tilt with a raised flange and a genuinely recessed throat.
    s.tag(1, index, round(path_fraction(u) * 255))
    cross = direction.cross(across).normalized()
    profile = (
        (0, -0.741),
        (0.74, -0.427),
        (0.93, 0.023),
        (1.0, 0.217),
        (0.84, 0.43),
        (0.53, 0.28),
        (0, 0.091),
    )
    rows = []
    for radius, height in profile:
        c = base + direction * size * height
        rows.append(
            [
                c + size * radius * (across * cos(tau * i / 8) + cross * sin(tau * i / 8))
                for i in range(8)
            ]
            if radius
            else [c]
        )
    s.loft("Sucker", rows, ENAMEL, True)


def arm(s, index, path):
    s.tag(1, index)
    count = 36 if s.draft else 72
    sides = 9 if s.draft else 16
    spine = list(sample_curve(path, count))
    rings = []
    for j, point in enumerate(spine):
        u = j / count
        d = (spine[min(j + 1, count)] - spine[max(j - 1, 0)]).normalized()
        a = Z.cross(d).normalized()
        b = d.cross(a)
        sweep = 1.27 * sin(4.87 * u + index * 1.77) + 0.31 * cos(2.11 * u + index)
        right = a * cos(sweep) + b * sin(sweep)
        face = b * cos(sweep) - a * sin(sweep)
        w = 0.013 + 0.104 * (1 - u) ** 1.58
        ring = []
        for i in range(sides):
            angle = tau * i / sides
            h = sin(angle)
            p = point + w * (right * cos(angle) + face * (h - 0.14 * max(0, h) ** 4))
            ring.append(p)
        rings.append(ring if j < count else [point])
        if not s.draft and 4 <= j <= 62 and j % 2 == 0:
            for lane in (-1, 1):
                n = (face + lane * 0.49 * right).normalized()
                center = point + w * (face * 0.911 + lane * 0.397 * right)
                cup(s, index, u, center, n, d, w * (0.321 + 0.043 * u))
    s.tag(1, index)
    obj = s.loft("Arm", rings, NACRE, True)
    distance = obj.data.attributes.new("path_u", "FLOAT", "POINT")
    for j, value in enumerate(distance.data):
        value.value = path_fraction(min(1.0, (j // sides) / count))


def web(s):
    s.tag(0)
    rails = [list(sample_curve(path, 20)) for path in PATHS]
    for a, b in zip(rails, rails[1:] + rails[:1]):
        root = a[0].lerp(b[0], 0.5)
        span = (a[0] - b[0]).normalized()
        rim = root + 0.79 * (a[2].lerp(b[2], 0.5) - root)
        mid = root.lerp(rim, 0.59) - 0.043 * Z
        rows = []
        for c, w, h in [(root, 0.123, 0.087), (mid, 0.148, 0.062), (rim, 0.137, 0.037)]:
            rows.append(
                [c + span * w * cos(tau * i / 12) + Z * h * sin(tau * i / 12) for i in range(12)]
            )
        s.loft("Web lobe", rows, NACRE, True)


def create(s):
    body(s)
    if not s.draft:
        web(s)
    for index, path in enumerate(PATHS):
        arm(s, index, path)
