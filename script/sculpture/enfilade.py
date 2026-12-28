"""Enfilade. A two-sided gilded door leaf, its jamb and three hinges."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, block

AXES = X, Y, Z
HINGE = -0.561 * X
SPINDLE = 0.431 * X - 0.093 * Y


def casting(s, name, center, profile, finish, sides=12):
    rows = []
    for z, radius in profile:
        p = center + z * Z
        rows.append(
            [
                p + radius * (X * cos(i * tau / sides) + Y * sin(i * tau / sides))
                for i in range(sides)
            ]
        )
    s.loft(name, rows, finish, True)


def create(s):
    # The local X axis runs from the jamb to the meeting stile.
    s.tag(0)
    block(s, "Oak", 0 * X, AXES, (0.551, 1.019, 0.033), LAPIS, 0.009)
    for sign in (-1, 1):
        block(s, "Rail", 0.973 * sign * Y + 0.041 * Z, AXES, (0.499, 0.013, 0.011), GOLD)
        block(s, "Stile", 0.493 * sign * X + 0.041 * Z, AXES, (0.013, 0.947, 0.011), GOLD)
        block(s, "Panel", 0.773 * sign * Y + 0.037 * Z, AXES, (0.421, 0.133, 0.021), ENAMEL, 0.011)
    block(s, "Ground", 0.034 * Z, AXES, (0.391, 0.579, 0.019), INK, 0.013)
    for i in range(12):
        a = tau * i / 12
        u = X * cos(a) + Y * sin(a)
        v = Z.cross(u)
        s.tag(1, i)
        c = 0.199 * cos(a) * X + 0.297 * sin(a) * Y + 0.069 * Z
        block(s, "Spoke", c, (u, v, Z), (0.119, 0.013, 0.013), GOLD)
        # A low, four-facet pavilion. The whole piece of joinery
        # can be seen twenty-four times from a single point of view.
        stone = c + 0.097 * u
        ring = [stone + 0.103 * u, stone + 0.053 * v, stone - 0.103 * u, stone - 0.053 * v]
        s.loft("Stone", [ring, [stone + 0.041 * Z]], OPAL)
    s.tag(2)
    casting(
        s, "Rose", 0 * X,
        [(0.051, 0.143), (0.079, 0.131), (0.081, 0.109), (0.103, 0.097)], GOLD, 24,
    )
    casting(s, "Enamel", 0 * X, [(0.101, 0.087), (0.109, 0.077)], ENAMEL, 17)
    casting(
        s, "Knob", SPINDLE,
        [(0.033, 0.049), (0.063, 0.053), (0.073, 0.017), (0.109, 0.017),
         (0.143, 0.043), (0.163, 0.039), (0.183, 0.011)], GOLD,
    )
    # Separate jambs and header can lift off when the leaves are bound.
    s.tag(3)
    block(s, "Entablature", 1.107 * Y, AXES, (0.561, 0.081, 0.137), ENAMEL, 0.017)
    block(s, "Frieze", 1.093 * Y, AXES, (0.559, 0.019, 0.141), GOLD)
    base = HINGE - 0.103 * X
    block(s, "Pilaster", base, AXES, (0.089, 1.189, 0.123), ENAMEL, 0.013)
    for i in range(3):
        block(
            s, "Flute", base + 0.047 * (i - 1) * X + 0.123 * Z,
            AXES, (0.009, 0.883, 0.013), GOLD,
        )
    for level in (-0.947, 0.947, 1.147):
        block(s, "Moulding", base + level * Y, AXES, (0.119, 0.043, 0.157), GOLD)
    s.tag(4)
    for level in (-0.781, 0.007, 0.781):
        c = HINGE + level * Y + 0.031 * Z
        s.wire("Hinge", [c + d * Y for d in (-0.091, 0.091)], 0.021, GOLD, 8, axis=X)
        s.wire("Bearing", [c + d * Y for d in (0.077, 0.103)], 0.027, SILVER, 7, axis=X)
