"""Longwu, a fluorescent dance dragon with eleven sections of silk."""

from math import cos, pi, sin, tau

from studio import EMBER, ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, smooth

HEAD = X*1.041
TIP = -1.379
BALL = X*1.821
SECTIONS = 11


def egg(s, name, p, a, b, c, paint, sides=12):
    rings = []
    for i in range(9):
        q = i*pi/8
        v = p + cos(q)*b
        rings.append([v + sin(q)*(a*cos(j*tau/sides) + c*sin(j*tau/sides))
                      for j in range(sides)] if 0 < i < 8 else [v])
    s.loft(name, rings, paint, True)


def head(s):
    def rail(name, coords, widths, paint, side=Z, axis=Z, facets=7):
        points = [HEAD + X*x + Y*y + side*z for x, y, z in coords]
        s.wire(name, points, widths, paint, sides=facets, axis=axis)

    def plate(name, coords, paint):
        rings = []
        for x, y, h, w in smooth(coords, 2):
            p = HEAD + X*x + Y*y
            rings.append([p + Y*h*cos(j*tau/20) + Z*w*sin(j*tau/20)
                          for j in range(20)] if h > 0 else [p])
        s.loft(name, rings, paint, True)

    s.tag(0)
    plate("Mask", [
        (-0.267, 0.037, 0., 0.), (-0.219, 0.039, 0.141, 0.171),
        (-0.113, 0.041, 0.191, 0.247), (0.039, 0.039, 0.171, 0.219),
        (0.179, 0.031, 0.117, 0.187), (0.271, 0.027, 0.077, 0.143),
        (0.361, 0.061, 0.101, 0.183), (0.447, 0.073, 0.051, 0.111),
        (0.461, 0.073, 0., 0.),
    ], ENAMEL)
    egg(s, "Gums", HEAD+0.253*X-Y*0.019, 0.197*X, 0.049*Y, 0.173*Z, NACRE)
    s.tag(1)
    plate("Chin", [
        (-0.073, -0.067, 0., 0.), (0.039, -0.089, 0.081, 0.173),
        (0.171, -0.129, 0.057, 0.153), (0.317, -0.121, 0.039, 0.147),
        (0.411, -0.107, 0.037, 0.117), (0.451, -0.111, 0., 0.),
    ], EMBER)
    egg(s, "Tongue", HEAD+0.271*X-0.093*Y, 0.217*X, 0.033*Y, 0.093*Z, NACRE)
    for i, side in enumerate((-Z, Z)):
        s.tag(0, i)
        p = HEAD + X*0.071 + Y*0.129 + side*0.201
        normal = (side+X*0.671).normalized()
        u = (X-side*0.671).normalized()
        for j, (w, h, r, d, paint) in enumerate([
            (0.113, 0.113, 0.079, 0, INK), (0.103, 0.103, 0.047, 0.047, GOLD),
            (0.079, 0.079, 0.033, 0.071, SILVER), (0.049, 0.069, 0.029, 0.089, INK),
        ]):
            egg(s, f"Eye {i}.{j}", p+d*normal, u*w, Y*h, normal*r, paint, 16)
        egg(s, f"Glint {i}", p+0.111*normal+0.029*Y+0.019*u,
            0.014*u, 0.014*Y, 0.011*normal, OPAL)
        nose = HEAD+X*0.389+Y*0.137+0.101*side
        egg(s, f"Flare {i}", nose, 0.061*X, 0.049*Y, 0.073*side, EMBER)
        egg(s, f"Breath {i}", nose+0.037*X+0.023*Y,
            0.023*X-0.027*Y, 0.031*Y, 0.039*side, INK)
        rail(f"Brow {i}", [
            (0.189, 0.13, 0.173), (0.129, 0.211, 0.219),
            (0.011, 0.269, 0.243), (-0.093, 0.273, 0.267),
            (-0.173, 0.331, 0.311),
        ], [0.021, 0.037, 0.047, 0.021, 0], OPAL, side)
        rail(f"Antler {i}", [
            (-0.103, 0.131, 0.133), (-0.157, 0.253, 0.191),
            (-0.253, 0.359, 0.203), (-0.369, 0.411, 0.197),
            (-0.477, 0.499, 0.151),
        ], [0.081, 0.051, 0.033, 0.019, 0], GOLD, side, facets=10)
        rail(f"Fork {i}", [
            (-0.251, 0.353, 0.203), (-0.27, 0.437, 0.231), (-0.239, 0.531, 0.233),
        ], [0.033, 0.023, 0.], GOLD, side)
        # Rows of flames around the temple.
        for j in range(6):
            y = 0.207-0.067*j
            z = 0.223+0.041*sin(j*0.613)
            rail(f"Mane {i}.{j}", [
                (-0.073, y*0.61, 0.159), (-0.11, y*0.87, z),
                (-0.191, y*1.13, z+0.059), (-0.291, y*1.17+0.019, z+0.071),
                (-0.413, y*1.337-0.017, z+0.157),
            ], [0.043, 0.061, 0.059, 0.037, 0], (EMBER, NACRE, OPAL)[j % 3], side)
        for lower in (0, 1):
            s.tag(lower, i)
            for j in range(4):
                x = 0.17+0.071*j
                root = HEAD+X*x+Y*(-0.11 if lower else -0.033)+side*0.119
                axis = Y if lower else -Y
                width = 0.023+0.009*(j == 3)
                s.wire(f"Fang {i}.{lower}.{j}", [
                    root, root+axis*0.019, root+axis*(0.061+0.037*(j == 3))-0.011*X,
                ], [width, width, 0.], SILVER, sides=8)
        s.tag(2, i)
        path = list(smooth([
            (0.39, 0.063, 0.137), (0.336, 0.031, 0.293), (0.201, -0.013, 0.391),
            (0.113, 0.036, 0.489), (0.159, 0.157, 0.559), (0.057, 0.211, 0.571),
            (-0.103, 0.153, 0.531),
        ], 4))
        rail(f"Whisker {i}", path, [0.019*(1-j/24.)+0.004 for j in range(25)], GOLD, side, X)
    for j in range(15):
        a = j/14*2-1
        s.tag(3, j)
        rail(f"Fringe {j}", [
            (0.371-0.103*a*a, -0.117, 0.121*a), (0.341, -0.217, 0.139*a),
            (0.241, -0.361+0.071*a*a, 0.173*a), (0.173, -0.487+0.139*a*a, 0.209*a),
        ], [0.013, 0.011, 0.009, 0], SILVER if j % 3 else OPAL, facets=5)


def train(s):
    def center(u):
        return HEAD.lerp(X*TIP, u)

    def width(u):
        return 0.159-0.061*u**3

    rings = []
    s.tag(4)
    for j in range(SECTIONS*12+1):
        u = j/(SECTIONS*12)
        r = width(u) - 0.009*sin(pi*SECTIONS*u)**2
        rings.append([center(u)+r*(Y*cos(tau*i/20)+Z*sin(tau*i/20)) for i in range(20)])
    s.loft("Silk", rings, ENAMEL, True)
    for j in range(SECTIONS):
        u = j/SECTIONS
        r = width(u)
        p = center(u)
        s.tag(5, j)
        hoop = [p+r*(cos(tau*i/24)*Y+sin(tau*i/24)*Z) for i in range(24)]
        s.wire(f"Hoop {j}", hoop, 0.009, OPAL, sides=6, closed=True, axis=X)
        s.tag(6, j)
        s.wire(f"Pole {j}", [p, p-0.29*Y, p-1.27*Y], [0.013, 0.011, 0.009], INK, 6)
        for i in range(2):
            a = (j+0.5*i+0.091)/SECTIONS
            q = center(a)
            s.tag(4, j)
            s.wire(f"Comb {j}.{i}", [
                q+(r-0.031)*Y, q+(r+0.013)*Y-0.017*X, q+(r+0.107)*Y-0.051*X,
            ], [0.039, 0.031, 0], EMBER if i else NACRE, 7)
    for i in range(11):
        a = (i-5)*0.217
        d = sin(a)*Y-X*cos(a)
        p = TIP*X+Y*sin(a)*0.091
        s.tag(7, i)
        s.wire(f"Banner {i}", [
            p+0.039*X, p+0.131*d, p+0.269*d+Y*0.047,
            p+(0.483-0.173*a*a)*d-Y*0.049,
        ], [0.031, 0.047, 0.031, 0], (OPAL, NACRE, GOLD)[i % 3], 8)


def lantern(s):
    s.tag(8)
    egg(s, "Orb", BALL, X*0.117, Y*0.117, Z*0.117, SILVER, 24)
    for i in range(6):
        a = pi*i/6
        direction = X*cos(a)+Z*sin(a)
        hoop = [BALL+0.129*(Y*cos(tau*j/22)+direction*sin(tau*j/22)) for j in range(22)]
        s.wire(f"Rib {i}", hoop, 0.009, GOLD, sides=5, closed=True, axis=Y.cross(direction))
    s.tag(9)
    s.wire("Pearl staff", [BALL, BALL-1.27*Y], 0.009, INK, sides=8)


def carriers(s):
    # The staff is the fixed point of each grip. The two sleeves
    # end at different heights. Feet and knees have separate keys.
    for i in range(SECTIONS+1):
        pole = HEAD.lerp(X*TIP, i/SECTIONS) if i < SECTIONS else BALL
        root = pole-X*0.151-Y*1.681
        s.tag(10, i)
        rows = []
        for y, a, b, lean in [
            (0.303, 0.071, 0.089, 0.), (0.391, 0.051, 0.063, 0.),
            (0.511, 0.061, 0.091, 0.011), (0.561, 0.049, 0.079, 0.021),
            (0.589, 0.033, 0.033, 0.029), (0.631, 0.031, 0.029, 0.031),
        ]:
            rows.append([root+Y*y+X*(lean+a*cos(j*pi/4))+Z*b*sin(j*pi/4)
                         for j in range(8)])
        s.loft(f"Jacket {i}", rows, INK, True)
        face = root+0.039*X+0.647*Y
        egg(s, f"Dancer {i}", face, X*0.056+Y*0.009, Y*0.073, Z*0.053, INK, 8)
        s.wire(f"Headband {i}", [
            face+Y*0.019, face+Y*0.037,
        ], 0.059, NACRE, sides=10)
        s.wire(f"Sash {i}", [root+Y*0.351, root+Y*0.383], 0.077, EMBER, sides=8)
        for j, sign in enumerate((-1, 1)):
            s.tag(11, i, j)
            arm = [root+X*x+Y*y+sign*Z*z for x, y, z in [
                (0.011, 0.521, 0.063), (0.059, 0.551, 0.099),
                (0.111, 0.507+0.093*j, 0.093), (0.151, 0.577+0.129*j, 0.013),
            ]]
            s.wire(f"Sleeve {i}.{j}", arm, [0.041, 0.039, 0.031, 0.023], INK, 6)
            s.tag(12, i, j)
            leg = [root+X*x+Y*y+sign*Z*z for x, y, z in [
                (0, 0.359, 0.041), (0.011, 0.241, 0.051),
                (0.027, 0.193, 0.053), (0.007, 0.093, 0.049),
                (0., 0.031, 0.051),
            ]]
            s.wire(f"Trousers {i}.{j}", leg, [0.053, 0.041, 0.039, 0.033, 0.023], INK, 7)
            s.wire(f"Slipper {i}.{j}", [
                leg[-1]-0.019*X, leg[-1]+0.017*X, leg[-1]+0.077*X,
            ], [0.029, 0.031, 0.023], INK, 6)


def create(s):
    head(s)
    train(s)
    lantern(s)
    carriers(s)
