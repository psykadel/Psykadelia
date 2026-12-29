"""Chladni. Square sounding plate on a turned brass stand, with a bow."""

from math import pi, tau

from studio import GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, block, polar


def turn(s, name, steps, profile, finish, smooth=True):
    rings = [[Z * z + polar(tau * j / steps) * r for j in range(steps)]
             for r, z in profile]
    s.loft(name, rings, finish, smooth)


def base(s):
    s.tag(0)
    turn(s, "Bell foot", 56, [(0.411, -0.683), (0.441, -0.673), (0.451, -0.641),
         (0.443, -0.613), (0.419, -0.587), (0.327, -0.571),
         (0.243, -0.531), (0.179, -0.491), (0.173, -0.419)], GOLD)
    s.ring("Foot bead", 0.437, -0.661, 0.017, INK, 56)
    s.ring("Plinth", 0.407, -0.579, 0.013, SILVER, 56)
    turn(s, "Pedestal", 32, [(0.199, -0.463), (0.21, -0.451), (0.21, -0.419),
         (0.187, -0.391), (0.163, -0.373), (0.163, -0.181),
         (0.211, -0.161), (0.203, -0.117)], INK)
    for i in range(19):
        s.ring("Copper winding", 0.171, -0.371 + 0.01 * i, 0.0049, NACRE, 48, 5)
    for i in range(4):
        radial = polar(i * pi / 2 + pi / 4)
        cross = Z.cross(radial)
        block(s, "Brace", radial * 0.201 - Z * 0.287, (radial, cross, Z),
              (0.013, 0.019, 0.139), GOLD, 0.007)
        s.gem("Stud", radial * 0.213 - Z * 0.287, radial, Z, (0.033, 0.019, 0.031), OPAL)
    turn(s, "Bushing", 24, [(0.181, -0.149), (0.191, -0.119), (0.171, -0.101),
         (0.071, -0.093), (0.051, -0.089), (0.051, -0.047),
         (0.081, -0.041), (0.097, -0.027)], GOLD)


def plate(s):
    s.tag(1)
    block(s, "Blackened steel", -Z * 0.013, (X, Y, Z), (1.025, 1.025, 0.013), INK, 0.006)
    s.tag(2)
    turn(s, "Washer", 36, [(0.067, 0.), (0.067, 0.009), (0.063, 0.013)], SILVER)
    turn(s, "Hex nut", 6, [(0.049, 0.013), (0.057, 0.021),
         (0.057, 0.053), (0.047, 0.059)], GOLD, False)
    turn(s, "Bolt", 20, [(0.027, 0.057), (0.027, 0.067),
         (0.021, 0.071)], INK)
    for i in range(4):
        along = polar(i * pi / 2)
        side = Z.cross(along)
        block(s, "Gilt edge", along * 1.005, (along, side, Z),
              (0.003, 1.002, 0.0009), GOLD)


def bow(s):
    s.tag(3)
    # The hair grazes the right edge. Keep the cambered stick clear
    # for the whole travel of the bow, including the tallest lift.
    hair = 1.028 * X - 0.353 * Y
    block(s, "Horsehair", hair, (X, Y, Z), (0.003, 0.029, 1.071), SILVER)
    block(s, "Frog", hair + 0.061 * X - 1.023 * Z,
          (X, Y, Z), (0.067, 0.043, 0.121), INK, 0.013)
    for i in (-1, 1):
        s.gem("Eye", hair + 0.061 * X + 0.043 * i * Y - 1.023 * Z,
              i * Y, X, (0.029, 0.009, 0.029), OPAL, 12)
    rows = []
    for i in range(25):
        z = i / 12 - 1
        c = hair + X * (0.073 + 0.049 * z * z) + Z * z * 1.087
        rows.append([c + polar(j * tau / 8) * (0.021 - z * 0.007) for j in range(8)])
    s.loft("Camber", rows, NACRE)
    block(s, "Head", hair + 0.061 * X + 1.069 * Z,
          (X, Y, Z), (0.071, 0.033, 0.041), GOLD, 0.017)
    for i in range(13):
        p = hair + X * 0.101 + Z * (0.017 * i - 0.897)
        s.wire("Lapping", [p + polar(tau * j / 12) * 0.027 for j in range(12)],
               0.0071, GOLD, 5, True)


def create(s):
    base(s)
    plate(s)
    bow(s)
