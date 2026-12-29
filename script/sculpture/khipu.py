"""One continuous loop of wool for Khipu. Repeated along the pendants.

The overlap at each crossing is real, so turning the knot exposes the
other strand. The musical arrangement is a new design, not a transcription.
"""

from math import cos, sin, tau

from studio import GOLD, X, Y, Z


def create(s):
    path = []
    for j in range(32):
        a = tau * j / 32
        # A trefoil viewed almost along its axis with three distinct bights.
        r = 0.479 + 0.204 * cos(3 * a)
        path.append(r * sin(2 * a) * X + r * cos(2 * a) * Y + 0.179 * sin(3 * a) * Z)
    s.wire("Overhand loop", path, 0.136, GOLD, 7, closed=True, axis=Z)
