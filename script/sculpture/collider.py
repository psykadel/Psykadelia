"""Collider. A removable stave of a two-ended particle detector."""

from studio import EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, block

AXES = (X, Y, Z)


def wedge(s, name, sections, finish):
    # Azimuthal span stays just under one sixteenth of a turn.
    rows = []
    for r, a, z, h in sections:
        p = r * X + z * Z
        u, v = r * a * Y, h * Z
        rows.append([p - u - v, p + u - v, p + u + v, p - u + v])
    s.loft(name, rows, finish)


def create(s):
    s.tag(0)
    wedge(s, "Flux return", [
        (1.117, 0.187, 0.637, 0.631),
        (1.273, 0.187, 0.637, 0.631),
        (1.307, 0.163, 0.637, 0.607),
    ], INK)
    for i in range(4):
        z = 0.163 + 0.317 * i
        s.tag(1, i)
        wedge(s, "Scintillator", [
            (0.823, 0.149, z, 0.123),
            (0.861, 0.181, z, 0.149),
            (1.119, 0.177, z, 0.149),
        ], OPAL)
        wedge(s, "Readout", [
            (1.289, 0.117, z, 0.123),
            (1.339, 0.097, z, 0.091),
        ], ENAMEL)
        block(s, "Bus", 1.341 * X + z * Z, AXES, (0.011, 0.093, 0.033), EMBER)
    s.tag(2)
    for y in (-0.179, 0.179):
        block(s, "Plate", 1.307 * X + y * Y + 0.631 * Z, AXES, (0.037, 0.029, 0.61), SILVER)
        block(s, "Windings", 1.349 * X + y * Y + 0.631 * Z, AXES, (0.013, 0.017, 0.59), GOLD)
    for z in (0.013, 1.251):
        wedge(s, "End cap", [
            (0.949, 0.151, z, 0.031),
            (1.249, 0.169, z, 0.031),
        ], GOLD)
        block(s, "Slot", 1.077 * X + z * Z, AXES, (0.071, 0.097, 0.033), INK)
    for z in (0.207, 1.051):
        block(s, "Strap", 1.359 * X + z * Z, AXES, (0.017, 0.211, 0.031), GOLD)
