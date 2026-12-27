"""A ribbed ram-air canopy, suspension lines and pilot in a seat harness."""

from math import cos, sin, sqrt, tau

from studio import EMBER, GOLD, INK, OPAL, SILVER, X, Y, Z

CELLS = 40


def sail(u, t, top):
    # Arc and chord of a half-elliptical wing. t runs from leading
    # edge to trailing edge. Low pressure over each panel lifts the
    # upper surface into a shallow scallop between the ribs.
    r = sqrt(1 - 0.961 * u * u)
    h = 0.651 - 0.571 * (1 - r)
    chord = 0.629 * (0.17 + 0.83 * r)
    z = 0.367 - 0.517 * u * u - t * chord
    cell = sin(tau * (u + 1) * CELLS / 4) ** 2
    camber = 0.053 * sin(tau * 0.5 * t)
    lift = 0.061 + 0.027 * cell if top else -0.047 - 0.011 * cell
    y = h + chord * (camber + lift * sqrt(4 * t * (1 - t)) + 0.031 * t)
    return u * 1.147 * X + y * Y + z * Z


def canopy(s):
    s.tag(0)
    rows = []
    spans = CELLS * (1 if s.draft else 4)
    samples = 8 if s.draft else 16
    for j in range(spans + 1):
        u = 2 * j / spans - 1
        row = []
        for i in range(samples):
            a = tau * i / samples
            row.append(sail(u, 0.5 - 0.5 * cos(a), i <= samples / 2))
        rows.append(row)
    s.loft("Canopy", rows, OPAL, True)


def rigging(s):
    s.tag(1)
    for sign in (-1, 1):
        carabiner = sign * 0.083 * X - 0.413 * Y + 0.017 * Z
        for k, chord in enumerate((0.19, 0.71)):
            riser = carabiner + Y * 0.179 + (0.5 - k) * Z * 0.073
            s.wire("Riser", [carabiner, riser], 0.009, INK, 6)
            for j in range(4):
                u = sign * (j + 0.5) * 0.25
                middle = riser.lerp(sail(u, chord, False), 0.59)
                s.wire("Main line", [riser, middle], 0.0039, SILVER, 5)
                for d in (-0.09, 0.09):
                    end = sail(u + d, chord, False)
                    s.wire("Upper line", [middle, end], 0.0031, SILVER, 5)
        hand = sign * X * 0.149 - Y * 0.291 + Z * 0.071
        split = hand.lerp(sail(sign * 0.65, 1, True), 0.57)
        s.wire("Brake", [hand, split], 0.0041, GOLD, 6)
        for k in (0.41, 0.653, 0.911):
            end = sail(sign * k, 1, True)
            s.wire("Brake cascade", [split, end], 0.0037, GOLD, 5)


def pilot(s):
    s.tag(2)
    seat = -0.517 * Y - 0.041 * Z
    s.gem("Harness", seat, Y, X, (0.109, 0.119, 0.159), INK, 12)
    s.gem("Pack", seat - 0.093 * Z, Y, X, (0.097, 0.079, 0.141), EMBER, 10)
    s.gem("Jacket", seat + 0.077 * Y, Y, X, (0.089, 0.081, 0.163), EMBER, 12)
    head = seat + 0.209 * Y + 0.011 * Z
    s.gem("Helmet", head, Y, X, (0.057, 0.067, 0.063), SILVER, 12)
    s.gem("Visor", head + 0.057 * Z, Z, X, (0.047, 0.027, 0.023), INK, 12)
    for sign in (-1, 1):
        side = sign * X
        shoulder = seat + 0.121 * Y + 0.059 * side
        elbow = seat + 0.063 * Y + 0.151 * side + 0.061 * Z
        hand = 0.149 * side - 0.291 * Y + 0.071 * Z
        s.wire("Sleeve", [shoulder, elbow, hand], [0.035, 0.029, 0.019], EMBER, 8)
        s.gem("Glove", hand, Z, X, (0.024, 0.031, 0.023), INK)
        hip = seat + side * 0.047
        knee = hip + Z * 0.193 - Y * 0.013 + side * 0.019
        ankle = knee - Y * 0.163 + Z * 0.087
        s.wire("Leg", [hip, knee, ankle], [0.053, 0.043, 0.031], INK, 9, axis=X)
        s.gem("Boot", ankle + 0.031 * Z, Z, X, (0.041, 0.039, 0.073), SILVER)


def create(s):
    canopy(s)
    rigging(s)
    pilot(s)
