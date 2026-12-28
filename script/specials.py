"""Build the Specials spread from two unaltered views of each performance.

From the project root, using an empty capture folder and FFmpeg with drawtext
    SPECIAL_DIR="$PWD/.tools/specials" PAIRS=1 ./script/test.sh --transitions
    python3 script/specials.py .tools/specials
"""
import argparse
import subprocess
from pathlib import Path


def listening_guide():
    # Keep one caption per Special, shared by the gallery and README.
    cues = {}
    guide = Path(__file__).resolve().parents[1] / "docs/specials.md"
    for line in guide.read_text(encoding="utf-8").splitlines():
        if not line.startswith("| ") or line.startswith(("| Special |", "| ---")):
            continue
        name, _, cue = line[2:-2].split(" | ")
        if name in cues or not name.isalpha() or not cue.replace(" ", "").isalnum():
            raise ValueError(f"Check the name and caption for {name}")
        cues[name] = cue
    if not cues:
        raise ValueError(f"No listening cues in {guide}")
    return cues


def label(text, x, y, size, color, bold=False):
    font = r"Sans\:style=Bold" if bold else "Sans"
    return (f"drawtext=font='{font}':text='{text}':x={x}:y={y}:"
            f"fontsize={size}:fontcolor=0x{color}")


def spread(folder, output):
    cues = listening_guide()
    names = sorted(cues)
    for shot in (1, 2):
        found = {p.stem.rsplit("-", 1)[0] for p in folder.glob(f"*-{shot}.bgra")}
        if found != cues.keys():
            raise SystemExit(f"Check captions and captures for {sorted(found ^ cues.keys())}")
    cells = [None] + names
    if len(cells) % 2:
        cells.append(None)
    filters = [
        "scale=400:250:flags=lanczos,format=rgb24",
        "tile=2x1:padding=4:color=0x090815",
        "pad=804:307:0:57:color=0x090815",
        f"tile=2x{len(cells) // 2}:padding=36:margin=42:color=0x090815",
        label("P S Y K A D E L I A", 42, 108, 21, "72eddc", True),
        label(f"{len(names)} Specials", 39, 152, 60, "f4f0ff", True),
        label("Every pair follows the same passage of Heliotrope.", 42, 247, 25, "bab6d9"),
        label("Look for the change from 6.5 to 19 seconds.", 42, 287, 25, "bab6d9"),
    ]
    for i, name in enumerate(names, 1):
        x = 42 + (i % 2) * 840
        y = 42 + (i // 2) * 343
        filters.append(label(name, x, y + 13, 26, "72eddc", True))
        filters.append(label(cues[name], x + 177, y + 15, 23, "f4f0ff"))

    command = [
        "ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "rawvideo",
        "-pixel_format", "bgra", "-video_size", "864x540", "-i", "pipe:0",
        "-filter_threads", "1", "-vf", ",".join(filters), "-frames:v", "1",
        "-q:v", "2", "-pix_fmt", "yuvj444p", "-threads", "1", str(output),
    ]
    blank = bytes.fromhex("150809ff") * (864 * 540)
    output.parent.mkdir(parents=True, exist_ok=True)
    with subprocess.Popen(command, stdin=subprocess.PIPE) as ffmpeg:
        with ffmpeg.stdin as stream:
            for name in cells:
                for shot in (1, 2):
                    frame = (folder / f"{name}-{shot}.bgra").read_bytes() if name else blank
                    if len(frame) != len(blank):
                        raise ValueError(f"Invalid 864 x 540 frame for {name} at shot {shot}")
                    stream.write(frame)
        if ffmpeg.wait():
            raise SystemExit("Could not assemble the Specials spread")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--output", type=Path, default=Path("Verification/Loom/specials.jpg"))
    args = parser.parse_args()
    spread(args.folder, args.output)
