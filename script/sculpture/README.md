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

## Specials

The standard builder handles the indexed sculptures for Specials, including the separate motion data for Pursuit. Three pieces use custom formats. Run each script in Blender to inspect the editable model in `.tools/sculpture/`. Append `-- --export` to refresh its runtime data.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python script/sculpture/specials/ziggurat.py
python3 script/sculpture/specials/ziggurat.py --verify
python3 script/sculpture/specials/intaglio.py --verify
python3 script/sculpture/specials/regolith.py --verify
```

- **Ziggurat** stores a center, section, glaze, band, course and width in each 16-byte record of `ziggurat.cells`. Six face masks carry two bits of occlusion per corner. The last two bytes are padding.
- **Intaglio** stores the coordinates, surface normal, relief and three masks for each sliding pin in `intaglio.pins`. The pins are finer in the center of the face.
- **Regolith** bakes the moon’s surface normals and reflectance into a 384 × 192 equirectangular map in `regolith.rgba`.

### Meridian

The normal Blender builder makes the puzzle and bakes its twelve turns. The plates use a separate signed distance map of the shore. Made with [Natural Earth](https://www.naturalearthdata.com/about/terms-of-use/) public domain data. The map ships in `engine/src/sculptures/coast.r8`, so playback and builds work offline.

To check the map, save the [1:110m land polygons](https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson) under `.tools/`. Run `python3 script/sculpture/specials/coast.py .tools/ne_110m_land.geojson` from the project root. The script checks the source digest before baking. Pass `--export` to replace the map.
