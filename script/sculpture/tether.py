"""Tether. Soft-jointed pressure suit with a continuous gold face shield.
Joint centres in this pose are shared with the spacewalk in tether.wgsl.
"""

from math import cos, copysign, pi, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, block

AXES = (X, Y, Z)


def hoop(c, a, b, n, power=1):
    def curve(x):
        return copysign(abs(x) ** power, x)

    return [c + a * curve(cos(tau * i / n)) + b * curve(sin(tau * i / n)) for i in range(n)]


def shell(s, name, c, x, y, z, finish, n=16, power=1):
    rows = [[c - y]]
    for j in range(1, n // 2):
        a = tau * j / n
        rows.append(hoop(c - cos(a) * y, sin(a) * x, sin(a) * z, n, power))
    s.loft(name, rows + [[c + y]], finish, True)


def collar(s, name, c, axis, r, d, finish, n=16, oval=1):
    a = (X if abs(axis.x) < 0.9 else Y).cross(axis).normalized()
    b = axis.cross(a)
    rows = [
        hoop(c + axis * (y * d), a * (scale * r * oval), b * (scale * r), n)
        for y, scale in [(-1, 0.91), (-0.72, 1), (0.72, 1), (1, 0.91)]
    ]
    s.loft(name, rows, finish, True)


def head(s):
    eye = 0.774 * Y + 0.019 * Z
    s.tag(1)
    shell(s, "Pressure shell", eye, 0.204 * X, 0.212 * Y, 0.194 * Z, SILVER, 40)
    # A separate gasket follows the curved perimeter of the visor.
    for name, x, y, z, material in [
        ("Shadow seal", 0.199, 0.180, 0.083, INK),
        ("Sun shield", 0.193, 0.174, 0.104, SILVER),
        ("Hood", 0.188, 0.167, 0.113, ENAMEL),
    ]:
        rows = []
        for offset, scale in [(-0.059, 0.981), (-0.008, 1), (0, 0.977)]:
            rows.append(hoop(eye + (z + offset) * Z, x * scale * X, y * scale * Y, 48, 0.775))
        s.loft(name, rows, material, True)
    s.tag(2)
    rows = []
    for j in range(16):
        a = 0.5 * pi * j / 16
        c = eye + (0.101 + 0.149 * sin(a)) * Z
        rows.append(hoop(c, 0.184 * cos(a) * X, 0.162 * cos(a) * Y, 64, 0.81 + 0.19 * sin(a)))
    s.loft("Gold visor", rows + [[eye + 0.250 * Z]], GOLD, True)
    s.tag(1)
    for sign in (-1, 1):
        at = eye + 0.198 * sign * X + 0.018 * Y
        collar(s, "Temple", at, sign * X, 0.079, 0.021, SILVER, 24)
        collar(s, "Hinge", at + 0.022 * sign * X, sign * X, 0.052, 0.007, INK, 24)
        collar(s, "Pivot", at + 0.027 * sign * X, sign * X, 0.027, 0.005, GOLD)
        lamp = eye + 0.159 * sign * X + 0.126 * Y + 0.089 * Z
        block(s, "Flood", lamp, AXES, (0.036, 0.027, 0.039), SILVER, 0.009)
        collar(s, "Reflector", lamp + 0.039 * Z, Z, 0.023, 0.007, ENAMEL)
        collar(s, "Lamp", lamp + 0.046 * Z, Z, 0.015, 0.004, OPAL)
    s.tag(0)
    for i, (y, r, finish) in enumerate([(0.559, 0.167, INK), (0.583, 0.173, GOLD),
                                         (0.604, 0.165, SILVER), (0.627, 0.153, INK)]):
        collar(s, f"Neck ring {i}", y * Y, Y, r, 0.012, finish, 40)


def body(s):
    s.tag(0)
    rings = [
        (-0.059, 0.117, 0.117), (0.026, 0.208, 0.138), (0.105, 0.211, 0.146),
        (0.175, 0.196, 0.141), (0.283, 0.211, 0.151), (0.397, 0.223, 0.162),
        (0.486, 0.231, 0.156), (0.537, 0.211, 0.143), (0.574, 0.149, 0.133),
    ]
    s.loft("Hard upper torso", [hoop(y * Y, w * X, d * Z, 28, 0.713)
                                for y, w, d in rings], SILVER, True)
    block(s, "Life support", 0.337 * Y - 0.209 * Z, AXES, (0.227, 0.349, 0.119), SILVER, 0.041)
    block(s, "Battery", 0.329 * Y - 0.309 * Z, AXES, (0.192, 0.281, 0.043), CRYSTAL, 0.021)
    for j in range(6):
        block(s, "Cooling fin", (0.21 + j * 0.043) * Y - 0.349 * Z, AXES,
              (0.169, 0.009, 0.017), SILVER, 0.005)
    block(s, "Transceiver", 0.435 * Y + 0.151 * Z, AXES, (0.153, 0.101, 0.063), SILVER, 0.021)
    block(s, "Control panel", 0.434 * Y + 0.213 * Z, AXES, (0.137, 0.083, 0.01), INK, 0.009)
    for j in range(16):
        s.tag(0, j, 1)
        block(s, "Level", (j - 7.5) * 0.015 * X + 0.465 * Y + 0.224 * Z, AXES,
              (0.005, 0.023, 0.004), OPAL)
    s.tag(0)
    for j in range(5):
        collar(s, "Switch", (j - 2) * 0.048 * X + 0.394 * Y + 0.221 * Z, Z,
               0.017, 0.011, [EMBER, SILVER, INK, SILVER, ENAMEL][j], 12)
    belt = [hoop(y * Y, w * X, 0.158 * Z, 24, 0.767)
            for y, w in [(0.062, 0.212), (0.073, 0.218), (0.117, 0.218), (0.131, 0.211)]]
    s.loft("Waist bearing", belt, ENAMEL, True)
    block(s, "Buckle", 0.094 * Y + 0.159 * Z, AXES, (0.046, 0.03, 0.011), GOLD, 0.007)
    for side in (-1, 1):
        port = side * 0.116 * X + 0.239 * Y + 0.137 * Z
        collar(s, "Hose coupling", port, Z, 0.054, 0.033, INK, 20)
        collar(s, "Hose collar", port + Z * 0.038, Z, 0.043, 0.013, GOLD, 20)
        path = []
        for i in range(29):
            u = i / 28
            p = port + side * X * (0.119 * (1 - cos(u * pi)))
            p -= Y * (0.123 * sin(pi * u))
            p += Z * (0.036 + 0.171 * sin(pi * u) - 0.413 * u**2)
            path.append(p)
        s.wire("Regulator", path, [0.022 + 0.005 * (j % 2) for j in range(29)], CRYSTAL, 10,
               axis=X)
        collar(s, "Pack coupling", path[-1] - side * 0.074 * X, side * X, 0.046, 0.079, SILVER)
        strap = side * 0.178 * X
        s.wire("Harness", [strap + y * Y + z * Z for y, z in (
            (0.312, 0.129), (0.499, 0.135), (0.568, 0.064), (0.571, -0.147)
        )], 0.017, ENAMEL, 8, axis=X)


def sleeve(s, name, start, end, r, tip, folds):
    axis = (end - start).normalized()
    a = axis.cross(X).normalized()
    b = axis.cross(a)
    rows = []
    for j in range(folds * 3 + 1):
        t = j / (folds * 3)
        ring = []
        for k in range(16):
            angle = tau * k / 16
            pleat = 0.037 * sin(3 * angle + 13 * t) + 0.081 * cos(tau * j / 3 + sin(angle + 10 * t))
            size = (r + (tip - r) * t) * (1 + pleat)
            ring.append(start.lerp(end, t) + (cos(angle) * a + sin(angle) * b) * size)
        rows.append(ring)
    s.loft(name, rows, SILVER, True)
    for i, t in enumerate([0.08, 0.42, 0.49]):
        collar(s, "Bearing" if not i else "Stripe", start.lerp(end, t), axis,
               (r + (tip - r) * t) * 1.08, 0.015 if i != 2 else 0.004, INK if not i else EMBER)


def arm(s, index, sign):
    shoulder = sign * 0.234 * X + 0.465 * Y
    elbow = sign * 0.424 * X + 0.214 * Y + 0.026 * Z
    wrist = sign * 0.622 * X + 0.077 * Y + 0.169 * Z
    s.tag(3, index)
    shell(s, "Deltoid", shoulder, 0.111 * X, 0.111 * Y, 0.119 * Z, SILVER)
    sleeve(s, "Arm", shoulder, elbow, 0.103, 0.081, 7)
    s.tag(4, index)
    shell(s, "Elbow", elbow, 0.083 * X, 0.083 * Y, 0.085 * Z, CRYSTAL)
    sleeve(s, "Forearm", elbow, wrist, 0.087, 0.068, 6)
    a = (wrist - elbow).normalized()
    b = (Y - Y.dot(a) * a).normalized()
    c = a.cross(b) * sign
    for i, finish in enumerate((ENAMEL, GOLD, INK)):
        collar(s, "Cuff", wrist + a * (i - 1) * 0.02, a, 0.072, 0.012, finish, oval=0.9)
    shell(s, "Glove", wrist + a * 0.069, a * 0.071, b * 0.061, c * 0.034, SILVER)
    for j, length in enumerate((0.073, 0.091, 0.099, 0.088)):
        base = wrist + a * 0.111 + b * (j - 1.5) * 0.026
        reach = a * length + b * (j - 1.5) * 0.013
        tip = base + reach - c * 0.032
        s.wire("Gauntlet", [base, base + reach * 0.61, tip], [0.016, 0.014, 0.012],
               SILVER, 8, axis=b)
        shell(s, "Finger pad", tip, 0.013 * a, 0.012 * b, 0.013 * c, INK, 8)
    start = wrist + 0.047 * a + 0.043 * b
    s.wire("Thumb", [start, start + 0.043 * b, start + 0.047 * a + 0.073 * b - 0.039 * c],
           [0.024, 0.022, 0.014], SILVER, 10, axis=c)


def leg(s, index, sign):
    hip = sign * 0.11 * X + 0.018 * Y
    knee = sign * 0.143 * X - 0.389 * Y + 0.081 * Z
    ankle = sign * 0.169 * X - 0.792 * Y + 0.034 * Z
    s.tag(5, index)
    shell(s, "Hip", hip, 0.113 * X, 0.111 * Y, 0.117 * Z, SILVER)
    sleeve(s, "Thigh", hip, knee, 0.121, 0.101, 8)
    block(s, "Chart pocket", hip + sign * 0.109 * X - 0.19 * Y + 0.059 * Z, AXES,
          (0.038, 0.093, 0.071), SILVER, 0.013)
    s.tag(6, index)
    shell(s, "Knee", knee, 0.108 * X, 0.111 * Y, 0.108 * Z, CRYSTAL)
    shell(s, "Knee cap", knee + 0.067 * Z, 0.098 * X, 0.111 * Y, 0.062 * Z, SILVER)
    sleeve(s, "Calf", knee, ankle, 0.104, 0.093, 8)
    collar(s, "Boot ring", ankle, Y, 0.107, 0.031, ENAMEL)
    block(s, "Boot", ankle - 0.079 * Y + 0.04 * Z, AXES, (0.097, 0.081, 0.152), SILVER, 0.049)
    block(s, "Toe guard", ankle - 0.111 * Y + 0.158 * Z, AXES, (0.096, 0.049, 0.039), CRYSTAL, 0.022)
    block(s, "Sole", ankle - 0.159 * Y + 0.044 * Z, AXES, (0.1, 0.023, 0.157), INK, 0.017)
    for j in range(7):
        block(s, "Tread", ankle - 0.183 * Y + (0.041 * j - 0.077) * Z, AXES,
              (0.089, 0.008, 0.012), CRYSTAL)


def create(s):
    body(s)
    head(s)
    for index, sign in enumerate((-1, 1)):
        arm(s, index, sign)
        leg(s, index, sign)
