"""Meridian. A brass-bound puzzle with 96 little cartographic plates."""

from itertools import product

from mathutils import Vector

from studio import EMBER, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z, block

# Axis cycles X, Y, Z. Store membership of each successive slice in
# the mesh so the renderer can unwind the scramble in either direction.
SLICES = (3, -1, 3, -3, 3, 1, 1, -3, -1, -1, 1, 3)
AXES = X, Y, Z
GRID = 7


def twists(home):
    pos = list(home)
    mask = 0
    for i, layer in enumerate(SLICES):
        axis = i % 3
        if pos[axis] != layer:
            continue
        mask |= 1 << i
        a, b = (i+1) % 3, (i+2) % 3
        sign = 1 if i % 2 == 0 else -1
        pos[a], pos[b] = -sign*pos[b], sign*pos[a]
    return mask


def plate(s, name, c, n, u, v, finish):
    # The square is subdivided so it can bow out into a patch of
    # sphere. An exact half-step on the globe closes the joints.
    points, faces = [], []
    for j in range(GRID+1):
        for i in range(GRID+1):
            q = u*(2*i/GRID-1)+v*(2*j/GRID-1)
            k = len(points)
            points.append(c+n*0.247+q*0.242)
            if i*j:
                faces.append((k-GRID-2, k-GRID-1, k, k-1))
    s.solid(name, points, faces, finish)


def create(s):
    for index, home in enumerate(product((-3, -1, 1, 3), repeat=3)):
        mask = twists(home)
        s.tag(mask & 255, index, mask >> 8)
        c = Vector(home)*0.25
        block(s, f"Core {index}", c, AXES, (0.236,)*3, INK, bevel=0.021)
        for i, coord in enumerate(home):
            if abs(coord) != 3:
                continue
            side = coord // 3
            n, u, v = AXES[i]*side, AXES[(i+1) % 3]*side, AXES[(i+2) % 3]
            metal = (EMBER, NACRE, SILVER, OPAL, LAPIS, GOLD)[2*i+(side+1)//2]
            block(s, f"Frame {index}.{i}", c+n*0.232, (u, v, n), (0.245, 0.245, 0.013), GOLD)
            s.tag(mask & 255, index, (mask >> 8) | 16)
            plate(s, f"Chart {index}.{i}", c, n, u, v, metal)
            s.tag(mask & 255, index, mask >> 8)
