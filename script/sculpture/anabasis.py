"""An uphill roller with diverging rails, a double cone and eight trestles."""

from math import cos, sin, sqrt, tau

from studio import ENAMEL, GOLD, LAPIS, OPAL, SILVER
from studio import X, Y, Z, block, polar


RADIUS = 0.543
SLOPE = 0.713
OPENING = 0.333
DIVERGENCE = 0.243
WIRE = 0.021


def rail(x, side):
    return X * x + Z * side * (OPENING + DIVERGENCE * x)


def roller(s):
    # Rest pose at x = 0. The two sloping faces are tangent to both
    # round rails. The shader rolls them together about the Z axis.
    s.tag(1)
    y = (RADIUS + WIRE * sqrt(1 + SLOPE**2) - SLOPE * OPENING)
    origin = Y * y / sqrt(1 - (SLOPE * DIVERGENCE)**2)
    rings = [
        (0, RADIUS - 0.003), (0.009, RADIUS - SLOPE * 0.009),
        (0.723, RADIUS - SLOPE * 0.723), (0.731, 0.019), (0.739, 0),
    ]
    rows = []
    count = 112 if not s.draft else 32
    for z, radius in [(-z, r) for z, r in reversed(rings[1:])] + rings:
        c = origin + z * Z
        rows.append([c + radius * polar(tau * i / count) for i in range(count)]
                    if radius else [c])
    s.loft("Spindle", rows, LAPIS, True)
    for side in (-1, 1):
        tip = origin + side * Z * 0.747
        s.gem("Axle", tip, side * Z, X, (0.039, 0.113, 0.039), GOLD, 12)
        s.gem("Fire", tip + side * Z * 0.091, side * Z, X, (0.024, 0.057, 0.024), OPAL, 10)
        if s.draft:
            continue
        for z, finish in [(0.023, GOLD), (0.039, OPAL), (0.643, GOLD)]:
            radius = RADIUS - SLOPE * z
            path = [origin + Z * side * z + radius * polar(tau * i / count) for i in range(count)]
            s.wire("Fillet", path, 0.006, finish, 8, True)


def trestle(s, point, i, side):
    s.tag(0, i, int(side > 0))
    base = point - 0.473 * Y
    rows = []
    for z, r in [(0, 0.041), (0.043, 0.037), (0.093, 0.023),
                 (0.317, 0.013), (0.391, 0.019), (0.437, 0.031), (0.453, 0.017)]:
        rows.append([base + z * Y + r * (cos(tau*j/12)*X + sin(tau*j/12)*Z)
                     for j in range(12)])
    s.loft("Baluster", rows, ENAMEL, True)
    for z, finish in [(0.047, GOLD), (0.417, OPAL)]:
        c = base + z * Y
        s.wire("Collar", [c + 0.031 * (cos(tau*j/24)*X + sin(tau*j/24)*Z)
                          for j in range(24)], 0.0071, finish, 8, True, Y)
    s.gem("Pendant", base - 0.069 * Y, -Y, X, (0.033, 0.097, 0.033), GOLD)
    s.gem("Lamp", base - 0.113 * Y, -Y, X, (0.023, 0.047, 0.023), OPAL)


def create(s):
    roller(s)
    for side in (-1, 1):
        s.tag(0, 0, int(side > 0))
        ends = [rail(x, side) for x in (-1.171, 1.171)]
        s.wire("Running surface", ends, WIRE, SILVER, 24)
        s.wire("Sill", [p - Y * 0.473 for p in ends], 0.021, GOLD, 12)
        s.wire("Wire", [p - Y * 0.529 for p in ends], 0.005, OPAL, 8)
        for p in ends:
            s.gem("Finial", p, Y, X, (0.049, 0.071, 0.049), GOLD, 12)
        for i in range(8):
            x = 2.282 * i / 7 - 1.141
            p = rail(x, side)
            trestle(s, p, i, side)
            if i:
                a = rail(x - 2.282 / 7, side) - Y * 0.451
                b = p - Y * 0.451
                path = [a.lerp(b, k/20) + 0.17 * sin(tau*k/40) * Y for k in range(21)]
                s.wire("Spring", path, 0.009, GOLD)
            if side == 1:
                c = X * x - 0.467 * Y
                block(s, "Tie", c, (X, Y, Z), (0.023, 0.017, p.z), ENAMEL, 0.005)
