#!/usr/bin/env python3
"""Check an offline movie export using FFmpeg and the Python standard library."""
import argparse
import json
import re
import statistics
import subprocess
from pathlib import Path
from fractions import Fraction

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("path", type=Path)
parser.add_argument("--afterimage", action="store_true",
                    help="check the full 96-second score against its known 120 BPM grid")
parser.add_argument("--chapters", type=int, help="expected number of named scene chapters")
args = parser.parse_args()
path = args.path
probe = json.loads(subprocess.check_output([
    "ffprobe", "-v", "error", "-show_streams", "-show_chapters", "-of", "json", str(path)
]))
# MP4 chapters may add a timed metadata track. Check the actual media tracks.
streams = [s for s in probe["streams"] if s["codec_type"] != "data"]
assert len(streams) in (1, 2) and streams[0]["codec_type"] == "video"
sound = "silent"
if len(streams) == 2:
    audio = streams[1]
    assert audio["codec_type"] == "audio" and int(audio["sample_rate"]) == 48000
    assert audio["channels"] == 2
    drift = abs(float(audio["duration"]) - float(streams[0]["duration"]))
    assert drift < 1 / 60, "A/V durations differ by a frame or more"
    assert abs(float(audio["start_time"]) - float(streams[0]["start_time"])) < 1 / 60
    sound = f'stereo {audio["codec_name"]}, track duration difference {drift * 1000:.3f} ms'
    # Decode both channels to a null sink. A valid AAC track could still
    # contain only zeros, or a different duration from the video.
    levels = subprocess.run([
        "ffmpeg", "-nostdin", "-hide_banner", "-nostats", "-xerror", "-i", str(path),
        "-map", "0:a:0", "-vn", "-af", "astats", "-f", "null", "-"
    ], text=True, stderr=subprocess.PIPE, check=True).stderr
    rms = re.findall(r"RMS level dB: (\S+)", levels)
    peaks = re.findall(r"Peak level dB: (\S+)", levels)
    assert len(rms) >= 3 and min(float(x) for x in rms[:2]) > -80, "Silent preview channel"
    print(f"Decoded audio RMS {rms[-1]} dBFS, sample peak {peaks[-1]} dBFS")

s = streams[0]
assert s["avg_frame_rate"] == "60/1"
n = int(s["nb_frames"])
print(f'{s["codec_name"]} {s["width"]}x{s["height"]} {n} frames, 60 fps, {n / 60:g} seconds, {sound}')
chapters = probe["chapters"]
if args.chapters is not None:
    assert len(chapters) == args.chapters, "Unexpected chapter count"
if chapters:
    last = 0.0
    for chapter in chapters:
        start, end = float(chapter["start_time"]), float(chapter["end_time"])
        assert chapter["tags"]["title"] and abs(start - last) < 1 / 60 and end > start
        last = end
    assert abs(last - n / 60) < 1 / 60, "Chapter index does not cover the movie"
    print(f"Verified {len(chapters)} named chapters")

# Area-reduce each frame before comparing luma. This detects a global
# flash or frozen sequence without treating a single bright spark as a cut.
filters = "scale=480:270:flags=area,format=yuv420p,signalstats,metadata=mode=print:file=-"
log = subprocess.check_output([
    "ffmpeg", "-nostdin", "-v", "error", "-xerror", "-i", str(path), "-an",
    "-vf", filters, "-f", "null", "-"
], text=True)
timestamps = [int(t) for t in re.findall(r"^frame:\s*\d+\s+pts:\s*(-?\d+)", log, re.M)]
assert len(timestamps) == n, "Missing presentation timestamps"
step = Fraction(1, 60) / Fraction(s["time_base"])
assert all(abs(t - timestamps[0] - i * step) <= Fraction(1, 2)
           for i, t in enumerate(timestamps)), "Irregular video frame timing"
print(f"Verified {n} frame timestamps at 60 fps")


def series(name, source=log):
    result = [float(x) for x in re.findall(r"lavfi\.signalstats\." + name + r"=([0-9.]+)", source)]
    assert len(result) == n, f"Incomplete decode of {name}"
    return result


def report(name, data):
    values = sorted(data)
    p95 = values[round(0.95 * (len(values) - 1))]
    print(f"{name} min={min(data):.4f} median={statistics.median(data):.4f} p95={p95:.4f} max={max(data):.4f}")


luma = series("YAVG")
deltas = [abs(b - a) for a, b in zip(luma, luma[1:])]
pixel = series("YDIF")[1:]
report("mean_luma_limited_range", luma)
report("change_in_mean_luma", deltas)
report("mean_absolute_pixel_change", pixel)
print(f'Consecutive identical luma frames at 480x270 = {pixel.count(0.0)}')

if len(streams) == 2:
    print("Largest mean luma change at %.3f s" % ((deltas.index(max(deltas)) + 1) / 60))
    print("Largest mean pixel change at %.3f s" % ((pixel.index(max(pixel)) + 1) / 60))
    for start in range(0, n - 1, 360):
        frames = pixel[start:start + 360]
        print("seconds %02d - %02d, pixel change median %.3f, peak %.3f" % (
            start // 60, min(start + 360, n) // 60, statistics.median(frames), max(frames)))

if chapters:
    print("Scene motion by chapter, measured over the whole image")
    for chapter in chapters:
        a = round(float(chapter["start_time"]) * 60)
        b = round(float(chapter["end_time"]) * 60)
        part = pixel[max(0, a - 1):b - 1]
        if not part:
            continue
        index = max(1, a) + part.index(max(part))
        print(f'{chapter["tags"]["title"]:14} t={a / 60:7.3f} s '
              f'median={statistics.median(part):6.3f} peak={max(part):6.3f} at {index / 60:7.3f} s')

if args.afterimage:
    assert n == 5760 and len(streams) == 2, "Expected full Afterimage export"
    # Retain the same upper crop for comparison with earlier releases.
    # The live spectrum itself can now run anywhere through this region.
    # The score has a beat every 30 video frames. The app receives only PCM.
    region = ("scale=320:180:flags=area,crop=288:104:16:16,format=yuv420p,"
              "signalstats,metadata=mode=print:file=-")
    reduced = subprocess.check_output([
        "ffmpeg", "-nostdin", "-v", "error", "-i", str(path), "-an",
        "-vf", region, "-f", "null", "-"
    ], text=True)
    diff = series("YDIF", reduced)
    print("Upper-scene absolute luma change on 120 BPM kicks, four frames each side")
    for start, end in [(10, 24), (34, 48), (70, 88)]:
        beats = range(60 * start, 60 * end, 30)
        before = [statistics.mean(diff[t - 4:t]) for t in beats]
        after = [statistics.mean(diff[t:t + 4]) for t in beats]
        ratio = statistics.mean(after) / statistics.mean(before)
        larger = sum(x > y for x, y in zip(after, before))
        print(f"{start}-{end}s before={statistics.mean(before):.3f} "
              f"after={statistics.mean(after):.3f} ratio={ratio:.2f} "
              f"stronger={larger}/{len(beats)}")

    # Compare the entire moving image against the actual score, including
    # the lead and particles. The camera and natural scene changes keep
    # moving, so normalize each beat by its own local motion. This is an
    # offline musical alignment check. It includes no device or GPU timing.
    full = series("YDIF")
    bars = [(8, 24), (32, 48), (68, 88)]
    grid = [i for a, b in bars for i in range(60 * a, 60 * b, 30)]
    offsets = range(-12, 13)
    curves = []
    for beat in grid:
        local = [full[beat + offset] for offset in offsets]
        baseline = max(0.001, statistics.median(local))
        curves.append([x / baseline for x in local])
    curve = [statistics.median(row[j] for row in curves) for j in range(len(offsets))]
    peak = offsets[curve.index(max(curve))]
    stronger = sum(sum(c[12:16]) > sum(c[8:12]) for c in curves)
    print(f"Whole-frame normalized motion, {len(grid)} primary kicks. "
          f"First 4 frames stronger than previous 4 on {stronger} kicks. "
          f"Median curve peaks at offset {peak:+} frames")
    print("Median relative motion from -12 through +12 frames")
    print(" ".join(f"{x:.3f}" for x in curve))

    # A continuously moving picture could change rapidly away from the
    # impacts too. Repeat the comparison at every other possible position
    # inside one 120 BPM beat, keeping the set of musical sections fixed.
    # The shifts near zero include the rise and decay of the same kicks.
    phase = []
    for offset in range(-15, 15):
        ratios = []
        for beat in grid:
            i = beat + offset
            ratios.append(sum(full[i:i + 4]) / max(0.001, sum(full[i - 4:i])))
        phase.append((offset, statistics.median(ratios), sum(r > 1 for r in ratios)))
    assert phase[15][2] == stronger
    best = max(phase, key=lambda row: row[1])
    print(f"Median motion ratio at the kick {phase[15][1]:.3f}, "
          f"best {best[1]:.3f} at offset {best[0]:+} frames")
    print("Offsets -15 through +14 frames, counts with stronger motion")
    print(" ".join(str(count) for _, _, count in phase))
