"""Radiograph. A great hammerhead with two nested, independently lit surfaces."""

from math import cos, sin, tau

from studio import EMBER, GOLD, INK, LAPIS, OPAL, SILVER, X, Y, Z, smooth

# X follows the spine toward the caudal fin. The stalks and pectorals
# extend along Z. Rings describe the body, then two sets of lifting surfaces.
BODY = [
    (-1.439, 0.043, 0., 0.),
    (-1.385, 0.036, 0.069, 0.121),
    (-1.211, 0.027, 0.098, 0.134),
    (-0.993, 0.018, 0.139, 0.142),
    (-0.721, 0.014, 0.177, 0.151),
    (-0.411, 0.005, 0.196, 0.157),
    (-0.149, 0.003, 0.181, 0.132),
    (0.123, 0.009, 0.147, 0.103),
    (0.373, 0.015, 0.11, 0.081),
    (0.689, 0.027, 0.069, 0.057),
    (0.857, 0.023, 0.053, 0.046),
    (0.984, 0.035, 0.053, 0.037),
    (1.121, 0.107, 0.033, 0.019),
    (1.17, 0.133, 0., 0.),
]


def create(s):
    def circle(n):
        return [tau * i / n for i in range(n)]

    s.tag(0)
    body = []
    for x, y, a, b in smooth(BODY, 4):
        p = X*x + Y*y
        body.append([p + a*sin(t)*Y + b*cos(t)*Z for t in circle(24)] if a else [p])
    s.loft("Spindle", body, LAPIS, True)

    def foil(title, part, index, origin, along, across, controls, sides=12):
        # Leading edge, trailing edge, station, section radius. Move
        # the thickest part a little nearer the leading edge.
        s.tag(part, index)
        rows = []
        for x, u, r, thick in smooth(controls, 3):
            p = origin + r*along + 0.5*(x+u)*X
            rows.append([p + 0.5*(u-x)*cos(t)*X +
                         thick*sin(t)*(1-0.39*cos(t))*across
                         for t in circle(sides)] if thick else [p])
        s.loft(title, rows, LAPIS, True)

    foil("Sickle", 2, 0, Y*0.115, Y, Z, [
        (-0.59, -0.036, 0., 0.052),
        (-0.481, -0.136, 0.104, 0.037),
        (-0.384, -0.212, 0.236, 0.026),
        (-0.297, -0.197, 0.379, 0.013),
        (-0.183, -0.153, 0.493, 0.007),
        (-0.109, -0.109, 0.557, 0.),
    ])
    foil("Second dorsal", 2, 1, Y*0.062, Y, Z, [
        (0.371, 0.712, 0., 0.029), (0.467, 0.603, 0.071, 0.022),
        (0.551, 0.609, 0.147, 0.011), (0.613, 0.613, 0.193, 0.)
    ])
    foil("Anal", 2, 2, -0.007*Y, -Y, Z, [
        (0.413, 0.683, 0., 0.021), (0.489, 0.581, 0.093, 0.017),
        (0.593, 0.593, 0.153, 0.)
    ])
    foil("Caudal", 2, 3, X, Y, Z, [
        (-0.001, -0.001, -0.278, 0.),
        (-0.041, 0.039, -0.211, 0.013),
        (-0.067, 0.131, -0.097, 0.019),
        (-0.143, 0.185, 0.019, 0.037),
        (0.032, 0.251, 0.167, 0.023),
        (0.229, 0.326, 0.311, 0.013),
        (0.341, 0.419, 0.381, 0.008),
        (0.455, 0.527, 0.471, 0.005),
        (0.581, 0.581, 0.523, 0.),
    ])

    # The broad leading edge has a shallow indentation at the centre.
    lobe = [
        (-1.469, -1.084, 0., 0.073),
        (-1.524, -1.11, 0.076, 0.069),
        (-1.521, -1.214, 0.157, 0.058),
        (-1.501, -1.276, 0.311, 0.049),
        (-1.487, -1.219, 0.416, 0.053),
        (-1.477, -1.197, 0.468, 0.033),
        (-1.389, -1.389, 0.491, 0.),
    ]
    both = [(x, u, -z, h) for x, u, z, h in reversed(lobe[1:])] + lobe
    foil("Cephalofoil", 1, 0, 0.032*Y, Z, Y, both, 20)

    for side, out in enumerate([-Z, Z]):
        foil("Pectoral", 2, 4 + side, -0.082*Y, out-0.213*Y, Y, [
            (-0.857, -0.281, 0.061, 0.032),
            (-0.721, -0.352, 0.151, 0.024),
            (-0.457, -0.293, 0.284, 0.017),
            (-0.257, -0.163, 0.443, 0.009),
            (-0.041, -0.041, 0.533, 0.),
        ])
        foil("Pelvic", 2, 6 + side, -0.091*Y, out-0.319*Y, Y, [
            (0.063, 0.398, 0.011, 0.019), (0.199, 0.359, 0.09, 0.014),
            (0.311, 0.379, 0.179, 0.006), (0.439, 0.439, 0.219, 0.),
        ])
        p = -1.424*X + 0.042*Y + out*0.476
        s.tag(3, side)
        s.gem("Eye", p, out, X, (0.039, 0.027, 0.031), GOLD, 16)
        s.tag(4, side)
        s.gem("Pupil", p + out*0.019, out, X, (0.021, 0.012, 0.023), INK, 16)
        for i in range(5):
            s.tag(5, side, i)
            x = -1.029+i*0.061
            trace = []
            for j in range(9):
                a = (j-4)*0.157
                trace.append((x+0.024*sin(a*1.9)-0.013*cos(a*3.1))*X +
                             (0.011-(0.147+0.007*i)*sin(a))*Y +
                             (0.146+0.002*i)*cos(a)*out)
            s.wire("Gill", trace, [0.001, 0.004, 0.007, 0.008, 0.008, 0.008, 0.006,
                                    0.003, 0.001], INK, sides=6)

    s.tag(6)
    lip = [(-1.259+0.113*(i/12)**2)*X+0.009*i*Z-(0.067-0.00017*i*i)*Y
           for i in range(-12, 13)]
    s.wire("Lip", lip, 0.012, INK, sides=6, axis=Y)

    # The second exposure. Vertebral centra, paired neural and haemal
    # processes, gill arches, jaws and fin rays all bend with the skin.
    knots = list(smooth(BODY[2:-1], 6))
    for i, (x, y, h, w) in enumerate(knots):
        c = x*X + y*Y
        step = knots[min(i+1, len(knots)-1)].x - knots[max(0,i-1)].x
        s.tag(8, i)
        r = 0.011 + 0.094*h
        s.gem("Centrum", c, X, Y, (r, 0.263*step, r), SILVER, 8)
        s.tag(9, i)
        for sign in (-1, 1):
            tip = c + 0.591*h*X + sign*0.73*h*Y
            s.wire("Process", [c, c + sign*0.43*h*Y + 0.19*h*X, tip],
                   [0.011, 0.007, 0.001], OPAL, sides=5)
        if -0.691 < x < 0.211:
            for out in (-Z, Z):
                rib = [c + h*0.189*t*X + w*0.73*sin(t)*out + 0.71*h*(cos(t)-0.51)*Y
                       for t in [0., 0.39, 0.81, 1.21, 1.61, 1.97]]
                s.wire("Visceral", rib, [0.004, 0.007, 0.007, 0.006, 0.004, 0.001],
                       SILVER, sides=5, axis=X)

    # The first dorsal has a sickle profile. Keep its supports inside
    # the leading edge, with a second fan under the taller tail lobe.
    for i in range(12):
        u = i/11.
        s.tag(10, i, 2)
        a = (-0.497+0.279*u)*X + 0.167*Y
        b = (-0.424+0.207*u)*X + 0.233*Y
        c = (-0.221+0.023*u)*X + (0.531-0.263*u)*Y
        s.wire("Dorsal ray", [a, b, c], [0.009, 0.006, 0.001], SILVER, sides=5)
        s.tag(10, i, 3)
        a = (0.941+0.151*u)*X + 0.039*Y
        b = (1.053+0.097*u)*X + 0.093*Y
        c = (1.441-0.229*u)*X + (0.427-0.271*u)*Y
        s.wire("Caudal ray", [a, b, c], [0.009, 0.006, 0.001], OPAL, sides=5)
    for side, out in enumerate([-Z, Z]):
        s.tag(11, side)
        cheek = [-1.261*X + 0.053*Y, -1.37*X + 0.05*Y + 0.141*out,
                 -1.397*X + 0.039*Y + 0.43*out]
        s.wire("Orbital arch", cheek, [0.049, 0.021, 0.031], SILVER, axis=Y)
        # Two fans of fine canals on either side of the orbital support
        # connect the dark interior to the pores on the leading edge.
        s.tag(12, side)
        for i in range(18):
            u = (i+1)/19
            a = (-1.36-0.039*u)*X + 0.043*Y + 0.403*u*out
            b = a - 0.037*X + (0.006+0.063*u)*out
            c = (-1.49+0.061*u*u)*X + 0.043*Y + 0.459*u*out
            s.wire("Canal", [a, b, c], [0.006, 0.003, 0.001], GOLD, sides=5, axis=Y)
            if i > 5:
                d = (-1.264-0.037*(1-u))*X + 0.043*Y + 0.433*u*out
                s.wire("Aft canal", [a, d], [0.004, 0.001], GOLD, sides=5, axis=Y)
        for i in range(9):
            u = i/8.
            s.tag(10, i, side)
            start = (-0.691 + 0.273*u)*X - 0.097*Y + 0.111*out
            tip = (-0.537 + 0.417*u)*X - (0.111+0.071*u)*Y + (0.191+0.283*u)*out
            s.wire("Ray", [start, tip], [0.009, 0.003], OPAL, sides=5, axis=Y)
        for i in range(5):
            s.tag(11, side, i)
            gill = [(-0.981+0.052*i+0.021*t)*X + 0.117*sin(t)*out +
                    (0.011+0.119*cos(t))*Y for t in [0.3, 0.77, 1.29, 1.78, 2.31, 2.72]]
            s.wire("Gill arch", gill, 0.009, SILVER, sides=6, axis=X)
    s.tag(11)
    s.gem("Braincase", -1.261*X+0.057*Y, X, Y, (0.043, 0.123, 0.063), SILVER, 12)
    s.wire("Jaw", [p+0.017*Y for p in lip], 0.014, EMBER, sides=8, axis=Y)
