"""A paired cleft of suspended crystals, chipped against their growth axes."""

from math import cos, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, bearing


def crystal(s, sign, axis, base, size, name, finish, count):
    # A fracture across the near side removes most of a triangular face
    # and leaves bright polished edges on the remaining facets.
    v = axis.normalized()
    u = X.cross(v).normalized()
    w = v.cross(u)
    rings = []
    profile = [(0.0, 0.0), (0.157, 0.67), (0.303, 1.0), (0.681, 0.891), (0.871, 0.613), (1.0, 0.0)]
    for j, (height, radius) in enumerate(profile):
        center = base + axis * height
        if not radius:
            rings.append([center])
            continue
        row = []
        for i in range(count):
            angle = tau * i / count + 0.317 * sign
            edge = (u * cos(angle) + w * sin(angle)) * (1 + 0.129 * cos(5.1 * angle))
            rake = 0.051 * sin(angle + 0.57 * j) + 0.043 * cos(2 * angle - 1.3 * j)
            row.append(center + axis * rake + edge * (radius * size))
        rings.append(row)
    s.loft(name, rings, finish)


def create(s):
    for side in (-1, 1):
        upper = side == 1
        direction = side * Y
        s.tag(2 if upper else 1)
        origin = (0.079 if upper else 0.043) * direction + side * X * 0.061
        crystal(
            s,
            side,
            direction * 1.499 - side * X * 0.083,
            origin,
            0.093,
            "Hematite" if upper else "Oxide",
            CRYSTAL if upper else ENAMEL,
            6 if upper else 7,
        )
        for j in range(3):
            a = j * tau / 3 + (1.73 if upper else 0.73)
            root = direction * (0.237 + 0.091 * j) + 0.079 * bearing(a)
            span = direction * (0.79 + 0.131 * j) - bearing(a) * 0.026
            crystal(
                s,
                side,
                span,
                root,
                0.046 if j == 0 else 0.031,
                "Secondary growth",
                INK if j == 2 else GOLD,
                5,
            )
        if s.draft:
            continue
        s.tag(2 if upper else 1, 0, 1)
        for j in range(5):
            a = j * tau / 5
            curve = []
            for i in range(14):
                t = i / 13
                r = 0.101 - 0.039 * cos(5.31 * t + 0.47) + 0.013 * sin(j * 1.71)
                shift = 0.167 + 0.771 * t + j * 0.047
                curve.append(shift * direction + r * bearing(a + 3.91 * t))
            finish = (OPAL if upper else EMBER) if j == 2 else GOLD
            widths = [0.001 + 0.0047 * sin(0.5 * tau * i / 13) for i in range(14)]
            s.wire("Helical inclusion", curve, widths, finish, 5, axis=Y)
        for i in range(3):
            s.tag(2 if upper else 1, i, 2)
            ray = bearing(1.19 + i * tau / 3)
            c = direction * (0.171 + 0.129 * i) + ray * 0.131
            s.gem(
                "Satellite crystal",
                c,
                direction + 0.21 * ray,
                ray,
                (0.026, 0.079, 0.019),
                SILVER if i == 1 else (OPAL if upper else EMBER),
                5,
            )
