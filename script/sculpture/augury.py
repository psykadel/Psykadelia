"""Augury. Jointed starling for the near ranks of the flock."""

from math import cos, sin, tau

from studio import EMBER, GOLD, INK, LAPIS, OPAL, X, Y, Z, smooth


def create(s):
    # Balance the feet on the wire at y = 0. The neck and head turn
    # together. Keep the shoulders on the pitched axis of the breast.
    s.tag(0)
    ribs = []
    for x, y, a, b in smooth([
        (-0.371, 0.142, 0, 0),
        (-0.276, 0.186, 0.051, 0.061),
        (-0.122, 0.229, 0.135, 0.117),
        (0.027, 0.257, 0.171, 0.138),
        (0.154, 0.307, 0.142, 0.107),
        (0.226, 0.371, 0.06, 0.069),
        (0.26, 0.403, 0, 0),
    ], 2):
        p = X * x + Y * y
        ribs.append(
            [p + a * cos(tau * i / 16) * Y + b * sin(tau * i / 16) * Z for i in range(16)]
            if a else [p]
        )
    s.loft("Mantle", ribs, INK, True)
    s.tag(1)
    crown = []
    for j in range(11):
        angle = tau * j / 20
        center = X * (0.167 - 0.014 * cos(angle)) + Y * (0.396 + 0.147 * cos(angle))
        crown.append(
            [center + sin(angle) * (0.157 * X * sin(tau * i / 16) + 0.133 * Z * cos(tau * i / 16))
             for i in range(16)]
            if 0 < j < 10 else [center]
        )
    s.loft("Crown", crown, LAPIS, True)
    bill = []
    for x, y, h in [(0.247, 0.413, 0.049), (0.331, 0.424, 0.027), (0.483, 0.421, 0)]:
        p = X * x + Y * y
        bill.append([p + v * h for v in [Z, Y, -Z, -Y]] if h else [p])
    s.loft("Bill", bill, GOLD)

    for i, sign in enumerate((-1, 1)):
        out = sign * Z
        s.tag(1, i)
        center = X * 0.223 + Y * 0.428 + out * 0.122
        s.gem(f"Iris {i}", center, out, X, (0.029, 0.016, 0.029), EMBER, 8)
        s.gem(f"Pupil {i}", center + out * 0.013, out, X, (0.019, 0.011, 0.019), INK, 8)

        s.tag(2, i)
        leg = [out * 0.049 + X * x + Y * y for x, y in
               [(-0.101, 0.179), (-0.062, 0.089), (-0.081, 0.071), (-0.009, 0.008), (0.024, 0.004), (0.027, -0.017)]]
        s.wire(f"Claw {i}", leg, [0.023, 0.018, 0.011, 0.009, 0.007, 0.003], INK, sides=5)
        s.tag(3, i)
        # A shallow camber above the quills catches a bronze edge on the upstroke.
        sections = []
        for z, y, front, back, radius in [
            (0.073, 0.31, 0.099, -0.182, 0.047),
            (0.221, 0.332, 0.101, -0.258, 0.039),
            (0.389, 0.339, 0.106, -0.233, 0.029),
            (0.528, 0.314, 0.038, -0.201, 0.018),
            (0.701, 0.28, -0.127, -0.269, 0.011),
            (0.843, 0.235, -0.32, -0.32, 0),
        ]:
            p = Y * y + z * out
            sections.append([p + X * (front + f * (back - front)) + Y * (r * radius)
                             for f, r in [(0, 0), (0.22, 1.0), (0.7, 0.7), (1, -0.24), (0.43, -0.69)]]
                            if radius else [p + X * front])
        s.loft(f"Coverts {i}", sections, LAPIS, True)
        for j in range(7):
            u = j / 6
            s.tag(3, i, j + 1)
            root = (0.21 + 0.291 * u) * out - X * 0.105 + Y * (0.337 - 0.04 * u)
            span = (0.02 + 0.337 * u) * out - X * (0.25 + 0.069 * u) - Y * (0.042 + 0.063 * u)
            s.gem(f"Flight feather {i}.{j}", root + span * 0.5, span, span.cross(Y).normalized(),
                  (0.049 - 0.011 * u, span.length * 0.53, 0.009), OPAL, 4)
        s.tag(4, i)
        s.gem(f"Fan {i}", -0.381 * X + 0.109 * Y + 0.049 * out, X + 0.361 * Y - 0.11 * out,
              (out + 0.11 * X).normalized(), (0.063, 0.253, 0.017), INK, 6)

    # One set of vertices across each barb, without faceted highlights
    # changing sides as a distant bird turns through a fraction of a pixel.
    for family in s.families.values():
        for part in family.children:
            if part.type == "MESH":
                for polygon in part.data.polygons:
                    polygon.use_smooth = True
