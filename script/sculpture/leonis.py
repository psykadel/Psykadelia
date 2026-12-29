"""Leonis. A hinged bronze mask for a crown of gas flames."""

from math import cos, sin, tau

from mathutils import Vector
from studio import ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z


def course(s, name, sections, finish, count=12):
    """Horizontal sections of a casting around offset centres."""
    rows = []
    for y, x, z, rx, rz in sections:
        c = X*x+Y*y+Z*z
        rows.append([c + rx*X*cos(tau*j/count) + rz*Z*sin(tau*j/count)
                     for j in range(count)] if rx else [c])
    s.loft(name, rows, finish)


def shield(s, name, outline, center, finish):
    c = Vector(center)
    ring = list(map(Vector, outline))
    rear = [v-Z*0.061 for v in ring]
    s.loft(name, [[c-0.19*Z], rear, ring, [c]], finish)


def head(s):
    s.tag(0)
    course(s, "Cranium", [
        (-0.441, 0., 0., 0., 0.),
        (-0.283, 0., 0.031, 0.341, 0.211),
        (-0.071, 0., 0.091, 0.491, 0.361),
        (0.171, 0., 0., 0.549, 0.427),
        (0.48, 0., 0.012, 0.341, 0.331),
        (0.59, 0., 0.039, 0., 0.)
    ], GOLD, 16)
    course(s, "Nasal ridge", [
        (-0.18, 0., 0.529, 0.179, 0.201),
        (-0.041, 0., 0.487, 0.13, 0.197),
        (0.16, 0., 0.359, 0.098, 0.137),
        (0.383, 0., 0.241, 0.131, 0.121),
    ], GOLD, 8)
    shield(s, "Nose", [(-0.173, -0.159, 0.689), (-0.107, -0.107, 0.693),
                        (0.107, -0.107, 0.693), (0.173, -0.159, 0.689),
                        (0.046, -0.24, 0.716), (-0.046, -0.24, 0.716)],
           (0., -0.173, 0.791), INK)
    shield(s, "Third eye", [(0., 0.521, 0.279), (0.069, 0.371, 0.401),
                              (0., 0.221, 0.461), (-0.069, 0.371, 0.401)],
           (0., 0.351, 0.49), OPAL)

def cheek(s, sign):
    def p(x, y, z):
        return X*(sign*x)+Y*y+Z*z

    s.tag(0)
    s.gem("Ear", p(0.478, 0.381, 0.013), Z, p(0.813, -0.581, 0.),
          (0.184, 0.113, 0.193), GOLD, 12)
    s.gem("Inner ear", p(0.487, 0.399, 0.057), Z, X,
          (0.121, 0.091, 0.127), INK, 12)
    shield(s, "Cheek", [p(0.147, 0.027, 0.451), p(0.379, 0.127, 0.369),
                        p(0.507, 0.023, 0.263), p(0.413, -0.213, 0.241),
                        p(0.217, -0.307, 0.351)], p(0.344, -0.027, 0.431), GOLD)
    shield(s, "Brow", [p(0.039, 0.117, 0.49), p(0.163, 0.313, 0.393),
                       p(0.381, 0.351, 0.271), p(0.519, 0.213, 0.183),
                       p(0.213, 0.143, 0.463)], p(0.231, 0.22, 0.511), GOLD)
    course(s, "Muzzle", [
        (-0.363, 0.119*sign, 0.521, 0., 0.),
        (-0.329, 0.129*sign, 0.533, 0.131, 0.121),
        (-0.253, 0.118*sign, 0.537, 0.167, 0.159),
        (-0.187, 0.143*sign, 0.519, 0.146, 0.149),
        (-0.096, 0.161*sign, 0.447, 0.103, 0.127),
        (-0.043, 0.127*sign, 0.413, 0., 0.),
    ], SILVER)
    s.wire("Tear", [p(0.131, 0.079, 0.483), p(0.169, -0.017, 0.521),
                     p(0.293, -0.163, 0.419)], [0.023, 0.019, 0.003], INK)
    for j in range(4):
        a = j/3
        s.wire("Whisker", [p(0.136, -0.29+0.071*a, 0.711),
                           p(0.291, -0.271+0.123*a, 0.721),
                           p(0.441, -0.331+0.203*a, 0.691),
                           p(0.613, -0.479+0.293*a, 0.547)],
               [0.009, 0.006, 0.004, 0.], GOLD, axis=Y, sides=5)
        s.gem("Root", p(0.136, -0.29+0.071*a, 0.706), Z, X, (0.013, 0.011, 0.009), INK)
    axis = p(0.34, 0., 1.).normalized()
    s.gem("Eye socket", p(0.231, 0.103, 0.401), Z, p(1., 0.29, 0.).normalized(),
          (0.169, 0.121, 0.097), INK, 12)
    s.tag(2, int(sign > 0))
    s.gem("Eye", p(0.231, 0.101, 0.477), axis, p(1., 0.319, -0.34).normalized(),
          (0.099, 0.06, 0.043), OPAL, 12)
    s.gem("Pupil", p(0.241, 0.102, 0.532), Z, X, (0.017, 0.011, 0.031), INK, 12)
    s.gem("Catchlight", p(0.247, 0.119, 0.541), Z, X, (0.007, 0.007, 0.007), SILVER)


def jaw(s):
    s.tag(0)
    for k in (-1, 1):
        course(s, "Upper canine", [
            (-0.303, 0.164*k, 0.563, 0.047, 0.051),
            (-0.376, 0.174*k, 0.566, 0.039, 0.043),
            (-0.431, 0.177*k, 0.557, 0.029, 0.031),
            (-0.497, 0.184*k, 0.523, 0., 0.)
        ], SILVER, 8)
        for j in range(3):
            x = k*(0.021+0.037*j)
            s.gem("Incisor", X*x+Z*0.569-Y*0.347, Y, X,
                  (0.021, 0.041, 0.031), SILVER, 6)

    s.tag(1)
    course(s, "Mandible", [
        (-0.587, 0., 0.431, 0., 0.),
        (-0.533, 0., 0.383, 0.174, 0.169),
        (-0.471, 0., 0.319, 0.221, 0.263),
        (-0.413, 0., 0.295, 0.219, 0.29),
    ], GOLD)
    course(s, "Chin", [
        (-0.611, 0., 0.469, 0., 0.),
        (-0.543, 0., 0.499, 0.141, 0.079),
        (-0.489, 0., 0.513, 0.187, 0.113),
        (-0.419, 0., 0.523, 0.149, 0.069),
    ], SILVER)
    s.gem("Gums", Z*0.399-Y*0.411, Y, X, (0.217, 0.047, 0.231), INK, 14)
    s.gem("Tongue", Z*0.427-Y*0.383, Y, X, (0.117, 0.049, 0.163), NACRE, 12)
    for k in (-1, 1):
        course(s, "Lower canine", [
            (-0.409, 0.117*k, 0.562, 0.04, 0.033),
            (-0.343, 0.119*k, 0.571, 0.024, 0.019),
            (-0.307, 0.119*k, 0.567, 0., 0.)
        ], SILVER, 7)


def mane(s):
    for i in range(32):
        s.tag(3, i)
        angle = i*tau/32
        r = X*cos(angle)+Y*sin(angle)
        v = Y*cos(angle)-X*sin(angle)
        end = 0.907 + 0.09*(i%2)
        depth = 0.173-0.069*(i%2)
        front = Z*depth
        points = [r*0.37+0.071*v, r*0.619+0.129*v,
                  r*end+0.173*v-Z*0.111, r*0.713-0.042*v,
                  r*0.531-0.103*v, r*0.371-0.051*v]
        shield(s, "Lock", [p+front for p in points],
               r*0.59+0.017*v+front+Z*0.071, GOLD if i%2 else ENAMEL)
    s.tag(0)
    s.gem("Gorget", -0.131*Z, Z, X, (0.791, 0.119, 0.799), INK, sides=32)


def create(s):
    mane(s)
    head(s)
    jaw(s)
    for sign in (-1, 1):
        cheek(s, sign)
