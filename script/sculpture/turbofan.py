"""Swept fan blades, spinner, inlet lip and stationary outlet guide vanes."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, OPAL, SILVER, Z, polar

BLADES = 22


def annulus(s, name, profile, finish, closed=True):
    steps = 64 if s.draft else 112
    rows = []
    for radius, depth in profile:
        row = [polar(tau * i / steps) * radius + depth * Z for i in range(steps)]
        rows.append(row if radius else [depth * Z])
    s.loft(name, rows, finish, True, closed)


def rotor(s, index):
    s.tag(1, index)
    count = 8 if s.draft else 18
    sections = 10 if s.draft else 18
    rows, edge = [], []
    for j in range(count + 1):
        u = j / count
        r = 0.199 + 0.659 * u
        # Sweep back in the middle before advancing at the tip.
        a = tau * index / BLADES - 0.431 * u + 0.671 * u * u
        span = 0.107 + 0.021 * sin(2.71 * u)
        depth = 0.091 - 0.053 * u + 0.093 * u * u
        pitch = 0.089 - 0.039 * u
        chord = []
        for k in range(sections):
            b = tau * k / sections
            x = cos(b)
            z = depth + x * pitch + 0.027 * (1 - x * x)
            skin = sin(b) * (0.0091 + 0.011 * (1 - u)) * (1 + 0.51 * x)
            chord.append(r * polar(a + span * x) + Z * (z + skin))
        rows.append(chord)
        edge.append(chord[0])
    s.loft("Composite aerofoil", rows, ENAMEL, True)
    s.wire("Leading edge", edge, 0.0057, SILVER, 6)


def guide(s, index):
    s.tag(0, index)
    rows = []
    for j in range(5):
        u = j / 4
        r = 0.247 + 0.631 * u
        a = tau * index / (2 * BLADES) - 0.103 * u
        rows.append([
            r * polar(a + 0.047 * k) + Z * (-0.207 + 0.057 * k + 0.009 * side)
            for k, side in [(-1, 1), (1, 1), (1, -1), (-1, -1)]
        ])
    s.loft("Outlet guide vane", rows, GOLD)


def create(s):
    for i in range(BLADES):
        rotor(s, i)
        guide(s, 2 * i)
        guide(s, 2 * i + 1)
    s.tag(2)
    annulus(s, "Spinner", [
        (0., 0.425), (0.037, 0.419), (0.073, 0.399), (0.133, 0.339),
        (0.191, 0.241), (0.211, 0.191), (0.221, -0.061), (0., -0.061),
    ], INK, False)
    s.ring("Spinner seam", 0.209, 0.197, 0.009, SILVER)
    s.tag(0)
    annulus(s, "Core inlet", [
        (0.21, -0.21), (0.21, -0.079), (0.229, -0.067),
        (0.25, -0.081), (0.253, -0.239),
    ], INK)
    s.ring("Core light", 0.26, -0.171, 0.009, OPAL)
    annulus(s, "Fan case", [
        (0.871, -0.31), (0.871, 0.219), (0.889, 0.27), (0.913, 0.289),
        (0.949, 0.27), (0.969, 0.19), (0.969, -0.327),
    ], SILVER)
    s.ring("Inspection seal", 0.887, 0.267, 0.0067, GOLD)
    s.ring("Intake", 0.951, 0.271, 0.0063, OPAL)
