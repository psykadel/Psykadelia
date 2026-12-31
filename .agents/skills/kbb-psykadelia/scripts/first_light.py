#!/usr/bin/env python3
"""Build a private First Light player from verified Psykadelia movie exports."""
import argparse
import json
import re
import shutil
import subprocess
import tempfile
import uuid
import zipfile
from pathlib import Path

ASSETS = Path(__file__).resolve().parents[1] / "assets/first-light"
ROOT = Path(__file__).resolve().parents[4]
TRIALS = {"direction", "vowel", "vibrato", "bass-slide", "cymbal-pitch", "kick", "pan", "polarity"}


def guide():
    result = {}
    for line in (ROOT / "docs/specials.md").read_text(encoding="utf-8").splitlines():
        if line.startswith("| ") and not line.startswith(("| Special |", "| ---")):
            name, subject, cue = line[2:-2].split(" | ")
            result[name] = {"name": name, "subject": subject, "cue": cue}
    return result


def probe(path):
    data = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-show_streams", "-show_chapters", "-of", "json", path
    ]))
    video = next(s for s in data["streams"] if s["codec_type"] == "video")
    if video["avg_frame_rate"] != "60/1" or not any(
        s.get("channels") == 2 for s in data["streams"] if s["codec_type"] == "audio"
    ):
        raise ValueError(f"Expected 60 fps and a stereo score in {path}")
    return float(video["duration"]), data["chapters"]


def stamp(seconds):
    whole, ms = divmod(round(seconds * 1000), 1000)
    minutes, sec = divmod(whole, 60)
    return f"{minutes // 60:02}:{minutes % 60:02}:{sec:02}.{ms:03}"


def still(movie, at, target, stereo=False):
    # A single-eye poster keeps the subject intact on small chapter cards.
    crop = "crop=iw/2:ih:0:0," if stereo else ""
    subprocess.run([
        "ffmpeg", "-nostdin", "-v", "error", "-ss", str(at), "-i", movie,
        "-frames:v", "1", "-vf", crop + "scale=960:600:force_original_aspect_ratio=increase:flags=lanczos,crop=960:600",
        "-q:v", "2", target
    ], check=True)
    if not target.stat().st_size:
        raise ValueError(f"Missing frame at {at} in {movie}")


def comparisons(items, source, target, samples):
    for item in items:
        if item.keys() != {"key", "test", "age"}:
            raise ValueError("Each comparison needs a key, test and age")
        key, test = item["key"], item["test"]
        if not re.fullmatch(r"[A-Za-z0-9_-]+", key) or test not in TRIALS:
            raise ValueError(f"Unknown comparison {key} / {test}")
        for letter in "ab":
            shutil.copyfile(source / f"{key}-{letter}.webp", target / f"{key}-{letter}.webp")
            if samples:
                sound = f"listen-{test}-{letter}.wav"
                if not (target / sound).exists():
                    shutil.copyfile(source / sound, target / sound)


def build(config, base, out):
    for filename in ("index.html", "404.html", "mark.svg", "show.js", "theatre.css"):
        shutil.copyfile(ASSETS / filename, out / filename)
    options = {"context": config["context"], "samples": bool(config.get("samples"))}
    stereo = config.get("stereo", False)
    if stereo:
        options["stereo"] = True
    for key, name in [("shuffle", "shuffle.mp4"), ("spread", "all-specials.jpg")]:
        if config.get(key):
            if key == "shuffle":
                probe(base / config[key])
            shutil.copyfile(base / config[key], out / name)
            options[key] = True
    pairs = base / config.get("comparisons", ".")
    cues = guide()
    used = {"now", "catalog", "all-specials"}
    only_specials = True
    reels = []
    for i, entry in enumerate(config["reels"], 1):
        number = f"{i:02}"
        movie = base / entry["file"]
        duration, chapters = probe(movie)
        specs = entry["tracks"]
        if not 1 <= len(specs) <= 4:
            raise ValueError("Group one to four chapters per reel")
        tracks = []
        for j, spec in enumerate(specs):
            if isinstance(spec, str):
                spec = {"name": spec}
            name = spec["name"]
            only_specials &= name in cues
            item = {**cues.get(name, {}), **spec}
            unknown = item.keys() - {"name", "id", "subject", "cue", "start", "accent", "takes", "cover"}
            if unknown:
                raise ValueError(f"Unexpected chapter fields for {name}: {sorted(unknown)}")
            if len(specs) == len(chapters):
                title = chapters[j].get("tags", {}).get("title", "")
                if title.startswith("Special — ") and title != f"Special — {name}":
                    raise ValueError(f"{name} does not match {title} in {movie}")
            if not all(item.get(k, "").strip() for k in ("name", "subject", "cue")):
                raise ValueError(f"Supply a name, subject and musical cue for {name}")
            slug = re.sub("[^A-Za-z0-9_-]+", "-", item.get("id", name)).strip("-")
            if not slug or slug.lower() in used or (slug + "-end").lower() in used:
                raise ValueError(f"Give {name} a unique chapter id")
            used.update((slug.lower(), (slug + "-end").lower()))
            item["id"] = slug
            if "start" not in item:
                if j == 0:
                    item["start"] = 0
                elif len(specs) == len(chapters):
                    item["start"] = float(chapters[j]["start_time"])
                else:
                    raise ValueError(f"Give {name} a start time in seconds")
            item["cue"] = item["cue"].rstrip(".") + "."
            tracks.append(item)
        if tracks[0]["start"] != 0:
            raise ValueError(f"First chapter must start at zero in {movie}")
        captions = ["WEBVTT"]
        for item, end in zip(tracks, [t["start"] for t in tracks[1:]] + [duration]):
            start, slug = item["start"], item["id"]
            if not 0 <= start < end <= duration:
                raise ValueError(f"Invalid start or end for {slug}")
            if "accent" in item and not (isinstance(item["accent"], int) and start <= item["accent"] < end):
                raise ValueError(f"Expected a whole second inside {slug} for accent")
            captions.append(f"{stamp(start)} --> {stamp(end)}\n{item['name']}")
            length = end - start
            cover = item.pop("cover", 0.32 * length)
            if not 0 <= cover < length:
                raise ValueError(f"Cover outside {slug}")
            alternate = (0.79 if cover < length / 2 else 0.34) * length
            still(movie, start + cover, out / f"{slug}.jpg", stereo)
            still(movie, start + alternate, out / f"{slug}-end.jpg", stereo)
            comparisons(item.get("takes", []), pairs, out, options["samples"])
        shutil.copyfile(movie, out / f"{number}.mp4")
        reels.append(dict(id=number, title=entry["title"], song=entry["song"],
                          tracks=tracks, duration=duration, captions="\n\n".join(captions) + "\n"))
        print(number, entry["title"], " / ".join(t["name"] for t in tracks), flush=True)
    if not reels:
        raise ValueError("No reels to show")
    options["specials"] = only_specials
    # A refreshed gallery can reuse the same private URL and numbered movies.
    options["version"] = uuid.uuid4().hex[:12]
    index = out / "index.js"
    options["archive"] = bool(config.get("archive"))
    index.write_text(f"window.firstLight={json.dumps(reels)};\nwindow.review={json.dumps(options)};\n",
                     encoding="utf-8")
    if options["archive"]:
        archive = out / "Psykadelia-First-Light.zip"
        files = list(out.iterdir())
        with zipfile.ZipFile(archive, "w") as z:
            for path in files:
                name = "First Light.html" if path.name == "index.html" else path.name
                z.write(path, "Psykadelia First Light/" + name)
        with zipfile.ZipFile(archive) as z:
            if z.testzip() is not None:
                raise ValueError("Offline archive failed verification")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("output", type=Path, help="New private player directory")
    args = parser.parse_args()
    config = json.loads(args.manifest.read_text(encoding="utf-8"))
    dest = args.output.resolve()
    if dest.exists():
        parser.error("Choose a new output folder to keep previous reviews intact")
    dest.parent.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as temp:
        stage = Path(temp) / "player"
        stage.mkdir()
        build(config, args.manifest.resolve().parent, stage)
        stage.rename(dest)
    print(dest / "index.html")


if __name__ == "__main__":
    main()
