"""Arachne. A gilt orb weaver with eight independent pairs of leg bones."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, NACRE, OPAL, SILVER, X, Y, Z, smooth

# Keys on the web's thirty-two spokes, beginning just clockwise of noon.
GRIPS = (3, 7, 11, 15, 17, 21, 25, 29)


def shell(s, name, profile, finish):
    rings = []
    for y, z, a, b in smooth(profile, 3):
        c = Y*y+Z*z
        rings.append([c+X*(a*cos(tau*i/20))+Z*(b*sin(tau*i/20)) for i in range(20)]
                     if a else [c])
    s.loft(name, rings, finish, smooth=True)


def body(s):
    s.tag(0)
    shell(s, "Abdomen", [(-0.073, 0.321, 0., 0.), (0.069, 0.359, 0.239, 0.163),
                          (0.297, 0.41, 0.319, 0.283), (0.539, 0.431, 0.273, 0.239),
                          (0.679, 0.37, 0.131, 0.137), (0.759, 0.331, 0., 0.)], ENAMEL)
    shell(s, "Cephalothorax", [(-0.413, 0.239, 0., 0.), (-0.337, 0.273, 0.159, 0.129),
                               (-0.177, 0.279, 0.203, 0.153), (-0.06, 0.293, 0.169, 0.131),
                               (0.071, 0.307, 0., 0.)], INK)
    # Raised gold ribs on the carapace and the pearl cross.
    for j in (-1, 1):
        s.wire("Rib", [X*(x*j)+Y*y+Z*z for x, y, z in [
            (0.053, -0.123, 0.427), (0.161, -0.169, 0.371),
            (0.157, -0.227, 0.349), (0.103, -0.333, 0.361)]],
            [0.009, 0.023, 0.016, 0.006], GOLD, sides=6)
        s.wire("Palp", [X*(x*j)+Y*y+Z*z for x, y, z in [
            (0.099, -0.319, 0.217), (0.163, -0.421, 0.267),
            (0.111, -0.511, 0.207), (0.079, -0.469, 0.131)]],
            [0.027, 0.029, 0.021, 0.], GOLD)
        for i, (x, y, z) in enumerate([(0.043, -0.337, 0.389), (0.113, -0.299, 0.393),
                                       (0.079, -0.259, 0.411), (0.167, -0.226, 0.349)]):
            scale = 0.039 if i == 0 else 0.023
            s.gem("Eye", X*(j*x)+Y*y+Z*z, Z, X, (scale, scale, scale), OPAL)
        for i in range(3):
            y = 0.173+0.13*i
            s.wire("Gold arc", [Y*(y+dy)+X*(j*x)+Z*(z-0.019*(i-1)**2)
                                for x, z, dy in [(0.109, 0.687, 0.027), (0.217, 0.631, 0.),
                                               (0.289, 0.514, -0.069)]],
                   [0.003, 0.019, 0.004], GOLD, sides=6)
    for i, (y, z) in enumerate([(0.111, 0.587), (0.213, 0.657), (0.331, 0.687),
                                (0.457, 0.693), (0.569, 0.641), (0.649, 0.561)]):
        s.gem("Pearl", Y*y+Z*z, Z, X, (0.039, 0.031, 0.051), SILVER)
        if i == 2:
            for j in (-1, 1):
                s.gem("Pearl", X*0.079*j+Y*y+Z*(z-0.009), Z, X, (0.037, 0.029, 0.041), SILVER)


def leg(s, i, spoke):
    angle = tau*spoke/32
    side = 1 if i < 4 else -1
    root = X*(side*0.141)+Y*(-0.041-0.083*min(i, 7-i))+Z*0.223
    tip = (X*sin(angle)+Y*cos(angle))*1.35
    axis = (tip-root).normalized()
    span = (tip-root).length
    u = (span*span+0.847**2-0.963**2)/(2*span)
    pole = (Z-axis*axis.z).normalized()
    knee = root+axis*u+pole*(0.847**2-u*u)**0.5

    def segment(name, a, b, widths):
        cycle = [a.lerp(b, x) for x in (0., 0.173, 0.633, 0.897, 1.)]
        s.wire(name, cycle, widths, INK, sides=7)
        for t, length, r in [(0.173, 0.093, widths[1]), (0.677, 0.161, widths[2])]:
            rings = [a.lerp(b, t-length/2), a.lerp(b, t+length/2)]
            s.wire("Gold cuff", rings, [r+0.007, r+0.004], GOLD, sides=7)

    s.tag(1, i)
    segment("Femur", root, knee, [0.043, 0.049, 0.029, 0.023, 0.031])
    s.gem("Patella", knee, Z, X, (0.053, 0.049, 0.051), NACRE, 7)
    s.tag(2, i)
    segment("Tibia", knee, tip, [0.041, 0.034, 0.017, 0.011, 0.004])
    s.gem("Claw", tip, Z, X, (0.019, 0.021, 0.021), OPAL, 6)


def create(s):
    body(s)
    for i, spoke in enumerate(GRIPS):
        leg(s, i, spoke)
