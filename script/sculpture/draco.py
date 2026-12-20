"""A gilded river guardian with a separate jaw and crown of branching horns."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

# Longitudinal sections in head space. Keep the chin down when at rest.
FACE = [
    (-0.252, -0.082, 0.107, 0.113),
    (-0.155, -0.193, 0.193, 0.193),
    (-0.021, -0.176, 0.224, 0.204),
    (0.11, -0.153, 0.192, 0.178),
    (0.213, -0.081, 0.163, 0.153),
    (0.294, -0.054, 0.109, 0.131),
    (0.417, -0.044, 0.049, 0.093),
    (0.503, -0.068, 0.102, 0.119),
    (0.576, -0.086, 0.131, 0.106),
    (0.625, -0.073, 0.099, 0.071),
    (0.641, -0.027, 0.071, 0.044),
]

CHIN = [
    (0.016, -0.161, -0.021, 0.089),
    (0.113, -0.177, -0.083, 0.163),
    (0.241, -0.171, -0.109, 0.133),
    (0.361, -0.171, -0.123, 0.107),
    (0.497, -0.189, -0.141, 0.079),
    (0.561, -0.219, -0.129, 0.077),
    (0.591, -0.197, -0.153, 0.019),
]


def jaw(studio, name, profile, finish):
    n = 20
    sections = []
    for x, low, high, radius in profile:
        points = []
        for i in range(n):
            angle = tau * i / n
            mid = (low + high) * 0.5
            h = sin(angle)
            y = mid + h * (high - low) * (0.65 - 0.15 * h * h)
            points.append(X * x + Y * y + Z * (radius * cos(angle)))
        sections.append(points)
    studio.loft(name, sections, finish, True)


def crest(studio, side):
    out = side * Z

    def branch(name, stations, mat):
        path = [X * x + Y * y + out * z for x, y, z, _ in stations]
        studio.wire(name, path, [v[-1] for v in stations], mat, 10)

    branch(
        "Crown",
        [
            (0.091, 0.131, 0.113, 0.071),
            (-0.089, 0.247, 0.161, 0.061),
            (-0.219, 0.283, 0.179, 0.049),
            (-0.329, 0.363, 0.216, 0.037),
            (-0.433, 0.453, 0.261, 0.019),
            (-0.521, 0.602, 0.277, 0),
        ],
        GOLD,
    )
    branch(
        "Long tine",
        [
            (-0.246, 0.311, 0.196, 0.031),
            (-0.389, 0.347, 0.221, 0.021),
            (-0.551, 0.396, 0.249, 0.011),
            (-0.691, 0.493, 0.261, 0),
        ],
        GOLD,
    )
    branch(
        "High tine",
        [
            (-0.137, 0.257, 0.166, 0.029),
            (-0.18, 0.331, 0.183, 0.023),
            (-0.196, 0.417, 0.197, 0.013),
            (-0.251, 0.491, 0.209, 0),
        ],
        GOLD,
    )
    branch(
        "Overhanging brow",
        [
            (0.314, 0.041, 0.117, 0.007),
            (0.21, 0.082, 0.16, 0.041),
            (0.11, 0.139, 0.191, 0.047),
            (-0.031, 0.177, 0.213, 0.061),
            (-0.153, 0.213, 0.237, 0.041),
            (-0.229, 0.297, 0.241, 0),
        ],
        ENAMEL,
    )
    for i in range(3):
        root = X * 0.079 + Y * (0.091 - 0.077 * i) + out * 0.169
        direction = (-X + 0.341 * out + (0.291 - 0.341 * i) * Y).normalized()
        v = root + direction * (0.191 + i * 0.013)
        studio.gem(
            "Swept ear", v, direction, direction.cross(out), (0.081, 0.259, 0.033), ENAMEL, 6
        )


def create(studio):
    studio.tag(0)
    jaw(studio, "Raised bridge", FACE, ENAMEL)
    studio.tag(1)
    jaw(studio, "Mandible", CHIN, INK)
    for side in [-1, 1]:
        studio.tag(2)
        crest(studio, side)
        if not studio.draft:
            decorate(studio, side)


def decorate(studio, side):
    out = side * Z

    def sweep(label, points, radii, finish):
        wire = [x * X + y * Y + z * out for x, y, z in points]
        studio.wire(label, wire, radii, finish, 9)

    def volute(label, c, w, h, angle, size, finish):
        points, radii = [], []
        for i in range(37):
            t = i / 36
            a = angle + t * tau * 1.37
            p = c + (0.11 + 0.889 * t) * (w * cos(a) * X + h * sin(a) * Y)
            points.append(p + 0.008 * out * cos(t * tau))
            radii.append(size * (0.19 + 0.81 * sin(t * tau * 0.5)))
        studio.wire(label, points, radii, finish, 7)

    studio.tag(0)
    volute("Snout curl", 0.559 * X + 0.039 * Y + 0.109 * out, 0.077, 0.073, 0.19, 0.011, GOLD)
    studio.gem(
        "Nostril", 0.579 * X + 0.073 * Y + 0.104 * out, out, X, (0.031, 0.019, 0.021), INK, 10
    )
    sweep(
        "Scale over nose",
        [
            (0.298, 0.093, 0.031),
            (0.391, 0.059, 0.037),
            (0.479, 0.11, 0.049),
            (0.537, 0.147, 0.057),
            (0.539, 0.19, 0.061),
        ],
        [0.002, 0.011, 0.023, 0.017, 0],
        GOLD,
    )
    sweep(
        "Snarl",
        [
            (0.218, -0.047, 0.121),
            (0.313, -0.013, 0.134),
            (0.411, -0.019, 0.097),
            (0.496, -0.041, 0.097),
            (0.609, -0.044, 0.077),
        ],
        [0.002, 0.019, 0.009, 0.017, 0.002],
        GOLD,
    )
    for k, x in enumerate([0.314, 0.374, 0.451, 0.527, 0.579]):
        y = -0.011 - 0.139 * (x - 0.341)
        z = [0.099, 0.083, 0.067, 0.071, 0.049][k]
        h = [0.071, 0.074, 0.087, 0.147, 0.073][k]
        sweep(
            "Fang",
            [
                (x, y, z),
                (x + 0.006, y - 0.39 * h, z + 0.007),
                (x - 0.003, y - h * 0.71, z + 0.007),
                (x - 0.031, y - h, z + 0.002),
            ],
            [0.031, 0.021, 0.013, 0],
            SILVER,
        )
    studio.tag(1)
    sweep(
        "Chin fin",
        [
            (0.411, -0.171, 0.037),
            (0.379, -0.211, 0.083),
            (0.297, -0.267, 0.111),
            (0.227, -0.363, 0.139),
        ],
        [0.041, 0.027, 0.011, 0],
        ENAMEL,
    )
    sweep(
        "Chased lower jaw",
        [
            (0.039, -0.131, 0.149),
            (0.139, -0.157, 0.159),
            (0.241, -0.151, 0.133),
            (0.381, -0.157, 0.099),
            (0.577, -0.187, 0.071),
        ],
        [0.003, 0.017, 0.011, 0.009, 0.001],
        GOLD,
    )

    studio.tag(2)
    for j in range(3):
        x = -0.043 - j * 0.059
        y = 0.231 - j * 0.027
        sweep(
            "Wind comb",
            [
                (x, y - 0.117, 0.053),
                (x - 0.029, y, 0.031),
                (x - 0.133, y + 0.089, 0.043),
                (x - 0.159, y + 0.147, 0.051),
            ],
            [0.031, 0.047, 0.021, 0],
            INK if j % 2 else ENAMEL,
        )
    sweep(
        "Crown lightning",
        [
            (0.171, 0.14, 0.139),
            (0.021, 0.239, 0.198),
            (-0.127, 0.261, 0.217),
            (-0.291, 0.331, 0.241),
            (-0.491, 0.523, 0.271),
        ],
        [0.003, 0.017, 0.013, 0.011, 0],
        ENAMEL,
    )
    for j in range(5):
        x = 0.091 - j * 0.041
        y = 0.261 - j * 0.049
        sweep(
            "Temple scale",
            [
                (x, y - 0.111, 0.177),
                (x - 0.067, y - 0.051, 0.219),
                (x - 0.173, y - 0.051, 0.231),
                (x - 0.247, y - 0.007, 0.271),
            ],
            [0.003, 0.021, 0.013, 0],
            GOLD if j % 2 else INK,
        )
    studio.gem("Hinge", 0.043 * X - 0.061 * Y + 0.197 * out, out, X, (0.091, 0.041, 0.104), INK, 12)
    volute("Rolled hinge", 0.037 * X - 0.047 * Y + 0.237 * out, 0.127, 0.113, 0.431, 0.014, GOLD)
    volute("Swept cheek", -0.174 * X - 0.085 * Y + 0.263 * out, 0.113, 0.079, -0.331, 0.009, GOLD)

    studio.tag(3)
    c = 0.184 * X + 0.057 * Y + 0.161 * out
    studio.gem("Socket", c, out, X, (0.111, 0.044, 0.077), INK, 14)
    studio.gem("Iris", c + 0.037 * out, out, X, (0.061, 0.026, 0.056), OPAL, 17)
    studio.tag(4)
    studio.gem("Pupil", c + 0.061 * out, out, Y, (0.043, 0.012, 0.013), INK, 10)
    studio.gem(
        "Catchlight",
        c + 0.071 * out + 0.014 * X + 0.016 * Y,
        out,
        X,
        (0.009, 0.007, 0.009),
        SILVER,
        7,
    )
    studio.tag(5)
    sweep(
        "Gilded lid",
        [
            (0.029, 0.197, 0.253),
            (0.119, 0.129, 0.236),
            (0.211, 0.089, 0.223),
            (0.303, 0.049, 0.151),
        ],
        [0.003, 0.031, 0.023, 0.001],
        GOLD,
    )
