"""Blender construction helpers. Model space has +Y up and +Z toward the viewer."""

from math import cos, sin, tau

import bmesh
import bpy
from mathutils import Vector

X, Y, Z = (Vector(v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
# Runtime material keys are stable even if the Blender scene is reorganized.
FINISHES = [
    ("Obsidian", (0.024, 0.041, 0.086), 0.84, 0.25),
    ("Chased gold", (0.78, 0.39, 0.089), 0.88, 0.24),
    ("Midnight enamel", (0.014, 0.134, 0.146), 0.71, 0.21),
    ("Opal", (0.041, 0.56, 0.69), 0.39, 0.152),
    ("Ember", (0.86, 0.137, 0.046), 0.3, 0.184),
    ("Smoky quartz", (0.164, 0.071, 0.24), 0.76, 0.17),
    ("Palladium", (0.561, 0.599, 0.661), 0.94, 0.193),
    ("Nacre", (0.481, 0.041, 0.163), 0.52, 0.2),
    ("Lapis", (0.071, 0.057, 0.173), 0.67, 0.283),
]
INK, GOLD, ENAMEL, OPAL, EMBER, CRYSTAL, SILVER, NACRE, LAPIS = range(len(FINISHES))


def blender(p):
    return p[0], -p[2], p[1]


def smooth(knots, steps):
    """Cubic interpolation through profile or branch control sections."""
    p = list(map(Vector, knots))
    for i, b in enumerate(p[:-1]):
        a, c, d = p[max(i - 1, 0)], p[i + 1], p[min(i + 2, len(p) - 1)]
        for k in range(steps):
            t = k / steps
            yield b + 0.5 * t * (
                c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * b - a - 3 * c + d))
            )
    yield p[-1]


def polar(a):
    return X * cos(a) + Y * sin(a)


def block(s, title, c, axes, size, finish, bevel=0):
    """An oriented block with half-dimensions measured along its three axes."""
    u, v, w = [axis * extent for axis, extent in zip(axes, size)]
    rows = [[p - u - v, p + u - v, p + u + v, p - u + v] for p in (c - w, c + w)]
    s.loft(title, rows, finish, bevel=bevel)


class Studio:
    def __init__(self, draft):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version = 0
        self.draft = draft
        self.mats = {}
        self.families = {}
        self.tag(0, 0)

    def tag(self, motion, number=0, variant=0):
        self.codes = (motion, number, variant)
        if self.codes not in self.families:
            name = f"Orbit {motion:02d}.{number:02d}.{variant:02d}"
            node = bpy.data.objects.new(name, None)
            node.empty_display_size = 0.03
            bpy.context.collection.objects.link(node)
            self.families[self.codes] = node

    def material(self, key):
        if self.draft:
            key = SILVER
        if key not in self.mats:
            name, rgb, metallic, roughness = FINISHES[key]
            if self.draft:
                rgb, metallic, roughness = (0.351, 0.38, 0.46), 0.14, 0.423
            m = bpy.data.materials.new(name)
            m.diffuse_color = (*rgb, 1)
            m.use_nodes = True
            shader = m.node_tree.nodes["Principled BSDF"]
            shader.inputs["Base Color"].default_value = (*rgb, 1)
            shader.inputs["Metallic"].default_value = metallic
            shader.inputs["Roughness"].default_value = roughness
            if key in (OPAL, EMBER):
                shader.inputs["Emission Color"].default_value = (*rgb, 1)
                shader.inputs["Emission Strength"].default_value = 1.33
            m["finish"] = key
            self.mats[key] = m
        return self.mats[key]

    def solid(self, name, points, faces, finish, smooth=False, bevel=0.0):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([blender(p) for p in points], [], faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
        bm.free()
        for poly in mesh.polygons:
            poly.use_smooth = smooth
        mesh.materials.append(self.material(finish))
        obj = bpy.data.objects.new(name, mesh)
        obj["motion"], obj["part"], obj["variation"] = self.codes
        obj["bas_role"] = name
        bpy.context.collection.objects.link(obj)
        obj.parent = self.families[self.codes]
        if bevel and not self.draft:
            rim = obj.modifiers.new("Polished edges", "BEVEL")
            rim.width = bevel
            rim.segments = 2
            rim.limit_method = "ANGLE"
            rim.angle_limit = 0.41
            rim.harden_normals = True
        return obj

    def loft(self, name, rows, finish, smooth=False, closed=False, bevel=0.0):
        """Each end is a cap or a single pole, never a zero-radius ring."""
        points, faces, ids = [], [], []
        for row in rows:
            ids.append(list(range(len(points), len(points) + len(row))))
            points.extend(row)
        for a, b in zip(ids, ids[1:] + (ids[:1] if closed else [])):
            n = max(len(a), len(b))
            if n <= 2 or min(len(a), len(b)) not in (1, n):
                raise ValueError(f"{name}: incompatible sections")
            for i in range(n):
                j = (i + 1) % n
                if len(a) == 1:
                    faces.append([a[0], b[i], b[j]])
                elif len(b) == 1:
                    faces.append([a[i], b[0], a[j]])
                else:
                    faces.append([a[i], a[j], b[j], b[i]])
        if not closed:
            for ring in (ids[0], ids[-1]):
                if len(ring) > 1:
                    faces.append(ring)
        return self.solid(name, points, faces, finish, smooth, bevel)

    def wire(self, name, points, radius, finish, sides=8, closed=False, axis=Z):
        """Sweep a fine metal or luminous section around a planar or coiled rail."""
        rows = []
        for i, p in enumerate(points):
            a = points[i - 1] if i or closed else p
            b = points[(i + 1) % len(points)] if closed or i + 1 < len(points) else p
            tangent = (b - a).normalized()
            u = tangent.cross(axis).normalized()
            if u.length < 0.5:
                raise ValueError(f"{name}: choose a different sweep axis")
            v = tangent.cross(u)
            r = radius[i] if isinstance(radius, list) else radius
            rows.append(
                [
                    p + r * (u * cos(tau * j / sides) + v * sin(tau * j / sides))
                    for j in range(sides)
                ]
                if r
                else [p]
            )
        return self.loft(name, rows, finish, True, closed)

    def ring(self, name, radius, depth, thickness, finish, count=96, sides=8):
        path = [polar(tau * i / count) * radius + depth * Z for i in range(count)]
        return self.wire(name, path, thickness, finish, sides, True)

    def gem(self, name, center, axis, side, size, finish, sides=8):
        n = axis.normalized()
        u = side.normalized()
        v = n.cross(u)
        w, h, deep = size
        rows = []
        for z, r, phase in [
            (-1, 0, 0),
            (-0.39, 0.84, 0.18),
            (0.17, 1, 0),
            (0.49, 0.83, 0.18),
            (1, 0, 0),
        ]:
            p = center + z * h * n
            rows.append(
                [
                    p
                    + r
                    * (
                        w * u * cos(tau * j / sides + phase)
                        + deep * v * sin(tau * j / sides + phase)
                    )
                    for j in range(sides)
                ]
                if r
                else [p]
            )
        return self.loft(name, rows, finish)

    def lathe(self, name, profile, finish, steps=48, smooth=True, closed=False):
        """Revolve (radius, height) around the vertical axis."""
        rows = []
        for r, y in profile:
            rows.append(
                [Y * y + bearing(tau * i / steps) * r for i in range(steps)] if r else [Y * y]
            )
        return self.loft(name, rows, finish, smooth, closed)

    def belt(self, name, radius, y, thickness, finish, count=72, sides=7):
        path = [bearing(tau * i / count) * radius + y * Y for i in range(count)]
        return self.wire(name, path, thickness, finish, sides, True, Y)


def bearing(a):
    return X * sin(a) + Z * cos(a)
