"""Confocal. A whispering gallery cut into 128 silver mirrors."""

from math import cos, sin, tau

from studio import GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, block

A, B, F = 1.4, 0.84, 1.12


def mirrors(s):
    for k in range(128):
        angle = tau*(k+0.5)/128
        center = X*(A*cos(angle)) + Y*(B*sin(angle))
        unit = (X*(cos(angle)/A) + Y*(sin(angle)/B)).normalized()
        across = Z.cross(unit)
        size = (X*(A*sin(angle)) + Y*(B*cos(angle))).length*tau/128
        s.tag(0, k)
        block(s, "Glass", center+0.034*unit, (unit, across, Z),
              (0.034, 0.475*size, 0.054), SILVER, 0.005)
        s.tag(1, k)
        block(s, "Saddle", center+0.094*unit, (unit, across, Z),
              (0.031, 0.281*size, 0.041), GOLD)
        if not s.draft:
            s.tag(2, k)
            s.gem("Quartz", center+0.139*unit, unit, across,
                  (0.257*size, 0.061, 0.031), OPAL, 5)


def coil(s, side):
    sign = 2*side - 1
    focus = sign*F*X

    def turn(name, knots, finish, closed=True):
        path = []
        for x, r in knots:
            c = focus + x*sign*X
            path.append([c + r*(cos(tau*i/32)*Y + sin(tau*i/32)*Z)
                         for i in range(32)] if r else [c])
        s.loft(name, path, finish, smooth=True, closed=closed)

    s.tag(3, side)
    turn("Dust cap", [(0.079, 0.), (0.057, 0.067), (0., 0.073),
                      (-0.044, 0.057), (-0.081, 0.)], OPAL, False)
    turn("Voice coil", [(0.051, 0.043), (0.067, 0.081), (0.01, 0.117),
                        (-0.016, 0.176), (-0.023, 0.17), (0., 0.081)], NACRE)
    s.tag(4, side)
    turn("Yoke", [(0.093, 0.036), (0.099, 0.109), (0.053, 0.136),
                  (0.003, 0.196), (-0.019, 0.191), (0.037, 0.13)], INK)
    for x, r in [(-0.027, 0.191), (0.081, 0.13)]:
        turn("Lip", [(x-0.009, r-0.019), (x-0.013, r), (x+0.009, r+0.002),
                     (x+0.017, r-0.019)], GOLD)
    if not s.draft:
        for i in range(16):
            v = cos(tau*i/16)*Y + sin(tau*i/16)*Z
            s.gem("Stud", focus + 0.019*X*sign + 0.18*v, v, X,
                  (0.021, 0.026, 0.017), SILVER, 5)


def create(s):
    mirrors(s)
    for side in range(2):
        coil(s, side)
