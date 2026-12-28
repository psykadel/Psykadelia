"""Kiln. A footed water bottle thrown in twelve closed collars.

The wall parameter crosses from the exterior (0) to the interior (1).
The studio uses it to keep the thickness of the lip when the wheel
opens the same clay into a shallow serving dish.
"""

from math import cos, sin, tau

from studio import GOLD, INK, SILVER, X, Y, Z

# Height above the foot in twelfths, radius, and slope per twelfth.
PROFILE = [
    (0., 0.399, 0.),
    (0.23, 0.411, 0.),
    (0.39, 0.37, 0.),
    (0.7, 0.447, 0.39),
    (1.75, 0.769, 0.197),
    (3.3, 0.903, 0.),
    (4.81, 0.846, -0.081),
    (6.77, 0.537, -0.207),
    (8.37, 0.301, -0.051),
    (9.63, 0.271, 0.),
    (10.51, 0.291, 0.041),
    (11.43, 0.379, 0.151),
    (11.69, 0.421, 0.),
    (11.89, 0.399, 0.),
    (12., 0.411, 0.),
]


def radius(h):
    for (x, a, u), (y, b, v) in zip(PROFILE, PROFILE[1:]):
        if h <= y:
            t = (h - x) / (y - x)
            bend = t * (1-t) * (y-x) * ((1-t)*u - t*v)
            return a + (b-a)*t*t*(3-2*t) + bend
    raise ValueError(h)


def loop(r, y, count=72):
    return [Y*y + r*(X*sin(tau*i/count)+Z*cos(tau*i/count)) for i in range(count)]


def collar(s, pitch):
    s.tag(1, pitch)
    n = 56
    steps = 7 if pitch in (0, 11) else 3
    outer = [(0.009, 0.117), (0.043, 0.)]
    outer += [(j / steps, 0.) for j in range(1, steps)]
    outer += [(0.957, 0.), (0.991, 0.117)]
    inner = outer if pitch in (0, 11) else [outer[0], (0.5, 0.), outer[-1]]
    profile = outer + [(u, 1.-v) for u, v in reversed(inner)]
    rings = [loop(radius(pitch+u) - v*0.057, 0.19*(pitch+u-6.), n)
             for u, v in profile]
    obj = s.loft("Collar", rings, SILVER, smooth=True, closed=True)
    path = obj.data.attributes.new("path_u", "FLOAT", "POINT")
    for i, entry in enumerate(path.data):
        entry.value = profile[i//n][1]


def create(s):
    for pitch in range(12):
        collar(s, pitch)
    s.tag(2)
    s.loft("Well", [loop(r, y) for r, y in [
        (0.349, -1.103), (0.359, -1.091), (0.351, -1.058),
        (0.237, -1.052), (0.021, -1.052),
    ]], SILVER, smooth=True)
    s.tag(3)
    s.loft("Wheel", [loop(r, y) for r, y in [
        (0.731, -1.343), (0.917, -1.301), (1.057, -1.23),
        (1.061, -1.19), (1.019, -1.159), (0.963, -1.139),
        (0.699, -1.139), (0.131, -1.139),
    ]], INK, smooth=True)
    for y in [-1.183, -1.23]:
        s.loft("Brass", [loop(r, y+dy) for r, dy in [
            (1.046, -0.011), (1.064, -0.009), (1.067, 0.),
            (1.058, 0.009), (1.041, 0.011),
        ]], GOLD, closed=True, smooth=True)
