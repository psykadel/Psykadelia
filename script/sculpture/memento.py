"""A carved vanitas. Build the cranium and jaw as two closed surfaces."""

from math import cos, pi, sin, tau

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from studio import EMBER, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z


def surface(s, title, field, spacing):
    # One vertex per intersected grid cell at the mean of the crossings.
    # Each sign-changing edge connects four such cells, giving a closed quad.
    shape = tuple(n - 1 for n in field.shape)
    centers = np.zeros(shape + (3,))
    count = np.zeros(shape, dtype=np.int32)
    sides = []
    for axis in range(3):
        start = [slice(None)] * 3
        start[axis] = slice(None, -1)
        a = field[tuple(start)]
        start[axis] = slice(1, None)
        b = field[tuple(start)]
        edges = np.array(np.nonzero((a < 0) != (b < 0))).T
        u = a[tuple(edges.T)]
        v = b[tuple(edges.T)]
        pos = edges.astype(float)
        pos[:, axis] += u / (u - v)
        corners = []
        for du, dv in ((0, 0), (1, 0), (1, 1), (0, 1)):
            face = edges.copy()
            face[:, (axis + 1) % 3] -= du
            face[:, (axis + 2) % 3] -= dv
            idx = tuple(face.T)
            centers[idx] += pos
            count[idx] += 1
            corners.append(idx)
        sides.append(corners)
    active = count > 0
    ids = np.zeros_like(count)
    ids[active] = np.arange(active.sum())
    verts = centers[active] / count[active, None]
    verts = (verts - np.array(shape) * 0.5) * spacing
    faces = np.concatenate([np.stack([ids[k] for k in row], axis=1) for row in sides])
    for _ in range(2):
        adjust = np.zeros_like(verts)
        weight = np.zeros(len(verts))
        for i in range(4):
            edge = faces[:, i]
            np.add.at(adjust, edge, verts[faces[:, (i + 1) % 4]] + verts[faces[:, (i - 1) % 4]])
            np.add.at(weight, edge, 2)
        verts = 0.61 * verts + 0.39 * adjust / weight[:, None]
    s.solid(title, verts.tolist(), faces.tolist(), SILVER, True)


def union(a, b, w):
    return np.minimum(a, b) - 0.25 / w * np.maximum(0, w - np.abs(a - b)) ** 2


def volume(s):
    step = 0.027 if s.draft else 0.025
    grid = np.arange(-round(1.11 / step), round(1.11 / step) + 1) * step
    x, y, z = np.meshgrid(abs(grid), grid, grid, indexing="ij", sparse=True)

    def oval(c, r, angle=0):
        u = x - c[0]
        h = y - c[1]
        d = z - c[2]
        v = h * cos(angle) + d * sin(angle)
        w = d * cos(angle) - h * sin(angle)
        return (np.sqrt((u / r[0]) ** 2 + (v / r[1]) ** 2 + (w / r[2]) ** 2) - 1) * min(r)

    def bar(a, b, r):
        aa, bb = np.array(a), np.array(b)
        line = bb - aa
        w = [(q - k) for q, k in zip((x, y, z), aa)]
        t = np.clip(sum(a * b for a, b in zip(w, line)) / np.dot(line, line), 0, 1)
        return np.sqrt(sum((a - b * t) ** 2 for a, b in zip(w, line))) - r

    skull = oval((0, 0.329, -0.157), (0.629, 0.607, 0.811))
    skull = union(skull, oval((0, 0.397, 0.283), (0.539, 0.489, 0.467)), 0.139)
    skull = union(skull, oval((0, 0.079, 0.399), (0.511, 0.413, 0.281)), 0.117)
    skull = union(skull, oval((0.239, 0.309, 0.619), (0.273, 0.107, 0.131)), 0.097)
    skull = union(skull, oval((0.429, -0.039, 0.479), (0.161, 0.159, 0.191)), 0.071)
    skull = union(skull, bar((0.541, -0.031, 0.417), (0.547, 0.069, -0.173), 0.061), 0.057)
    skull = union(skull, oval((0, -0.247, 0.499), (0.37, 0.243, 0.253)), 0.093)
    skull = union(skull, bar((0, 0.243, 0.681), (0, -0.113, 0.771), 0.099), 0.041)
    skull = union(skull, bar((0.199, -0.327, 0.563), (0.451, -0.063, 0.491), 0.079), 0.041)
    skull = union(skull, oval((0.433, -0.09, -0.191), (0.093, 0.131, 0.161)), 0.073)
    skull = union(skull, oval((0.267, -0.311, 0.357), (0.107, 0.117, 0.131)), 0.041)
    sockets = oval((0.251, 0.109, 0.647), (0.197, 0.177, 0.271), -0.177)
    nasal = union(
        oval((0, -0.083, 0.789), (0.071, 0.139, 0.191)),
        oval((0.057, -0.189, 0.741), (0.061, 0.093, 0.181)),
        0.027,
    )
    skull = -union(-skull, np.minimum(sockets, nasal), 0.033)
    # Broad ledge above the upper row of teeth.
    skull = np.maximum(skull, -y - 0.389)
    s.tag(0)
    surface(s, "Cranium", skull, step)

    jaw = bar((0.449, -0.169, -0.079), (0.381, -0.571, -0.021), 0.073)
    jaw = union(jaw, bar((0.391, -0.539, -0.021), (0.239, -0.719, 0.531), 0.093), 0.093)
    jaw = union(jaw, bar((0.391, -0.229, 0.111), (0.369, -0.591, 0.127), 0.059), 0.113)
    jaw = union(jaw, oval((0, -0.721, 0.567), (0.307, 0.147, 0.171)), 0.073)
    jaw = union(jaw, oval((0, -0.591, 0.457), (0.326, 0.131, 0.259)), 0.059)
    jaw = np.maximum(jaw, np.minimum(y + 0.589, z - 0.179))
    s.tag(1)
    surface(s, "Mandible", jaw, step)


def teeth(s, lower):
    for i in range(14):
        a = (i - 6.5) * pi / 14
        u = sin(a) * X + cos(a) * Z
        v = cos(a) * X - sin(a) * Z
        h = -0.539 if lower else -0.437
        sign = -1 if lower else 1
        c = 0.269 * sin(a) * X + (0.313 + 0.379 * cos(a) - 0.029 * lower) * Z + h * Y
        w = 0.029 + 0.011 * abs(sin(a))
        rows = []
        for y, r in ((-0.043, 0.73), (-0.031, 1), (0.031, 1), (0.129, 0.67)):
            row = []
            for x, z in (
                (-0.7, 1),
                (0.7, 1),
                (1, 0.69),
                (1, -0.67),
                (0.7, -1),
                (-0.7, -1),
                (-1, -0.67),
                (-1, 0.69),
            ):
                row.append(c + r * (x * w * v + z * 0.039 * u) + sign * y * Y)
            rows.append(row)
        s.tag(int(lower), i)
        s.loft("Ivory", rows, GOLD, True)


def settings(s):
    # Lay every strand directly on the carved forehead, including the
    # outer details that turn back towards the temples.
    graph = bpy.context.evaluated_depsgraph_get()
    shell = BVHTree.FromObject(bpy.data.objects["Cranium"], graph)

    def hit(x, y):
        pos, _, _, _ = shell.ray_cast(Vector((x, -1.25, y)), Vector((0, 1, 0)))
        if pos is None:
            raise ValueError("Inlay falls outside forehead")
        return X * x + Y * y - Z * pos.y

    s.tag(0, 0)
    pupil = hit(0, 0.561)
    s.gem("Setting", pupil, Z, X, (0.129, 0.063, 0.091), LAPIS, 24)
    s.gem("Sapphire", pupil + 0.037 * Z, Z, X, (0.077, 0.059, 0.081), OPAL, 18)
    s.gem("Catseye", pupil + 0.087 * Z, Z, X, (0.011, 0.01, 0.057), INK, 12)
    for k in (0, 1):
        ring = []
        for i in range(64):
            a = i * tau / 64
            y = 0.561 + (0.091 + 0.027 * k) * sin(a) * (1 - 0.37 * abs(cos(a)))
            x = (0.151 + 0.029 * k) * cos(a)
            ring.append(hit(x, y))
        s.wire("Aperture", ring, 0.011 - 0.004 * k, GOLD, 7, True)
    for i in range(15):
        s.tag(0, i)
        a = (i - 7) * 0.193
        path = []
        for j in range(13):
            t = j / 12
            v = a + 0.091 * sin(t * pi)
            h = 0.101 + (0.171 + 0.047 * cos(2.31 * i)) * t
            path.append(hit((h + 0.077) * sin(v), 0.561 + h * cos(v)))
        s.wire("Ray", path, 0.006, GOLD, 6)
        s.gem("Filigree", path[-1], Z, X, (0.017, 0.021, 0.024), NACRE, 9)
    for side in (-1, 1):
        for i in range(3):
            s.tag(0, 3 + i)
            path = []
            for k in range(27):
                t = k / 26
                x = 0.083 + 0.341 * t
                y = 0.307 + 0.077 * sin(pi * t) + 0.037 * i + 0.031 * t
                path.append(hit(x * side, y))
            s.wire("Brow", path, 0.009, GOLD, 6)
            s.gem("Spark", path[-1], Z, X, (0.017, 0.021, 0.017), OPAL, 9)
        for i in range(8):
            s.tag(0, i)
            x = 0.241 + 0.039 * i
            y = -0.139 + 0.051 * sin(i * 0.413)
            s.gem("Cheek", hit(side * x, y), Z, Y, (0.023, 0.021, 0.031), GOLD, 8)
        s.tag(0, 13)
        p = hit(0.249 * side, 0.117)
        s.gem("Ember", p, Z, Y, (0.073, 0.039, 0.051), EMBER, 12)


def create(s):
    volume(s)
    teeth(s, False)
    teeth(s, True)
    if not s.draft:
        settings(s)
