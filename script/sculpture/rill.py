"""A growing sheet with three orders of ripples along its margin."""

from math import cos, sin, tau

from studio import NACRE, OPAL, X, Y, Z


def surface(a, t):
    # Circular sections stay nested in the horizontal plane. The longer rim
    # has room to ripple without crossing either of the two inner octaves.
    r = 0.117 + 0.914 * t
    r *= 1 + 0.101 * sin(5 * a + 0.68) * t**1.5 + 0.067 * cos(9 * a) * t**3
    u = a + 0.37 * t + 0.123 * sin(3 * a - 1.4 * t)
    bend = 0.184 * sin(2 * u - 0.6) * t
    bend += 0.211 * sin(5 * u - 1.96 * t) * t**1.4
    bend += 0.103 * sin(13 * u + 2.316 * t) * t**3
    bend += 0.061 * sin(31 * u + 5.79 * t) * t**7
    height = 0.349 * t - 0.203 + 0.087 * sin(7.17 * t) + bend
    return X * (1.15 * r * cos(a)) + Y * height + Z * (0.91 * r * sin(a))


def create(s):
    n, m = (120, 10) if s.draft else (336, 24)
    skin = [[surface(tau * i / n, j / m) for i in range(n)] for j in range(m + 1)]
    layers = []
    for side in (1, -1):
        for row in skin[::side]:
            layers.append([p + side * 0.008 * Y for p in row])
    s.tag(1)
    sheet = s.loft("Ruffled membrane", layers, NACRE, True, True)
    for edge in sheet.data.edges:
        a, b = edge.vertices
        if a // n == b // n and a // n in (0, m, m + 1, 2 * m + 1):
            edge.use_edge_sharp = True
    if not s.draft:
        s.tag(2)
        s.wire("Cilia", skin[-1], 0.0076, OPAL, 6, True, Y)
        s.wire("Throat", skin[0], 0.0091, OPAL, 6, True, Y)
