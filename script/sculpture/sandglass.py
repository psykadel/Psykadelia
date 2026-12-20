"""Hourglass with two turned pedestals and an openwork brass frame."""

from math import tau

from studio import CRYSTAL, ENAMEL, GOLD, INK, OPAL, SILVER, Y, bearing

BULB = [
    (0.037, 0),
    (0.049, 0.113),
    (0.173, 0.31),
    (0.274, 0.471),
    (0.316, 0.561),
    (0.331, 0.631),
    (0.323, 0.707),
    (0.289, 0.763),
    (0.243, 0.797),
    (0.169, 0.821),
    (0.047, 0.829),
    (0.0, 0.831),
]


def stand(studio, side):
    studio.tag(1)
    profile = [
        (0, 0.817),
        (0.347, 0.817),
        (0.416, 0.807),
        (0.453, 0.829),
        (0.473, 0.873),
        (0.427, 0.929),
        (0.337, 0.931),
        (0.267, 0.961),
        (0.0, 0.971),
    ]
    studio.lathe("Turned cap", [(r, side * y) for r, y in profile], INK, 60)
    studio.belt("Rim", 0.461, side * 0.831, 0.021, GOLD)
    studio.belt("Top", 0.431, side * 0.917, 0.019, GOLD)


def pillar(studio, angle, number):
    axis = bearing(angle)
    studio.tag(2, number)
    path = [0.413 * axis + t * Y for t in [-0.831, 0.831]]
    studio.wire("Gnomon", path, 0.021, GOLD, 12, axis=axis)


def create(studio):
    studio.tag(0)
    profile = [(r, -y) for r, y in reversed(BULB[1:])] + BULB
    studio.lathe("Vessel", profile, CRYSTAL, 72)
    for side in [-1, 1]:
        stand(studio, side)
    for i in range(3):
        pillar(studio, tau * (i + 0.5) / 3, i)
    studio.tag(1)
    studio.lathe(
        "Collar",
        [(0.039, -0.051), (0.074, -0.037), (0.074, 0.037), (0.039, 0.051)],
        ENAMEL,
        32,
        True,
        True,
    )
    if not studio.draft:
        finish(studio)


def finish(studio):
    for side in [-1, 1]:
        up = side * Y
        studio.tag(1)
        studio.belt("Waist", 0.073, side * 0.031, 0.009, GOLD, 36)
        studio.belt("Crown", 0.454, side * 0.786, 0.009, ENAMEL, 72)
        studio.belt("Turning", 0.263, side * 0.956, 0.014, GOLD, 48)
        for i in range(12):
            angle = tau * i / 12
            axis = bearing(angle)
            tangent = Y.cross(axis)
            studio.tag(3, i)
            hoop = [
                0.456 * bearing(angle + offset * tau / 12) + y * up
                for offset, y in [
                    (-0.5, 0.817),
                    (-0.239, 0.791),
                    (0.0, 0.701),
                    (0.239, 0.791),
                    (0.5, 0.817),
                ]
            ]
            studio.wire("Fluted crown", hoop, 0.012, GOLD, 6, axis=axis)
            head = 0.46 * axis + 0.799 * up
            studio.gem("Hour light", head, up, tangent, (0.031, 0.069, 0.041), OPAL, 6)
            studio.gem(
                "Spear point",
                head + 0.006 * axis - 0.081 * up,
                up,
                tangent,
                (0.037, 0.069, 0.031),
                ENAMEL,
                7,
            )
            studio.gem(
                "Tally", 0.459 * axis + 0.871 * up, up, tangent, (0.051, 0.049, 0.017), GOLD, 6
            )
            studio.gem(
                "Seal", 0.179 * axis + 0.969 * up, axis, tangent, (0.041, 0.147, 0.013), ENAMEL, 6
            )
        for i in range(3):
            angle = tau * (i + 0.5) / 3
            axis = bearing(angle)
            tangent = Y.cross(axis)
            studio.tag(2, i)
            for direction in [-1, 1]:
                rail = [
                    bearing(angle + direction * a) * r + up * y
                    for a, r, y in [
                        (0.0, 0.419, 0.063),
                        (0.097, 0.441, 0.211),
                        (0.173, 0.493, 0.373),
                        (0.147, 0.543, 0.531),
                        (0.319, 0.527, 0.719),
                        (0.529, 0.451, 0.813),
                    ]
                ]
                studio.wire(
                    "Pierced pier",
                    rail,
                    [0.017, 0.009, 0.014, 0.023, 0.011, 0.017],
                    ENAMEL,
                    8,
                    axis=axis,
                )
                studio.wire(
                    "Edge of pier", [p + 0.014 * axis for p in rail], 0.007, GOLD, 6, axis=axis
                )
            studio.gem(
                "Sleeve", 0.413 * axis + 0.679 * up, up, tangent, (0.039, 0.171, 0.039), GOLD
            )
            studio.gem("Claw", 0.413 * axis + 0.813 * up, up, tangent, (0.091, 0.103, 0.081), INK)
            studio.gem("Flare", 0.413 * axis + 0.917 * up, up, tangent, (0.061, 0.177, 0.061), GOLD)
            studio.gem(
                "Point", 0.489 * axis + 0.869 * up, up, tangent, (0.033, 0.071, 0.017), OPAL, 6
            )
            studio.gem(
                "Stay", 0.417 * axis + 0.059 * up, up, tangent, (0.043, 0.139, 0.041), SILVER, 8
            )
            studio.gem(
                "Anchor", 0.447 * axis + 0.091 * up, up, tangent, (0.017, 0.121, 0.017), ENAMEL, 6
            )
