"""Dubplate. Direct drive deck. The audio grooves are cut in the shader."""

from math import cos, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, block, polar

AXES = (X, Y, Z)
PIVOT = 1.237 * X + 0.641 * Y


def lathe(s, name, center, profile, material, count=28, axis=Z, radial=X):
    other = axis.cross(radial)
    rows = []
    for r, h in profile:
        p = center + axis * h
        rows.append([
            p + (r * cos(tau * j / count)) * radial + (r * sin(tau * j / count)) * other
            for j in range(count)
        ] if r else [p])
    s.loft(name, rows, material, True)


def disk(s, name, center, r, d, material, count=28, axis=Z, radial=X):
    bevel = min(d * 0.39, 0.13 * r)
    lathe(s, name, center, [(r - bevel, -d), (r, -d + bevel),
                            (r, d - bevel), (r - bevel, d)], material, count, axis, radial)


def frame(s):
    s.tag(0)
    block(s, "Plinth", 0.205 * X - 0.237 * Z, AXES, (1.566, 1.183, 0.121), CRYSTAL, 0.067)
    block(s, "Brass line", 0.205 * X - 0.143 * Z, AXES, (1.561, 1.177, 0.019), GOLD, 0.018)
    block(s, "Top plate", 0.205 * X - 0.099 * Z, AXES, (1.562, 1.177, 0.041), INK, 0.035)
    for x in (-1.199, 1.576):
        for y in (-1.021, 1.021):
            disk(s, "Isolation foot", x * X + y * Y - 0.389 * Z, 0.129, 0.071, INK)
            disk(s, "Fastener", x * X + y * Y - 0.059 * Z, 0.019, 0.005, SILVER, 12)
    disk(s, "Rotor", -0.013 * Z, 1.069, 0.041, SILVER, 128)
    disk(s, "Slipmat", 0.037 * Z, 1.037, 0.017, INK, 128)
    s.tag(1)
    disk(s, "Lacquer", 0.064 * Z, 0.981, 0.013, ENAMEL, 160)
    disk(s, "Paper label", 0.078 * Z, 0.279, 0.004, NACRE, 96)
    # Read the stationary scale against the spinning label.
    s.tag(0)
    for j in range(96):
        a = tau * j / 96
        at = 1.048 * polar(a)
        block(s, "Index", at + 0.032 * Z, (polar(a), polar(a + tau / 4), Z),
              (0.013, 0.011 if j % 4 else 0.022, 0.005), INK)
    disk(s, "Clamp", 0.093 * Z, 0.103, 0.013, GOLD, 40)
    disk(s, "Center pin", 0.13 * Z, 0.031, 0.044, SILVER)
    disk(s, "Power", -1.136 * X - 0.771 * Y - 0.027 * Z, 0.107, 0.047, GOLD)
    disk(s, "Beacon", -1.136 * X - 0.771 * Y + 0.021 * Z, 0.079, 0.009, EMBER)
    for j in range(2):
        c = (1.12 + 0.201 * j) * X - 0.917 * Y
        disk(s, "Gain", c - 0.007 * Z, 0.079, 0.047, SILVER)
        block(s, "Mark", c + 0.041 * Z + 0.043 * Y, AXES, (0.007, 0.027, 0.004), INK)
    c = 1.557 * X - 0.311 * Y
    block(s, "Pitch slide", c - 0.053 * Z, AXES, (0.051, 0.573, 0.009), ENAMEL)
    block(s, "Knob", c + 0.117 * Y - 0.019 * Z, AXES, (0.093, 0.031, 0.033), SILVER, 0.009)
    for j in range(24):
        s.tag(0, j, 1)
        block(s, "Meter", 1.39 * X + (0.227 - 0.041 * j) * Y - 0.057 * Z, AXES,
              (0.059, 0.011, 0.004), OPAL)


def pickup(s):
    disk(s, "Bearing mount", PIVOT, 0.229, 0.061, ENAMEL, 48)
    disk(s, "Gimbal", PIVOT + 0.079 * Z, 0.163, 0.039, GOLD)
    s.tag(2)
    disk(s, "Pivot", PIVOT + 0.179 * Z, 0.111, 0.081, SILVER)
    disk(s, "Inlay", PIVOT + 0.257 * Z, 0.069, 0.01, INK)
    disk(s, "Bearing", PIVOT + 0.269 * Z, 0.041, 0.007, GOLD)
    axis = (-0.591 * X - 0.807 * Y).normalized()
    side = Z.cross(axis)
    rod = PIVOT + 0.198 * Z
    s.wire("Wand", [rod + u * axis for u in [-0.271, 0.937]], 0.031, SILVER, 16)
    for name, u, r, d, finish in [
        ("Counterweight", -0.219, 0.113, 0.089, INK),
        ("Balance", -0.277, 0.117, 0.013, GOLD),
        ("Bearing trim", 0.139, 0.049, 0.061, CRYSTAL),
        ("Coupling", 0.841, 0.057, 0.049, GOLD),
    ]:
        disk(s, name, rod + u * axis, r, d, finish, 24, axis, side)
    pivot = rod + 1.001 * axis
    block(s, "Shell", pivot, (side, axis, Z), (0.081, 0.144, 0.037), INK, 0.017)
    block(s, "Cartridge", pivot - 0.047 * Z, (side, axis, Z), (0.063, 0.119, 0.033),
          EMBER, 0.013)
    for offset in (-0.041, 0.041):
        disk(s, "Screw", pivot + offset * side + 0.041 * Z, 0.014, 0.007, SILVER, 10)
    s.wire("Lift", [pivot, pivot + 0.141 * side, pivot + 0.217 * side + 0.067 * Z],
           0.017, GOLD, 10, axis=axis)
    s.wire("Cantilever", [pivot - 0.061 * Z, pivot + 0.091 * axis - 0.101 * Z],
           0.008, SILVER, 8, axis=side)
    disk(s, "Diamond", pivot + 0.091 * axis - 0.108 * Z, 0.011, 0.009, OPAL, 12)


def create(s):
    frame(s)
    s.tag(0)
    pickup(s)
