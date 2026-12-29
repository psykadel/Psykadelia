"""Knossos. A painted bull and an ivory acrobat with gilt wire curls.

The Knossos frescoes and the miniature from the same palace suggest
two views of a vault. The jump is an imagined performance.
"""

from math import cos, pi, sin, tau

from mathutils import Vector

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, smooth

HIP = X*1.751 + Y*0.739
OX = EMBER
IVORY = SILVER


def hull(s, name, sections, finish, axis=X, start=Vector((0, 0, 0)), sides=16):
    # Stations along a bone. The first radius is in the plane of motion.
    u = Y if axis == X else X
    rows = []
    for at, height, a, b in smooth(sections, 2):
        center = start + axis*at + u*height
        rows.append([center + u*a*cos(tau*i/sides) + Z*b*sin(tau*i/sides)
                     for i in range(sides)] if a > 0 else [center])
    s.loft(name, rows, finish, True)


def oval(s, name, center, a, b, depth, finish, sides=12):
    rows = []
    for j in range(9):
        t = j*pi/8
        c = center + b*cos(t)
        rows.append([c + sin(t) * (a*cos(tau*i/sides) + depth*sin(tau*i/sides))
                     for i in range(sides)] if 0 < j < 8 else [c])
    s.loft(name, rows, finish, True)


def bull(s):
    s.tag(0)
    hull(s, "Barrel", [
        (-0.779, 0.879, 0, 0),
        (-0.707, 0.862, 0.203, 0.143),
        (-0.51, 0.861, 0.269, 0.217),
        (-0.259, 0.861, 0.239, 0.189),
        (0.013, 0.843, 0.283, 0.237),
        (0.261, 0.879, 0.309, 0.251),
        (0.448, 0.907, 0.351, 0.23),
        (0.603, 0.942, 0.309, 0.199),
        (0.731, 0.949, 0.219, 0.147),
        (0.797, 0.907, 0, 0),
    ], OX, sides=24)
    s.tag(1)
    hull(s, "Crest", [
        (0.399, 0.947, 0, 0),
        (0.537, 0.971, 0.261, 0.157),
        (0.691, 0.989, 0.249, 0.181),
        (0.89, 0.941, 0.191, 0.173),
        (1.019, 0.879, 0, 0),
    ], OX)
    hull(s, "Dewlap", [
        (0.531, 0.707, 0, 0),
        (0.603, 0.713, 0.123, 0.057),
        (0.701, 0.691, 0.141, 0.037),
        (0.891, 0.789, 0.073, 0.031),
        (0.919, 0.817, 0, 0),
    ], OX)
    hull(s, "Face", [
        (0.717, 0.891, 0, 0),
        (0.827, 0.91, 0.157, 0.137),
        (0.969, 0.867, 0.193, 0.167),
        (1.061, 0.794, 0.157, 0.141),
        (1.139, 0.703, 0.131, 0.107),
        (1.227, 0.661, 0.091, 0.073),
        (1.271, 0.657, 0, 0),
    ], OX, sides=18)
    oval(s, "Muzzle", X*1.181 + Y*0.663, X*0.117 - Y*0.031, Y*0.071, Z*0.12, IVORY)
    for i, side in enumerate((-Z, Z)):
        s.tag(1, i)
        eye = X*1.009 + Y*0.881 + side*0.159
        oval(s, f"Socket {i}", eye, X*0.057, Y*0.033, Z*0.013, INK)
        oval(s, f"Eye {i}", eye+side*0.011, X*0.039, Y*0.024, Z*0.009, IVORY)
        oval(s, f"Iris {i}", eye+side*0.017+X*0.009, X*0.019, Y*0.023, Z*0.008, INK)
        oval(s, f"Spark {i}", eye+side*0.024+X*0.017+Y*0.007, X*0.005, Y*0.005, Z*0.004, OPAL)
        oval(s, f"Nostril {i}", X*1.231 + Y*0.683 + side*0.101,
             X*0.033 - Y*0.009, Y*0.017, Z*0.017, INK)
        oval(s, f"Ear {i}", X*0.797 + Y*0.939 + side*0.21,
             side*0.117-X*0.109+Y*0.009, Y*0.047, side*0.031+X*0.047, OX)
        points = [X*x + Y*y + side*z for x, y, z in smooth([
            (0.923, 0.981, 0.067), (0.987, 1.029, 0.181),
            (1.099, 1.081, 0.281), (1.299, 1.137, 0.363),
            (1.419, 1.251, 0.347), (1.457, 1.389, 0.259),
        ], 3)]
        s.wire(f"Horn {i}", points, [0.073*(1-(j/15)**1.09) for j in range(16)],
               GOLD, sides=12)
    s.tag(2)
    tail = [X*x + Y*y + Z*z for x, y, z in smooth([
        (-0.62, 1.003, 0.), (-0.799, 1.023, 0.031), (-0.913, 0.921, 0.091),
        (-1.059, 0.841, 0.141), (-1.239, 0.891, 0.061), (-1.343, 1.003, 0.),
    ], 3)]
    s.wire("Switch", tail, [0.027-0.00089*j for j in range(16)], OX)
    oval(s, "Brush", tail[-1], X*0.041 + Y*0.011, Y*0.127-X*0.059, Z*0.031, INK)
    for pair, x in enumerate((-0.487, 0.443)):
        for i, side in enumerate((-Z, Z)):
            k = 2*pair+i
            at = X*x + side*0.147
            s.tag(3, k)
            # A separate cannon below the carpus or hock keeps the two
            # bends of each leg visible in the airborne silhouette.
            hull(s, f"Thigh {k}", [
                (0.489, 0, 0, 0), (0.557, 0., 0.077, 0.063),
                (0.639, 0., 0.101, 0.079), (0.773, 0, 0.161, 0.119),
                (0.887, 0., 0.157, 0.117), (0.961, 0., 0.119, 0.091),
                (1.071, 0., 0., 0.),
            ], OX, Y, at, 12)
            s.tag(4, k)
            hull(s, f"Shin {k}", [
                (0.249, 0, 0, 0), (0.291, 0., 0.051, 0.04),
                (0.371, 0., 0.053, 0.047), (0.489, 0., 0.079, 0.057),
                (0.557, 0., 0.073, 0.053), (0.621, 0, 0, 0),
            ], OX, Y, at, 10)
            s.tag(5, k)
            hull(s, f"Cannon {k}", [
                (0.039, 0, 0, 0), (0.083, 0., 0.041, 0.037),
                (0.217, 0., 0.041, 0.033), (0.287, 0., 0.049, 0.041),
                (0.337, 0., 0., 0.),
            ], OX, Y, at, 10)
            s.tag(6, k)
            for half in (-1, 1):
                p = at + side*0.025*half
                rings = []
                for y, a, b, dx in [(0, 0.083, 0.023, 0.037), (0.019, 0.079, 0.023, 0.031),
                                     (0.073, 0.057, 0.021, 0.009), (0.099, 0.037, 0.017, 0.)]:
                    rings.append([p+X*(dx+a*cos(tau*j/10))+Y*y+Z*b*sin(tau*j/10) for j in range(10)])
                s.loft(f"Hoof {k}.{half}", rings, INK, True)


def athlete(s):
    s.tag(10)
    hull(s, "Tunic", [
        (-0.073, 0, 0, 0), (-0.009, 0.003, 0.073, 0.099),
        (0.103, 0.007, 0.053, 0.079), (0.231, 0.011, 0.079, 0.113),
        (0.309, 0.003, 0.089, 0.123), (0.389, -0.003, 0.051, 0.099),
        (0.413, -0.006, 0, 0),
    ], ENAMEL, Y, HIP, 16)
    hull(s, "Girdle", [
        (0.047, 0.009, 0.073, 0.101), (0.077, 0.007, 0.07, 0.093),
        (0.119, 0.007, 0.059, 0.087),
    ], GOLD, Y, HIP, 22)
    hull(s, "Kilt", [
        (-0.091, 0., 0.097, 0.137), (-0.037, 0.003, 0.093, 0.131),
        (0.051, 0.009, 0.071, 0.097),
    ], LAPIS, Y, HIP, 18)
    oval(s, "Throat", HIP+Y*0.417-X*0.009, X*0.049, Y*0.061, Z*0.037, IVORY)
    s.tag(11)
    hull(s, "Brow", [
        (0.429, -0.041, 0, 0), (0.441, -0.039, 0.041, 0.043),
        (0.481, -0.031, 0.067, 0.061), (0.537, -0.013, 0.083, 0.073),
        (0.593, -0.006, 0.061, 0.051), (0.613, -0.005, 0., 0.),
    ], IVORY, Y, HIP, 14)
    oval(s, "Nose", HIP+Y*0.491-X*0.093, X*0.022, Y*0.025+X*0.007, Z*0.013, IVORY)
    oval(s, "Coiffure", HIP+Y*0.554+X*0.009, X*0.094, Y*0.069, Z*0.081, INK)
    oval(s, "Knot", HIP+Y*0.527+X*0.069, X*0.051, Y*0.047, Z*0.053, GOLD)
    for i, side in enumerate((-Z, Z)):
        oval(s, f"Lid {i}", HIP-X*0.077+0.511*Y+side*0.047,
             X*0.017+Y*0.003, Y*0.007, Z*0.009, INK)
        oval(s, f"Ear stud {i}", HIP+0.493*Y+side*0.069,
             X*0.014, Y*0.019, Z*0.009, GOLD)
    for i in range(5):
        s.tag(12, i)
        path = []
        for j in range(17):
            u = j/16
            x = 0.069 + 0.051*sin(0.41+i*0.97+u*9.17)*u + 0.077*u
            path.append(HIP+X*x+Y*(0.533-0.339*u)+Z*((i-2)*0.019+0.031*sin(6.71*u)))
        s.wire(f"Curl {i}", path, [0.013-0.00057*j for j in range(17)],
               GOLD if i % 2 else INK, sides=6)
    for i, side in enumerate((-Z, Z)):
        shoulder = HIP+0.37*Y+side*0.113
        s.tag(13, i)
        hull(s, f"Upper arm {i}", [
            (-0.269, 0, 0, 0), (-0.237, 0, 0.031, 0.029),
            (-0.149, 0., 0.037, 0.033), (-0.079, 0., 0.043, 0.039),
            (0., 0, 0.047, 0.043), (0.043, 0, 0, 0),
        ], IVORY, Y, shoulder, 10)
        hull(s, f"Armlet {i}", [
            (-0.089, 0., 0.046, 0.041), (-0.077, 0., 0.047, 0.043),
            (-0.063, 0., 0.047, 0.046),
        ], GOLD, Y, shoulder, 14)
        s.tag(14, i)
        hull(s, f"Forearm {i}", [
            (-0.49, 0, 0, 0), (-0.46, 0, 0.021, 0.017),
            (-0.33, -0.003, 0.033, 0.029), (-0.251, 0, 0.031, 0.029),
            (-0.229, 0, 0, 0),
        ], IVORY, Y, shoulder, 10)
        hull(s, f"Bracelet {i}", [
            (-0.45, 0., 0.023, 0.019), (-0.433, 0., 0.026, 0.023),
            (-0.419, 0., 0.027, 0.024),
        ], GOLD, Y, shoulder, 10)
        s.tag(15, i)
        palm = shoulder-Y*0.461
        oval(s, f"Palm {i}", palm-0.03*Y, X*0.021, Y*0.043, Z*0.029, IVORY)
        for j in range(4):
            pad = palm-0.053*Y+side*(j-1.5)*0.013
            s.wire(f"Finger {i}.{j}", [pad, pad-0.021*Y, pad-Y*(0.049-0.003*abs(j-1))+X*0.009],
                   [0.007, 0.006, 0.003], IVORY, sides=5)
        s.wire(f"Thumb {i}", [palm, palm-X*0.017-Y*0.019, palm-X*0.029-Y*0.053],
               [0.013, 0.009, 0.005], IVORY, sides=6)
        s.tag(16, i)
        leg = HIP+side*0.061
        hull(s, f"Quadriceps {i}", [
            (-0.381, 0., 0., 0.), (-0.339, 0., 0.039, 0.043),
            (-0.229, 0., 0.047, 0.046), (-0.113, 0., 0.061, 0.057),
            (-0.011, 0., 0.063, 0.061), (0.049, 0., 0., 0.),
        ], IVORY, Y, leg, 12)
        s.tag(17, i)
        hull(s, f"Calf {i}", [
            (-0.699, 0., 0., 0.), (-0.657, 0., 0.029, 0.021),
            (-0.53, 0.003, 0.031, 0.029), (-0.433, 0.007, 0.046, 0.043),
            (-0.351, 0., 0.039, 0.037), (-0.327, 0, 0, 0),
        ], IVORY, Y, leg, 12)
        s.tag(18, i)
        foot = leg-Y*0.668
        hull(s, f"Sandal {i}", [
            (-0.139, -0.053, 0., 0.), (-0.121, -0.047, 0.021, 0.033),
            (-0.071, -0.041, 0.029, 0.043), (0., -0.027, 0.043, 0.039),
            (0.043, -0.039, 0, 0),
        ], LAPIS, X, foot, 10)
        oval(s, f"Buckle {i}", foot-0.037*X-0.011*Y, X*0.013, Y*0.011, Z*0.047, GOLD)


def create(s):
    bull(s)
    athlete(s)
