"""Lupine. Two elevations of one hanging sculpture, a quarter turn apart."""

from math import ceil
from random import Random

from studio import LAPIS, X, Y, Z, smooth

# One singer and a wolf looking into the wind. Draw the piercings as
# closed paths too. The eye and mouth remain *empty* in both projections.
SINGER = [
    [
        (-0.77, -0.861), (-0.48, -0.843), (-0.24, -0.701),
        (-0.21, -0.503), (-0.286, -0.223), (-0.422, -0.399),
        (-0.663, -0.533), (-0.911, -0.483), (-0.669, -0.437),
        (-0.524, -0.307), (-0.812, -0.291), (-1.021, -0.133),
        (-0.747, -0.213), (-0.467, -0.031), (-0.767, 0.01),
        (-0.968, 0.171), (-0.727, 0.091), (-0.577, 0.204),
        (-0.523, 0.429), (-0.459, 0.579), (-0.263, 0.779),
        (-0.039, 0.839), (0.203, 0.801), (0.339, 0.71),
        (0.436, 0.563), (0.467, 0.419), (0.466, 0.337),
        (0.503, 0.267), (0.617, 0.151), (0.632, 0.11),
        (0.603, 0.079), (0.522, 0.067), (0.513, 0.01),
        (0.557, -0.037), (0.568, -0.064), (0.489, -0.071),
        (0.421, -0.062), (0.394, -0.079), (0.476, -0.109),
        (0.538, -0.123), (0.537, -0.171), (0.496, -0.199),
        (0.481, -0.234), (0.493, -0.291), (0.472, -0.343),
        (0.406, -0.369), (0.197, -0.341), (0.131, -0.473),
        (0.169, -0.68), (0.617, -0.839), (0.473, -0.861),
    ],
    [(0.149, 0.278), (0.291, 0.273), (0.392, 0.313), (0.281, 0.239)],
    [(0.119, 0.429), (0.286, 0.461), (0.409, 0.403), (0.264, 0.413)],
    [(-0.374, 0.32), (-0.116, 0.47), (0.039, 0.691), (-0.141, 0.529)],
    [(-0.163, 0.013), (-0.197, 0.129), (-0.104, 0.223), (-0.027, 0.147),
     (-0.097, 0.171), (-0.144, 0.109)],
    [(-0.411, -0.127), (-0.283, 0.011), (-0.338, -0.141), (-0.477, -0.237)],
]

WOLF = [
    [
        (-0.793, -0.861), (-0.621, -0.663), (-0.881, -0.719),
        (-0.711, -0.541), (-0.751, -0.537), (-0.533, -0.359),
        (-0.889, -0.523), (-0.716, -0.339), (-0.829, -0.381),
        (-0.648, -0.173), (-0.697, -0.171), (-0.521, 0.031),
        (-0.571, 0.023), (-0.361, 0.196), (-0.527, 0.309),
        (-0.723, 0.54), (-0.401, 0.519), (-0.293, 0.479),
        (-0.417, 0.719), (-0.133, 0.603), (-0.032, 0.517),
        (0.083, 0.539), (0.218, 0.519), (0.296, 0.551),
        (0.383, 0.557), (0.541, 0.721), (0.641, 0.809),
        (0.733, 0.851), (0.839, 0.753), (0.804, 0.651),
        (0.761, 0.597), (0.713, 0.537), (0.672, 0.473),
        (0.618, 0.459), (0.53, 0.327), (0.446, 0.227),
        (0.591, 0.269), (0.73, 0.343), (0.821, 0.379),
        (0.837, 0.326), (0.651, 0.18), (0.543, 0.093),
        (0.44, 0.091), (0.343, -0.043), (0.431, -0.251),
        (0.381, -0.213), (0.493, -0.421), (0.437, -0.387),
        (0.656, -0.64), (0.567, -0.613), (0.801, -0.861),
    ],
    [(0.071, 0.347), (0.231, 0.423), (0.169, 0.327), (0.129, 0.313)],
    [(0.621, 0.731), (0.704, 0.797), (0.79, 0.747), (0.688, 0.751)],
    [(-0.577, 0.473), (-0.338, 0.404), (-0.213, 0.291), (-0.37, 0.331)],
    [(-0.28, 0.136), (0.037, 0.219), (-0.176, 0.071), (-0.461, -0.129)],
    [(-0.034, 0.027), (0.251, 0.149), (0.13, 0.061), (-0.314, -0.211)],
    [(-0.117, -0.143), (0.231, -0.051), (-0.03, -0.159), (-0.37, -0.461)],
]


def outlines(contours):
    # Periodic cubic interpolation keeps the windblown locks continuous.
    for contour in contours:
        steps = 4
        chain = [contour[-1], *contour, *contour[:2]]
        path = list(smooth(chain, steps))[steps:-steps]
        yield from zip(path, path[1:])


def sections(edges, y):
    crossings = sorted(
        a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y)
        for a, b in edges if (a.y <= y) != (b.y <= y)
    )
    return [(lo, hi) for lo, hi in zip(crossings[::2], crossings[1::2]) if hi - lo > 0.004]


def distribute(ranges, n):
    # Allocate at least one stone to a short isolated lock or a canine.
    counts = [1] * len(ranges)
    for _ in range(n - len(ranges)):
        j = max(range(len(ranges)), key=lambda k: (ranges[k][1] - ranges[k][0]) / counts[k])
        counts[j] += 1
    samples = []
    for (lo, hi), count in zip(ranges, counts):
        w = (hi - lo) / count
        for i in range(count):
            samples.append((lo + (i + 0.5)*w, w))
    return samples


def create(s):
    front, side = list(outlines(SINGER)), list(outlines(WOLF))
    rng = Random(819)
    pitch = 1.69 / 128
    for row in range(128):
        y = -0.855 + (row + 0.5) * pitch
        a, b = sections(front, y), sections(side, y)
        assert a and b
        n = max(7, ceil(max(sum(q - p for p, q in cuts) for cuts in (a, b)) / 0.033))
        # A sparse visual hull. Match each interval in the front view to
        # one interval in the side view, instead of filling the volume.
        faces, points = [], []
        left = distribute(a, n)
        right = distribute(b, n)
        rng.shuffle(right)
        for (x, w), (z, d) in zip(left, right):
            p = X * x + Y * y - Z * z
            i = len(points)
            f = rng.uniform(0.91, 1.07)
            points.extend([
                p + X * (w * f), p + Z * (d * f), p - X * (w * f), p - Z * (d * f),
                p + Y * (pitch * 0.991), p - Y * (pitch * 0.991),
            ])
            for k in range(4):
                a0, b0 = i + k, i + (k + 1) % 4
                faces.extend([[a0, b0, i + 4], [b0, a0, i + 5]])
        s.tag(row)
        obj = s.solid(f"Constellation {row:03d}", points, faces, LAPIS, True)
        # All six corners of one stone need to leave the portrait together.
        key = obj.data.attributes.new("path_u", "FLOAT", "POINT")
        for i, v in enumerate(key.data):
            v.value = (i // 6) / 255
