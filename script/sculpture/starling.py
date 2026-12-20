"""One flight silhouette. The renderer banks and articulates each bird."""

from math import cos, sin, tau

from mathutils import Vector as V
from studio import ENAMEL, GOLD, INK


def create(s):
    # Longitudinal rings give the nose, neck, chest and tail a single
    # watertight profile, readable even at a wingspan of a few pixels.
    s.tag(0)
    s.loft(
        "Breast",
        [
            [V((width * cos(tau * i / 6), y, height * sin(tau * i / 6) + z)) for i in range(6)]
            if width
            else [V((0, y, z))]
            for y, width, height, z in (
                (0.491, 0.0, 0.0, 0.061),
                (0.431, 0.074, 0.083, 0.052),
                (0.237, 0.121, 0.117, 0.004),
                (0.041, 0.151, 0.142, -0.023),
                (-0.187, 0.113, 0.077, -0.007),
                (-0.353, 0.063, 0.033, 0.039),
                (-0.603, 0.147, 0.014, 0.073),
            )
        ],
        INK,
        True,
    )
    for side in (-1, 1):
        s.tag(1, 0, side > 0)
        # Inboard and outboard bends meet at a high carpal joint.
        sections = [
            (0.039, 0.226, -0.149, -0.019, 0.053),
            (0.327, 0.269, -0.207, 0.034, 0.071),
            (0.529, 0.317, -0.169, 0.087, 0.037),
            (0.813, 0.123, -0.157, 0.099, 0.026),
            (1.041, -0.241, -0.241, 0.149, 0),
        ]
        rows = []
        for span, front, back, rise, height in sections:
            middle = 0.71 * front + 0.29 * back
            rows.append(
                [
                    V((side * span, y, z))
                    for y, z in [
                        (front, rise),
                        (middle, rise + height),
                        (back, rise - 0.061),
                        (middle, rise - height),
                    ]
                ]
                if height
                else [V((side * span, front, rise))]
            )
        s.loft("Primary", rows, ENAMEL, True)
    s.tag(0)
    s.loft(
        "Bill",
        [
            [V((x, 0.399, z)) for x, z in [(-0.053, 0.059), (0, 0.11), (0.053, 0.059), (0, 0.031)]],
            [V((0, 0.621, 0.073))],
        ],
        GOLD,
    )
