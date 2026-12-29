"""Arcology. Two interlocking rims and eight hinged radiator pairs."""

from math import pi, tau

from studio import ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, Z, block, polar


def segment(s, title, a, arc, r, w, z, h, finish):
    rows = []
    for i in range(5):
        u = polar(a + arc*(i/4-0.5))
        rows.append([u*(r+side*w) + (z+end*h)*Z
                     for side, end in ((-1, -1), (-1, 1), (1, 1), (1, -1))])
    s.loft(title, rows, finish)


def create(s):
    for side, sign in enumerate((-1, 1)):
        for i in range(16):
            a = (i+0.5)*tau/16
            u, v = polar(a), polar(a+pi/2)
            axes = u, v, Z
            s.tag(0, side, i)
            segment(s, "Wheel", a, 0.393, 1.046, 0.048, sign*1.204, 0.062, ENAMEL)
            segment(s, "Thrust track", a, 0.383, 1.034, 0.029, sign*1.279, 0.027, SILVER)
            if not side:
                block(s, "Meridian", u*1.027, axes, (0.026, 0.043, 1.157), SILVER)
                block(s, "Cable", u*1.067, axes, (0.026, 0.013, 1.151), INK)
            if s.draft:
                continue
            s.tag(1, side, i)
            segment(s, "Slit", a, 0.331, 1.039, 0.009, sign*1.307, 0.005, OPAL)
            for j in (-1, 1):
                p = u*1.056 + j*v*0.124 + sign*Z*1.283
                block(s, "Clamp", p, axes, (0.063, 0.013, 0.036), GOLD)
            if i % 2:
                continue
            s.tag(2, side, i)
            joint = u*1.139 + sign*Z*1.201
            block(s, "Pivot", joint, axes, (0.069, 0.133, 0.041), SILVER)
            for j in (-1, 1):
                s.tag(3, side, i)
                root = joint + v*j*0.107
                block(s, "Carrier", root + u*0.191, axes,
                      (0.19, 0.103, 0.011), GOLD)
                s.tag(4, side, i)
                block(s, "Photovoltaic array", root + u*0.211, axes,
                      (0.156, 0.095, 0.015), LAPIS)
