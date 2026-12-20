"""A radiolarian in dark field. Perforate two concentric silica shells."""

from itertools import combinations
from math import atan2, cos, sin, sqrt, tau

from mathutils import Vector as V
from studio import EMBER, GOLD, LAPIS, NACRE, OPAL, SILVER, X, Y, Z


def directions(level):
    """Subdivide the twenty faces, reusing shared midpoints at every step."""
    phi = (1 + sqrt(5)) / 2
    axes = X, Y, Z
    d = [
        (sx * n + sy * phi * axes[(i + 1) % 3]).normalized()
        for i, n in enumerate(axes)
        for sx in (-1, 1)
        for sy in (-1, 1)
    ]
    faces = [
        tri
        for tri in combinations(range(12), 3)
        if all(d[i].dot(d[j]) > 0.4 for i, j in combinations(tri, 2))
    ]
    for _ in range(level):
        split = {}
        smaller = []
        for a, b, c in faces:
            neighbors = []
            for i, j in ((a, b), (b, c), (c, a)):
                edge = min(i, j), max(i, j)
                if edge not in split:
                    split[edge] = len(d)
                    d.append((d[i] + d[j]).normalized())
                neighbors.append(split[edge])
            h, k, third = neighbors
            smaller.extend(((a, h, third), (b, h, k), (c, k, third), (h, k, third)))
        faces = smaller
    corners = [(d[a] + d[b] + d[c]).normalized() for a, b, c in faces]
    return d, faces, corners


def lattice(s, level, size, name, finish, center=V()):
    """A pentagon or hexagon surrounds each pore. Two sides of the
    skeleton meet through a rolled lip inside each individual opening.
    """
    sites, faces, corners = directions(level)
    cells = [[] for _ in sites]
    for i, face in enumerate(faces):
        for point in face:
            cells[point].append(i)
    shell = []
    strips = []
    shared = {}

    def node(p):
        shell.append(center + p * size)
        return len(shell) - 1

    def edge(key, d):
        if key not in shared:
            shared[key] = node(1.013 * d), node(0.981 * d)
        return shared[key]

    for idx, (n, neighbors) in enumerate(zip(sites, cells)):
        u = n.orthogonal().normalized()
        v = n.cross(u)
        neighbors.sort(key=lambda i: atan2(corners[i].dot(v), corners[i].dot(u)))
        border = []
        base = []
        for k, i in enumerate(neighbors):
            j = neighbors[(k + 1) % len(neighbors)]
            mid = (corners[i] + corners[j]).normalized()
            border.append(edge(i, corners[i]))
            border.append(edge((min(i, j), max(i, j)), mid))
            base.extend((corners[i], mid))
        breadth = min((c - n).length for c in base)
        pore = breadth * (0.793 + 0.069 * cos(7.917 * idx))
        top, bottom = zip(*border)
        rings = [top]
        profile = (
            ((1.0, 1.0),)
            if s.draft
            else ((1.093, 1.031), (1.0, 1.013), (0.989, 0.983), (1.081, 0.969))
        )
        for width, radius in profile:
            ring = []
            for c in base:
                ray = (c - n * c.dot(n)).normalized()
                p = (n + width * pore * ray).normalized()
                p = p.lerp(c, 0.141).normalized()
                ring.append(node(radius * p))
            rings.append(ring)
        rings.append(bottom)
        for a, b in zip(rings, rings[1:]):
            for k in range(len(a)):
                strips.append((a[k - 1], a[k], b[k], b[k - 1]))
    s.solid(name, shell, strips, finish, True)
    return corners


def needle(s, n, i):
    u = n.orthogonal().normalized()
    v = n.cross(u)
    phase = i * 2.39996323
    height = 0.387 + 0.119 * cos(5.249 * i)
    rows = []
    for z, width in [(0.0, 0.043), (0.117, 0.041), (0.249, 0.023), (0.49, 0.019), (0.91, 0.011)]:
        center = n * (0.767 + height * z)
        row = []
        for j in range(9):
            a = j * tau / 9 + phase + 0.931 * z
            r = width * (1.149 if j % 3 == 0 else 0.671)
            row.append(center + r * (u * cos(a) + v * sin(a)))
        rows.append(row)
    tip = (0.767 + height) * n
    rows.append([tip])
    s.loft("Needle", rows, SILVER, True)
    s.gem("Crown", (0.767 + height * 0.933) * n, n, u, (0.021, 0.041, 0.021), OPAL, 9)
    for j in range(3):
        a = tau * j / 3 + phase
        side = u * cos(a) + v * sin(a)
        root = (0.767 + height * 0.42) * n
        bend = (0.767 + height * 0.49) * n + side * 0.029
        end = bend + 0.071 * n + 0.059 * side + 0.041 * n.cross(side)
        s.wire("Spur", [root, bend, end], [0.017, 0.011, 0.0], GOLD, 6, axis=side)
    s.gem("Socket", 0.811 * n, n, u, (0.041, 0.043, 0.041), GOLD, 9)


def drifting(s, species):
    # The more distant tests only need a single lattice. Give each its
    # own profile, one fusiform and the other a flattened ring of spines.
    tall = species == 1
    site = V((-1.441, 0.591 if tall else -0.591, 0.0))
    axes = V((0.159, 0.241, 0.159) if tall else (0.157, 0.091, 0.157))
    s.tag(1, 0, species)
    corners = lattice(
        s, 1 if tall else 0, axes, "Spindle" if tall else "Diadem", NACRE if tall else LAPIS, site
    )
    s.tag(3, 0, species)
    s.gem("Vesicle", site, Y, X, axes * 0.41, OPAL, 9)
    for i, n in enumerate(corners):
        if tall and i % 5 != 1:
            continue
        pos = n * axes
        side = pos.normalized().orthogonal().normalized()
        s.tag(4, i, species)
        lead = (0.079 + 0.113 * abs(n.y) ** 5) if tall else 0.051 + 0.079 * (1.0 - abs(n.y))
        end = site + pos + lead * n
        s.wire(
            "Fin",
            [site + 0.249 * pos, site + pos, site + 1.17 * pos, end],
            [0.007, 0.011, 0.009, 0.0],
            GOLD,
            6,
            axis=side,
        )
        if not tall or abs(n.y) > 0.73:
            s.gem("Cilium", end - 0.013 * n, n, side, (0.009, 0.021, 0.009), OPAL, 6)


def create(s):
    s.tag(1)
    corners = lattice(s, 1 if s.draft else 2, 0.787, "Cortex", SILVER)
    s.tag(2)
    lattice(s, 0 if s.draft else 1, 0.419, "Medulla", GOLD)
    s.tag(3)
    s.gem("Nucleus", V(), Z, X, (0.209, 0.221, 0.209), EMBER, 18)
    axes = directions(0)[2]
    for i, n in enumerate(axes):
        s.tag(4, i)
        s.wire(
            "Radial beam",
            [0.149 * n, 0.417 * n, 0.787 * n],
            [0.027, 0.021, 0.017],
            OPAL,
            6,
            axis=n.orthogonal(),
        )
        if s.draft:
            s.wire(
                "Needle",
                [0.769 * n, 0.829 * n, 1.189 * n],
                [0.041, 0.027, 0.0],
                SILVER,
                7,
                axis=n.orthogonal(),
            )
        else:
            needle(s, n, i)
    if not s.draft:
        for i, n in enumerate(corners[::5]):
            if any(n.dot(a) > 0.991 for a in axes):
                continue
            s.tag(5, i)
            u = n.orthogonal().normalized()
            v = n.cross(u)
            k = 0.163 + 0.071 * sin(4.31 * i) + 0.051 * cos(0.713 * i)
            base = 0.783 * n
            elbow = base + 0.61 * k * n + 0.021 * u + 0.027 * sin(2.317 * i) * v
            a = elbow + 0.391 * k * n + 0.039 * v + 0.011 * u
            b = elbow + 0.343 * k * n - 0.031 * v + 0.029 * u
            s.wire("Spicule", [base, elbow, a], [0.015, 0.009, 0.0], SILVER, 6, axis=u)
            s.wire("Fork", [elbow, b], [0.009, 0.0], SILVER, 6, axis=u)
            s.gem("Sensor", elbow, n, u, (0.013, 0.014, 0.013), OPAL, 6)
    drifting(s, 1)
    drifting(s, 2)
