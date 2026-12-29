"""Brewster. Eight involute gears for a polariscope.

The 72-tooth annulus is fixed. All six 18-tooth pinions mesh with
both the annulus and the 36-tooth sun at one common module.
"""

from math import acos, cos, pi, radians, tan, tau

from studio import CRYSTAL, GOLD, INK, OPAL, SILVER, X, Z, polar

PITCH = 0.48
MODULE = PITCH / 18
PRESSURE = radians(20)
ORBIT = 1.5 * PITCH


def profile(teeth, inside):
    """Trace short involute flanks on both sides of every pitch line."""
    direction = -1 if inside else 1
    pitch = MODULE * teeth * 0.5
    base = pitch * cos(PRESSURE)
    root = pitch - direction * 1.19 * MODULE
    tip = pitch + direction * 0.961 * MODULE
    flank = []
    for r in (root, pitch - 0.37 * direction * MODULE, pitch + 0.39 * direction * MODULE, tip):
        alpha = acos(min(1, base / r))
        roll = tan(PRESSURE) - PRESSURE - tan(alpha) + alpha
        # A little running clearance on each driven face.
        width = 0.475 * pi / teeth + direction * roll
        flank.append((r, width))
    for i in range(teeth):
        bearing = tau * i / teeth
        for r, width in flank:
            yield r, bearing - width
        for r, width in reversed(flank):
            yield r, bearing + width


def wheel(s, name, index, teeth, bearing, bore, depth):
    inside = index == 7
    planet = index not in (0, 7)
    origin = polar(bearing) * ORBIT if planet else 0 * X
    phase = bearing + pi / teeth if planet else 0

    def row(r, h, count):
        return [origin + r * polar(tau * i / count) + h * Z for i in range(count)]

    def rim(title, points, finish, steps=32):
        s.loft(title, [row(r, h, steps) for r, h in points], finish, True, True)

    def wire(title, r, h, thickness, finish, count):
        s.wire(title, row(r, h, count), thickness, finish, 6, True)

    s.tag(index, teeth)
    # Keep the full involute and bevel at the rim, but terminate
    # those edges at the root of each tooth. Otherwise they make
    # hundreds of thin triangles across the flat face of the lens.
    outline = list(profile(teeth, inside))
    roll = -0.0037 if inside else 0.0037
    points, faces = [], []

    def loop(contour, z):
        ids = []
        for r, angle in contour:
            ids.append(len(points))
            points.append(origin + r * polar(angle + phase) + z * Z)
        return ids

    def join(a, b):
        for j in range(len(a)):
            faces.append([a[j - 1], a[j], b[j], b[j - 1]])

    lower = loop(outline, -depth)
    wall = loop(outline, depth - abs(roll))
    top = loop(((r - roll, a) for r, a in outline), depth)
    join(lower, wall)
    join(wall, top)

    def cap(edge, z):
        roots = []
        width = len(edge) // teeth
        for start in range(0, len(edge), width):
            faces.append(edge[start : start + width])
            roots.extend([start, start + width - 1])
        hub = loop(((bore, outline[j][1]) for j in roots), z)
        join([edge[j] for j in roots], hub)
        return hub

    join(cap(top, depth), cap(lower, -depth))
    s.solid(name, points, faces, CRYSTAL)
    s.tag(index, teeth, 1)
    if inside:
        rim("Reeded stator", [(1.083, -depth), (1.109, -depth), (1.116, 0.),
                               (1.109, depth), (1.087, depth + 0.009)], INK, 144)
        wire("Retainer", 1.091, depth + 0.013, 0.009, GOLD, 132)
        wire("Vernier", 1.059, depth, 0.003, SILVER, 132)
        for i in range(12):
            s.gem("Register", polar(tau * i / 12) * 1.077 + Z * (depth + 0.001),
                  Z, X, (0.009, 0.013, 0.009), OPAL, 6)
        return
    rim("Sleeve", [(bore * 0.39, -depth), (bore * 0.931, -depth),
                   (bore * 1.017, depth), (bore, depth + 0.013),
                   (bore * 0.89, depth + 0.023), (bore * 0.43, depth + 0.023)], GOLD)
    wire("Race", bore * 0.591, depth + 0.021, 0.004, INK, 32)
    wire("Chased rim", MODULE * (0.5 * teeth - 1.64), depth, 0.003, GOLD, teeth * 2)
    s.tag(index, teeth, 2)
    s.gem("Bearing jewel", origin + Z * (depth + 0.031), Z, X,
          (bore * 0.597, 0.037, bore * 0.597), OPAL, 12)


def create(s):
    wheel(s, "Sun", 0, 36, 0., 0.077, 0.059)
    for i in range(6):
        wheel(s, "Planet", i + 1, 18, tau * i / 6, 0.053, 0.0571)
    wheel(s, "Annulus", 7, 72, 0., 1.089, 0.069)
