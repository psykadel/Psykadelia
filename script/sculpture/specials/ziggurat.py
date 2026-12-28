"""Hanging Ziggurat. Y-up, in units of a glazed brick.

Every cell is an independent musical instrument. Keep the section, course
and key alongside the center so the whole thing can come apart in flight.
Run in Blender for modeling, or with plain Python for --verify.
"""
from pathlib import Path
from struct import pack
import sys

ROOT = Path(__file__).resolve().parents[3]
MODEL = ROOT / "engine/src/sculptures/ziggurat.cells"
LAPIS, ENAMEL, GOLD, FIRE, TURQUOISE, SHADE = range(6)
TERRACE, STAIR, GATE, KEEL, FINIAL = range(5)


def city():
    # File order is deterministic and supplies the grain of each brick.
    cells = {}

    def block(x, y, z, part, dye, band, course, width=100):
        cells[x, y, z] = pack("<4b4B", x, y, z, part, dye, round(band), course, width)

    # Four terraces around a central shaft. Leave the inside hollow.
    # The broad processional stairs and the corner parapets stand proud.
    for level, r in enumerate((19, 15, 11, 7)):
        base = level * 3 - 4
        for x in range(-r, r + 1):
            for z in range(-r, r + 1):
                d, u = sorted((abs(x), abs(z)), reverse=True)
                if d <= r - 4:
                    continue
                note = 21 + 16 * level + 15 * u / r
                if d == r:
                    for j in range(3):
                        dye = (SHADE, LAPIS, ENAMEL)[j]
                        if u >= r - 1 or (u - 3) % 4 == 0:
                            dye = TURQUOISE if j == 1 else GOLD
                        if j == 1 and (r - u) % 4 == 2:
                            dye = FIRE
                        block(x, base + j, z, TERRACE, dye, note, j)
                else:
                    dye = GOLD if d == r - 1 else LAPIS
                    block(x, base + 2, z, TERRACE, dye, note, 3 + r - d)
                if u >= r - 1:
                    for j in range(1, 4 if u == r else 2):
                        block(x, base + 2 + j, z, FINIAL,
                              FIRE if j == 3 else GOLD, 83 + level * 11, j, 109 - 15 * j)
    # Two rails of fire in each direction. The step pitch increases
    # continuously from the lowest course to the door of the shrine.
    for d in range(4, 23):
        top = 8 - (d - 4) * 3 // 4
        for u in range(-2, 3):
            for side in (-1, 1):
                for x, z in [(side * d, u), (u, side * d)]:
                    for j in range(3):
                        dye = LAPIS if j else (GOLD if u else ENAMEL)
                        rail = abs(u) == 2
                        if rail:
                            dye = (FIRE, GOLD, SHADE)[j]
                        block(x, top - j + rail, z, STAIR, dye, 88 - 3 * d, j)

    # Open pavilion. A gap above the lintel separates a floating capstone.
    for x in range(-4, 5):
        for z in range(-4, 5):
            d, u = sorted((abs(x), abs(z)), reverse=True)
            for y in range(7, 16):
                if y < 9:
                    dye = LAPIS if d != 4 else GOLD
                elif y == 14:
                    dye = GOLD if d >= 3 else FIRE
                elif y == 15 and d <= 3:
                    dye = TURQUOISE if d == 3 else LAPIS
                elif d == 3 and u >= 2 and y < 14:
                    dye = GOLD if y in (9, 13) or u == 3 else ENAMEL
                elif d == 0 and y < 14:
                    dye = FIRE
                else:
                    continue
                block(x, y, z, GATE, dye, 89 + (y - 7) * 4 + u, y - 7)
    # An inverted city of uneven towers. Corners are shorter so the
    # suspended base has a deep keel when seen from either diagonal.
    for x in range(-18, 19, 2):
        for z in range(-18, 19, 2):
            r = max(abs(x), abs(z))
            n = ((x + 31) * 941 + (z + 37) * 71 + x * z * 373) % 137
            length = round((1 - r / 23) * (2.5 + 6.5 * n / 137))
            for j in range(length):
                dye = FIRE if j == length - 1 and n % 5 == 0 else SHADE
                if n % 4 == 2 and j != length - 1:
                    dye = LAPIS
                block(x, -5 - 2 * j, z, KEEL, dye, 2 + 27 * r / 18, j, 193)
    return cells


def exposure(cells, center):
    # Count the two walls and the diagonal outside each corner. Two
    # adjoining walls close the entire corner even with no diagonal.
    # Pack four 2-bit values into a byte for each of the six faces.
    faces = []
    for axis in range(3):
        for sign in (-1, 1):
            shade = 0
            p = list(center)
            step = 2 if cells[center][3] == KEEL else 1
            p[axis] += step * sign
            for i in range(4):
                a, b = p.copy(), p.copy()
                a[(axis + 1) % 3] += step if i & 1 else -step
                b[(axis + 2) % 3] += step if i & 2 else -step
                c = tuple(x + y - z for x, y, z in zip(a, b, p))
                sides = (tuple(a) in cells) + (tuple(b) in cells)
                covered = 3 if sides == 2 or tuple(p) in cells else sides + (c in cells)
                shade |= covered << (2 * i)
            faces.append(shade)
    return bytes(faces + [0, 0])


def model(cells):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    colors = [(0.013, 0.093, 0.34), (0.007, 0.33, 0.66), (1., 0.47, 0.05),
              (1., 0.73, 0.29), (0.018, 0.8, 0.75), (0.033, 0.012, 0.108)]
    materials = []
    for i, color in enumerate(colors):
        m = bpy.data.materials.new(("Lapis", "Enamel", "Gold", "Fire", "Jade", "Shade")[i])
        m.use_nodes = True
        surface = m.node_tree.nodes["Principled BSDF"].inputs
        m.diffuse_color = surface["Base Color"].default_value = (*color, 1)
        surface["Metallic"].default_value = 0.67 if i == GOLD else 0.18
        surface["Roughness"].default_value = 0.24
        if i == FIRE:
            surface["Emission Color"].default_value = (*color, 1)
            surface["Emission Strength"].default_value = 3
        materials.append(m)
    for part, name in enumerate(("Terraces", "Staircases", "Sanctum", "Foundations", "Finials")):
        vertices, faces, dyes = [], [], []
        for (x, y, z), cell in cells.items():
            if cell[3] != part:
                continue
            radius = cell[7] * 0.00485
            start = len(vertices)
            for b in range(8):
                vertices.append((x + (1 if b & 1 else -1) * radius,
                                 -z + (1 if b & 2 else -1) * radius,
                                 y + (1 if b & 4 else -1) * radius))
            for quad in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4),
                         (1, 3, 7, 5), (3, 2, 6, 7), (2, 0, 4, 6)):
                faces.append(tuple(start + j for j in quad))
                dyes.append(cell[4])
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(vertices, [], faces)
        for mat in materials:
            mesh.materials.append(mat)
        mesh.polygons.foreach_set("material_index", dyes)
        obj = bpy.data.objects.new(name, mesh)
        scene.collection.objects.link(obj)
    folder = ROOT / ".tools/sculpture"
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / "ziggurat.blend"), compress=True)


if __name__ == "__main__":
    cells = city()
    data = b"".join(cell + exposure(cells, pos) for pos, cell in cells.items())
    print(f"Ziggurat has {len(cells)} bricks")
    if "--verify" in sys.argv:
        assert MODEL.read_bytes() == data
    else:
        model(cells)
        if "--export" in sys.argv:
            MODEL.write_bytes(data)
