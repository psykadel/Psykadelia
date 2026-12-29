"""Miura. An octagonal solar observatory and steerable parabolic reflector."""

from math import pi, tau

from studio import EMBER, ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, block, polar


def turn(s, title, path, finish, sides=16, smooth=False):
    s.loft(title, [[polar(tau*i/sides+pi/8)*r+Z*z for i in range(sides)]
                   if r else [Z*z] for z, r in path], finish, smooth=smooth)


def bus(s):
    s.tag(0)
    turn(s, "Heat shield", [(-0.83, 0.31), (-0.689, 0.93), (-0.543, 1.009),
                            (-0.483, 1.009)], INK, 8)
    turn(s, "Foil", [(-0.479, 1.021), (-0.433, 1.047), (0.417, 1.047),
                      (0.489, 0.979)], GOLD, 8)
    turn(s, "Faceplate", [(0.451, 1.001), (0.531, 1.001), (0.591, 0.903)], SILVER, 8)
    turn(s, "Black glass", [(0.577, 0.893), (0.617, 0.851)], INK, 8)
    turn(s, "Receiver mounting", [(0.591, 0.317), (0.767, 0.211),
                                   (0.843, 0.213)], GOLD, 12)
    for i in range(8):
        s.tag(0, i)
        u = polar(i*pi/4)
        v = Z.cross(u)
        # Bolts on the deck and segmented thermal blankets around the bus.
        s.gem("Rivet", u*0.857+Z*0.583, Z, u, (0.051, 0.053, 0.053), GOLD, 5)
        for j in (-1, 1):
            block(s, "Blanket", u*0.977+v*(0.181*j)+0.047*Z, (v, Z, u),
                  (0.169, 0.309, 0.021), ENAMEL if i%2 else NACRE)
        if i%2:
            block(s, "Heat pipe", u*1.019+0.069*Z, (v, Z, u),
                  (0.067, 0.497, 0.063), GOLD)
            for j in (-1, 1):
                block(s, "Star tracker", u*1.109+v*(0.191*j)+0.127*Z, (v, Z, u),
                      (0.099, 0.1, 0.159), INK)
                s.gem("Filter", u*1.253+v*(0.191*j)+0.127*Z, u, v,
                      (0.097, 0.081, 0.089), OPAL, 6)
            continue
        s.tag(1, i//2)
        block(s, "Lock", u*1.091-0.151*Z, (v, Z, u),
              (0.257, 0.167, 0.171), INK)
        block(s, "Yoke", u*1.311-0.151*Z, (v, Z, u),
              (0.473, 0.083, 0.107), GOLD)
        for j in (-1, 1):
            block(s, "Socket", u*1.429+v*(0.319*j)-0.151*Z, (v, Z, u),
                  (0.073, 0.141, 0.129), SILVER)
            s.gem("Beacon", u*1.273+0.217*v*j-0.019*Z, Z, u,
                  (0.059, 0.089, 0.051), EMBER, 5)


def antenna(s):
    s.tag(2)
    # Equal radial steps on z = z0 + r^2/(4 f). Four struts
    # converge on the feed, one focal length above the vertex.
    path = [(0.839, 0), (0.867, 0.193), (0.933, 0.411), (1.133, 0.793)]
    f = 0.547
    for i in reversed(range(9)):
        radius = 0.101*i
        path.append((0.871+radius*radius/(4*f), radius))
    turn(s, "Dish", path, SILVER, 32, True)
    circle = [polar(tau*i/32)*0.809+Z*1.167 for i in range(32)]
    s.wire("Rim", circle, 0.027, GOLD, sides=5, closed=True)
    for i in range(4):
        u = polar(i*pi/2+pi/4)
        s.wire("Spar", [u*0.789+Z*1.169, u*0.083+Z*(0.873+f)], 0.019, INK, sides=6)
    turn(s, "Feed", [(1.357, 0.097), (1.479, 0.157), (1.547, 0.119)], GOLD, 12)
    s.gem("Downlink", Z*1.547, Z, X, (0.1, 0.121, 0.1), OPAL)
    for i in range(4):
        s.tag(3, i)
        u = polar(i*pi/2)
        # Short avionic booms on the back plate leave the arrays free.
        s.wire("Boom", [u*0.619-Z*0.733, u*0.879-Z*1.159, u*1.221-Z*1.741],
               [0.053, 0.039, 0.019], SILVER)
        s.gem("Transponder", u*1.221-Z*1.741, Z, X,
              (0.067, 0.071, 0.069), EMBER, 6)


def create(s):
    bus(s)
    antenna(s)
