"""A skimmer seen obliquely over water. One joint at each wing root."""

from math import cos, pi, sin, sqrt, tau

from mathutils import Vector as V
from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, smooth

# Span, costal edge, trailing edge. The hindwing has a deep basal lobe.
FORE = [
    (0.049, 0.153, 0.123),
    (0.11, 0.189, 0.116),
    (0.23, 0.263, 0.096),
    (0.51, 0.341, 0.071),
    (0.713, 0.373, 0.063),
    (0.931, 0.417, 0.127),
    (1.137, 0.443, 0.193),
    (1.307, 0.431, 0.263),
    (1.389, 0.397, 0.331),
    (1.403, 0.371, 0.371),
]
HIND = [
    (0.049, 0.037, -0.011),
    (0.113, 0.031, -0.071),
    (0.241, 0.029, -0.239),
    (0.431, -0.013, -0.369),
    (0.647, -0.091, -0.431),
    (0.893, -0.159, -0.469),
    (1.113, -0.247, -0.507),
    (1.243, -0.327, -0.511),
    (1.317, -0.407, -0.493),
    (1.331, -0.457, -0.457),
]


def blade(section, sign, u, face=1):
    y, high, low = section
    chord = high - low
    camber = (0.091 * u * (1 - u) + 0.021 * sin(4 * pi * u)) * chord
    film = face * min(0.007, chord * 0.137) * 2 * sqrt(max(0, u * (1 - u)))
    z = 0.067 + camber + film + 0.031 * sin(4.21 * (y - 0.049))
    return V((high - chord * u, sign * y, z))


def wing(s, front, sign):
    s.tag(1 if front else 2, 0, sign > 0)
    rows = []
    sections = list(smooth(FORE if front else HIND, 2 if s.draft else 4))
    count = 8 if s.draft else 28
    for row in sections:
        if row[1] - row[2] < 0.001:
            rows.append([blade(row, sign, 0)])
            continue
        ring = []
        for j in range(count):
            u = 0.5 - 0.5 * cos(j * tau / count)
            ring.append(blade(row, sign, u, 1 if j < count // 2 else -1))
        rows.append(ring)
    s.loft("Forewing" if front else "Hindwing", rows, CRYSTAL, True)
    if s.draft:
        return
    # Long costal and dorsal margins, with the nodus at the broadest
    # part of the forewing and a dark pterostigma just before the tip.
    for u in (0.0, 0.163, 0.341, 0.69, 1.0):
        path = [blade(row, sign, u) for row in sections]
        s.wire(
            "Longitudinal",
            path,
            0.0067 if not u else 0.004,
            GOLD if u in (0.0, 0.341) else ENAMEL,
            6,
        )
    for i in range(5, 32, 2):
        path = []
        for u in (0.0, 0.163, 0.34, 0.51, 0.643, 0.881, 1.0):
            v = u * (1.231 + 0.731 * cos(i * 0.67)) + 0.317 * sin(3.17 * u + i)
            k = max(0, int(v))
            a = blade(sections[i + k], sign, u)
            b = blade(sections[i + 1 + k], sign, u)
            path.append(a.lerp(b, v - k))
        s.wire("Crossvein", path, 0.0033, GOLD if i % 6 == 5 else ENAMEL, 5)
    rows = []
    for row in sections[24:29]:
        rows.append(
            [
                blade(row, sign, u) + z * Z
                for u, z in ((0.0, -0.009), (0.0, 0.006), (0.159, 0.006), (0.159, -0.009))
            ]
        )
    s.loft("Pterostigma", rows, EMBER)
    s.gem("Nodus", blade(sections[16], sign, 0.031), X, Y, (0.031, 0.017, 0.014), OPAL)
    s.gem("Socket", blade(sections[2], sign, 0.53), Y, X, (0.041, 0.039, 0.041), GOLD)


def lens(s, sign):
    center = V((0.341, sign * 0.083, 0.073))
    rows = []
    for i in range(13):
        a = i * pi / 12
        pole = center + Z * (0.103 * cos(a))
        if i in (0, 12):
            rows.append([pole])
            continue
        rows.append(
            [
                pole + sin(a) * (0.103 * cos(j * tau / 24) * X + 0.091 * sin(j * tau / 24) * Y)
                for j in range(24)
            ]
        )
    s.loft("Compound eye", rows, SILVER, True)
    rim = [
        center + 0.109 * cos(tau * j / 26) * X + 0.091 * sin(tau * j / 26) * Y for j in range(26)
    ]
    s.wire("Eye band", rim, 0.009, GOLD, 6, True)
    line = [
        V((0.399, sign * 0.027, 0.051)),
        V((0.491, sign * 0.031, 0.097)),
        V((0.509, sign * 0.079, 0.127)),
    ]
    s.wire("Bristle", line, [0.009, 0.006, 0.0], GOLD, 6)
    for i in range(3):
        x = 0.061 - i * 0.077
        tip = V((x, sign * 0.093, 0.017))
        s.gem("Thoracic enamel", tip, Y, X, (0.031, 0.027, 0.069), OPAL)
    s.gem("Face plate", V((0.391, sign * 0.041, -0.017)), Y, X, (0.079, 0.063, 0.047), ENAMEL, 12)


def skimmer(s):
    s.tag(0)
    body = [
        (-0.193, 0.0, 0.0, 0.017),
        (-0.131, 0.061, 0.053, 0.007),
        (-0.017, 0.093, 0.094, 0.011),
        (0.079, 0.117, 0.123, 0.0),
        (0.163, 0.103, 0.117, 0.0),
        (0.207, 0.081, 0.071, 0.007),
        (0.263, 0.057, 0.061, 0.029),
    ]
    rows = []
    sides = 12 if s.draft else 24
    for x, radius, height, z in smooth(body, 2 if s.draft else 4):
        rows.append(
            [
                V((x, radius * cos(j * tau / sides), z + height * sin(j * tau / sides)))
                for j in range(sides)
            ]
            if radius
            else [V((x, 0, z))]
        )
    s.loft("Thorax", rows, ENAMEL, True)
    s.gem("Mask", 0.319 * X + 0.031 * Z, Z, X, (0.127, 0.123, 0.131), GOLD, 16)
    for side in (-1, 1):
        if s.draft:
            s.gem("Eye", V((0.341, side * 0.081, 0.081)), Z, X, (0.109, 0.109, 0.097), OPAL, 16)
        else:
            lens(s, side)
        for i in range(3):
            shoulder = V((0.179 - i * 0.081, side * 0.049, -0.047))
            knee = V((0.253 - i * 0.149, side * (0.093 + i * 0.043), -0.141))
            ankle = V((0.197 - i * 0.049, side * (0.121 + i * 0.031), -0.199 - i * 0.033))
            end = ankle + V((0.071, -side * 0.071, -0.041))
            s.wire(
                "Basket", [shoulder, knee, ankle, end], [0.017, 0.013, 0.009, 0.003], INK, 7, axis=Y
            )
            if not s.draft:
                s.gem("Knee", knee, X, Y, (0.016, 0.016, 0.017), GOLD)
                s.wire(
                    "Spur",
                    [knee, knee + V((-0.029, 0.019 * side, -0.017))],
                    [0.009, 0.0],
                    GOLD,
                    6,
                    axis=Y,
                )


def tail(s):
    bounds = [-0.071, -0.151, -0.253, -0.407, -0.58, -0.759, -0.931, -1.089, -1.23, -1.341, -1.397]
    widths = [0.067, 0.071, 0.053, 0.039, 0.037, 0.039, 0.041, 0.051, 0.049, 0.037, 0.023]
    for i in range(10):
        s.tag(3, i)
        start, end = bounds[i : i + 2]
        width, cap = widths[i : i + 2]
        rows = []
        for u, m in [(-0.031, 0.837), (0.09, 1.0), (0.77, 0.941), (0.99, 1.0), (1.049, 0.83)]:
            x = start + (end - start) * u
            r = m * (width + (cap - width) * u)
            rows.append(
                [
                    V(
                        (
                            x,
                            r * cos(tau * j / 12),
                            0.051 * x * x + 0.017 + 0.911 * r * sin(tau * j / 12),
                        )
                    )
                    for j in range(12)
                ]
            )
        s.loft("Abdomen", rows, ENAMEL, True)
        if s.draft:
            continue
        s.wire("Abdominal belt", rows[3], 0.006, GOLD, 6, True, X)
        for sign in (-1, 1):
            x = 0.631 * start + 0.369 * end
            r = width * 0.731 + cap * 0.269
            anchor = V((x, sign * r * 0.51, 0.051 * x * x + 0.017 + r * 0.671))
            s.gem("Spot", anchor, Z, X, ((start - end) * 0.297, 0.29 * r, 0.371 * r), OPAL)
            if i == 9:
                pts = [
                    V((end, 0.009 * sign, 0.111)),
                    V((end - 0.049, 0.019 * sign, 0.129)),
                    V((end - 0.083, 0.011 * sign, 0.119)),
                ]
                s.wire("Clasper", pts, [0.014, 0.009, 0.003], GOLD, 6, axis=Y)


def create(s):
    skimmer(s)
    tail(s)
    for sign in (-1, 1):
        wing(s, True, sign)
        wing(s, False, sign)
