"""Rebuild an editable Blender sculpture and optionally bake its indexed mesh."""

import argparse
import importlib
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))

NAMES = [
    "reliquary",
    "censer",
    "barque",
    "arcade",
    "beacon",
    "rill",
    "palmette",
    "viper",
    "choir",
    "lantern",
    "draco",
    "nautilus",
    "sandglass",
    "scorpio",
    "strix",
    "majestic",
    "khepri",
    "octave",
    "hart",
    "offering",
    "starling",
    "hypnos",
    "zephyr",
    "villarceau",
    "minogame",
    "foxfire",
    "pagoda",
    "odonata",
    "radiolaria",
    "tessera",
    "nocturne",
    "chiroptera",
    "walker",
    "dionaea",
    "redwood",
    "systole",
    "organ",
    "whirl",
    "habitat",
    "vinyl",
    "hippocampus",
    "ascent",
    "memento",
    "actinia",
    "aerostat",
    "ophanim",
    "naja",
    "ignition",
    "kaleidocycle",
    "tyrant",
    "thermal",
    "turbofan",
    "sepia",
    "velodrome",
    "anabasis",
    "overdrive",
    "cradle",
    "splice",
    "kiln",
    "feedback",
    "simulcast",
    "ricochet",
    "pursuit",
    "silicon",
    "pavo",
    "funambule",
    "enfilade",
    "collider",
    "whorl",
    "sounding",
    "tether",
    "khipu",
    "augury",
    "coronet",
    "lupine",
    "equilibrium",
    "radiograph",
    "vitreous",
    "mortise",
    "spindrift",
    "serpentine",
    "maat",
    "brewster",
    "repartee",
    "oculus",
    "chladni",
    "plecotus",
    "dodecaplex",
    "knossos",
    "meridian",
    "longwu",
    "schlieren",
    "caracole",
    "tangram",
    "arcology",
    "confocal",
    "glissade",
    "matryoshka",
    "leonis",
    "arachne",
    "miura",
    "faro",
    "anura",
    "dubplate",
]


def light(name, pos, rgb, energy, size):
    data = bpy.data.lights.new(name, "AREA")
    data.energy, data.color, data.shape, data.size = energy, rgb, "DISK", size
    node = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(node)
    node.location = pos
    node.rotation_euler = (-Vector(pos)).to_track_quat("-Z", "Y").to_euler()


def setup():
    scene = bpy.context.scene
    light("Silk", (-1.85, -2.75, 2.53), (0.87, 0.93, 1.0), 192, 1.31)
    light("Ember", (1.86, -0.56, -0.85), (1.0, 0.53, 0.22), 127, 1.13)
    light("Aurora", (0.0, 1.73, 1.85), (0.23, 0.72, 1.0), 309, 1.63)
    data = bpy.data.cameras.new("Elevation")
    node = bpy.data.objects.new("Elevation", data)
    scene.collection.objects.link(node)
    node.location = (1.15, -4.35, 0.55)
    node.rotation_euler = (-node.location).to_track_quat("-Z", "Y").to_euler()
    data.lens = 66
    scene.camera = node
    scene.world = bpy.data.worlds.new("Ultramarine")
    scene.world.color = (0.014, 0.018, 0.047)
    scene.render.resolution_x = scene.render.resolution_y = 1024
    scene.render.resolution_percentage = 100
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 20
    scene.cycles.use_denoising = True
    scene.render.film_transparent = False


def build(name, args):
    from bake import bake
    from studio import Studio

    studio = Studio(args.draft)
    importlib.import_module(name).create(studio)
    if not args.verify:
        setup()
    bpy.context.view_layer.update()
    if not args.verify:
        out = ROOT / ".tools" / "sculpture"
        out.mkdir(exist_ok=True, parents=True)
        file = name + ("-draft" if args.draft else "") + ".blend"
        bpy.ops.wm.save_as_mainfile(filepath=str(out / file), compress=True)
    if args.export or args.verify:
        folder = ROOT / "engine" / "src" / "sculptures"
        bake(folder / (name + ".mesh"), verify=args.verify)
        if name == "pursuit":
            importlib.import_module(name).motion(folder / "pursuit.stride", args.verify)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("name", nargs="?", choices=NAMES)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--draft", action="store_true", help="Build an editable blockout")
    modes.add_argument("--export", action="store_true", help="Replace the bundled mesh")
    modes.add_argument(
        "--verify",
        action="store_true",
        help="Check one or all bundled meshes without writing files",
    )
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    if not args.name and not args.verify:
        parser.error("Specify a sculpture to build")
    for name in [args.name] if args.name else NAMES:
        build(name, args)


main()
