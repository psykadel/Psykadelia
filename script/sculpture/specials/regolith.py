"""Regolith. Sculpt a miniature moon and bake its relief into one
equirectangular texture. Model +Y is up, zero longitude faces +Z.
The same height field shapes the Blender study and the pixel shader.
"""

from math import cos, exp, pi, sin, sqrt, tau
from pathlib import Path
from random import Random
import sys


ROOT = Path(__file__).resolve().parents[3]
MODEL = ROOT / "engine/src/sculptures/regolith.rgba"
WIDTH, HEIGHT = 384, 192


def smooth(a, b, value):
    t = min(1., max(0., (value - a) / (b - a)))
    return t * t * (3 - 2 * t)


def basins():
    # Two overlapping lava plains, a steep young impact in the southern
    # highlands, and a broken chain of smaller equatorial craters.
    fixed = [
        (-.37, .33, .311), (-.19, .47, .206), (.47, -.49, .173),
        (.41, .11, .13), (.61, .021, .087), (.77, -.061, .053),
        (.91, -.16, .027), (-.19, -.61, .061),
        (2.17, .61, .199), (-1.73, -.37, .249),
        (-2.09, .19, .119), (2.91, -.711, .183),
    ]
    for lon, lat, radius in fixed:
        yield sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat), radius
    rng = Random(1937)
    for _ in range(351):
        y = 2 * rng.random() - 1
        angle = tau * rng.random()
        span = sqrt(1 - y*y)
        yield span * cos(angle), y, span * sin(angle), .019 + .091 * rng.random()**4


def soil(x, y, z, marks):
    wave = sin(3.13*x - 7.17*y) * cos(5.93*z + 1.97*y)
    rock = sin(45*z + 29*x) * sin(17*y - 7*x) * cos(71*y + 33*x)
    layer = sin(7*x + 17*y) * sin(19*z - 11*y)
    sea = smooth(-.73, -.03, wave + .31*layer + .113*rock)
    height = .013*wave + .0027*layer + .0017*rock
    light = .31 + .311*sea + .107*layer + .071*rock
    for a, b, c, size in marks:
        distance = 2 - 2*(x*a + y*b + z*c)
        if distance > 3*size*size:
            continue
        t = sqrt(max(0., distance)) / size
        # Bowl, raised rim, ejecta skirt and a small central uplift.
        floor = 1 - smooth(.47, 1., t)
        wall = exp(-((t-1.) / .153)**2)
        peak = exp(-(t/.177)**2) * smooth(.083, .159, size)
        ejecta = 1 - smooth(1., 1.71, t)
        height += size * (.073*wall + .019*ejecta + .081*peak - .129*floor)
        light += .211*wall + .113*ejecta - .281*floor + .137*peak
    return 1 + height, min(1., max(.113, light))


def terrain():
    impacts = list(basins())
    points = []
    for row in range(HEIGHT):
        angle = ((row+.5) / HEIGHT - .5) * pi
        y, span = sin(angle), cos(angle)
        near = [p for p in impacts if abs(p[1]-y) < 1.74*p[3]]
        for j in range(WIDTH):
            lon = ((j+.5) / WIDTH - .5)*tau
            x, z = span*sin(lon), span*cos(lon)
            h, value = soil(x, y, z, near)
            points.append((x, y, z, h, value))
    return points


def bake(points):
    data = bytearray()
    for i, (x, y, z, h, value) in enumerate(points):
        j = i % WIDTH
        span = sqrt(1 - y*y)
        left, right = i - j + (j - 1) % WIDTH, i - j + (j + 1) % WIDTH
        a = (points[right][3] - points[left][3]) * WIDTH / (2*tau*h*span)
        low = i - WIDTH if i >= WIDTH else i
        high = i + WIDTH if i+WIDTH < len(points) else i
        b = (points[high][3] - points[low][3]) * HEIGHT / (2*pi*h)
        # Subtract the two derivatives along east and north.
        u = x - a*z/span + b*y*x/span
        v = y - b*span
        w = z + a*x/span + b*y*z/span
        length = sqrt(u*u + v*v + w*w)
        data.extend(round(127.5*(1+q/length)) for q in (u,v,w))
        data.append(round(value * 255))
    return bytes(data)


def model(points):
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new("Regolith")
    coords = [(h*x, -h*z, h*y) for x, y, z, h, _ in points]
    faces = []
    for i in range(len(coords)-WIDTH):
        j = i+1 if (i+1)%WIDTH else i+1-WIDTH
        faces.append((i, j, j+WIDTH, i+WIDTH))
    faces.append(tuple(reversed(range(WIDTH))))
    faces.append(tuple(range(len(points)-WIDTH, len(points))))
    mesh.from_pydata(coords, [], faces)
    mesh.update()
    surface = bpy.data.objects.new("Moon", mesh)
    bpy.context.scene.collection.objects.link(surface)
    for j in range(12):
        m = bpy.data.materials.new(f"Basalt {j}")
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        v = (j+1)/12
        bsdf.inputs["Base Color"].default_value = (v, v**1.5, .93*v, 1.)
        bsdf.inputs["Roughness"].default_value = .97
        mesh.materials.append(m)
    for face in mesh.polygons:
        face.material_index = min(11, int(points[face.vertices[0]][4]*12))
    folder = ROOT / ".tools/sculpture"
    folder.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / "regolith.blend"), compress=True)


if __name__ == "__main__":
    points = terrain()
    if "--verify" in sys.argv:
        assert MODEL.read_bytes() == bake(points)
    else:
        model(points)
        if "--export" in sys.argv:
            MODEL.write_bytes(bake(points))
