"""One cutaway cylinder. Four instances share this mesh at different crank angles."""

from math import cos, sin, tau

from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z, block

SHAFT = -0.413
THROW = 0.201
ROD = 0.631
PIN = SHAFT + THROW
WRIST = PIN + ROD
DECK = 0.621
CROWN = WRIST + 0.137


def journal(s, name, x, y, width, radius, finish, sides=32):
    rows = []
    bevel = min(0.006, width * 0.27)
    for dx, r in [
        (-width / 2, radius - bevel),
        (-width / 2 + bevel, radius),
        (width / 2 - bevel, radius),
        (width / 2, radius - bevel),
    ]:
        hub = X * (x + dx) + Y * y
        rows.append([hub + (Y * cos(tau * i / sides) + Z * sin(tau * i / sides)) * r for i in range(sides)])
    s.loft(name, rows, finish, True)


def crank(s):
    s.tag(2)
    journal(s, "Crankpin", 0, PIN, 0.237, 0.057, SILVER)
    for side in (-1, 1):
        journal(s, "Main bearing", 0.217 * side, SHAFT, 0.193, 0.063, SILVER)
        journal(s, "Journal", 0.233 * side, SHAFT, 0.073, 0.081, GOLD)
        # Balance the crank throw with a broad sector opposite the pin.
        outline = []
        for i in range(25):
            a = (i / 24 - 0.5) * 1.79
            outline.append(Y * (SHAFT - 0.237 * cos(a)) + Z * (0.237 * sin(a)))
        for i in range(21):
            a = tau * (0.25 - 0.5 * i / 20)
            outline.append(Y * (PIN + 0.089 * cos(a)) + Z * (0.089 * sin(a)))
        rows = [[X * (0.121 * side + w) + p for p in outline] for w in (-0.041, 0.041)]
        s.loft("Counterweight", rows, ENAMEL, bevel=0.009)
        for i in (-1, 0, 1):
            a = 0.49 * i
            hub = X * (0.16 * side) + Y * (SHAFT - 0.183 * cos(a)) + Z * (0.183 * sin(a))
            s.gem("Balance plug", hub, X, Y, (0.031, 0.011, 0.031), GOLD)


def connecting_rod(s):
    s.tag(3)
    journal(s, "Big end", 0, PIN, 0.151, 0.109, GOLD)
    journal(s, "Small end", 0, WRIST, 0.109, 0.079, GOLD)
    rows = []
    for u, width in [(0.071, 0.067), (0.27, 0.039), (0.79, 0.031), (0.93, 0.051)]:
        p = Y * (PIN + ROD * u)
        # The flange and recessed web run down both sides.
        profile = [
            (-1, -1), (1, -1), (1, -0.59), (0.43, -0.59), (0.43, 0.59), (1, 0.59),
            (1, 1), (-1, 1), (-1, 0.59), (-0.43, 0.59), (-0.43, -0.59), (-1, -0.59),
        ]
        rows.append([p + X * (width * x) + Z * (width * z) for x, z in profile])
    s.loft("Forging", rows, GOLD, bevel=0.004)
    for side in (-1, 1):
        block(s, "Bolt", Y * (PIN - 0.027) + Z * (0.099 * side), (X, Y, Z),
              (0.031, 0.069, 0.019), SILVER, 0.005)


def piston(s):
    s.tag(1)
    profile = [
        (0.151, -0.117), (0.187, -0.117), (0.201, -0.103), (0.201, 0.053),
        (0.187, 0.061), (0.187, 0.117), (0.201, 0.121), (0.191, 0.137),
        (0.153, 0.137), (0.131, 0.113), (0.013, 0.113), (0.013, 0.051), (0.151, 0.051),
    ]
    s.lathe("Piston", [(r, WRIST + y) for r, y in profile], SILVER, 48, closed=True)
    for dy in (0.073, 0.093, 0.113):
        s.belt("Compression ring", 0.197, WRIST + dy, 0.007, GOLD, 48, 6)
    journal(s, "Wrist pin", 0, WRIST, 0.411, 0.051, INK)
    for side in (-1, 1):
        journal(s, "Keeper", 0.207 * side, WRIST, 0.007, 0.037, GOLD)


def valve(s, side):
    x = X * (side * 0.113)
    material = OPAL if side < 0 else EMBER
    s.tag(4, int(side > 0))
    rows = []
    for radius, h in [(0.069, -0.013), (0.069, 0.001), (0.023, 0.039), (0.013, 0.071),
                      (0.013, 0.241), (0.047, 0.243), (0.047, 0.259)]:
        center = x + Y * (DECK + h)
        rows.append([
            center + radius * (X * cos(tau * i / 18) + Z * sin(tau * i / 18))
            for i in range(18)
        ])
    s.loft("Poppet", rows, SILVER, True)
    s.tag(6, int(side > 0))
    spring = []
    for i in range(92):
        a = tau * 5 * i / 91
        spring.append(x + Y * (0.723 + 0.143 * i / 91) + (X * cos(a) + Z * sin(a)) * 0.039)
    s.wire("Return spring", spring, 0.007, GOLD, 6, axis=Y)
    s.tag(0)
    port = [x + Y * 0.639,
            x + Y * 0.667 - Z * 0.057,
            x + Y * 0.717 - Z * 0.21,
            x + Y * 0.717 - Z * 0.311]
    s.wire("Port", port, [0.067, 0.069, 0.051, 0.057], material, 16, axis=X)


def block_and_charge(s):
    # Retain the rear half of the cylinder wall. The gas in front of
    # the liner is squeezed between the crown and the fixed head.
    def arc(radius, y):
        return [
            Y * y + (X * cos(tau * i / 64) - Z * sin(tau * i / 64)) * radius
            for i in range(33)
        ]

    s.tag(0)
    low = 0.029

    def half_shell(name, a, b, bottom, finish):
        # Sweep the rectangular section around the back, leaving
        # the entire front half open, including the two end caps.
        rows = zip(arc(a, bottom), arc(a, DECK), arc(b, DECK), arc(b, bottom))
        s.loft(name, list(rows), finish)

    half_shell("Liner", 0.207, 0.239, low, INK)
    for side in [-1, 1]:
        center = X * (0.23 * side) + Y * ((DECK + low) * 0.5)
        block(s, "Cut face", center, (X, Y, Z), (0.021, (DECK - low) / 2, 0.019), GOLD, 0.005)
        for i in range(9):
            x = X * (side * 0.257)
            block(s, "Fin", x + Y * (0.119 + 0.059 * i) - Z * 0.073, (X, Y, Z),
                  (0.039, 0.011, 0.079), ENAMEL, 0.004)
    block(s, "Cylinder head", Y * 0.673 - Z * 0.177, (X, Y, Z), (0.315, 0.049, 0.157), INK, 0.009)
    block(s, "Gasket", Y * 0.633 + Z * 0.019, (X, Y, Z), (0.315, 0.009, 0.019), SILVER, 0.003)
    s.lathe("Plug", [(0.021, 0.573), (0.017, 0.631), (0.037, 0.639), (0.037, 0.793)],
            SILVER, 8, False)
    s.wire("Electrode", [Y * 0.56, Y * 0.591], 0.007, EMBER, 8, axis=X)
    s.tag(5)
    half_shell("Charge", 0.199, 0.203, CROWN, CRYSTAL)


def create(s):
    crank(s)
    piston(s)
    connecting_rod(s)
    for side in (-1, 1):
        valve(s, side)
    block_and_charge(s)
