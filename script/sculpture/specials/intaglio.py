"""Intaglio. A reversible relief on sliding pins. Model +Y is up.
Inspect the full pin bed in Blender. Plain Python can verify the bake.
"""

from math import cos, exp, sqrt
from pathlib import Path
from struct import pack
import sys


ROOT = Path(__file__).resolve().parents[3]
MODEL = ROOT / "engine/src/sculptures/intaglio.pins"
PITCH = 1 / 52
COLUMNS = 59


def smooth(a, b, x):
    t = max(0., min(1., (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def dome(x, y):
    return exp(-x * x - y * y)


def mask(x, y):
    """A long brow and nose in relief, with almond-shaped inlays."""
    x = abs(x)
    jaw = smooth(-.7, .15, y)
    radius = max(.15, .398 + .213 * jaw)
    u = (x / radius) ** 2 + ((y - .026) / .852) ** 2
    skin = 1 - smooth(.907, 1.035, u)
    if not skin:
        return 0., 0., 0., 0.

    plane = .391 * sqrt(max(.011, 1.061 - u)) + .057
    # Forehead and the two ridges of the zygoma.
    plane += .031 * dome(x / .43, (y - .36) / .243)
    plane += .073 * dome((x - .356) / .169, (y + .077) / .175)
    plane += .049 * dome((x - .221) / .236, (y + .213) / .343)
    plane += .061 * dome(x / .224, (y + .623) / .157)

    # Gently swept brows and a recessed orbit. Separate the engraving
    # from the volume so that a concealed eye can open while singing.
    u = (x - .247) / .169
    v = y - .119 - .029 * u
    arch = v - .184 + .065 * u * u
    plane += .069 * dome(u / 1.39, arch / .053)
    plane -= .118 * dome(u / 1.171, v / .117)
    plane += .069 * dome(u * 1.179, v / .062)
    eye = 1 - smooth(.797, 1.174, u * u + abs(v) / .069)
    plane -= .029 * eye

    # The thin bridge widens into a blunt triangular tip.
    width = .046 + .044 * smooth(.27, -.219, y)
    ridge = max(0., 1 - .541 * x / width) ** 2
    ramp = smooth(.431, -.117, y) * smooth(-.261, -.153, y)
    plane += (.15 * ridge + .101 * dome(x / width, (y + .093) / .25)) * ramp
    plane += .071 * dome((x - .074) / .049, (y + .182) / .037)
    plane -= .031 * dome((x - .069) / .024, (y + .207) / .019)
    plane -= .017 * dome(x / .021, (y + .281) / .039)

    # Paired lip ridges, a short dark seam and a crescent under the lip.
    edge = .011 * cos(x * 13) - .013 * cos(x * 35)
    lip = y + .396 - edge
    plane += .051 * dome(x / .147, (lip - .029) / .032)
    plane += .081 * dome(x / .123, (lip + .031) / .043)
    plane -= .041 * dome(x / .178, lip / .014)
    plane -= .02 * dome(x / .109, (lip + .097) / .033)
    return plane * skin, skin, eye, dome(x / .141, lip / .046)


def spacing(i):
    # Fine pins in the face, wider ones at the left and right margins.
    dx = COLUMNS * PITCH - .61
    r = max(0., (abs(i) * PITCH - .61) / dx)
    return i * PITCH + (.44 if i > 0 else -.44) * r * r, 1 + .88 * r / dx


def row(j):
    for i in range(-COLUMNS, COLUMNS + 1):
        x, y = spacing(i)[0], j * PITCH
        depth, skin, eye, lip = mask(x, y)
        dx = mask(x - PITCH, y)[0] - mask(x + PITCH, y)[0]
        dy = mask(x, y - PITCH)[0] - mask(x, y + PITCH)[0]
        length = sqrt(dx * dx + dy * dy + (2 * PITCH) ** 2)
        yield i, j, dx / length, dy / length, depth, skin, eye, lip


def bake():
    return b"".join(
        pack("<4b4B", i, j, round(nx * 127), round(ny * 127),
             round(z * 317), round(255 * skin), round(255 * eye), round(255 * lip))
        for k in range(-55, 56) for i, j, nx, ny, z, skin, eye, lip in row(k)
    )


def model():
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    options = [
        ("Night", (.015, .041, .137), .73),
        ("Ivory", (.93, .69, .37), .33),
        ("Brass", (.87, .41, .19), .64),
        ("Obsidian", (.023, .01, .019), .36),
    ]
    materials = []
    for name, color, metal in options:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"].inputs
        m.diffuse_color = surface["Base Color"].default_value = (*color, 1)
        surface["Metallic"].default_value = metal
        surface["Roughness"].default_value = .259
        materials.append(m)

    # Keep the board in rows so individual cross-sections can be moved.
    for j in range(-55, 56):
        points, faces, finish = [], [], []
        for ix, iy, _, _, z, skin, eye, lip in row(j):
            x, width = spacing(ix)
            y = iy * PITCH
            side = PITCH * .47
            base = len(points)
            for height in (-.74, z):
                for a, b in [(-1, -1), (1, -1), (1, 1), (-1, 1)]:
                    points.append((x + side * a * width, -height, y + side * b))
            for a in range(4):
                b = (a + 1) % 4
                faces.append((base + a, base + b, base + b + 4, base + a + 4))
                finish.append(2 if skin > .5 else 0)
            faces.append(tuple(base + a for a in (0, 3, 2, 1)))
            finish.append(0)
            faces.append(tuple(base + a for a in (4, 5, 6, 7)))
            finish.append(3 if eye + lip > .45 else int(skin > .5))
        mesh = bpy.data.meshes.new(f"Pins {j:03d}")
        mesh.from_pydata(points, [], faces)
        for material in materials:
            mesh.materials.append(material)
        for face, index in zip(mesh.polygons, finish):
            face.material_index = index
        ob = bpy.data.objects.new(mesh.name, mesh)
        bpy.context.scene.collection.objects.link(ob)
    folder = ROOT / ".tools/sculpture"
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / "intaglio.blend"), compress=True)


if __name__ == "__main__":
    if "--verify" in sys.argv:
        assert MODEL.read_bytes() == bake()
    else:
        model()
        if "--export" in sys.argv:
            MODEL.write_bytes(bake())
