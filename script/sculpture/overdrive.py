"""Overdrive. A wedge coupe built around two banks of playable tail lamps.

The camera rides behind the positive Z end. Body panels float on four
springs above separate rolling wheels. The material, motion group, band
and variation survive the standard Blender bake in each vertex.
"""

from math import cos, sin, tau

from studio import CRYSTAL, EMBER, INK, LAPIS, NACRE, OPAL, SILVER, X, Y, Z, block

RUBBER, DISC, SPOKE, RIM = 1, 2, 3, 4
LAMP, THRUST, TRIM, AERO, GLASS = 5, 6, 7, 8, 9


def xyz(x, y, z):
    return x * X + y * Y + z * Z


def panel(s, name, c, radii, finish, bevel=0):
    block(s, name, xyz(*c), (X, Y, Z), radii, finish, bevel=bevel)


def wheel(s, side, rear):
    center = xyz(0.811 * side, 0.327, rear * 1.174)
    wheel_id = int(side > 0) + 2 * int(rear > 0)

    def circle(offset, r):
        return [
            center + offset * X * side + r * (Y * cos(tau * k / 24) + Z * sin(tau * k / 24))
            for k in range(24)
        ]

    s.tag(0)
    rim = []
    for k in range(17):
        theta = (k/16 - 0.5)*tau*0.61
        spoke = Y*cos(theta) + Z*sin(theta)
        rim.append([center + side*x*X + r*spoke for x, r in (
            (0.046, 0.359), (0.156, 0.361), (0.161, 0.382), (0.097, 0.403), (0.039, 0.398)
        )])
    s.loft("Wheel arch", rim, NACRE)
    s.tag(RUBBER, wheel_id)
    profile = [(-0.137, 0.263), (-0.116, 0.319), (-0.099, 0.331), (0.103, 0.331),
               (0.131, 0.307), (0.14, 0.233), (0.112, 0.211), (-0.132, 0.211)]
    s.loft("Tyre", [circle(x, r) for x, r in profile], INK, smooth=True, closed=True)
    s.tag(DISC, wheel_id)
    s.loft("Recess", [circle(0.06, 0.218), circle(0.119, 0.218)], LAPIS)
    s.tag(RIM, wheel_id)
    s.loft("Alloy", [circle(x, r) for x, r in [
        (0.121, 0.238), (0.137, 0.232), (0.143, 0.217), (0.129, 0.204)
    ]], SILVER, smooth=True, closed=True)
    s.loft("Axle", [circle(0.119, 0.063), circle(0.144, 0.059)], OPAL)
    for k in range(7):
        s.tag(SPOKE, wheel_id, k)
        angle = k * tau / 7
        u = Y * cos(angle) + Z * sin(angle)
        v = Z * cos(angle) - Y * sin(angle)
        path = [center + side * 0.132 * X + r * u + d * v
                for r, d in ((0.041, -0.016), (0.211, 0.016), (0.219, 0.053), (0.041, 0.017))]
        s.loft("Spoke", [path, [p + side * 0.009 * X for p in path]], SILVER)


def shell(s):
    # Each station gives the shoulder, deck, waist and undertray.
    # Widen the wheel arches and cut the prow back below the headlamps.
    s.tag(0)
    rows = []
    for z, w, deck, belt, floor in [
        (-1.957, 0.79, 0.431, 0.364, 0.169),
        (-1.761, 0.872, 0.556, 0.397, 0.141),
        (-1.163, 0.946, 0.697, 0.533, 0.343),
        (-0.737, 0.871, 0.696, 0.474, 0.181),
        (0.331, 0.883, 0.727, 0.476, 0.167),
        (0.764, 0.913, 0.766, 0.529, 0.181),
        (1.173, 0.963, 0.791, 0.587, 0.357),
        (1.624, 0.957, 0.739, 0.557, 0.214),
        (1.839, 0.881, 0.733, 0.507, 0.231),
    ]:
        half = [(0.57*w, deck), (0.88*w, deck+0.011), (0.972*w, deck-0.043),
                (w, belt), (w-0.037, belt-0.031), (w-0.13, floor), (w-0.207, floor-0.021)]
        rows.append([xyz(x, y, z) for x, y in half + [(-x, y) for x, y in reversed(half)]])
    s.loft("Coachwork", rows, NACRE)
    panel(s, "Belly", (0, 0.176, 0), (0.684, 0.071, 1.62), INK)

    # Smoke glass and the spine running down to the rear deck.
    s.tag(GLASS)
    rows = []
    for z, w, h, bottom in [
        (-1.081, 0.682, 0.717, 0.663),
        (-0.261, 0.581, 1.107, 0.661),
        (0.237, 0.601, 1.133, 0.693),
        (0.539, 0.623, 1.071, 0.714),
        (1.38, 0.716, 0.793, 0.718)
    ]:
        rows.append([xyz(x, y, z) for x, y in (
            (-0.736, bottom), (-w, h-0.036), (-0.89*w, h), (0.89*w, h),
            (w, h-0.036), (0.736, bottom))])
    s.loft("Canopy", rows, CRYSTAL)
    s.tag(0)
    panel(s, "Roof", (0, 1.12, 0.087), (0.546, 0.023, 0.291), NACRE, 0.012)
    for k in range(7):
        z = 0.491 + k * 0.139
        y = 1.114 - 0.324 * (z - 0.49)
        panel(s, "Louver", (0, y, z), (0.569 + k * 0.011, 0.013, 0.051), LAPIS)
    for side in (-1, 1):
        s.tag(0)
        for a, b in [((0.558, 1.123, -0.249), (0.687, 0.694, -1.109)),
                     ((0.571, 1.121, 0.246), (0.747, 0.743, 1.448)),
                     ((0.563, 1.124, -0.247), (0.594, 1.114, 0.281))]:
            s.wire("Cantrail", [xyz(x*side, y, z) for x, y, z in (a, b)], 0.031, NACRE, 5, axis=X)
        panel(s, "Sill", (0.841*side, 0.207, 0.011), (0.059, 0.047, 0.731), LAPIS)
        panel(s, "Mirror arm", (0.804*side, 0.761, -0.674), (0.119, 0.019, 0.031), INK)
        panel(s, "Mirror", (0.959*side, 0.789, -0.673), (0.103, 0.046, 0.069), NACRE, 0.022)
        for k in range(4):
            panel(s, "Port", (0.881*side, 0.349+k*0.057, 0.571),
                  (0.027, 0.014, 0.163-k*0.012), INK)
        s.tag(TRIM, 29)
        panel(s, "Sill inlay", (0.901*side, 0.246, 0.011), (0.004, 0.009, 0.721), OPAL)
        panel(s, "Main beam", (0.553*side, 0.392, -1.961), (0.203, 0.022, 0.011), OPAL)
        for rear in (-1, 1):
            wheel(s, side, rear)


def transom(s):
    s.tag(0)
    panel(s, "Reflector bed", (0, 0.55, 1.841), (0.882, 0.112, 0.039), INK, 0.023)
    panel(s, "Valance", (0, 0.391, 1.842), (0.841, 0.051, 0.049), NACRE, 0.015)
    panel(s, "Diffuser", (0, 0.23, 1.827), (0.777, 0.091, 0.071), INK, 0.013)
    for k in range(-3, 4):
        panel(s, "Fin", (k*0.079, 0.17, 1.881), (0.011, 0.061, 0.039), SILVER)
    s.tag(TRIM, 67)
    panel(s, "Running light", (0, 0.693, 1.846), (0.84, 0.008, 0.022), OPAL)
    panel(s, "Light keel", (0, 0.357, 1.897), (0.78, 0.007, 0.012), OPAL)
    for side in (-1, 1):
        # Map the same frequencies from inside to out. Side is inferred
        # from the local x coordinate, before the car starts to steer.
        for k in range(16):
            key = round(8 + 111*k/15)
            s.tag(LAMP, key, k)
            panel(s, "Tail lamp", ((0.212 + 0.041*k)*side, 0.547, 1.889),
                  (0.0149, 0.077, 0.012), EMBER)
        s.tag(0)
        for k in range(3):
            panel(s, "Intake", (side*0.098, 0.491 + k*0.061, 1.891),
                  (0.078, 0.007, 0.006), SILVER)
        for k in range(2):
            x = side*(0.513 + 0.147*k)
            s.tag(0)
            panel(s, "Nozzle", (x, 0.249, 1.889), (0.068, 0.064, 0.033), SILVER, 0.009)
            s.tag(THRUST, 7 + 9*k)
            panel(s, "Jet", (x, 0.249, 1.925), (0.057, 0.053, 0.007), OPAL)
        s.tag(AERO)
        panel(s, "Wing stay", (side*0.546, 0.819, 1.676),
              (0.019, 0.111, 0.091), LAPIS)
        panel(s, "Fence", (side*0.969, 0.937, 1.674), (0.013, 0.071, 0.159), NACRE, 0.009)
    s.tag(AERO)
    panel(s, "Airfoil", (0, 0.93, 1.689), (0.979, 0.021, 0.141), NACRE, 0.009)
    panel(s, "Trailing edge", (0, 0.939, 1.839), (0.951, 0.007, 0.013), EMBER)


def create(s):
    shell(s)
    transom(s)
