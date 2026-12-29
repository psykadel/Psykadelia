"""Dodecaplex. Twelve cut stones, each the seed of a ten-cell ring.

The vertices of the dual 600-cell are unit quaternions. Right multiplication
by an element of order ten walks along a chain of opposite pentagonal faces.
See Schleimer and Segerman, Puzzling the 120-cell, arXiv:1310.3549.
"""

from itertools import combinations, product
from math import atan2, sqrt

from mathutils import Quaternion, Vector

from studio import GOLD, INK, LAPIS, NACRE, OPAL, X, Y

A = (1 + sqrt(5)) / 4
B = 0.5
C = A - B
STEP = Quaternion((A, 0, B, C))
DIGITS = (-1, -A, -B, -C, 0, C, B, A, 1)
OFFSET = 0.875


def encode(x, y):
    # A pair of exact coordinates fits in a single attribute byte.
    def nearest(q):
        i = min(range(9), key=lambda k: abs(DIGITS[k] - q))
        assert abs(q - DIGITS[i]) < 1e-6
        return i
    return 9 * nearest(x) + nearest(y)


def seeds(directions):
    # Take the identity ring and the five that touch it. A pure unit
    # perpendicular to the step axis gives their six companions.
    inner = [Quaternion((1, 0, 0, 0))]
    inner += [Quaternion((A, *n)) for n in directions if 0.1 < n.dot(STEP.axis) < 0.41]
    assert len(inner) == 6
    half = Quaternion((0, 1, 0, 0))
    rings = inner + [q @ half for q in reversed(inner)]
    all_points = set()
    for p in rings:
        q = p.copy()
        for _ in range(10):
            all_points.add(tuple(round(v, 4) for v in q))
            q = q @ STEP
        assert abs(q.dot(p) - 1) < 0.00001
    assert len(all_points) == 120
    return rings


def facets(directions):
    # Bisectors to the twelve nearest neighbours on the unit 3-sphere,
    # in the tangent chart w = 1. The dot product on each face is 1 - A.
    corners = []
    for u, v, w in combinations(directions, 3):
        d = u.dot(v.cross(w))
        if abs(d) < 1e-6:
            continue
        p = (u.cross(v) + v.cross(w) + w.cross(u)) * ((1-A) / d)
        if all(p.dot(n) < 1-A+1e-6 for n in directions):
            corners.append(p)
    assert len(corners) == 20
    for n in directions:
        face = [v for v in corners if abs(n.dot(v) - (1-A)) < 1e-6]
        assert len(face) == 5
        normal = n.normalized()
        middle = n * ((1-A) / n.length_squared)
        u = (face[0] - middle).normalized()
        v = normal.cross(u)
        face.sort(key=lambda x: atan2(x.dot(v), x.dot(u)))
        yield middle, normal, face


def create(s):
    directions = []
    for a, b in product((-B, B), (-C, C)):
        directions += [Vector(v) for v in ((0, a, b), (b, 0, a), (a, b, 0))]
    template = list(facets(directions))
    for ring, q in enumerate(seeds(directions)):
        s.tag(ring, encode(q.x, q.y), encode(q.z, q.w))
        # Display the masters on a regular tray for inspection. The
        # renderer lifts each one into the tangent space at its seed.
        origin = OFFSET * ((ring % 4 - 1.5) * X + (ring // 4 - 1) * Y)
        points, faces, edges = [], [], {}
        for middle, normal, rim in template:
            vertices = []
            for p in rim:
                key = tuple(p)
                if key not in edges:
                    edges[key] = len(points)
                    points.append(origin + p)
                vertices.append(edges[key])
            start = len(points)
            points.extend(origin + middle.lerp(p, 0.867) + 0.019*normal for p in rim)
            points.append(origin + middle + 0.037*normal)
            for i in range(5):
                j = (i+1) % 5
                faces.append([vertices[i], vertices[j], start+j, start+i])
                faces.append([start+i, start+j, start+5])
        # Share corner vertices. The live facets get their flat normals
        # from the projected face, after the four-dimensional rotation.
        s.solid(f"Ring {ring+1}", points, faces, (OPAL, NACRE, LAPIS, GOLD)[ring % 4], True)
        # Store the connecting thread through the middle of each master.
        # Along its length x is the fraction of one step on the ring.
        s.wire(f"Chain {ring+1}", [origin + X*(0.625*(j/6-0.5)) for j in range(7)],
               0.017, INK, sides=7)
