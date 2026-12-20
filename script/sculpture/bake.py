"""Bake evaluated Blender geometry. See engine/src/models.rs for the reader."""

import math
import struct
from pathlib import Path

import bpy


def quantize(v, maximum):
    if not math.isfinite(v) or abs(v) > 1.00001:
        raise ValueError(f"Out of range coordinate {v}")
    return round(v * maximum)


def vertex(p, n, codes):
    # Convert from Blender to the runtime's right-handed, Y-up basis.
    xyz = [quantize(c / 2, 32767) for c in (p.x, p.z, -p.y)]
    normal = [quantize(c, 127) for c in (n.x, n.z, -n.y)]
    return struct.pack("<4h4b4B", *xyz, 0, *normal, 0, *codes)


def bake(path: Path, *, verify: bool):
    graph = bpy.context.evaluated_depsgraph_get()
    unique, faces = {}, bytearray()
    objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for source in sorted(objects, key=lambda o: o.name):
        obj = source.evaluated_get(graph)
        mesh = obj.to_mesh()
        try:
            mesh.calc_loop_triangles()
            matrix = obj.matrix_world
            normals = matrix.to_3x3().inverted().transposed()
            if matrix.to_3x3().determinant() <= 0 or len(mesh.materials) != 1:
                raise ValueError(f"{source.name} needs positive scale and a single finish")
            codes = (
                mesh.materials[0]["finish"],
                source["motion"],
                source["part"],
                source["variation"],
            )
            # A flexible part can carry its distance along the curve in
            # the variation byte. Rigid parts keep the per-object value.
            path_u = mesh.attributes.get("path_u")
            if path_u and (path_u.domain != "POINT" or path_u.data_type != "FLOAT"):
                raise ValueError(f"Invalid path attribute on {source.name}")
            indices = []
            for j, corner in enumerate(mesh.loops):
                p = matrix @ mesh.vertices[corner.vertex_index].co
                n = (normals @ mesh.corner_normals[j].vector).normalized()
                if n.length < 0.99:
                    raise ValueError(f"Invalid normal on {source.name}")
                keys = codes
                if path_u:
                    u = path_u.data[corner.vertex_index].value
                    if not 0 <= u <= 1:
                        raise ValueError(f"Invalid path distance on {source.name}")
                    keys = (*codes[:3], quantize(u, 255))
                data = vertex(p, n, keys)
                indices.append(unique.setdefault(data, len(unique)))
            for tri in mesh.loop_triangles:
                corners = [indices[i] for i in tri.loops]
                if tri.area == 0 or len(set(corners)) < 3:
                    raise ValueError(f"Degenerate triangle on {source.name}")
                faces.extend(struct.pack("<HHH", *corners))
        finally:
            obj.to_mesh_clear()
    if not faces or len(unique) > 65536:
        raise ValueError(f"Bad vertex count {len(unique)}")
    payload = struct.pack("<4sI", b"PSY1", len(unique)) + b"".join(unique) + faces
    if verify:
        if path.read_bytes() != payload:
            raise ValueError(f"{path.name} differs from its Blender source")
    else:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(payload)
    print(
        f"{path.name}: {len(objects)} pieces, {len(unique)} vertices, {len(faces) // 6} triangles, {len(payload)} bytes"
    )
