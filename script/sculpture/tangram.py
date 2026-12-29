"""Tangram. Seven double-sided polished tans in a four-unit square."""

from itertools import combinations
from math import dist, pi
from cmath import rect
from pathlib import Path

from studio import CRYSTAL, GOLD, OPAL, X, Y, Z

PIECES = [
    [(0, 0), (4, 0), (2, 2)],
    [(0, 0), (2, 2), (0, 4)],
    [(2, 4), (4, 2), (4, 4)],
    [(3, 1), (4, 2), (3, 3), (2, 2)],
    [(0, 4), (2, 4), (3, 3), (1, 3)],
    [(4, 0), (4, 2), (3, 1)],
    [(1, 3), (2, 2), (3, 3)],
]


def apart(a, b):
    # The separating axis may be perpendicular to an edge of either tile.
    for shape in (a, b):
        for v, w in zip(shape, shape[1:] + shape[:1]):
            axis = (v - w) * 1j
            lo = [(p * axis.conjugate()).real for p in a]
            hi = [(p * axis.conjugate()).real for p in b]
            if min(max(lo) - min(hi), max(hi) - min(lo)) < 1e-6:
                return True
    return False


def verify():
    """Check the uncut silhouettes before allowing any polishing clearance."""
    path = Path(__file__).resolve().parents[2] / "engine/src/specials/tangram.wgsl"
    rows = path.read_text().split("const TG_SET", 1)[1].split(");", 1)[0].splitlines()
    poses = [tuple(map(float, r.strip()[6:-2].split(","))) for r in rows if "vec4f(" in r]
    assert len(poses) == 28
    for pose in range(4):
        shapes = []
        for i, piece in enumerate(PIECES):
            x, y, turns, flip = poses[7*pose + i]
            assert turns == int(turns) and flip in (0, 1)
            a, b = max(combinations(piece, 2), key=lambda pair: dist(*pair))
            pivot = (complex(*a) + complex(*b)) / 2
            assert abs(pivot - (2 + 2j) - complex(*poses[i][:2])) < 1e-6
            shape = []
            for corner in piece:
                p = complex(*corner) - pivot
                q = (p.conjugate() if flip else p) * rect(1, turns*pi/4)
                shape.append(q + complex(x, y))
            assert all(apart(shape, other) for other in shapes), (pose, i)
            shapes.append(shape)


def create(s):
    verify()
    for i, piece in enumerate(PIECES):
        outline = [0.79*((x-2)*X + (y-2)*Y) for x, y in piece]
        c = sum(outline, X*0) / len(outline)

        def rim(t, z):
            return [c.lerp(p, t) + z*Z for p in outline]

        s.tag(i)
        s.loft("Tan", [rim(0.972, z) for z in (-0.097, 0.097)], CRYSTAL, bevel=0.027)
        if s.draft:
            continue
        start, stop = i*128//7, (i+1)*128//7
        for sign in (-1, 1):
            s.tag(i, 1)
            rail = rim(0.824 if i >= 2 else 0.899, sign*0.097)
            s.wire("Gilt bezel", rail, 0.009, GOLD, sides=6, closed=True)
            edges = list(zip(rail, rail[1:] + rail[:1]))
            perimeter = sum((b-a).length for a, b in edges)
            for band in range(start, stop):
                t = perimeter * (band-start+0.5)/(stop-start)
                for a, b in edges:
                    length = (b-a).length
                    if t < length:
                        s.tag(i, 2, band)
                        s.gem("Cabochon", a.lerp(b, t/length), Z, X,
                              (0.025, 0.033, 0.025), OPAL, 5)
                        break
                    t -= length
