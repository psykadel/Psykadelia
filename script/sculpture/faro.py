"""Faro. Pressed card stock with rounded corners and a foil edge."""

from math import cos, pi, sin

from studio import GOLD, SILVER, X, Y, Z

WIDTH = 0.637
HEIGHT = 0.897
RADIUS = 0.091


def create(s):
    # Cut parallel sections across the face so the riffle can bend
    # from edge to edge without a diagonal through the engraving.
    rows = []
    for i in range(-12, 13):
        end = max(0, abs(i)-8)*pi/8
        half = WIDTH-RADIUS+RADIUS*cos(end)
        y = min(1, abs(i)/8)*(HEIGHT-RADIUS)+RADIUS*sin(end)
        rows.append((half, y if i >= 0 else -y))
    borders = []
    for j, sign in enumerate((1, -1)):
        s.tag(j)
        points = [u*x*X+y*Y+sign*0.011*Z for x, y in rows for u in (-1, 1)]
        faces = [(k, k+1, k+3, k+2) for k in range(0, len(points)-2, 2)]
        if sign < 0:
            faces = [f[::-1] for f in faces]
        s.solid("Face" if j == 0 else "Verso", points, faces, SILVER)
        borders.append(points[1::2]+points[::2][::-1])
    s.tag(2)
    # Leave the faces separate to retain the sharp corners of the stock.
    a, b = borders
    n = len(a)
    s.solid("Edge", a+b, [(i, i+n, (i+1)%n+n, (i+1)%n) for i in range(n)], GOLD)
