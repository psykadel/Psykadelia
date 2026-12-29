"""Glissade. A silver skater in vermilion enamel with articulated limbs."""

from math import cos, pi, sin, tau

from studio import GOLD, INK, NACRE, OPAL, EMBER, SILVER, X, Y, Z, block, smooth

HIP, KNEE, ANKLE = 0.97, 0.534, 0.137
SHOULDER = 1.419


def profile(s, name, center, stages, finish, axis=Y, count=12):
    u, v = (X, Z) if axis == Y else (Y, Z)
    rings = []
    for length, a, b, depth in smooth(stages, 2):
        c = center + axis*length + Z*depth
        rings.append([c+u*a*cos(tau*i/count)+v*b*sin(tau*i/count) for i in range(count)]
                     if a > 0 else [c])
    s.loft(name, rings, finish, smooth=True)


def ellipsoid(s, name, center, radii, finish, steps=8):
    x, y, z = radii
    rows = []
    for i in range(steps+1):
        c = center + Y*(y*cos(pi*i/steps))
        rows.append([c+sin(pi*i/steps)*(X*(x*cos(tau*j/12)) + Z*(z*sin(tau*j/12)))
                     for j in range(12)] if 0 < i < steps else [c])
    s.loft(name, rows, finish, smooth=True)


def skates(s, i, axis):
    s.tag(1, i)
    profile(s, "Boot", axis, [
        (0.058, 0., 0., 0.039), (0.074, 0.051, 0.121, 0.049),
        (0.111, 0.056, 0.124, 0.052), (0.14, 0.043, 0.069, 0.013),
        (0.182, 0.046, 0.057, -0.003), (0.201, 0.046, 0.057, -0.003),
    ], SILVER)
    blade = [(-0.129, 0.004), (0.101, 0.004), (0.153, 0.011),
             (0.18, 0.038), (0.169, 0.061), (0.131, 0.03), (-0.129, 0.027)]
    s.loft("Runner", [[axis+x*X+y*Y+z*Z for z, y in blade]
                      for x in (-0.006, 0.006)], OPAL, bevel=0.003)
    for z in (-0.041, 0.119):
        block(s, "Post", axis+z*Z+0.047*Y, (X, Y, Z), (0.014, 0.029, 0.013), GOLD)
    if not s.draft:
        for j in range(4):
            s.wire("Eyelets", [axis+Y*(0.136+0.017*j)+Z*0.06+X*k
                                for k in (-0.034, 0.034)], 0.004, GOLD, sides=5, axis=Y)

    s.tag(2, i)
    profile(s, "Calf", axis, [
        (ANKLE, 0.031, 0.033, 0.), (0.214, 0.039, 0.041, 0.),
        (0.309, 0.041, 0.044, -0.007), (0.401, 0.061, 0.071, -0.017),
        (0.478, 0.051, 0.059, 0.), (KNEE, 0.049, 0.056, 0.),
    ], INK)
    ellipsoid(s, "Knee", axis+KNEE*Y, (0.052, 0.051, 0.059), GOLD)
    s.tag(3, i)
    profile(s, "Thigh", axis, [
        (KNEE, 0.05, 0.052, 0.), (0.587, 0.051, 0.061, 0.),
        (0.73, 0.079, 0.089, 0.011), (0.871, 0.079, 0.101, -0.003),
        (HIP, 0.077, 0.103, -0.01), (1.014, 0., 0., -0.01)
    ], INK)


def sleeve(s, i, sign):
    axis = X*sign
    root = Y*SHOULDER
    s.tag(4, i)
    profile(s, "Sleeve", root, [
        (0.123, 0., 0., 0.), (0.163, 0.067, 0.063, 0.),
        (0.226, 0.057, 0.056, -0.004), (0.317, 0.056, 0.057, 0.),
        (0.403, 0.04, 0.043, 0.), (0.456, 0.036, 0.037, 0.)
    ], EMBER, axis)
    ellipsoid(s, "Elbow", root+axis*0.456, (0.041, 0.04, 0.041), GOLD)
    s.tag(5, i)
    profile(s, "Gauntlet", root, [
        (0.456, 0.033, 0.039, 0.), (0.523, 0.042, 0.043, -0.003),
        (0.611, 0.033, 0.033, 0.), (0.684, 0.023, 0.027, 0.),
        (0.696, 0.026, 0.027, 0.)
    ], NACRE, axis)
    profile(s, "Glove", root, [
        (0.689, 0.021, 0.023, 0.), (0.741, 0.019, 0.042, 0.),
        (0.788, 0.014, 0.039, 0.), (0.83, 0.008, 0.017, 0.),
        (0.859, 0., 0., -0.01)
    ], SILVER, axis)
    ellipsoid(s, "Thumb", root+axis*0.759+0.044*Z, (0.047, 0.014, 0.011), SILVER)
    ellipsoid(s, "Cuff", root+axis*0.681, (0.014, 0.036, 0.036), OPAL)


def coat(s):
    s.tag(0)
    profile(s, "Doublet", X*0, [
        (0.876, 0., 0., -0.009), (0.926, 0.139, 0.119, -0.016),
        (1.001, 0.163, 0.123, -0.017), (1.163, 0.11, 0.089, 0.),
        (1.301, 0.159, 0.12, 0.014), (1.371, 0.173, 0.104, 0.009),
        (1.425, 0.179, 0.091, -0.003), (1.472, 0.079, 0.071, 0.),
        (1.486, 0.051, 0.051, 0.)
    ], NACRE, count=24)
    profile(s, "Collar", X*0, [
        (1.421, 0.063, 0.067, 0.), (1.504, 0.053, 0.054, 0.),
        (1.571, 0.051, 0.054, 0.)
    ], INK)
    for i, sign in enumerate((-1, 1)):
        sleeve(s, i, sign)
    s.tag(6)
    hem = []
    for y, width, depth in [(1.157, 0.117, 0.097), (1.043, 0.157, 0.139),
                            (0.977, 0.199, 0.161), (0.903, 0.271, 0.203),
                            (0.811, 0.329, 0.291), (0.894, 0.234, 0.181),
                            (1.023, 0.127, 0.118)]:
        ring = []
        for j in range(56):
            a = tau*j/56
            fold = (1.157-y)*0.061*cos(14*a)
            ring.append(X*(width+fold)*cos(a)+Y*(y+0.41*fold)+Z*(depth+fold)*sin(a))
        hem.append(ring)
    s.loft("Pleats", hem, EMBER, smooth=True, closed=True)
    for j in (0, 4):
        s.wire("Piping", hem[j], 0.009, GOLD, sides=6, closed=True, axis=Y)


def mask(s):
    s.tag(7)
    profile(s, "Mask", X*0, [
        (1.523, 0., 0., 0.071), (1.549, 0.049, 0.067, 0.043),
        (1.59, 0.071, 0.083, 0.027), (1.64, 0.091, 0.106, 0.007),
        (1.699, 0.087, 0.11, 0.009), (1.767, 0.064, 0.077, 0.),
        (1.793, 0., 0., 0.)
    ], SILVER, count=20)
    ellipsoid(s, "Crown", Y*1.719-Z*0.014, (0.103, 0.11, 0.127), INK, 10)
    ellipsoid(s, "Knot", Y*1.811-Z*0.09, (0.058, 0.054, 0.061), INK)
    ellipsoid(s, "Band", Y*1.77-Z*0.071, (0.067, 0.029, 0.071), GOLD)
    s.gem("Brooch", Y*1.739+Z*0.109, Y, X, (0.023, 0.053, 0.014), OPAL)
    s.gem("Nose", Y*1.621+Z*0.111, Y, X, (0.013, 0.031, 0.021), SILVER)
    for sign in (-1, 1):
        edge = [(0.013, 1.637, 0.113), (0.043, 1.634, 0.103), (0.079, 1.653, 0.061)]
        s.wire("Lids", [x*X*sign+y*Y+z*Z for x, y, z in edge],
               [0.002, 0.008, 0.004], INK, sides=6, axis=Y)
        s.gem("Pendant", X*(0.093*sign)+Y*1.601, Y, X, (0.016, 0.051, 0.016), GOLD)


def create(s):
    for i, sign in enumerate((-1, 1)):
        skates(s, i, X*(sign*0.083))
    coat(s)
    mask(s)
