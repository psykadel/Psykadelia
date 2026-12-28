"""Whorl. Contours of an imaginary mineral spring, viewed from above.

The center and outer shoreline pin all the terraces together. The path
attribute identifies the shelf and its riser even after the relief lifts.
"""
from math import cos, sin, tau

from studio import GOLD, X, Y, Z

RINGS, SPOKES = 32, 128


def shore(r, a):
    # Successive shelves follow the same alternating headlands.
    scallop = 0.083*sin(5*a + 9*r) + 0.047*cos(13*a - 5*r) + 0.037*sin(19*a + 7*r)
    t = r + scallop*r*(1-r)
    x, y = t * cos(a), t * sin(a)
    x *= 0.691 + 0.141*r - 0.069*y
    y += 0.139*(1 - r)
    x += 0.051*sin(3.711*y + 0.839*x) + 0.009*sin(11.3*y - 3.57*x)
    y += 0.037*sin(5.3*x + 0.379*y) + 0.013*sin(8.7*x + 3.9*y)
    return x * X + y * Y


def relief(r, a):
    # A caldera. The highest rims rise on either side of the basin.
    crest = 0.927 + 0.139*cos(2*a) + 0.109*sin(5*a + 0.43) + 0.039*cos(11*a)
    cone = 1 - r**1.73
    hollow = 0.519 * max(0, 1 - r/0.243)**1.59
    mass = 0.71 + min(1, 4.01*r) * (crest - 0.71)
    seam = 0.073*sin(17.7*r + 4*a) + 0.071*cos(13*a - 4*r)
    return cone * (mass + 2*r*seam - hollow)


def create(s):
    points, faces, marks = [], [], []
    points.append(shore(0, 0) + relief(0, 0) * Z)
    marks.append(0.)
    prev = [0] * SPOKES
    for i in range(RINGS):
        for edge, height, marker in [(0.839, i, 6), (1., i+1, 8)]:
            ring = []
            for j in range(SPOKES):
                a = tau * j / SPOKES
                ring.append(len(points))
                r = (i + edge) / RINGS
                points.append(shore(r, a) + relief(height/RINGS, a) * Z)
                marks.append(min(255, 8*i + marker)/255)
            for j in range(SPOKES):
                if prev[j] == 0:
                    faces.append((0, ring[j-1], ring[j]))
                else:
                    faces.append((prev[j-1], ring[j-1], ring[j], prev[j]))
            prev = ring
    p = s.solid("Travertine", points, faces, GOLD, smooth=True)
    path = p.data.attributes.new("path_u", "FLOAT", "POINT")
    path.data.foreach_set("value", marks)
