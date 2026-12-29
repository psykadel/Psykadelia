#!/usr/bin/env python3
"""Check or refresh the download line in Psykadelia's README."""

import argparse
from pathlib import Path
import re
import subprocess
import sys

from verify_release import PLATFORMS, REPO, filename, require, stable_releases


def download_line(releases):
    latest = {}
    for version, release in releases:
        tag = release["tag_name"]
        uploaded = {a["name"] for a in release["assets"]
                    if a["state"] == "uploaded" and a["size"] > 0}
        for host in PLATFORMS:
            if filename(tag, host) in uploaded and (host not in latest or version > latest[host][0]):
                latest[host] = version, tag

    require(latest, "No stable downloads found")
    groups = {}
    for host, label in PLATFORMS.items():
        if host in latest:
            groups.setdefault(latest[host][1], []).append(label)
    links = [f"[{' & '.join(labels)} {tag}](https://github.com/{REPO}/releases/tag/{tag})"
             for tag, labels in groups.items()]
    return "**Download** · " + " · ".join(links)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write", action="store_true", help="Update only the download line")
    args = parser.parse_args()
    path = Path("README.md")
    require(path.is_file() and not path.is_symlink(), "Run from the repository root")
    original = path.read_bytes()
    line = download_line(stable_releases())
    updated, count = re.subn(rb"(?m)^\*\*Download\*\* [^\r\n]*", line.encode(), original)
    require(count == 1, "Expected exactly one README download line")
    print(line)
    if updated != original:
        require(args.write, "README downloads are stale. Run again with --write")
        require(path.read_bytes() == original, "README changed during lookup")
        path.write_bytes(updated)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"README download check failed: {error}")
