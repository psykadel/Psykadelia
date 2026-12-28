"""Pavo. A cloisonné peacock between two banks of hinged coverts."""

from math import cos, pi, sin, tau

from studio import ENAMEL, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, smooth


def bird(s):
    # Cross sections of the breast, the backwards curl and the crown.
    # Height, lateral displacement, depth, lateral radius, front radius.
    profile = [
        (-1.09, 0, 0.07, 0, 0),
        (-0.95, 0, 0.108, 0.103, 0.093),
        (-0.67, 0.007, 0.118, 0.223, 0.228),
        (-0.531, 0.013, 0.127, 0.219, 0.215),
        (-0.37, 0.031, 0.203, 0.144, 0.139),
        (-0.22, 0.096, 0.247, 0.09, 0.091),
        (-0.083, 0.129, 0.281, 0.068, 0.067),
        (0.043, 0.106, 0.299, 0.061, 0.059),
        (0.108, 0.04, 0.314, 0.081, 0.065),
        (0.164, -0.02, 0.318, 0.127, 0.087),
        (0.205, -0.037, 0.318, 0.117, 0.09),
        (0.252, -0.022, 0.318, 0.076, 0.063),
        (0.266, -0.019, 0.318, 0, 0),
    ]
    rows = []
    sections = smooth([p[:3] for p in profile], 4)
    extent = smooth([p[3:] for p in profile], 4)
    for (y, x, z), (w, d) in zip(sections, extent):
        c = x * X + y * Y + z * Z
        rows.append(
            [c + w * cos(tau * i / 26) * X + d * sin(tau * i / 26) * Z for i in range(26)]
            if w > 0 else [c]
        )
    s.tag(0)
    s.loft("Lapis", rows, LAPIS, True)


def mask(s):
    s.tag(1)
    for sign in (1, -1):
        b = 0.318
        n = sign * Z
        # Enamel skin is exposed above and below the eye.
        for arc in (
            [(-0.132, 0.217, 0.035), (-0.066, 0.238, 0.072), (0.037, 0.224, 0.063)],
            [(-0.135, 0.183, 0.039), (-0.072, 0.154, 0.075), (0.026, 0.113, 0.062)],
        ):
            path = [x * X + y * Y + b * Z + z * n for x, y, z in smooth(arc, 5)]
            radii = [0.004 + 0.019 * (1 - abs(i / 5 - 1)) for i in range(11)]
            s.wire("Ivory", path, radii, SILVER)
        eye = -0.076 * X + 0.198 * Y + b * Z + 0.081 * n
        s.gem("Socket", eye, n, X, (0.027, 0.01, 0.026), INK, 16)
        s.gem("Iris", eye + 0.007 * n, n, X, (0.021, 0.01, 0.021), GOLD, 16)
        s.gem("Pupil", eye + 0.015 * n, n, X, (0.014, 0.012, 0.014), INK, 16)
        s.gem("Glint", eye + 0.023 * n + 0.006 * (Y - X), n, X, (0.005,) * 3, SILVER)
    for h, finish in [(0.019, GOLD), (-0.011, ENAMEL)]:
        path = [
            (-0.113, 0.175, 0.05, 1.7),
            (-0.177, 0.167, 0.035, 1.07),
            (-0.231, 0.149, 0.022, 0.74),
            (-0.267, 0.129, 0, 0),
        ]
        rows = []
        for x, y, w, a in smooth(path, 3):
            c = x * X + y * Y + 0.318 * Z
            if w > 0:
                rows.append([
                    c + w * cos(tau * i / 18) * Z + h * a * (0.67 + sin(tau * i / 18)) * Y
                    for i in range(18)
                ])
            else:
                rows.append([c])
        s.loft("Bill", rows, finish, True)


def crown(s):
    # One stem per pitch class, sharing a hinge at the nape.
    for i in range(12):
        t = i / 11
        a = 1.161 - 1.33 * t
        axis = sin(a) * X + cos(a) * Y
        cross = cos(a) * X - sin(a) * Y
        stem = 0.034 * X + 0.226 * Y + 0.318 * Z
        plume = stem + (0.195 + 0.007 * sin(9 * i)) * axis
        s.tag(2, i)
        s.wire("Stem", [stem, plume], 0.0029, GOLD, 5)
        s.gem("Fan", plume, axis, cross, (0.016, 0.038, 0.008), OPAL)


def flanks(s):
    for sign in (1, -1):
        for i in range(13):
            s.tag(3, i, int(sign > 0))
            t = i / 12
            root = 0.117 * sign * X - 0.454 * Y + 0.151 * Z
            tip = (0.192 + 0.153 * sin(2.87 * t)) * sign * X
            tip += (-0.369 - 0.547 * t) * Y + 0.273 * Z
            guide = tip - root
            width = (Z.cross(guide)).normalized()
            rows, rib = [], []
            for j in range(11):
                u = j / 10
                c = root.lerp(tip, u)
                curve = sin(pi * u)
                c += curve * (0.081 * Z + 0.031 * sign * width)
                rib.append(c + 0.013 * Z * curve)
                w = (0.063 + t * 0.013) * curve**0.573
                rows.append(
                    [c + w * (cos(k * tau / 8) * width + 0.19 * sin(k * tau / 8) * Z)
                     for k in range(8)]
                    if 0 < j < 10 else [c]
                )
            s.loft("Mantle", rows, ENAMEL, True)
            s.wire("Quill", rib, 0.0028, GOLD, 5)


def create(s):
    bird(s)
    mask(s)
    crown(s)
    flanks(s)
