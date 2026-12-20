"""Paired sweeping tusks and a vaulted brass diadem."""

from math import cos, sin, tau

from mathutils import Vector
from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, X, Y, Z


def create(s):
    for k, f in enumerate([-1, 1]):
        s.tag(1, k)

        def tooth(u):
            a = 2.217 * u
            return Vector(
                (
                    f * (0.216 + 0.391 * (1.0 - cos(a))),
                    -0.179 - 0.457 * sin(a),
                    0.417 * sin(u * 2.21),
                )
            )

        def width(u):
            return 0.111 * (1.0 - u) ** 0.777

        s.wire(
            "Ivory",
            [tooth(i / 24) for i in range(25)],
            [width(i / 24) for i in range(25)],
            CRYSTAL,
            14,
        )
        if not s.draft:

            def rim(u, a, scale=1.0):
                tangent = (tooth(u + 0.001) - tooth(u - 0.001)).normalized()
                x = Z.cross(tangent).normalized()
                y = tangent.cross(x)
                return tooth(u) + width(u) * scale * (x * cos(a) + y * sin(a))

            for pos, r, finish in [
                (0.017, 0.021, INK),
                (0.063, 0.019, GOLD),
                (0.121, 0.028, ENAMEL),
                (0.161, 0.014, GOLD),
                (0.199, 0.007, OPAL),
                (0.237, 0.004, GOLD),
                (0.717, 0.005, GOLD),
            ]:
                axis = tooth(pos + 0.001) - tooth(pos - 0.001)
                s.wire(
                    "Setting",
                    [rim(pos, tau * j / 24) for j in range(24)],
                    r,
                    finish,
                    7,
                    True,
                    axis.normalized(),
                )
            for i in range(4):
                points = [
                    rim(0.158 + 0.817 * j / 30, tau * i / 4 + 3.17 * f * j / 30, 0.973)
                    for j in range(31)
                ]
                s.wire(
                    "Gilded helix",
                    points,
                    [0.009 * (1.0 - j / 30) ** 0.39 for j in range(31)],
                    GOLD,
                    6,
                )
            for i in range(12):
                p = rim(0.121, tau * i / 12, 1.245)
                s.gem("Cuff stud", p, Z, X, (0.017, 0.017, 0.017), GOLD, 6)
            s.wire(
                "Tusk tip",
                [tooth(u) for u in [0.747, 0.83, 0.93, 1.0]],
                [width(u) * 1.047 for u in [0.747, 0.83, 0.93, 1.0]],
                GOLD,
                12,
            )
    s.tag(0)
    key = Y * 0.381
    for i in range(12):
        a = tau * i / 12
        d = cos(a) * X + sin(a) * Y
        o = cos(a) * Y - sin(a) * X
        size = 0.161 + 0.087 * cos(4.0 * a)
        s.gem("Crown blade", key + d * 0.193, d, o, (0.049, size * 0.733, 0.031), ENAMEL)
    s.gem("Hub", key + 0.071 * Z, Z, X, (0.113, 0.081, 0.149), CRYSTAL, 10)
    if s.draft:
        return
    for j, (radius, thickness, z, mat) in enumerate(
        [
            (0.272, 0.01, -0.007, GOLD),
            (0.218, 0.021, -0.009, INK),
            (0.191, 0.017, 0.021, GOLD),
            (0.163, 0.031, 0.039, INK),
            (0.129, 0.009, 0.077, GOLD),
        ]
    ):
        rim = []
        for i in range(72):
            a = tau * i / 72
            scale = radius * (1.0 + 0.131 * cos(4 * a) + 0.051 * cos(12 * a))
            rim.append(key + Z * z + scale * (X * cos(a) + Y * sin(a)))
        s.wire("Tier", rim, thickness, mat, 7, True)
    for i in range(12):
        s.tag(2, i)
        a = tau * i / 12
        d = cos(a) * X + sin(a) * Y
        o = cos(a) * Y - sin(a) * X
        s.gem("Leaf", key + d * 0.184 + Z * 0.031, d, o, (0.019, 0.071, 0.019), GOLD)
        s.gem("Filament", key + d * 0.183 + Z * 0.051, d, o, (0.009, 0.041, 0.007), OPAL)
        s.gem("Finial", key + d * (0.273 + 0.041 * cos(4 * a)), d, o, (0.027, 0.063, 0.021), GOLD)
    s.tag(0)
    for j in range(-3, 4):
        p = key + Y * (0.281 - 0.029 * abs(j)) + X * (0.063 * j) - Z * 0.023
        d = (Y + X * (0.273 * j)).normalized()
        tall = 0.227 - 0.033 * abs(j)
        s.gem("Crest", p, d, Z, (0.026, tall, 0.039), ENAMEL)
        s.gem("Inlay", p + 0.024 * Z, d, Z, (0.011, tall * 0.831, 0.013), GOLD)
    s.gem("Core", key + Z * 0.149, Z, X, (0.061, 0.041, 0.088), INK)
    s.gem("Heart", key + Z * 0.181, Z, X, (0.019, 0.019, 0.049), EMBER)
