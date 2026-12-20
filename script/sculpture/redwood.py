"""Redwood crown viewed from underneath, with loose sprays at the tips."""

from math import cos, sin, tau

from studio import ENAMEL, GOLD, INK, LAPIS, X, Y, Z


def base(u):
    return (
        (3.61 * u - 1.81) * Y
        + (0.059 * u * sin(5.7 * u) + 0.017 * cos(9.1 * u)) * X
        + (0.046 * cos(4.9 * u) + 0.031 * u * sin(15.1 * u)) * Z
    )


def arm(a):
    return cos(a) * X + sin(a) * Z


def spray(s, pivot, fan, span, length, phase, finish):
    """Flattened needles on both sides of a drooping, upward-curved stem."""

    def stem(t):
        return pivot + t * fan + t * (t - 1) * length * 0.43 * Y

    # The closest sprays span dozens of pixels but the trees in the outer
    # ring are tiny. Give a group of needles one tapered, light-catching edge.
    rows = [[pivot]]
    for t, width in ((0.21, 0.079), (0.49, 0.073), (0.76, 0.059)):
        p = stem(t)
        rib = Y * (0.033 * length)
        rows.append([p + width * span - rib, p + rib, p - width * span - rib])
    rows.append([stem(1.07)])
    s.loft("New growth", rows, finish, True)

    for k in range(2 if s.draft else 3):
        for side in (-1, 1):
            t = 0.193 + 0.217 * k + 0.029 * side
            wave = sin(phase + 2.41 * k + 0.87 * side)
            root = stem(t) - 0.007 * length * Y
            tip = stem(t + 0.223 + 0.083 * wave)
            tip += span * side * (0.407 - 0.061 * k + 0.049 * wave)
            tip += Y * length * (0.033 * wave - 0.019)
            spread = (tip - root).cross(Y) * (0.319 + 0.057 * wave)
            back = Y * length * (0.027 + 0.009 * wave)
            p = root.lerp(tip, 0.53)
            s.loft(
                "Needle spray",
                [[root], [p + spread - back, p + back, p - spread - back], [tip]],
                finish,
                True,
            )


def create(s):
    s.tag(0)
    rows = []
    height = 14 if s.draft else 27
    count = 13 if s.draft else 26
    for i in range(height):
        u = i / height
        row = []
        for j in range(count):
            a = tau * j / count + 0.211 * sin(6.41 * u)
            grain = (
                0.097 * sin(7 * a + 2 * u)
                + 0.081 * sin(11 * a + 7 * u)
                + 0.051 * sin(3 * a - 4 * u)
            )
            r = (0.109 - 0.044 * u - 0.061 * u**3) * (1 + grain) + 0.097 * (1 - u) ** 12 * (
                1 + 0.29 * sin(5 * a)
            )
            row.append(base(u) + arm(a) * r)
        rows.append(row)
    rows.append([base(1.0)])
    s.loft("Ruffled old growth", rows, INK, True)

    for i in range(-5, 21):
        s.tag(1, i + 5)
        u = 0.351 + 0.031 * i if i < 0 else 0.378 + 0.029 * i + 0.007 * cos(3.71 * i)
        a = 2.39996 * i + 0.23 * sin(5.791 * i)
        outward = arm(a)
        side = arm(a + 0.25 * tau)
        length = (
            0.179 + 0.071 * sin(4.91 * i)
            if i < 0
            else (0.481 + 0.119 * cos(2.917 * i)) * (1 - 0.032 * i)
        )
        thick = 0.026 * (1.0 - 0.031 * i)
        lean = 0.13 + 0.23 * cos(4.71 * i)

        def branch(t):
            sweep = (lean + 0.319 * t * t) * t
            return base(u) + length * (t * outward + sweep * Y + 0.139 * sin(4.1 * t) * side)

        path = [branch(v) for v in (0, 0.3, 0.56, 0.83, 1)]
        s.wire(
            "Split branch", path, [thick * k for k in (1.3, 1.0, 0.61, 0.39, 0.0)], GOLD, 5, axis=Y
        )
        if i < 0:
            continue
        for j in range(4):
            hand = 1 if j % 2 else -1
            reach = 0.217 + 0.181 * j
            pivot = branch(reach)
            d = 0.529 - 0.037 * j + 0.097 * sin(2.31 * i + 5.7 * j)
            fan = length * (
                0.357 * outward + side * d * hand + Y * (0.111 + 0.091 * sin(j + 2.1 * i))
            )
            span = length * (d * hand * outward - 0.357 * side)
            finish = ENAMEL if (i + j) % 4 else LAPIS
            spray(s, pivot, fan, span, length, 1.73 * i + 2.41 * j, finish)
