#!/usr/bin/env python3
"""Check an offline movie export using FFmpeg and the Python standard library."""
import json
import re
import statistics
import subprocess
import sys
from pathlib import Path

path = Path(sys.argv[1])
probe = json.loads(subprocess.check_output([
    "ffprobe", "-v", "error", "-show_streams", "-of", "json", str(path)
]))
streams = probe["streams"]
assert len(streams) == 1 and streams[0]["codec_type"] == "video", "Expected one silent video track"
s = streams[0]
assert s["avg_frame_rate"] == "60/1"
n = int(s["nb_frames"])
print(f'{s["codec_name"]} {s["width"]}x{s["height"]} {n} frames, 60 fps, {n / 60:g} seconds, silent')

# Area-reduce each frame before comparing luma. This detects a global
# flash or frozen sequence without treating a single bright spark as a cut.
filters = "scale=480:270:flags=area,format=yuv420p,signalstats,metadata=mode=print:file=-"
log = subprocess.check_output([
    "ffmpeg", "-nostdin", "-v", "error", "-i", str(path), "-an",
    "-vf", filters, "-f", "null", "-"
], text=True)

def series(name):
    result = [float(x) for x in re.findall(r"lavfi.signalstats." + name + r"=([0-9.]+)", log)]
    assert len(result) == n, f"Incomplete decode of {name}"
    return result

def report(name, data):
    values = sorted(data)
    p95 = values[round(0.95 * (len(values)-1))]
    print(f"{name} min={min(data):.4f} median={statistics.median(data):.4f} p95={p95:.4f} max={max(data):.4f}")

luma = series("YAVG")
deltas = [abs(b-a) for a,b in zip(luma,luma[1:])]
pixel = series("YDIF")[1:]
report("mean_luma_limited_range",luma)
report("change_in_mean_luma",deltas)
report("mean_absolute_pixel_change",pixel)
print(f'Consecutive identical luma frames at 480x270 = {pixel.count(0.0)}')
