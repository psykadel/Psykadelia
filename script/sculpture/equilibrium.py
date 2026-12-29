"""Equilibrium. Gaming stone pivoting about either long foot."""

from studio import ENAMEL, X, Y, Z


def create(s):
    # Both bottom edges can be fulcrums. The standing height and step
    # give a first impact at asin((1 - 0.22) / 1.8). Leave a narrow gap
    # across the rows. The lacquer shader cuts a fillet in the glaze.
    s.tag(0)
    w = 0.464
    edge = [w * X, w * X + 1.8 * Y, -w * X + 1.8 * Y, -w * X]
    s.loft("Domino", [[p + z * Z for p in edge] for z in (-0.11, 0.11)], ENAMEL)
