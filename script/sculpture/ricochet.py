"""Ricochet. One turned post and its opal strike indicator.

Local coordinates are measured in peg spacings. The shaft radius
matches the contact circle used by the throw integrator.
"""
from math import tau

from studio import ENAMEL, GOLD, OPAL, SILVER, Z, polar


def create(s):
    def ring(radius, z, sides=10):
        return [polar(tau*i/sides)*radius + z*Z for i in range(sides)]

    s.tag(1)
    s.loft("Fluted brass seat", [ring(.241,-.013), ring(.241,.039),
            ring(.201,.073)], GOLD)
    s.tag(2)
    s.loft("Enamel well", [ring(.199,.071), ring(.191,.081)], ENAMEL)
    s.tag(3)
    s.loft("Silver pin", [ring(.113,.073), ring(.113,.427)], SILVER,
           smooth=True)
    s.tag(4)
    s.loft("Strike bezel", [ring(.129,.417), ring(.147,.461),
            ring(.129,.481)], GOLD)
    s.tag(5)
    s.loft("Signal lens", [ring(.108,.479), ring(.091,.509),
            [.531*Z]], OPAL, smooth=True)
