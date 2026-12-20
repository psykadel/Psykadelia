# Sculptures

Use Blender Agent Studio to model objects and inspect edits from all sides. The Python files are the editable construction sources. Blender 5.2.1 LTS reproduces the bundled meshes. Playback needs only the files in `engine/src/sculptures/`.

From the repository root, replace `draco` with the sculpture name. Drop `--draft` for the finished scene. Both write an editable Blender file under `.tools/sculpture/`. Use `--export` to write the finished scene and replace its runtime mesh after reviewing it.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python script/sculpture/build.py -- draco --draft
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python script/sculpture/build.py -- draco --export
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python script/sculpture/build.py -- --verify
```

The last command compares every mesh byte for byte without writing anything. Add a name before `--verify` to check just one. Review the final appearance with music in the app. It lights and animates the pieces independently of the Blender inspection lighting.

`bake.py` evaluates geometry, converts it to Y-up and packs shared 16-byte vertices and 16-bit triangle indices. The four final bytes of a vertex select the material, motion group, part and variation used by `engine/src/sculpture.wgsl`. Keep these codes and the mesh reader in `engine/src/models.rs` in sync.

Flexible parts may use a Blender point attribute named `path_u` for the distance along the curve from 0 to 1. It replaces the variation byte on those vertices. In Octave each sucker shares the value of its parent cross-section, so it follows the same bend.
