"""Caracole. A chess knight and the prancing fairground horse hidden inside."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z


def oval(c, axis, w, d, n=12):
    if w == 0:
        return [c]
    return [c + w*axis*cos(tau*i/n) + d*Z*sin(tau*i/n) for i in range(n)]


def knight(s):
    s.tag(0)
    s.lathe("Socle", [
        (0, 0.01), (0.361, 0.01), (0.391, 0.031), (0.391, 0.063),
        (0.361, 0.087), (0.317, 0.097), (0.319, 0.123), (0.267, 0.169),
        (0.247, 0.207), (0.251, 0.237), (0, 0.237),
    ], SILVER, 24)
    s.belt("Gilt", 0.353, 0.091, 0.013, GOLD, 24, 5)
    s.belt("Collar", 0.251, 0.219, 0.019, GOLD, 24, 5)

    s.tag(1)
    throat = [
        (0., 0.201, 0.236, 0.231),
        (-0.031, 0.301, 0.241, 0.213),
        (-0.087, 0.407, 0.23, 0.183),
        (-0.147, 0.577, 0.201, 0.153),
        (-0.149, 0.757, 0.17, 0.131),
        (-0.091, 0.907, 0.163, 0.117),
        (0.017, 1.003, 0.137, 0.11),
        (0.037, 1.09, 0., 0.),
    ]
    s.loft("Arch", [oval(x*X+y*Y, X, w, d) for x, y, w, d in throat], SILVER, True)
    head = [
        (-0.063, 0.931, 0.091, 0.087), (0.027, 0.921, 0.153, 0.109),
        (0.139, 0.894, 0.153, 0.137), (0.233, 0.859, 0.103, 0.107),
        (0.351, 0.811, 0.083, 0.077), (0.419, 0.771, 0.083, 0.089),
        (0.471, 0.751, 0.053, 0.071), (0.493, 0.739, 0., 0.),
    ]
    s.loft("Head", [oval(x*X+y*Y, (Y+0.21*X), h, d) for x, y, h, d in head],
           SILVER, True)
    s.wire("Muzzle band", oval(0.377*X+0.797*Y, 0.53*X+Y, 0.089, 0.083),
           0.013, GOLD, 5, True, X)
    s.wire("Crest", [x*X+y*Y for x, y in [
        (-0.19, 0.303), (-0.32, 0.447), (-0.373, 0.647), (-0.339, 0.807),
        (-0.287, 0.943), (-0.201, 1.031), (-0.077, 1.081), (0.07, 1.061),
    ]], [0., 0.107, 0.091, 0.099, 0.097, 0.091, 0.077, 0.019], ENAMEL)
    for i in range(7):
        a = i*0.31-0.27
        root = 0.01*X + 0.657*Y + 0.331*(-cos(a)*X+sin(a)*Y)
        s.wire("Lock", [
            root, root-0.069*X+0.043*Y, root-0.169*X+0.059*Y, root-0.211*X,
        ], [0.041, 0.063, 0.059, 0.], GOLD if i%3==1 else ENAMEL, 7)
    for h in (-1, 1):
        s.gem("Ear", X*0.049+Y*1.067+Z*(h*0.071), Y+0.071*X+h*0.221*Z,
              X, (0.047, 0.129, 0.037), SILVER, 7)
        for name, x, y, z, r, finish in [
            ("Knot", 0.109, 0.847, 0.13, 0.043, GOLD),
            ("Eye", 0.187, 0.94, 0.113, 0.031, INK),
            ("Glint", 0.201, 0.943, 0.127, 0.011, OPAL),
            ("Nostril", 0.433, 0.781, 0.087, 0.019, INK),
        ]:
            s.gem(name, x*X+y*Y+h*z*Z, Y, X, (r, r*0.91, r*0.713), finish, 6)
        s.wire("Halter", [
            0.049*X+1.031*Y+h*0.083*Z, 0.109*X+0.931*Y+h*0.131*Z,
            0.109*X+0.847*Y+h*0.137*Z, 0.177*X+0.823*Y+h*0.127*Z,
            0.387*X+0.777*Y+h*0.081*Z,
        ], 0.011, GOLD, 5)


def charger(s):
    s.tag(2)
    trunk = [
        (-1.27, 0.161, 0., 0.), (-1.159, 0.143, 0.161, 0.137),
        (-1.031, 0.137, 0.249, 0.223), (-0.917, 0.153, 0.237, 0.217),
        (-0.73, 0.143, 0.213, 0.189), (-0.593, 0.127, 0.203, 0.207),
        (-0.351, 0.121, 0.247, 0.239), (-0.117, 0.137, 0.271, 0.239),
        (0.061, 0.193, 0.219, 0.217), (0.197, 0.247, 0.141, 0.143),
        (0.261, 0.259, 0., 0.),
    ]
    s.loft("Barrel", [oval(x*X+y*Y, Y, h, w) for x, y, h, w in trunk], SILVER, True)
    s.loft("Saddle", [oval(x*X+y*Y, Y, h, w) for x, y, h, w in [
        (-0.893, 0.231, 0.221, 0.213), (-0.783, 0.193, 0.217, 0.241),
        (-0.589, 0.171, 0.201, 0.267), (-0.417, 0.211, 0.191, 0.259),
        (-0.353, 0.247, 0.203, 0.217),
    ]], NACRE, True)
    for x in (-0.809, -0.417):
        s.wire("Piping", oval(x*X+0.199*Y, Y, 0.217, 0.253), 0.017, GOLD, 5, True, X)

    s.tag(3)
    for i in (-1, 0, 1):
        s.wire("Plume", [
            -1.119*X+0.257*Y, -1.36*X+0.36*Y+i*0.071*Z,
            -1.457*X+0.231*Y+i*0.081*Z, -1.53*X+0.061*Y+i*0.097*Z,
            -1.717*X+i*0.1147*Y+i*0.09*Z, -1.877*X+(0.169+i*0.117)*Y,
        ], [0.031, 0.099, 0.109, 0.093, 0.061, 0.], GOLD if i==1 else ENAMEL)

    for i, x in enumerate((0., -1.031)):
        for j, h in enumerate((-1, 1)):
            s.tag(4, i, j)
            z = h*0.137*Z
            hip = x*X+0.139*Y+z
            if i:
                knee = hip+(0.061+h*0.171)*X-0.517*Y
                foot = knee+(-0.169+h*0.251)*X-0.487*Y
            else:
                knee = hip+(0.317+h*0.163)*X-0.403*Y
                foot = knee+(-0.111+h*0.271)*X-(0.383-h*0.121)*Y
            s.wire("Leg", [
                hip, hip.lerp(knee, 0.379), hip.lerp(knee, 0.823),
                knee, knee.lerp(foot, 0.233), knee.lerp(foot, 0.817), foot,
            ], [0.127, 0.117, 0.063, 0.077, 0.051, 0.037, 0.057], SILVER, 8)
            s.wire("Shoe", [foot+0.027*Y, foot+0.041*X-0.081*Y],
                   [0.053, 0.097], GOLD, 8)
    s.tag(5)
    s.wire("Pole", [-0.577*X+a*Y for a in (-1.5, 1.5)], 0.039, GOLD, 8)
    for y in (0.62, 1.417):
        s.gem("Collar", -0.577*X+y*Y, Y, X, (0.081, 0.163, 0.081), GOLD)


def create(s):
    knight(s)
    charger(s)
