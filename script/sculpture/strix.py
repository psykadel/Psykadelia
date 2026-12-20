"""A midnight diadem with a hammered hook and raised, articulated quills."""

from math import cos, sin, tau

from mathutils import Vector
from studio import CRYSTAL, EMBER, ENAMEL, GOLD, INK, OPAL, X, Y, Z


def create(s):
    rows = []
    # Elevation, half-width, centre depth, forward camber.
    hook = [
        (0.216, 0.019, -0.053, 0.033),
        (0.107, 0.091, 0.047, 0.086),
        (0.033, 0.141, 0.107, 0.117),
        (-0.079, 0.106, 0.149, 0.109),
        (-0.217, 0.063, 0.184, 0.091),
        (-0.367, 0.026, 0.129, 0.039),
        (-0.463, 0, 0.037, 0),
    ]
    for y, w, d, r in hook:
        mid = y * Y + d * Z
        rows.append(
            [mid]
            if w == 0
            else [mid + X * w * cos(tau * i / 10) + Z * r * sin(tau * i / 10) for i in range(10)]
        )
    s.loft("Bill", rows, INK)
    if not s.draft:
        s.wire(
            "Bill ridge",
            [Y * y + Z * (d + r * 0.959) for y, w, d, r in hook],
            [0.004, 0.021, 0.021, 0.017, 0.013, 0.009, 0],
            GOLD,
            7,
            axis=X,
        )
        for sign in [-1, 1]:
            s.wire(
                "Cheek edge",
                [Vector((sign * w * 0.86, y, d + 0.47 * r)) for y, w, d, r in hook[1:]],
                [0.009, 0.013, 0.009, 0.006, 0.004, 0],
                GOLD,
                7,
                axis=X,
            )
            s.gem(
                "Nostril",
                Vector((sign * 0.079, -0.017, 0.213)),
                Z,
                Y,
                (0.028, 0.013, 0.013),
                ENAMEL,
            )
        s.gem("Clasp", Vector((0, 0.107, 0.161)), Z, Y, (0.116, 0.071, 0.073), GOLD, 10)
        s.gem("Inlay", Vector((0, 0.107, 0.193)), Z, Y, (0.097, 0.061, 0.061), CRYSTAL, 8)
        s.gem("Beacon", Vector((0, 0.107, 0.237)), Z, Y, (0.047, 0.023, 0.019), EMBER)
    for k, f in enumerate([-1, 1]):
        axis = f * X
        for row in range(3):
            s.tag(1, k, row)

            def feather(u):
                start = Vector((0.043 * f, 0.056, 0.089))
                return (
                    start
                    + u * (axis * (0.914 + 0.056 * row) + Y * (0.719 - 0.117 * row) - Z * 0.241)
                    + Y * (0.141 - 0.027 * row) * sin(3.14 * u)
                    + Z * 0.094 * sin(4.21 * u)
                )

            line = [feather(i / 16) for i in range(17)]
            width = [0.071 * (1.0 - i / 16) ** 0.61 + 0.029 * sin(tau * i / 32) for i in range(17)]
            width[-1] = 0
            s.wire("Crest vane", line, width, ENAMEL if row == 1 else INK, 8)
            if not s.draft:
                for side in [-1, 1]:
                    border = [p + w * (Y * 0.77 * side + Z * 0.519) for p, w in zip(line, width)]
                    s.wire("Vane border", border, [w * 0.133 for w in width], GOLD, 6)
                ridge = [p + 0.98 * w * Z for p, w in zip(line, width)]
                s.wire("Spine", ridge, [w * 0.091 for w in width], OPAL if row == 1 else GOLD, 6)
                for i in range(3, 15):
                    p = ridge[i]
                    length = 0.067 * (1.0 - i / 21)
                    direction = (line[i + 1] - line[i - 1]).normalized()
                    wing = Z.cross(direction) * f
                    for side in [-1, 1]:
                        mid = p + wing * width[i] * 0.317 * side + direction * length * 0.661
                        tip = (
                            mid
                            + wing * width[i] * 0.39 * side
                            + direction * length * 0.513
                            - Z * 0.024
                        )
                        s.wire("Barb", [p, mid, tip], [0.004, 0.005, 0], GOLD, 5)
                if row == 0:
                    for i in [5, 8, 11, 14]:
                        p = line[i] + width[i] * Y * 0.341
                        d = (0.41 * axis + Y).normalized()
                        s.gem(
                            "Plume", p + d * 0.067, d, Z, (0.023, 0.174 - 0.004 * i, 0.039), INK, 7
                        )
                        s.gem(
                            "Votive",
                            p + d * 0.077 + Z * 0.017,
                            d,
                            Z,
                            (0.013, 0.111 - 0.003 * i, 0.023),
                            GOLD,
                            7,
                        )
