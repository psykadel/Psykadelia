"""Articulated night sentinel, in profile. The coiled tail has five moving shells."""

from math import cos, sin, tau

from mathutils import Vector as V
from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

TAIL = [
    (-0.511, -0.19, 0),
    (-0.827, -0.044, -0.013),
    (-0.941, 0.293, -0.021),
    (-0.794, 0.633, 0),
    (-0.456, 0.728, 0.035),
    (-0.096, 0.581, 0.077),
]


def casing(s, name, start, end, radius, finish, height=1.0, ribs=False):
    a, b = V(start), V(end)
    direction = (b - a).normalized()
    v = direction.cross(Z).normalized()
    u = v.cross(direction)
    count = 8 if s.draft else 12

    def ring(q, w, n=count):
        return [
            a.lerp(b, q) + radius * w * (u * cos(tau * j / n) + v * height * sin(tau * j / n))
            for j in range(n)
        ]

    rows = [
        ring(q, w)
        for q, w in [(-0.041, 0.49), (0.127, 0.857), (0.631, 1.0), (0.873, 0.937), (1.021, 0.591)]
    ]
    s.loft(name, rows, finish, True)
    if s.draft:
        return
    if ribs:
        for j in [0, 2, 5, 6, 8, 10]:
            s.wire(
                "Fluting",
                [row[j] for row in rows],
                [0.002, 0.006, 0.009, 0.006, 0.002],
                GOLD,
                6,
                axis=u,
            )
        s.wire("Sapphire joint", ring(0.129, 0.873), 0.009, OPAL, 7, True, direction)
        s.gem(
            "Hinged bearing",
            b,
            direction,
            u,
            (radius * 0.591, radius * 0.625, radius * 0.591),
            GOLD,
        )
    if name in ("Scute", "Cephalothorax", "Palm", "Forearm", "Tibia"):
        s.wire("Gold rim", ring(0.862, 0.943), min(0.008, radius * 0.107), GOLD, 7, True, direction)
    if name in ("Cephalothorax", "Palm"):
        s.wire("Fillet", ring(0.212, 0.893), 0.007, OPAL, 7, True, direction)
        for j in (0, 3, 6, 9):
            point = rows[2][j]
            lift = (point - a.lerp(b, 0.631)).normalized()
            s.gem("Cloisonné", point, lift, direction, (0.119, 0.014, 0.041), GOLD)
            s.gem("Enamel", point + 0.009 * lift, lift, direction, (0.079, 0.019, 0.033), INK)
            s.gem("Pearl", point + 0.024 * lift, lift, direction, (0.023, 0.011, 0.013), EMBER)


def legs(s, k, f):
    for i in range(4):
        s.tag(2, i, k)
        hip = V((0.274 - 0.137 * i, -0.239, 0.111 * f))
        knee = V((0.369 - 0.277 * i, -0.067 - 0.036 * cos(i * 2.3), (0.323 + 0.031 * i) * f))
        ankle = V((0.491 - 0.411 * i, -0.413, (0.54 + 0.068 * i) * f))
        toe = V((0.557 - 0.477 * i, -0.516, (0.581 + 0.069 * i) * f))
        casing(s, "Femur", hip, knee, 0.049, INK)
        casing(s, "Tibia", knee, ankle, 0.039, ENAMEL)
        s.wire(
            "Tarsus",
            [ankle, ankle.lerp(toe, 0.66), toe, toe + X * 0.083 - Y * 0.049 + Z * 0.017 * f],
            [0.037, 0.026, 0.021, 0],
            GOLD,
        )
        s.gem("Joint", knee, Y, X, (0.061, 0.069, 0.057), GOLD)


def claw(s, k, f):
    s.tag(3, k)
    base = V((0.287, -0.206, 0.121 * f))
    elbow = V((0.426, -0.293, 0.531 * f))
    wrist = V((0.717, -0.179, 0.56 * f))
    pad = V((0.993, -0.153, 0.486 * f))
    casing(s, "Arm", base, elbow, 0.073, ENAMEL)
    casing(s, "Forearm", elbow, wrist, 0.081, INK)
    casing(s, "Palm", wrist, pad, 0.123, ENAMEL, 1.19)
    s.gem("Hinge", elbow, X, Y, (0.084, 0.126, 0.099), GOLD)
    for j, side in enumerate([-1, 1]):
        s.tag(3 + j, k)
        axis = side * V((0, 0.797, 0.603 * f))
        start = pad - 0.056 * X + axis * 0.049
        points = [
            start,
            pad + X * 0.043 + axis * 0.102,
            pad + 0.187 * X + 0.119 * axis,
            pad + 0.283 * X + 0.091 * axis,
            pad + 0.332 * X + 0.054 * axis,
        ]
        s.wire("Pincer", points, [0.076, 0.073, 0.044, 0.026, 0], GOLD, 10)
        if not s.draft:
            crest = [p + axis * r for p, r in zip(points, [0.059, 0.064, 0.041, 0.024, 0.001])]
            s.wire("Chased blade", crest, [0.011, 0.019, 0.011, 0.007, 0], INK, 7)
            for j in range(3):
                p = points[1].lerp(points[2], 0.213 + j * 0.273)
                s.wire(
                    "Serration",
                    [p, p + 0.019 * X - (0.11 - 0.009 * j) * axis],
                    [0.031, 0],
                    SILVER,
                    7,
                )


def create(s):
    casing(s, "Cephalothorax", V((0.049, -0.179, 0)), V((0.417, -0.153, 0)), 0.257, ENAMEL, 0.609)
    for i in range(7):
        s.tag(0, i)
        x = 0.093 - i * 0.089
        y = -0.161 - 0.033 * (i / 6) ** 2
        w = 0.253 - 0.104 * (i / 6) ** 2
        casing(s, "Scute", V((x - 0.122, y, 0)), V((x + 0.016, y, 0)), w, INK, 0.677)
        if not s.draft:
            ridge = V((x - 0.071, y + w * 0.621, 0))
            s.gem("Keel", ridge, Y, Z, (0.057, 0.059, 0.091), GOLD)
            s.gem("Night fire", ridge + Y * 0.036, Y, Z, (0.029, 0.041, 0.047), OPAL)
            for f in (-1, 1):
                p = V((x - 0.063, y + 0.031, w * 0.947 * f))
                s.gem("Scute eye", p, f * Z, Y, (0.043, 0.033, 0.037), CRYSTAL)
    for i in range(5):
        s.tag(1, i)
        casing(s, "Tail", TAIL[i], TAIL[i + 1], 0.103 + 0.007 * cos(i), ENAMEL, 1.041, True)
    s.tag(1, 5)
    a = V(TAIL[-1])
    b = V((0.113, 0.346, 0.097))
    casing(s, "Telson", a, b, 0.106, CRYSTAL, 0.901)
    s.wire(
        "Sting",
        [
            b - 0.051 * X + 0.051 * Y,
            b,
            b + 0.081 * X - 0.071 * Y,
            b + 0.183 * X - 0.059 * Y,
            b + 0.249 * X + 0.009 * Y,
        ],
        [0.048, 0.039, 0.021, 0.013, 0],
        GOLD,
        10,
    )
    for k, f in enumerate([-1, 1]):
        legs(s, k, f)
        claw(s, k, f)
        if not s.draft:
            s.tag(0, 9, k)
            fang = V((0.397, -0.174, 0.053 * f))
            s.wire(
                "Chelicera",
                [fang, fang + 0.08 * X, fang + 0.129 * X - 0.051 * Y, fang + 0.103 * X - 0.101 * Y],
                [0.051, 0.049, 0.023, 0],
                INK,
                9,
            )
            crest = V((0.283, -0.017, 0.109 * f))
            s.gem("Hood", crest, Y, X, (0.114, 0.056, 0.061), INK)
            s.gem("Ocellus", crest + 0.044 * X + 0.024 * Y, Y, X, (0.041, 0.033, 0.023), EMBER)
            for j in range(3):
                p = V((0.29 - 0.048 * j, -0.099, (0.209 + 0.007 * j) * f))
                s.gem("Lateral glow", p, f * Z, Y, (0.018, 0.019, 0.019), OPAL)
