"""Cradle. One ivory automaton hand, mirrored by the renderer.

The open pose is a reference for both the fifteen pivoted links and
the ends of the music strings. The four fingers bend at half length,
then divide the far half roughly 1.3:1 (1:1 for the little finger).
"""

from math import cos, pi, sin, tau

from studio import CRYSTAL, ENAMEL, GOLD, INK, OPAL, SILVER, X, Y, Z

# Hinge axes in the flat hand. Keep in step with crRoot / crLengths.
# The thumb starts at the saddle joint. Other digits start at the knuckle.
#          x       y      z     fan      three link lengths         width
DIGITS = [
    (-0.246, 0.236, 0.083, 0.913, (0.290, 0.239, 0.217), 0.105),
    (-0.276, 0.858, 0.016, 0.163, (0.387, 0.219, 0.168), 0.089),
    (-0.084, 0.887, 0.006, 0.029, (0.431, 0.244, 0.187), 0.093),
    (0.105, 0.864, 0.010, -0.099, (0.404, 0.228, 0.176), 0.087),
    (0.283, 0.789, 0.029, -0.237, (0.321, 0.161, 0.160), 0.079),
]


def ring(p, x_axis, y_axis, count=12):
    return [
        p + x_axis * cos(tau * i / count) + y_axis * sin(tau * i / count)
        for i in range(count)
    ]


def bearing(s, p, u, v, w, size):
    rows = [[p - size * u]]
    for i in range(1, 7):
        a = pi * (i / 7 - 0.5)
        r = size * cos(a)
        rows.append(ring(p + u * (size * sin(a)), r * v, r * w))
    rows.append([p + size * u])
    s.loft("Ball joint", rows, INK, smooth=True)
    for side in [-1, 1]:
        end = p + u * (0.967 * side * size)
        s.loft(
            "Pivot",
            [ring(end + u * (x * side * size), size * r * v, size * r * w, 8)
             for x, r in [(-0.117, 0.467), (0.011, 0.417), (0.043, 0.291)]],
            GOLD,
        )


def finger(s, digit):
    x0, y0, z0, angle, lengths, width = DIGITS[digit]
    p = X * x0 + Y * y0 + Z * z0
    u = cos(angle) * X + sin(angle) * Y
    v = -sin(angle) * X + cos(angle) * Y
    for segment, size in enumerate(lengths):
        s.tag(digit + 1, segment)
        r = width * (1.0, 0.839, 0.731)[segment]
        bearing(s, p, u, v, Z, 0.917 * r)
        end = segment == 2
        profile = [(0.061, 0.59), (0.193, 0.91), (0.311, 0.97)]
        profile += (
            [(0.66, 0.91), (0.853, 0.817), (0.963, 0.417), (1., 0.127)]
            if end else
            [(0.603, 0.79), (0.819, 0.827), (0.911, 0.649)]
        )
        s.loft(
            "Phalanx",
            [ring(p + size*q*v, u*(r*w), Z*(1.03*r*w)) for q, w in profile],
            SILVER, smooth=True,
        )
        # Inlaid dorsal plates and a light on the finger pad.
        s.loft(
            "Nail" if end else "Dorsal plate",
            [ring(p + size*q*v - Z*r*z, u*r*w, Z*r*0.071, 8)
             for q, z, w in [(0.263, 0.893, 0.379), (0.383, 0.879, 0.649),
                             (0.709, 0.809, 0.57), (0.82, 0.771, 0.319)]],
            OPAL if end else ENAMEL, smooth=True,
        )
        s.tag(digit + 1, segment, 1)
        s.loft(
            "Thread seat" if end else "Gasket",
            [ring(p + size*q*v, u*r*w, Z*r*w)
             for q, w in [(0.173, 0.93), (0.191, 0.973), (0.241, 0.971)]],
            GOLD if end else ENAMEL, smooth=True,
        )
        if end:
            s.gem("Tap", p + v*size*0.751 + Z*(r*0.777), Z, u,
                  (0.51*r, 0.217*r, 0.67*r), OPAL)
        p += size * v


def back(s):
    s.tag(0)
    rows = []
    for y, x, w, depth, z in [
        (0.013, -0.023, 0.217, 0.123, 0.017),
        (0.17, -0.009, 0.301, 0.161, 0.013),
        (0.41, -0.013, 0.379, 0.133, 0.),
        (0.69, -0.009, 0.391, 0.107, -0.011),
        (0.771, -0.019, 0.347, 0.091, -0.013),
        (0.831, -0.057, 0.219, 0.061, -0.009),
    ]:
        rows.append(
            [X*(x+w*cos(a)) + Y*y + Z*(z+depth*sin(a)+0.051*cos(a)**2)
             for a in (tau*i/32 for i in range(32))]
        )
    s.loft("Palm", rows, SILVER, smooth=True)
    for x, y, z, a, _, width in DIGITS[1:]:
        end = X*x + Y*y + Z*z
        start = X*(x*0.459) + Y*0.127 - Z*0.083
        axis = (end-start).normalized()
        across = X*cos(a) + Y*sin(a)
        s.loft(
            "Metacarpal",
            [ring(start.lerp(end, q), across*r*width, Z*z_scale*width)
             for q, r, z_scale in [(0., 0.63, 0.71), (0.39, 0.81, 0.87),
                                   (0.83, 0.97, 0.981), (1., 0.761, 0.69)]],
            SILVER, smooth=True,
        )
        s.wire("Tendon", [start-0.071*Z, start.lerp(end, 0.329)-0.101*Z,
                         start.lerp(end, 0.71)-0.107*Z, end-0.071*Z],
               0.013, ENAMEL, sides=6)
    bearing(s, Y*0.041, X, Y, Z, 0.187)
    # The wrist retreats to three independently finished tension rods.
    for x in (-1., 0., 1.):
        s.loft(
            "Extensor",
            [ring(y*Y + x*X*w, X*r, Z*r)
             for y, w, r in [(-0.917, 0.151, 0.037), (-0.419, 0.139, 0.047),
                             (-0.109, 0.131, 0.051), (0.027, 0.117, 0.041)]],
            INK if x == 0 else GOLD, smooth=True,
        )
    for k in range(4):
        y = -0.164 - k * 0.19
        s.tag(0, 1, k)
        s.loft(
            "Carpus",
            [ring(Y*(y+dy), X*w, Z*r, 16)
             for dy, w, r in [(-0.157, 0.217, 0.101), (-0.137, 0.267, 0.147),
                              (-0.107, 0.271, 0.153), (-0.023, 0.251, 0.149),
                              (0., 0.211, 0.123)]],
            SILVER, smooth=True,
        )
    # Recessed optical pickup in the palm.
    s.tag(0, 2)
    center = Y*0.469 + Z*0.113
    for radius, z, finish in [(0.203, 0.017, INK), (0.183, 0.033, GOLD),
                              (0.161, 0.041, ENAMEL), (0.117, 0.057, CRYSTAL)]:
        p = center + z*Z
        s.loft("Collar", [ring(p+Z*d, X*radius*r, Y*radius*r, 32)
                          for d, r in [(-0.071, 1.), (-0.013, 1.), (0., 0.939)]],
               finish, smooth=True)
    s.tag(0, 3)
    s.gem("Prism", center + 0.057*Z, Z, X, (0.089, 0.051, 0.089), OPAL, sides=12)


def create(s):
    back(s)
    for i in range(len(DIGITS)):
        finger(s, i)
