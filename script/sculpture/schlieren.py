"""Schlieren. A research aircraft with swept wings and twin exhausts."""

from math import cos, pi, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z


def section(x, y, z, h, w, n=16):
    p = X*x + Y*y + Z*z
    return [p + h*Y*cos(tau*k/n) + w*Z*sin(tau*k/n) for k in range(n)] if h else [p]


def fuselage(s):
    s.tag(0)
    profile = [
        (-1.779, 0.019, 0., 0.), (-1.671, 0.021, 0.051, 0.059),
        (-1.41, 0.019, 0.103, 0.119), (-0.937, 0.011, 0.151, 0.259),
        (-0.427, 0., 0.171, 0.277), (0.013, 0., 0.157, 0.239),
        (0.41, 0., 0.143, 0.173), (0.829, 0., 0.119, 0.151),
        (1.117, 0., 0.093, 0.113), (1.581, -0.013, 0.033, 0.039),
        (1.921, -0.027, 0., 0.),
    ]
    s.loft("Keel", [section(x, y, 0, h, w) for x, y, h, w in profile], SILVER, True)
    spine = [
        (-1.391, 0.081, 0., 0.), (-0.951, 0.139, 0.061, 0.089),
        (-0.039, 0.161, 0.077, 0.097), (0.429, 0.171, 0.091, 0.117),
        (0.737, 0.147, 0.093, 0.113), (1.013, 0.069, 0.039, 0.081),
        (1.113, 0.063, 0., 0.),
    ]
    s.loft("Ridge", [section(x, y, 0, h, w) for x, y, h, w in spine], ENAMEL, True)
    glass = [
        (0.097, 0.187, 0., 0.), (0.251, 0.191, 0.071, 0.101),
        (0.463, 0.197, 0.113, 0.119), (0.671, 0.187, 0.119, 0.119),
        (0.837, 0.137, 0.111, 0.097), (1.017, 0.087, 0.059, 0.061),
        (1.171, 0.039, 0., 0.),
    ]
    s.tag(1)
    s.loft("Glass", [section(x, y, 0, h, w) for x, y, h, w in glass], INK, True)
    for x, y, h, w in (glass[2], glass[4]):
        s.wire("Frame", section(x, y, 0, h+0.003, w+0.003), 0.009,
               GOLD, sides=6, closed=True, axis=X)

def foil(x, y, z, chord, thick, up=Y):
    p = X*x + Y*y + Z*z
    return [p + u*X*chord + v*up*thick for u, v in [
        (-1, 0.), (-0.43, 0.53), (0.417, 1.), (0.953, 0.51),
        (1., 0.), (0.953, -0.461), (0.417, -0.731), (-0.43, -0.31),
    ]]


def aerofoils(s, i, z):
    profile = [
        (-0.339, 0., 0.131, 1.031, 0.061),
        (-0.437, 0., 0.491, 0.813, 0.057),
        (-0.487, 0.011, 0.689, 0.621, 0.043),
        (-0.613, 0.017, 1.057, 0.399, 0.039),
        (-0.793, 0.009, 1.561, 0.173, 0.021),
        (-0.813, 0.007, 1.619, 0.117, 0.017),
    ]
    s.tag(2, i)
    s.loft("Delta", [foil(x, y, z*w, a, b) for x, y, w, a, b in profile], SILVER)
    rail = [X*(x+a*0.953) + Y*(y+b*0.439) + Z*(z*w) for x, y, w, a, b in profile]
    s.wire("Edge", rail, 0.011, GOLD, sides=7, axis=Y)
    s.tag(3, i)
    s.loft("Flap", [
        foil(-1.107, 0., z*0.691, 0.117, 0.021),
        foil(-1.091, 0.019, z*1.051, 0.093, 0.021),
        foil(-1.053, 0.011, z*1.391, 0.071, 0.013),
    ], ENAMEL)
    s.tag(4, i)
    s.loft("Stabilizer", [
        foil(-1.191, 0.097, z*0.367, 0.497, 0.033, z*Z),
        foil(-1.31, 0.361, z*0.429, 0.277, 0.021, z*Z),
        foil(-1.477, 0.637, z*0.517, 0.149, 0.013, z*Z),
    ], NACRE)
    s.loft("Canard", [
        foil(0.793, 0.031, z*0.101, 0.251, 0.017),
        foil(0.559, 0.057, z*0.651, 0.079, 0.011),
    ], OPAL)
    s.wire("Tip", [X*x + 0.007*Y + z*1.613*Z for x in (-0.937, -0.771, -0.679)],
           [0.017, 0.021, 0.], EMBER if i else OPAL, sides=8)


def nacelle(s, i, z):
    s.tag(5, i)
    c = z*0.347
    profile = [
        (-1.641, 0.103, 0.107), (-1.531, 0.147, 0.137),
        (-1.079, 0.159, 0.147), (-0.271, 0.131, 0.137),
        (0.319, 0.111, 0.107),
    ]
    s.loft("Engine", [section(x, -0.057, c, h, w) for x, h, w in profile],
           ENAMEL, True)
    s.loft("Intake lip", [section(x, -0.057, c, r, r) for x, r in [
        (0.271, 0.113), (0.351, 0.111), (0.357, 0.097), (0.27, 0.089),
    ]], SILVER, True, closed=True)
    s.loft("Intake", [section(x, -0.057, c, 0.097, 0.097)
                      for x in (0.313, 0.329)], INK)
    s.tag(6, i)
    s.loft("Nozzle", [section(x, -0.057, c, r, r) for x, r in [
        (-1.571, 0.139), (-1.741, 0.103), (-1.739, 0.091), (-1.593, 0.091),
    ]], SILVER, closed=True)
    for j in range(5):
        x = -1.603-j*0.023
        s.wire("Petals", section(x, -0.057, c, 0.133-j*0.005, 0.133-j*0.005),
               0.007, GOLD, sides=5, closed=True, axis=X)
    s.tag(7, i)
    s.loft("Throat", [section(x, -0.057, c, 0.093, 0.093)
                      for x in (-1.733, -1.681)], OPAL)


def create(s):
    fuselage(s)
    for i, z in enumerate((-1, 1)):
        aerofoils(s, i, z)
        nacelle(s, i, z)
