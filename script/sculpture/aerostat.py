"""A scalloped, twelve-panel silk envelope over a suspended gondola."""

from math import cos, sin, tau

from studio import EMBER, ENAMEL, GOLD, LAPIS, NACRE, OPAL, Y, bearing, smooth

# (radius, height). The taper below the belly lifts clear of the burner.
PROFILE = [
    (0.0, 0.941),
    (0.149, 0.929),
    (0.32, 0.88),
    (0.49, 0.773),
    (0.603, 0.611),
    (0.649, 0.419),
    (0.634, 0.223),
    (0.57, 0.061),
    (0.459, -0.099),
    (0.311, -0.271),
    (0.191, -0.419),
    (0.159, -0.497),
]


def skin(r, y, a):
    bulb = 0.036 * r * (1 - cos(12 * a))
    return (r + bulb) * bearing(a) + y * Y


def envelope(s):
    n = 48 if s.draft else 108
    steps = 2 if s.draft else 4
    profile = list(smooth(PROFILE, steps))
    rows = [[Y * PROFILE[0][1]]]
    for r, y in profile[1:]:
        rows.append([skin(r, y, tau * i / n) for i in range(n)])
    rows.append([0.159 * bearing(tau * i / n) - 0.507 * Y for i in range(n)])
    rows.append([0.141 * bearing(tau * i / n) - 0.507 * Y for i in range(n)])
    rows.append([Y * -0.199])
    s.loft("Twelve gores", rows, LAPIS, True)
    s.belt("Mouth", 0.151, -0.503, 0.013, GOLD, 48)
    s.lathe(
        "Valve", [(0.0, 0.923), (0.113, 0.923), (0.109, 0.938), (0.061, 0.953), (0.0, 0.957)], GOLD
    )
    if s.draft:
        return
    for i in range(12):
        a = tau * i / 12
        line = [skin(r, y, a) for r, y in profile[2:]]
        s.wire("Load tape", line, 0.007, GOLD, 5, axis=Y.cross(bearing(a)))


def gondola(s):
    s.tag(1)
    s.lathe(
        "Basket",
        [
            (0.0, -0.967),
            (0.081, -0.967),
            (0.117, -0.936),
            (0.149, -0.789),
            (0.127, -0.789),
            (0.093, -0.921),
            (0.0, -0.923),
        ],
        ENAMEL,
        24,
        False,
    )
    s.belt("Chine", 0.103, -0.949, 0.011, GOLD, 36, 6)
    s.belt("Rail", 0.146, -0.79, 0.014, GOLD, 36, 6)
    s.belt("Frame", 0.14, -0.69, 0.007, GOLD, 36, 6)
    s.lathe(
        "Burner",
        [
            (0.0, -0.739),
            (0.051, -0.737),
            (0.063, -0.719),
            (0.043, -0.701),
            (0.043, -0.673),
            (0.053, -0.661),
            (0.0, -0.661),
        ],
        GOLD,
        28,
    )
    for i in range(8):
        d = bearing(tau * i / 8)
        s.wire(
            "Rigging",
            [
                0.119 * d - 0.939 * Y,
                0.148 * d - 0.791 * Y,
                0.14 * d - 0.691 * Y,
                0.152 * d - 0.501 * Y,
            ],
            0.006,
            GOLD,
            6,
            axis=Y.cross(d),
        )
        if i % 2 == 0:
            s.wire(
                "Support", [0.141 * d - 0.691 * Y, 0.039 * d - 0.701 * Y], 0.005, GOLD, 6, axis=Y
            )
    s.tag(2)
    s.lathe(
        "Blue flame",
        [
            (0.0, -0.673),
            (0.023, -0.667),
            (0.041, -0.611),
            (0.036, -0.531),
            (0.021, -0.493),
            (0.0, -0.437),
        ],
        EMBER,
        18,
    )


def finery(s):
    profile = list(smooth(PROFILE, 24))
    for i in range(12):
        s.tag(0, i)
        a = tau * i / 12
        d = bearing(a)
        wing = Y.cross(d)
        # Lay each scallop on a bulging silk panel, following the same
        # interpolated profile as the cloth and sharing the load tapes.
        for row in (0, 1):
            line = []
            for k in range(25):
                u = k / 24
                fall = sin(u * tau * 0.5)
                h = 5.39 + row * 0.29 + 1.37 * fall
                pt = profile[round(h * 24)]
                line.append(skin(pt.x, pt.y, a + u * tau / 12))
            s.wire("Festoons", line, 0.011 - 0.005 * row, GOLD, 6, axis=d)
        eye = 0.649 * d + 0.419 * Y
        s.gem("Rosette", eye, Y, wing, (0.061, 0.119, 0.031), GOLD)
        s.gem("Iolite", eye + 0.021 * d, Y, wing, (0.041, 0.077, 0.027), OPAL)
        s.tag(3, i)
        top = 0.634 * d + 0.223 * Y
        bottom = top - 0.257 * Y + 0.041 * d
        s.wire("Hanger", [top, top - 0.171 * Y + 0.027 * d, bottom], 0.006, GOLD, 6, axis=d)
        s.gem("Lantern", bottom, Y, wing, (0.031, 0.077, 0.031), NACRE)
        s.gem("Finial", bottom - 0.071 * Y, Y, wing, (0.012, 0.033, 0.012), GOLD)


def create(s):
    envelope(s)
    gondola(s)
    if not s.draft:
        finery(s)
