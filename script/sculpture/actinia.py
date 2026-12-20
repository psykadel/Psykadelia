"""Jewel anemone. Four radiating crowns with rounded, buoyant tips."""

from math import cos, sin, tau

from studio import ENAMEL, NACRE, OPAL, Z, polar


def cup(s):
    rows = []
    profile = [
        (0.0, -0.451),
        (0.211, -0.429),
        (0.297, -0.371),
        (0.283, -0.327),
        (0.231, -0.197),
        (0.277, -0.132),
        (0.439, -0.103),
        (0.481, -0.074),
        (0.513, -0.033),
        (0.487, 0.001),
        (0.411, 0.038),
        (0.291, 0.057),
        (0.202, 0.071),
        (0.149, 0.091),
        (0.117, 0.131),
        (0.087, 0.119),
        (0.068, 0.087),
        (0.047, 0.051),
        (0.031, 0.019),
        (0.0, -0.071),
    ]
    n = 96 if s.draft else 192
    for r, z in profile:
        if not r:
            rows.append([z * Z])
            continue
        rim = []
        for i in range(n):
            a = tau * i / n
            flute = sin(24 * a + 2 * z)
            fold = cos(6 * a + 4 * r)
            mouth = 1.0 if r < 0.16 else 0.0
            width = r * (1 + 0.034 * flute + 0.031 * fold - 0.269 * mouth * cos(2 * a))
            height = z + 0.013 * fold + 0.007 * flute
            rim.append(width * polar(a) + height * Z)
        rows.append(rim)
    s.loft("Corolla", rows, ENAMEL, True)


def polyp(s, ring, i, n):
    a = (i + ring * 0.331) * tau / n
    root = 0.197 + 0.087 * ring
    curl = 0.033 * cos(i * 14.912 + ring)
    reach = 0.113 + 0.113 * ring + 0.043 * sin(7 * a + ring)
    height = 0.331 + 0.187 * sin(0.779 + 1.191 * ring) + 0.077 * cos(17 * a + 1.341 * ring)
    start = 0.003 - 0.011 * ring
    radius = 0.025 + 0.003 * ring + 0.004 * sin(a * 11 + ring)
    side = Z.cross(polar(a))
    points, radii = [], []
    steps = 7 if s.draft else 17
    for j in range(steps + 1):
        t = j / steps
        width = root + reach * t + 0.033 * sin(4.1 * t) * t
        z = start + height * t + 0.087 * sin(3.14 * t) * ring / 3
        x = curl * sin(5.171 * t) * t + 0.021 * t * sin(6.0 * a)
        points.append(width * polar(a) + z * Z + x * side)
        radii.append(0.026 - 0.013 * t + 0.004 * sin(t * 6.283))
    tip = points[-1]
    v = (tip - points[-2]).normalized()
    for d, k in (
        (0.29, 0.487),
        (0.67, 0.831),
        (1.19, 1.0),
        (1.61, 0.937),
        (1.97, 0.713),
        (2.201, 0.427),
        (2.297, 0.0),
    ):
        points.append(tip + d * radius * v)
        radii.append(radius * k)
    s.tag(ring + 1, (i * 7 + ring * 5) % 12)
    sides = 5 if s.draft else 8
    obj = s.wire("Bulb", points, radii, NACRE if ring % 2 else OPAL, sides, axis=side)
    progress = obj.data.attributes.new("path_u", "FLOAT", "POINT")
    for idx, val in enumerate(progress.data):
        val.value = (idx // sides) / (len(points) - 1)


def create(s):
    cup(s)
    for ring, n in enumerate((18, 30, 42, 54)):
        for i in range(n):
            polyp(s, ring, i, n)
