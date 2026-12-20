"""Linked circles on a torus. Separate hollow loops with a common rest frame."""

from math import cos, sin, tan, tau

from studio import ENAMEL, GOLD, LAPIS, X, Y, Z


def frame(angle, phase, eta):
    # Projection of (cos(eta) exp(it), sin(eta) exp(i(t + phase))) in S3.
    # Sample the resulting circle uniformly in space to avoid long segments
    # on the outer rim. The renderer uses these same axes to articulate it.
    a = X * sin(phase) + Y * cos(phase)
    b = (X * cos(phase) - Y * sin(phase)) * cos(eta) + Z * sin(eta)
    radial = a * cos(angle) + b * sin(angle)
    return a * tan(eta) + radial / cos(eta), radial, a.cross(b)


def create(s):
    for strand in range(24):
        s.tag(0, strand)
        phase = tau * strand / 24
        rows = []
        steps = 64 if s.draft else 128
        sides = 6 if s.draft else 8
        for k in range(steps):
            u = tau * k / steps
            center, radial, normal = frame(u, phase, 0.56)
            collar = (0.5 + 0.5 * cos(8 * u + phase)) ** 5
            radius = 0.027 if s.draft else 0.022 + 0.005 * collar
            row = []
            for j in range(sides):
                v = tau * j / sides
                if not s.draft:
                    v += 3 * u + phase
                # The fluted section winds three times along the glass.
                w = radius if s.draft else radius * (0.941 + 0.059 * cos(4 * v - 12 * u))
                row.append(center + w * (cos(v) * radial + sin(v) * normal))
            rows.append(row)
        finish = [ENAMEL, LAPIS, ENAMEL, GOLD][strand % 4]
        obj = s.loft("Linked orbit", rows, finish, True, True)
        attr = obj.data.attributes.new("path_u", "FLOAT", "POINT")
        for index, h in enumerate(attr.data):
            # 256 angular steps in one byte. The last span closes the orbit.
            h.value = (index // sides) * (256 // steps) / 255
