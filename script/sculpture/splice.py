"""Splice. A two-track machine with changing supply and take-up diameters.

The +Z face looks towards the listener. The capstan pays out a constant
length per second. The shader draws the tape between the two guide posts
and turns the spools about the centers used here.
"""

from math import cos, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z, block, polar

SPOOL, OXIDE, GUIDE, HEAD = 1, 2, 3, 4
SCALE, NEEDLE, KEY, LAMP, WINDOW = 5, 6, 7, 8, 9


def drum(s, name, p, profile, finish, count=32, hollow=False):
    s.loft(
        name,
        [[p + radius*polar(tau*j/count) + Z*z for j in range(count)]
         for radius, z in profile],
        finish, smooth=True, closed=hollow,
    )


def slab(s, name, p, size, finish, bevel=0):
    block(s, name, p, (X, Y, Z), size, finish, bevel)


def wheel(s, n, side):
    c = side*0.699*X + 0.237*Y
    s.tag(SPOOL, n)
    drum(s, "Platter", c, [(0.523, -0.129), (0.574, -0.115),
                           (0.581, -0.103), (0.547, -0.093)], INK, 48)
    s.tag(OXIDE, n)
    drum(s, "Oxide pack", c, [(0.511, -0.089), (0.52, -0.081),
                             (0.52, 0.079), (0.507, 0.084)], NACRE, 64)
    s.tag(SPOOL, n)
    drum(s, "Front rim", c, [
        (0.594, 0.107), (0.604, 0.123), (0.594, 0.143),
        (0.537, 0.143), (0.531, 0.131), (0.541, 0.107),
    ], SILVER, 64, True)
    drum(s, "Hub", c, [(0.157, -0.103), (0.173, 0.077),
                       (0.203, 0.121), (0.187, 0.153)], SILVER)
    drum(s, "Collar", c, [(0.171, 0.137), (0.153, 0.167), (0.114, 0.179)], INK)
    drum(s, "Nut", c, [(0.094, 0.159), (0.086, 0.181), (0.079, 0.203)], GOLD, 12)
    drum(s, "Pin", c, [(0.039, 0.199), (0.033, 0.217)], INK, 12)
    for k in range(3):
        angle = k*tau/3
        u = polar(angle)
        v = X*(-u.y) + Y*u.x
        s.tag(SPOOL, n, k+1)
        section = []
        for r, w, dx in [
            (0.13, 0.137, 0.), (0.229, 0.117, 0.031),
            (0.371, 0.061, 0.051), (0.473, 0.067, 0.037),
            (0.519, 0.107, 0.021), (0.551, 0.161, 0.),
        ]:
            section.append([c + r*u + (dx+w*x)*v + z*Z
                            for x, z in [(-1, 0.106), (1, 0.106),
                                          (1, 0.139), (-1, 0.139)]])
        s.loft("Swept flange", section, SILVER, bevel=0.004)
        s.wire("Etching", [c + r*u + h*v + 0.141*Z for r, h in [
            (0.213, 0.021), (0.273, 0.039), (0.363, 0.051),
            (0.493, 0.033), (0.529, 0.013),
        ]], 0.009, GOLD, 5)
        drum(s, "Rivet", c+u*0.567, [(0.017, 0.14), (0.013, 0.15)], INK, 8)
        s.tag(WINDOW, n, k)
        drum(s, "Jewel", c+u*0.237+v*0.031,
             [(0.044, 0.141), (0.031, 0.157)], OPAL, 12)
    s.tag(GUIDE, n)
    p = side*1.237*X - 0.421*Y
    drum(s, "Guide", p, [(0.089, -0.147), (0.071, -0.089),
                         (0.071, 0.111), (0.073, 0.123)], SILVER, 20)
    drum(s, "Retainer", p, [(0.089, 0.111), (0.081, 0.149),
                             (0.073, 0.153)], GOLD, 20)
    drum(s, "Lock", p, [(0.037, 0.149), (0.031, 0.169)], INK, 8)


def level(s, n, side):
    p = X*(side*0.819) - Y*0.677
    s.tag(0)
    slab(s, "Meter bezel", p-Z*0.127, (0.326, 0.147, 0.067), GOLD, 0.029)
    slab(s, "Meter recess", p-Z*0.063, (0.301, 0.129, 0.017), INK, 0.013)
    s.tag(SCALE, n)
    slab(s, "Scale", p-Z*0.051, (0.28, 0.109, 0.009), EMBER, 0.006)
    s.tag(NEEDLE, n)
    pivot = p-0.093*Y
    slab(s, "Needle", pivot+0.093*Y-Z*0.031, (0.006, 0.093, 0.004), INK)
    drum(s, "Moving coil", pivot, [(0.031, -0.039), (0.029, -0.017)], INK, 12)


def transport(s):
    s.tag(HEAD)
    slab(s, "Head stack", -0.392*Y-0.018*Z, (0.386, 0.097, 0.157), INK, 0.031)
    for j in range(3):
        s.tag(HEAD, j)
        p = (j-1)*0.221*X - 0.397*Y
        slab(s, "Permalloy", p+0.053*Z, (0.093, 0.092, 0.093), SILVER, 0.013)
        slab(s, "Gap", p+0.151*Z, (0.013, 0.083, 0.009), INK, 0.006)
        for side in (-1, 1):
            drum(s, "Bolt", p+side*0.051*X, [(0.021, 0.149), (0.014, 0.157)], GOLD, 8)
    for j in range(7):
        c = X*((j-3)*0.107) - Y*0.703
        s.tag(KEY, j)
        slab(s, "Paddle", c-Z*0.081, (0.049, 0.091, 0.098), INK, 0.011)
        s.tag(LAMP, j)
        slab(s, "Light pipe", c+0.049*Y+0.019*Z,
             (0.029, 0.011, 0.006), OPAL if j%2 else EMBER)


def create(s):
    s.tag(0)
    slab(s, "Cabinet", -0.311*Z, (1.424, 0.891, 0.149), INK, 0.063)
    slab(s, "Baffle", -0.163*Z, (1.369, 0.867, 0.017), ENAMEL, 0.016)
    slab(s, "Bridge", -0.497*Y-0.141*Z, (1.267, 0.011, 0.013), GOLD)
    for n, side in enumerate((-1, 1)):
        s.tag(0)
        slab(s, "Veneer", side*1.416*X-0.237*Z,
             (0.051, 0.911, 0.23), LAPIS, 0.031)
        slab(s, "Bead", side*1.371*X-0.031*Z,
             (0.009, 0.871, 0.013), GOLD, 0.004)
        for j in [-1, 1]:
            drum(s, "Foot", side*1.279*X+j*0.751*Y,
                 [(0.073, -0.559), (0.119, -0.468), (0.117, -0.434)], INK, 12)
        p = side*1.229*X-0.693*Y
        drum(s, "Trim", p, [(0.097, -0.141), (0.093, -0.077),
                             (0.081, 0.009), (0.073, 0.013)], INK, 24)
        drum(s, "Knob", p, [(0.073, 0.011), (0.063, 0.034)], SILVER, 24)
        wheel(s, n, side)
        level(s, n, side)
    transport(s)
