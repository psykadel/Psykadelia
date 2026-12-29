"""Plecotus. A long-eared bat, the wing sails hanging from its fingers."""

from math import cos, pi, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, LAPIS, NACRE, OPAL, X, Y, Z, smooth


def skin(s, name, root, a, b, bow, c1, c2):
    # Adjacent sails use the same eleven points along their common finger.
    # Bow pulls each trailing edge in towards the wrist between fingertips.
    ribs = [[root]]
    for i in range(1, 12):
        f = i / 11
        outer, inner = [], []
        for j in range(9):
            g = j / 8
            rim = a.lerp(b, g)
            scallop = sin(pi * g)
            p = root.lerp(rim, f - bow * f ** 3 * scallop)
            p += sin(pi * f) * (c1.lerp(c2, g) + Z * (0.041 * scallop))
            outer.append(p + 0.003 * Z)
            inner.append(p - 0.003 * Z)
        ribs.append(outer + inner[::-1])
    # Close the narrow hem one stitch at a time. A single polygon across
    # the whole rim would include collinear triangles on its straight runs.
    points = [root]
    faces = []
    for rib in ribs[1:]:
        base = len(points)
        n = len(rib)
        points.extend(rib)
        for j in range(n):
            a, b = base + j, base + (j+1) % n
            faces.append([0, a, b] if base == 1 else [a-n, b-n, b, a])
    for j in range(8):
        faces.append([base+j, base+j+1, base+n-2-j, base+n-1-j])
    s.solid(name, points, faces, ENAMEL, True)


def plum(s, name, p, a, b, c, finish):
    rings = []
    for j in range(11):
        r = sin(j * pi / 10)
        centre = p + b * cos(j * pi / 10)
        rings.append([centre + r * (a * cos(i * tau / 14) + c * sin(i * tau / 14))
                      for i in range(14)] if 0 < j < 10 else [centre])
    s.loft(name, rings, finish, True)


def ear(s, outward, i):
    # Rolled, cupped pinna. Its hollow faces forward, along the flight axis.
    rows = []
    lips = []
    for j in range(15):
        u = j / 14
        p = outward * (0.053 + 0.119*u + 0.033*sin(pi*u))
        p += Y * (0.218 + 0.159*u - 0.051*sin(pi*u)) + Z * (0.11 + 0.34*u)
        w = 0.077 * sin(pi * u) ** 0.57 + 0.039 * (1-u)
        a, b = [], []
        for k in range(11):
            x = (k-5)/5
            q = p + w * (x*outward + 0.579*x*x*Y - x*Z*0.31)
            a.append(q + 0.004*Y)
            b.append(q - 0.004*Y)
        lips.append((a[0], a[-1]))
        rows.append(a + b[::-1] if j < 14 else [p])
    s.loft(f"Auricle {i}", rows, NACRE, True)
    path = [a for a, _ in lips] + [b for _, b in reversed(lips[:-1])]
    s.wire(f"Helix {i}", path, 0.009, GOLD, sides=6, axis=Y)
    s.gem(f"Tragus {i}", outward*0.073 + Y*0.225 + Z*0.183, Z + outward*0.19 + Y*0.17,
          outward, (0.021, 0.093, 0.011), EMBER)


def create(s):
    s.tag(0)
    ribs = []
    for y, z, w, h in smooth([
        (-0.33, -0.019, 0, 0),
        (-0.213, -0.013, 0.069, 0.057),
        (-0.091, -0.007, 0.09, 0.091),
        (0.029, 0.012, 0.124, 0.119),
        (0.119, 0.036, 0.117, 0.111),
        (0.229, 0.053, 0.051, 0.061),
        (0.256, 0.059, 0, 0),
    ], 3):
        p = Y*y + Z*z
        ribs.append([p + X*w*cos(j*tau/18) + Z*h*sin(j*tau/18) for j in range(18)] if w else [p])
    s.loft("Torso", ribs, LAPIS, True)
    s.tag(1)
    plum(s, "Crown", Y*0.201 + Z*0.076, X*0.123, Y*0.107, Z*0.126, LAPIS)
    plum(s, "Muzzle", Y*0.273 + Z*0.062, X*0.073, Y*0.079, Z*0.059, NACRE)
    plum(s, "Nose", Y*0.343 + Z*0.089, X*0.047, Y*0.024, Z*0.023, INK)
    plum(s, "Mouth", Y*0.337 + Z*0.033, X*0.043, Y*0.014, Z*0.021, INK)
    s.tag(5)
    plum(s, "Jaw", Y*0.309 + Z*0.011, X*0.051, Y*0.039, Z*0.017, NACRE)
    for i, out in enumerate((-X, X)):
        s.tag(1, i)
        s.gem(f"Canine {i}", out*0.028 + Y*0.347 + Z*0.031, -Z + Y*0.07,
              out, (0.007, 0.021, 0.005), GOLD, sides=7)
        plum(s, f"Nostril {i}", out*0.019 + Y*0.363 + Z*0.093,
             out*0.009, Y*0.004, Z*0.007, EMBER)
        orb = out*0.077 + Y*0.279 + Z*0.119
        plum(s, f"Eye {i}", orb, out*0.026, Y*0.024, Z*0.024, INK)
        plum(s, f"Tapetum {i}", orb + Y*0.017 + Z*0.011, out*0.011, Y*0.011, Z*0.011, OPAL)
        s.tag(2, i)
        ear(s, out, i)
        shoulder = out*0.071 + 0.149*Y + 0.014*Z
        elbow = out*0.299 + 0.049*Y + 0.031*Z
        wrist = out*0.591 + 0.309*Y + 0.061*Z
        hip = out*0.059 - 0.171*Y
        foot = out*0.237 - 0.397*Y - 0.011*Z
        thumb = wrist + 0.017*out + 0.093*Y + 0.041*Z
        ends = [
            shoulder, elbow, foot, out*0.637 - 0.373*Y - 0.073*Z,
            out*1.057 - 0.239*Y - 0.117*Z,
            out*1.369 + 0.021*Y - 0.121*Z,
        ]
        bends = [Z*0.031, Z*0.017, Z*0.013, out*0.079 + Z*0.029,
                 out*0.093 + Y*0.053 + Z*0.047, Y*0.119 + Z*0.047]
        for j, (a, b, bow) in enumerate(zip(ends, ends[1:], [0., 0., 0.191, 0.167, 0.187])):
            s.tag(3, i, j)
            skin(s, f"Web {i}.{j}", wrist, a, b, bow, bends[j], bends[j+1])
        s.tag(3, i, 5)
        skin(s, f"Flank {i}", hip, elbow, foot, 0., Z*0., Z*0.)
        s.tag(3, i, 6)
        skin(s, f"Side {i}", elbow, hip, shoulder, 0., Z*0., Z*0.)
        s.tag(3, i, 7)
        skin(s, f"Tail {i}", -Y*0.169, foot, -Y*0.579 - Z*0.053, 0.137, Z*0., Z*0.)
        for j, (end, curve) in enumerate(zip(ends, bends)):
            s.tag(4, i, j)
            path = [wrist.lerp(end, k/11) + sin(pi*k/11)*curve for k in range(12)]
            widths = [max(0.007, (0.023 if j == 1 else 0.014) * (1.-0.59*k/11)) for k in range(12)]
            s.wire(f"Digit {i}.{j}", path, widths, GOLD, sides=7)
        s.tag(4, i, 6)
        s.wire(f"Arm {i}", [elbow, shoulder], [0.019, 0.031], LAPIS)
        s.wire(f"Thumb {i}", [wrist, thumb, thumb + Y*0.021 - out*0.031],
               [0.017, 0.011, 0.002], OPAL)
        s.wire(f"Foot {i}", [hip, foot, foot - Y*0.043 + Z*0.033], [0.023, 0.01, 0.003], GOLD)
