"""Coronet. A recoiling pendant drop, in its own vertical coordinate."""

from studio import SILVER, smooth


def create(s):
    # Reserve the upper fifth of the silhouette for the neck. In flight
    # this pulls in on itself, leaving a dimple at the north pole.
    s.tag(0)
    profile = list(smooth([
        (0, -1.0), (0.271, -0.971), (0.568, -0.869), (0.839, -0.65),
        (0.984, -0.346), (0.993, -0.043), (0.903, 0.239), (0.737, 0.509),
        (0.529, 0.724), (0.331, 0.879), (0.22, 1.037), (0.16, 1.169),
        (0.117, 1.242), (0.067, 1.281), (0, 1.296),
    ], 3))
    s.lathe("Pendant", profile, SILVER, steps=80)
