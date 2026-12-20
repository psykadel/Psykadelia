"""A rotating smoky prism between two interlocking chased orbits."""

from math import pi, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, polar


def blade(s, index, outer):
    s.tag(3 if outer else 2, index)
    a = tau * (index + (0.5 if outer else 0)) / 12
    sections, keel, edge = [], [], []
    for j in range(15):
        t = j / 14
        f = sin(t * pi) ** 0.81
        if outer:
            angle = a + 0.36 * t * t - 0.061 * sin(pi * t)
            r = 0.54 + (0.48 - 0.082 * (index % 2)) * t
            depth = -0.173 - 0.098 * sin(t * pi) + 0.042 * t
            w = f * (0.111 - 0.073 * t)
        else:
            angle = a - 0.104 * sin(t * pi) - 0.59 * t * t
            r = 0.517 + 0.363 * t + 0.063 * sin(pi * t)
            depth = 0.173 + 0.124 * f - 0.216 * t
            w = f * (0.085 + 0.038 * t)
        u = polar(angle)
        v = polar(angle + pi / 2)
        p = r * u + depth * Z
        if j in (0, 14):
            sections.append([p])
            keel.append(p)
            edge.append(p)
        else:
            normal = 0.71 * Z + 0.07 * v
            sections.append([p + w * v, p + w * normal, p - 0.92 * w * v, p - w * normal])
            keel.append(p + w * normal)
            edge.append(p + w * v)
    s.loft("Exorbitant" if outer else "Waxing knife", sections, ENAMEL if outer else INK)

    if s.draft:
        return
    # Unequal borders catch the light at a different angle from the facets.
    trim = [0.0076 * sin(pi * j / 14) ** 0.38 if 0 < j < 14 else 0 for j in range(15)]
    s.wire("Raised vein", keel, trim, GOLD if not outer else SILVER, 6)
    s.wire("Incised edge", edge, [r * 0.68 for r in trim], GOLD, 5)
    inset = [x * 0.71 + y * 0.29 + Z * 0.001 for x, y in zip(keel, edge)]
    s.wire("Champleve", inset[2:12], 0.0038 if outer else 0.005, OPAL if outer else EMBER, 5)
    # A suspended drop beyond the root of each sickle.
    if outer:
        u, v = polar(a), polar(a + pi / 2)
        s.gem("Suspension", 0.482 * u - 0.15 * Z, u, v, (0.017, 0.04, 0.017), OPAL, 5)


def create(s):
    s.tag(1)
    s.gem("Prism", X * 0, Y, X, (0.223, 0.394, 0.223), CRYSTAL, 7)
    for i in range(12):
        blade(s, i, True)
        blade(s, i, False)
    s.tag(4)
    s.ring("Halo", 0.441, 0.0, 0.016, GOLD)
    s.ring("Zodiac", 0.81, -0.361, 0.009, GOLD)

    if not s.draft:
        s.ring("Flute", 0.437, 0.012, 0.006, OPAL, 96, 6)
        s.ring("Hairline", 0.479, -0.006, 0.005, GOLD, 96, 6)
        s.ring("Halo in relief", 0.772, -0.358, 0.005, SILVER, 128, 5)
        for j in range(48):
            a = j * tau / 48
            u, v = polar(a), polar(a + pi / 2)
            if j % 4 == 0:
                s.gem("Pillar", 0.446 * u + 0.024 * Z, u, v, (0.019, 0.051, 0.015), GOLD, 6)
                s.gem("Onyx", 0.446 * u + 0.036 * Z, u, v, (0.012, 0.024, 0.009), INK, 5)
            else:
                s.wire("Index", [u * 0.456, u * 0.476], 0.0043, GOLD, 5)
            s.tag(5, j % 12, j // 12)
            height = 0.173 if j % 6 == 0 else (0.111 if j % 3 == 0 else 0.052)
            point = u * (0.846 + height * 0.314) - 0.416 * Z
            s.gem("Stalactite", point, u, v, (0.027, height, 0.023), GOLD if j % 3 == 0 else INK, 6)
            s.gem("Pearl", point + 0.023 * Z, u, v, (0.009, height * 0.29, 0.009), OPAL, 5)
            s.tag(4)
