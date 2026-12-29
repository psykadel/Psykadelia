"""Anura. Voxel sculpture from the larval tail to each disc on the toes."""

from collections import defaultdict
from math import ceil, cos, floor, sin

from mathutils import Vector
from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z

STEP = 0.039
AXES = (X, Y, Z)


def point(i):
    return Vector(i)*STEP


def sample(cells, lo, hi, test, finish):
    x, y, z = [range(floor(a/STEP), ceil(b/STEP)+1) for a, b in zip(lo, hi)]
    for i in x:
        for j in y:
            for k in z:
                key = (i, j, k)
                p = point(key)
                if test(p):
                    cells[key] = finish(p) if callable(finish) else finish


def ball(cells, c, radii, finish):
    r = Vector(radii)
    sample(cells, c-r, c+r, lambda p: sum((v/a)**2 for v, a in zip(p-c, r)) <= 1, finish)


def bone(cells, a, b, r, tip, finish):
    def inside(p):
        t = max(0, min(1, (p-a).dot(b-a)/(b-a).length_squared))
        return (p-a.lerp(b, t)).length <= r+(tip-r)*t

    d = max(r, tip)
    lo = Vector([min(u, v)-d for u, v in zip(a, b)])
    hi = Vector([max(u, v)+d for u, v in zip(a, b)])
    sample(cells, lo, hi, inside, finish)


def bake(s, cells, name, part, hand=0):
    # Cull every internal wall, including walls between different glazes.
    s.tag(part, hand)
    faces = defaultdict(list)
    for key, finish in cells.items():
        for axis, n in enumerate(AXES):
            for side in (-1, 1):
                neighbour = list(key)
                neighbour[axis] += side
                if tuple(neighbour) in cells:
                    continue
                p = point(key)+n*side*(STEP/2)
                u = AXES[(axis+1)%3]*(STEP/2)
                v = AXES[(axis+2)%3]*(STEP/2)*side
                faces[finish].extend([p-u-v, p+u-v, p+u+v, p-u+v])
    for finish, pts in sorted(faces.items()):
        tiles = [tuple(range(i, i+4)) for i in range(0, len(pts), 4)]
        s.solid(name, pts, tiles, finish)


def spots(p):
    x, y, z = p
    return sin(15*x+3.7*cos(z*6.13))+cos(21*y+z*8.31)+cos(17*z-4*x)


def skin(p):
    x, y, z = p
    if y < -0.101:
        return ENAMEL
    stripe = abs(abs(x)-(0.201+0.079*sin(7.1*z)))
    if stripe < 0.069 and y > 0.051:
        return GOLD
    if z > 0.53 and y < 0.099:
        return INK if y > 0.067 else ENAMEL
    return GOLD if spots(p) > 0.937 else INK


def limbs(p):
    return INK if spots(p) < -0.739 else LAPIS


def larva(s):
    cells = {}
    last = -Z*0.391
    for i in range(1, 31):
        u = i/30
        c = -Z*(0.391+1.51*u)+Y*(0.031*sin(5.31*u))
        r = 0.173*(1.-u)+0.021
        bone(cells, last, c, r+0.006, r, ENAMEL)
        last = c
        ball(cells, c, (0.027, 0.239*(1-u*u)+0.019, 0.051), LAPIS)
    bake(s, cells, "Fin", 2)


def torso(s):
    cells = {}
    ball(cells, -0.119*Z, (0.337, 0.243, 0.541), skin)
    ball(cells, 0.099*Y+0.283*Z, (0.417, 0.249, 0.381), skin)
    for side in (-1, 1):
        u = side*X
        c = 0.239*u+0.287*Y+0.421*Z
        ball(cells, c, (0.157, 0.169, 0.157), GOLD)
        gaze = c+0.039*u+0.031*Y+0.087*Z
        ball(cells, gaze, (0.137, 0.141, 0.127), INK)
        ball(cells, gaze+0.063*Z+0.051*u, (0.093, 0.093, 0.079), EMBER)
        ball(cells, gaze+0.103*Z+0.083*u, (0.079, 0.049, 0.057), INK)
        ball(cells, gaze+0.147*Z+0.053*u+0.031*Y, (0.031, 0.027, 0.031), SILVER)
        ball(cells, u*0.099+0.189*Y+0.637*Z, (0.031, 0.041, 0.031), INK)
    bake(s, cells, "Carapace", 0)
    cells = {}
    ball(cells, -0.071*Y+0.349*Z, (0.213, 0.177, 0.233), OPAL)
    bake(s, cells, "Throat", 1)


def limb(s, hand, rear):
    u = X if hand else -X
    if rear:
        a = 0.231*u-0.013*Y-0.337*Z
        b = 0.579*u-0.103*Y+0.059*Z
        c = 0.507*u-0.243*Y-0.573*Z
        d = 0.713*u-0.327*Y-0.197*Z
        count = 5
        cells = {}
        bone(cells, a, b, 0.173, 0.123, limbs)
        bake(s, cells, "Thigh", 3, hand)
        cells = {}
        bone(cells, b, c, 0.107, 0.069, limbs)
        bake(s, cells, "Shank", 4, hand)
        cells = {}
        bone(cells, c, d, 0.069, 0.051, LAPIS)
        bake(s, cells, "Tarsus", 5, hand)
    else:
        a = 0.271*u+0.017*Y+0.247*Z
        b = 0.487*u-0.131*Y+0.031*Z
        d = 0.511*u-0.327*Y+0.387*Z
        count = 4
        cells = {}
        bone(cells, a, b, 0.089, 0.073, limbs)
        bake(s, cells, "Arm", 7, hand)
        cells = {}
        bone(cells, b, d, 0.079, 0.051, limbs)
        bake(s, cells, "Forearm", 8, hand)
    cells = {}
    for i in range(count):
        angle = (i/(count-1)-0.5)*1.831+0.219
        tip = d+(u*sin(angle)+Z*cos(angle))*(0.317-0.053*abs(angle))
        bone(cells, d, tip, 0.039, 0.027, LAPIS)
        ball(cells, tip, (0.049, 0.039, 0.053), GOLD)
    bake(s, cells, "Digits", 6 if rear else 9, hand)


def create(s):
    torso(s)
    larva(s)
    for hand in (0, 1):
        limb(s, hand, True)
        limb(s, hand, False)
