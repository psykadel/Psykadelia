"""Open coffered vault. Logarithmic spacing keeps the crown in proportion."""

from math import exp, tau

from studio import ENAMEL, GOLD, INK, OPAL, SILVER, Z, polar

PITCH = tau / 12
STEP = 0.456
CHAMFER = 0.422
OCTAGON = (
    (1, CHAMFER),
    (CHAMFER, 1),
    (-CHAMFER, 1),
    (-1, CHAMFER),
    (-1, -CHAMFER),
    (-CHAMFER, -1),
    (CHAMFER, -1),
    (1, -CHAMFER),
)


def dome(radius):
    return 0.516 * radius**1.62 - 0.741


def frame(studio, level, bay):
    angle = PITCH * (bay + 0.5 * (level % 2))
    base = 0.295 * exp((level + 0.5) * STEP)

    def point(x, y, h):
        radius = base * exp(0.5 * STEP * y)
        theta = angle + 0.5 * PITCH * x
        return radius * polar(theta) + (dome(radius) + base * h) * Z

    def course(name, profile, finish):
        rows = [[point(x * s, y * s, z) for x, y in OCTAGON] for s, z in profile]
        studio.loft(name, rows, finish, closed=True)

    studio.tag(1, bay, level)
    course(
        "Recess",
        [
            (1, -0.041),
            (0.998, 0.019),
            (0.84, 0.031),
            (0.76, -0.006),
            (0.62, -0.011),
            (0.62, -0.105),
        ],
        INK,
    )
    course("Gilt step", [(0.868, 0.021), (0.835, 0.057), (0.789, 0.051), (0.769, 0.002)], GOLD)
    if studio.draft:
        return
    course(
        "Enamel return", [(0.691, -0.031), (0.709, 0.023), (0.62, 0.046), (0.547, -0.049)], ENAMEL
    )
    studio.tag(2, bay, level)
    course(
        "Lantern throat", [(0.58, -0.071), (0.579, -0.029), (0.547, -0.019), (0.511, -0.062)], OPAL
    )
    if level > 0:
        # A tapered clasp occupies the negative space between three coffers.
        axis = polar(angle + PITCH * 0.5)
        tangent = Z.cross(axis)
        tilt = (axis + Z * (0.836 * base**0.62)).normalized()
        pivot = point(0.99, -0.61, 0.012)
        studio.tag(1, bay, level)
        studio.gem(
            "Spandrel", pivot, tilt, tangent, (base * 0.063, base * 0.114, base * 0.051), SILVER, 6
        )
        studio.tag(2, bay, level)
        studio.gem(
            "Star",
            pivot + tangent.cross(tilt) * -0.043 * base,
            tilt,
            tangent,
            (base * 0.024, base * 0.067, base * 0.031),
            GOLD,
            5,
        )


def create(studio):
    for level in range(4):
        for bay in range(12):
            frame(studio, level, bay)
    studio.tag(3)
    studio.ring("Inner cornice", 0.292, dome(0.295), 0.026, GOLD)
    if not studio.draft:
        studio.ring("Eye", 0.264, dome(0.295) - 0.021, 0.014, OPAL)
        studio.ring("Occlusion", 0.259, dome(0.295) + 0.027, 0.009, INK)
        for step in range(3):
            r = 0.295 * exp((step + 1) * STEP)
            studio.ring("String course", r, dome(r) + 0.009, r * 0.013, GOLD)
    rim = 0.295 * exp(4 * STEP)
    studio.tag(4)
    studio.ring("Gallery", rim, dome(rim), 0.061, ENAMEL)
