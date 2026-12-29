"""Mortise. Six timbers released along six different rays."""

from collections import defaultdict
from itertools import product

from mathutils import Vector

from studio import EMBER, ENAMEL, GOLD, LAPIS, NACRE, OPAL

# Each digit is the four remaining squares of one 2x2 cross section.
# Keep two full stations at each end. The first stick is the key.
# In release order: shaft (x,y,z), offset from centre, signed pull, cuts.
JOINTS = (
    (0, -1, 1, "FFFF", GOLD),
    (2, -1, -2, "3223", ENAMEL),
    (1, -1, -3, "3113", NACRE),
    (1, 1, -1, "CC4C", OPAL),
    (0, 1, 2, "CFCD", EMBER),
    (2, 1, 3, "F2AE", LAPIS),
)


def cells(axis, side, cuts):
    stock = set()
    for k, mask in enumerate("FF" + cuts + "FF"):
        for u, v in product(range(2), repeat=2):
            if int(mask, 16) & (1 << (2 * u + v)):
                point = (k - 4, side + u - 1, v - 1)
                stock.add(point[-axis:] + point[:-axis])
    return stock


def translate(p, axis, shift):
    return tuple(x + shift * (i == axis) for i, x in enumerate(p))


def assembly():
    bars = [cells(axis, side, cuts) for axis, side, _, cuts, _ in JOINTS]
    # Neither cavities nor overlaps in the assembled joint. Check the
    # whole swept volume on each pull, including previously parked bars.
    stock = [cells(axis, side, "FFFF") for axis, side, *_ in JOINTS]
    full = set.union(*stock)
    assert full == set.union(*bars) and len(full) == sum(map(len, bars))
    remaining = full.copy()
    for i, (_, _, pull, _, _) in enumerate(JOINTS):
        remaining -= bars[i]
        for step in range(1, 11):
            moved = {translate(p, abs(pull) - 1, step if pull > 0 else -step) for p in bars[i]}
            assert moved.isdisjoint(remaining), (i, step)
        remaining.update(moved)
    return bars


def timber(s, i, voxels):
    # Share face vertices and trim only the exposed planes. Shrinking
    # the whole stock instead would narrow an internal slot.
    normals = defaultdict(lambda: [0, 0, 0])
    faces = []
    for p in sorted(voxels):
        for axis, side in product(range(3), (-1, 1)):
            if translate(p, axis, side) in voxels:
                continue
            face = []
            for u, v in ((0, 0), (1, 0), (1, 1), (0, 1)):
                corner = list(p)
                corner[axis] += int(side > 0)
                corner[(axis + 1) % 3] += u
                corner[(axis + 2) % 3] += v
                key = tuple(corner)
                assert normals[key][axis] in (0, side)
                normals[key][axis] = side
                face.append(key)
            faces.append(face if side > 0 else face[::-1])
    index = {p: j for j, p in enumerate(normals)}
    points = [(Vector(p) - 0.018 * Vector(n)) * 0.25 for p, n in normals.items()]
    loops = [[index[p] for p in face] for face in faces]
    axis, _, pull, _, finish = JOINTS[i]
    s.tag(i, axis, pull + 3)
    s.solid(f"Timber {i + 1}", points, loops, finish, bevel=0.012)


def create(s):
    for i, voxels in enumerate(assembly()):
        timber(s, i, voxels)
