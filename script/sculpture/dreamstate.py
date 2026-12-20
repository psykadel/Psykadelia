"""Sculpt the eight Dreamstate reliefs, then bake a view down the frontal axis.

blender -b --factory-startup --python-exit-code 1 -P script/sculpture/dreamstate.py -- --export
Use --draft to inspect silhouettes or --verify for a read-only comparison.
"""

import argparse
from math import cos, sin, pi, tau, exp
import sys
from pathlib import Path

import bpy
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
from studio import Studio, X, Y, Z, polar, GOLD, ENAMEL, OPAL, SILVER, NACRE, LAPIS, CRYSTAL  # noqa: E402


# All sections use X right, Y up, Z toward the viewer. One tile spans two units.
def swell(t):
    return sin(pi * t) if 0 < t < 1 else 0.0


def steps(n):
    return [i / n for i in range(n + 1)]


def circle(n):
    return [i * tau / n for i in range(n)]


def membrane(s, name, path, mat, count=30, sides=14):
    """Curved, tapered sections. Pinch both tips to a single pole."""
    rows = []
    for t in steps(count):
        rows.append([path(t, a) for a in (circle(sides) if 0 < t < 1 else [0])])
    s.loft(name, rows, mat, True)


def mycelium(s, grove):
    # Rotate the gills toward the eye and ripple both surfaces of the skirt.
    heads = (
        [
            (-0.125, 0.315, 0.45, 0.19),
            (0.373, -0.044, 0.313, -0.327),
            (-0.464, -0.206, 0.224, 0.578),
        ]
        if grove
        else [(0, 0.186, 0.739, -0.16)]
    )
    for i, (x, y, r, tilt) in enumerate(heads):
        base = X * x + Y * y - Z * (0.12 * i)
        up = polar(tilt + pi / 2)
        across = polar(tilt)

        def hood(a, u, h):
            roll = (
                0.073 * sin(5 * a + 2 * u) + 0.037 * sin(9 * a - 3 * u) + 0.028 * cos(3 * a + 0.5)
            )
            edge = u * (1.0 + 0.52 * roll)
            return base + r * (
                across * (edge * cos(a))
                + up * (h + 0.43 * edge * sin(a) + u * u * roll)
                + Z * (0.888 * edge * sin(a) - 0.415 * h)
            )

        def top(u):
            return (0.695 if grove else 0.54) * (1 - u * u) ** 0.81 + 0.105 * (1 - u) ** 6

        def underside(u):
            return 0.093 * (1 - u * u) - 0.177 * (1 - u) ** 5

        n = 40 if s.draft else 144
        rows = [[hood(0, 0, top(0))]]
        for u in steps(19)[1:]:
            rows.append(
                [hood(a, u, top(u) + 0.019 * u * (1 - u) * sin(32 * a + 4 * u)) for a in circle(n)]
            )
        for u in reversed(steps(16)[1:-1]):
            rows.append(
                [hood(a, u, underside(u) - 0.015 * u * cos(32 * a + 3 * u)) for a in circle(n)]
            )
        rows.append([hood(0, 0, underside(0))])
        s.loft("Fluted veil", rows, CRYSTAL if i == 0 else NACRE, True)

        def root(t):
            return (
                base
                + up * (r * 0.073)
                - Y * ((0.85 + y) * t)
                + X * (-x * t * t + 0.142 * sin(t * 5 + i) * t - 0.09 * t)
                + Z * (0.168 * sin(pi * t) - 0.06)
            )

        ts = steps(40)
        s.wire(
            "Hollow stipe",
            [root(t) for t in ts],
            [r * (0.066 + 0.092 * (1 - t) ** 7 + 0.05 * t * t) * (1 - t**6) for t in ts],
            ENAMEL,
            16,
        )
        if s.draft:
            continue
        for k, a in enumerate(circle(48 if i == 0 else 32)):

            def lamella(t, b):
                u = 0.994 - (0.911 if k % 2 == 0 else 0.68) * t
                size = swell(t) ** 0.56
                return hood(
                    a + 0.045 * sin(4 * u) + size * 0.023 * cos(b),
                    u,
                    underside(u) - size * (0.022 + 0.047 * sin(b)),
                )

            membrane(s, "Forked gill", lamella, OPAL if k % 4 == 1 else SILVER, 19, 7)
        s.wire("Living margin", [hood(a, 1, 0) for a in circle(160)], r * 0.017, GOLD, 7, True, Y)
        for k, a in enumerate(circle(9)):

            def hypha(t):
                u = t * (0.81 + 0.17 * sin(3 * a))
                return (
                    root(u)
                    + polar(a + u * 2) * r * (0.085 + 0.16 * t * t)
                    + Z * r * (0.063 + 0.066 * cos(2 * a + t * 4))
                )

            s.wire(
                "Descending hypha",
                [hypha(t) for t in ts],
                [r * 0.016 * (1 - t * t) for t in ts],
                OPAL,
                6,
            )
        for k, a in enumerate(circle(23)):
            ts = steps(17)
            path = [hood(a + 0.116 * t, 0.19 + t * 0.787, top(0.19 + t * 0.787)) for t in ts]
            s.wire(
                "Veil ridge",
                path,
                [r * 0.015 * swell(t) ** 0.47 for t in ts],
                NACRE if k % 3 else GOLD,
                6,
            )


def moth(s):
    ts = steps(40)
    s.wire(
        "Thorax",
        [Y * (0.31 - 0.76 * t) + 0.125 * Z for t in ts],
        [0.088 * swell(t) ** 0.54 * (0.98 + 0.16 * sin(30 * t) - 0.32 * t) for t in ts],
        GOLD,
        16,
    )
    for side in [-1, 1]:
        for hind in (False, True):

            def wing(t, a):
                r = swell(t) ** 0.72
                if hind:
                    mid = 0.464 * sin(2.09 * t) + 0.041
                    h = -0.735 * t + 0.167 * sin(4.27 * t)
                    spread = 0.24 * r * (1.0 - t**1.3)
                    return (
                        X * side * (mid + spread * cos(a))
                        + Y * (h + 0.067 * r * cos(a))
                        + Z * (0.136 * sin(6 * t) + r * 0.042 * sin(a))
                    )
                mid = 0.043 + 0.809 * t
                h = 0.075 + 0.49 * t * t + 0.158 * sin(3.38 * t)
                spread = 0.269 * r * (1 + 0.074 * sin(23 * t))
                return (
                    X * side * mid
                    + Y * (h + spread * cos(a))
                    + Z * (0.13 + 0.21 * t * t + r * (0.052 * sin(a) - 0.102 * cos(a)))
                )

            membrane(
                s, "Lunate train" if hind else "Forewing", wing, LAPIS if hind else ENAMEL, 50, 30
            )
            if s.draft:
                continue
            for i in range(12):
                u = pi * (i + 0.3) / 12
                path = [wing(t, u + 0.164 * sin(4 * t) * sin(u)) for t in ts]
                s.wire(
                    "Wing nervure",
                    path,
                    [0.009 * swell(t) ** 0.52 for t in ts],
                    OPAL if i % 3 else GOLD,
                    6,
                )
            spot = wing(0.46 if hind else 0.518, 1.85)
            for r, d, m in [(0.102, 0.018, NACRE), (0.066, 0.03, GOLD), (0.042, 0.021, OPAL)]:
                s.wire(
                    "Ocellus",
                    [spot + polar(a) * r + Z * (0.021 + r * 0.32 * sin(a)) for a in circle(36)],
                    d * 0.59,
                    m,
                    7,
                    True,
                )
        s.wire(
            "Antenna",
            [Y * (0.22 + 0.427 * t) + side * X * (0.318 * t**1.6) + Z * 0.16 for t in ts],
            [0.017 * (1 - t * t) for t in ts],
            GOLD,
        )


def watcher(s):
    for side in [-1, 1]:
        for k in range(1 if s.draft else 5):

            def lid(t):
                return (
                    X * (t * 2 - 1) * (0.58 + 0.052 * k)
                    + side * Y * ((0.239 + 0.071 * k) * sin(t * pi) ** 0.87 + 0.081 * (t - 0.5))
                    + Z * (0.196 * cos(0.89 * k) + 0.09 * sin(pi * t))
                )

            ts = steps(64)
            s.wire(
                "Eyelid",
                [lid(t) for t in ts],
                [(0.051 - 0.006 * k) * swell(t) ** 0.58 for t in ts],
                GOLD if not k else ENAMEL,
                10,
            )
            if k != 2:
                continue
            for j in range(19):
                a = (j + 0.5) / 19
                direction = polar(side * (pi * (1 - a) * 0.8 + 0.24))

                def lash(t, b):
                    w = swell(t) ** 0.7
                    return (
                        lid(a)
                        + direction * t * (0.226 + 0.18 * sin(a * pi))
                        + X * (0.071 * t * t)
                        + Y * side * 0.07 * sin(4 * t)
                        + w
                        * (
                            polar(side * pi * 0.5 + side * (pi * (1 - a) * 0.8 + 0.24))
                            * 0.057
                            * cos(b)
                            + Z * 0.029 * sin(b)
                        )
                        + Z * 0.17 * t
                    )

                membrane(s, "Lash", lash, NACRE if j % 3 else OPAL, 16, 8)
    s.ring("Iris bezel", 0.207, 0.18, 0.022, OPAL)


def crozier(s):
    def trunk(t):
        a = t * 9.76 - 1.21
        return (
            X * 0.045
            + Y * 0.104
            + polar(a) * (0.684 * exp(-0.258 * (a + 1.21)))
            + Z * (0.132 * sin(5 * t))
        )

    ts = steps(132)
    s.wire("Crozier", [trunk(t) for t in ts], [0.062 * (1.0 - t * 0.88) for t in ts], GOLD, 14)
    for k in range(36):
        v = k / 41
        d = polar(v * 9.76 - 1.21)
        for side in [-1, 1]:

            def scale(t, b):
                span = (0.259 if side == 1 else 0.183) * (1 - v) ** 0.94
                axis = polar(v * 9.76 - 1.21 + 1.57)
                w = swell(t) ** 0.79
                return trunk(v) + span * (
                    d * (side * (t + 0.117 * sin(5 * t)))
                    + axis * (0.47 * t + 0.325 * w * cos(b))
                    + Z * (0.34 * sin(4 * t) + 0.156 * w * sin(b))
                )

            membrane(s, "Furl", scale, ENAMEL if side > 0 else NACRE, 17, 10)
            if not s.draft:
                us = steps(17)
                s.wire(
                    "Frond rib",
                    [scale(t, 1.57) for t in us],
                    [0.009 * (1 - v) * swell(t) ** 0.55 for t in us],
                    OPAL,
                    6,
                )


def plankton(s):
    import bmesh

    cage = bmesh.new()
    bmesh.ops.create_icosphere(cage, subdivisions=2, radius=0.51)
    # The dual of a subdivided icosahedron makes an open, porous test.
    for e in cage.edges:
        a, b = [f.calc_center_median() for f in e.link_faces]
        s.wire("Sieve", [a, (a + b) * 0.524, b], 0.021, ENAMEL, 8, False, a + b)
    for i, v in enumerate(cage.verts):
        n = v.co.normalized()
        u = n.orthogonal().normalized()
        ts = steps(14)

        def spine(t):
            return n * (0.38 + t * (0.32 + 0.17 * sin(i * 3.8))) + u * (0.103 * t * t)

        s.wire(
            "Spicule",
            [spine(t) for t in ts],
            [0.014 + 0.047 * (1 - t) ** 4 + 0.013 * t**6 for t in ts],
            GOLD,
            9,
            False,
            n.cross(u),
        )
        if not s.draft:
            s.gem("Spore", spine(1), n, u, (0.045, 0.045, 0.067), OPAL, 10)
            s.wire(
                "Pore",
                [n * 0.475 + 0.105 * (u * cos(a) + n.cross(u) * sin(a)) for a in circle(20)],
                0.014,
                NACRE,
                6,
                True,
                n,
            )
    cage.free()


def corona(s, spiral):
    for k in range(19 if spiral else 13):
        a = k * (2.39996 if spiral else tau / 13)
        radius = 0.88 - 0.031 * k if spiral else 0.79 + 0.072 * sin(a * 5)

        def petal(t, b):
            twist = a + t * (1.77 if spiral else 0.68)
            width = swell(t) ** 0.66
            r = 0.156 + (radius - 0.156) * t
            w = width * (0.114 if spiral else 0.167)
            return (
                polar(twist) * r
                + polar(twist + pi / 2) * w * cos(b)
                + Z
                * (
                    0.25 * sin(t * 5)
                    + 0.18 * t
                    + 0.48 * w * sin(b)
                    + 0.061 * width * cos(2 * b)
                    - 0.012 * k * spiral
                )
            )

        membrane(s, "Mantle", petal, NACRE if k % 3 == 1 else LAPIS, 35, 18)
        if not s.draft:
            ts = steps(32)
            for j in range(3):
                s.wire(
                    "Filament",
                    [petal(t, 0.45 + j * 1.09) for t in ts],
                    [0.012 * swell(t) ** 0.44 for t in ts],
                    GOLD if j else OPAL,
                    6,
                )
    s.ring("Throat", 0.165, 0.064, 0.029, OPAL)


def light_stage():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 6
    scene.render.resolution_x = 1600
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Midnight")
    scene.world.color = (0.018, 0.014, 0.039)
    bpy.ops.object.camera_add(location=(0, -14, 0), rotation=(pi / 2, 0, 0))
    scene.camera = bpy.context.object
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = 9.1
    for pos, rgb in [
        ((-3, -4, 4), (1, 0.63, 0.43)),
        ((3, -3, -3), (0.33, 0.58, 1)),
        ((0, 2, 4), (0.74, 0.28, 1)),
    ]:
        bpy.ops.object.light_add(type="AREA", location=pos)
        lamp = bpy.context.object
        lamp.rotation_euler = (-lamp.location).to_track_quat("-Z", "Y").to_euler()
        lamp.data.energy = 550
        lamp.data.size = 5
        lamp.data.color = rgb


def sculpt(draft):
    s = Studio(draft)
    for index, (name, make) in enumerate(
        [
            ("Canopy", lambda s: mycelium(s, False)),
            ("Grove", lambda s: mycelium(s, True)),
            ("Luna", moth),
            ("Witness", watcher),
            ("Crozier", crozier),
            ("Radiolaria", plankton),
            ("Maw", lambda s: corona(s, False)),
            ("Vortex", lambda s: corona(s, True)),
        ]
    ):
        s.tag(index)
        node = s.families[s.codes]
        node.name = name
        node.location = ((index % 4 - 1.5) * 2.2, 0, (0.5 - index // 4) * 2.2)
        make(s)
    light_stage()
    return s


def bake(studio, verify):
    """One orthographic ray per subsample. Store signed slopes, lustre and coverage.
    Average against neutral slopes in transparent space to feather the refraction.
    Layer-major order, three resolution levels, as consumed by gpu.rs.
    """
    import numpy as np

    data = bytearray()
    lustre = (0.08, 0.88, 0.35, 1.0, 0.74, 0.46, 0.69, 0.57, 0.26)
    for node in studio.families.values():
        points, faces, tones = [], [], []
        for child in node.children:
            mesh = child.data
            start = len(points)
            points.extend(v.co.copy() for v in mesh.vertices)
            mesh.calc_loop_triangles()
            faces.extend(tuple(start + i for i in f.vertices) for f in mesh.loop_triangles)
            tones.extend([lustre[mesh.materials[0]["finish"]]] * len(mesh.loop_triangles))
        tree = BVHTree.FromPolygons(points, faces, all_triangles=True)
        pixels = np.full((512, 512, 4), (128, 128, 0, 0), dtype=np.float32)
        for row in range(512):
            y = 1 - (row + 0.5) / 256
            for col in range(512):
                x = (col + 0.5) / 256 - 1
                hit, normal, face, _ = tree.ray_cast((x, -3, y), (0, 1, 0))
                if hit is None:
                    continue
                pixels[row, col] = (
                    128 + 127 * normal.x,
                    128 + 127 * normal.z,
                    210 * tones[face] + 45 * (0.5 - 0.64 * hit.y),
                    255,
                )
        for n in [256, 128, 64]:
            pixels = pixels.reshape(n, 2, n, 2, 4).mean(axis=(1, 3))
            data.extend(np.rint(pixels).clip(0, 255).astype(np.uint8).tobytes())
        print(node.name, round(pixels[:, :, 3].mean() / 2.55, 1), "% coverage")
    path = ROOT / "engine" / "src" / "sculptures" / "dreamstate.rgba"
    if verify:
        if path.read_bytes() != data:
            raise ValueError("Dreamstate needs a fresh --export")
    else:
        path.write_bytes(data)


def main():
    parser = argparse.ArgumentParser()
    action = parser.add_mutually_exclusive_group(required=True)
    for flag in ["draft", "export", "verify"]:
        action.add_argument("--" + flag, action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    studio = sculpt(args.draft)
    if not args.verify:
        out = ROOT / ".tools" / "reverie"
        out.mkdir(parents=True, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(
            filepath=str(out / ("Dreamstate-draft.blend" if args.draft else "Dreamstate.blend"))
        )
    if not args.draft:
        bake(studio, args.verify)


if __name__ == "__main__":
    main()
