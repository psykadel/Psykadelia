"""One hinged tetrahedron, replicated eight times for a turning kaleidocycle."""

from itertools import combinations
from math import sqrt

from studio import CRYSTAL, GOLD, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z


def create(s):
    # The hinges are opposite edges. Use the distance between axes as the
    # unit so their half-length is sqrt(1/2). Leave room for the knuckles.
    a = sqrt(0.5)
    points = [a * X - Y / 2, -a * X - Y / 2, a * Z + Y / 2, -a * Z + Y / 2]
    faces = list(combinations(range(4), 3))
    s.solid("Mirror", [p * 0.946 for p in points], faces, INK, bevel=0.021)
    for i, ids in enumerate(faces):
        tri = [points[j] for j in ids]
        center = sum(tri[1:], tri[0]) / 3
        n = center.normalized()
        up = (tri[0] - center).normalized()
        side = n.cross(up)

        def panel(scale, radius):
            return [n * radius + scale * (p - center) for p in tri]

        s.tag(i)
        s.loft("Gilt fillet", [panel(0.913, 0.327), panel(0.827, 0.348)], GOLD, bevel=0.004)
        s.loft("Pane", [panel(0.801, 0.341), panel(0.762, 0.351)],
               (LAPIS, CRYSTAL, NACRE, OPAL)[i])
        s.loft("Crown", [panel(-0.191, 0.349), panel(-0.156, 0.373)], SILVER)
        s.gem("Eye", n * 0.377, n, side, (0.057, 0.057, 0.041), OPAL, 8)
    # Give each hinge to exactly one of the two neighbouring tetrahedra.
    s.tag(4)
    s.wire("Pivot", points[:2], 0.031, GOLD, 10)
    for sign in (-1, 1):
        end = sign * a * X - Y / 2
        s.gem("Finial", end, X, Z, (0.053, 0.053, 0.067), SILVER, 10)
        for j in range(2):
            p = end - X * sign * (0.097 + 0.437 * j)
            s.wire("Ferrule", [p - X * 0.041, p + X * 0.041], 0.045, INK, 10)
