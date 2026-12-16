#!/usr/bin/env python3
"""Read-only check of Psykadelia's macOS release asset against its tested installer."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

REPO = "psykadel/Psykadelia"
API = ["gh", "api", "--hostname", "github.com", "--method", "GET"]


def require(condition, message):
    if not condition:
        raise ValueError(message)


def get(path):
    endpoint = f"repos/{REPO}" + (f"/{path}" if path else "")
    return json.loads(subprocess.check_output(API + [endpoint]))


def fingerprint(stream):
    size = 0
    digest = hashlib.sha256()
    for chunk in iter(lambda: stream.read(1024 * 1024), b""):
        size += len(chunk)
        digest.update(chunk)
    return size, digest.hexdigest()


def local_fingerprint(path):
    name = path.name
    require(path.is_file() and not path.is_symlink(), f"Missing regular installer: {name}")
    with path.open("rb") as source:
        size, digest = fingerprint(source)
    require(size > 0, f"Empty installer: {name}")
    return size, digest


def check_asset(asset, path, size, digest):
    name = path.name
    require(asset["size"] == size, f"Size mismatch: {name}")
    require(asset["state"] == "uploaded", f"Upload incomplete: {name}")
    if asset.get("digest"):
        require(asset["digest"] == "sha256:" + digest, f"GitHub digest mismatch: {name}")

    asset_id = int(asset["id"])
    command = API + ["-H", "Accept: application/octet-stream",
                     f"repos/{REPO}/releases/assets/{asset_id}"]
    with subprocess.Popen(command, stdout=subprocess.PIPE) as download:
        remote = fingerprint(download.stdout)
        require(download.wait() == 0, f"Download failed: {name}")
    require(remote == (size, digest), f"Downloaded bytes differ: {name}")
    print(f"{digest}  {name}  ({size} bytes)")


def verify(args):
    tag, sha = args.tag, args.sha
    require(re.fullmatch(r"v(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", tag),
            "Expected a stable vX.Y.Z tag")
    require(re.fullmatch(r"[a-f0-9]{40}", sha), "Expected a full commit SHA")
    visibility = get("")["visibility"]
    require(visibility in ("private", "public"), "Unknown repository visibility")
    if not args.notarized:
        require(visibility == "private", "Local signing requires a private repository")
    path = args.directory / f"Psykadelia-{tag}-macOS-Universal.dmg"
    size, digest = local_fingerprint(path)
    if args.preflight:
        require(get("git/ref/heads/main")["object"]["sha"] == sha, "main changed")
        print(f"{visibility}  {digest}  {path.name}  ({size} bytes)")
        return

    draft = args.draft is not None
    release_id = args.draft if draft else args.published
    require(release_id > 0, "Invalid release ID")
    release = get(f"releases/{release_id}")
    require(release["id"] == release_id and release["name"] == release["tag_name"] == tag,
            "Wrong release ID, title or tag")
    require(release["draft"] is draft and release["prerelease"] is False,
            "Unexpected draft or prerelease status")
    require(release["target_commitish"] == sha, "Wrong release target")
    if not args.notarized:
        body = (release.get("body") or "").lower()
        require("gatekeeper" in body and "not been notarized" in body,
                "Missing Gatekeeper or notarization warning for local signing")
    if not draft:
        ref = get(f"git/ref/tags/{tag}")["object"]
        if ref["type"] == "tag":
            ref = get(f"git/tags/{ref['sha']}")["object"]
        require(ref["type"] == "commit" and ref["sha"] == sha, "Wrong tag commit")
        require(get("releases/latest")["id"] == release_id, "Not the latest stable release")

    assets = release["assets"]
    require(len(assets) == 1 and assets[0]["name"] == path.name,
            "Expected only the Universal macOS DMG for this tag")
    check_asset(assets[0], path, size, digest)
    print(release["html_url"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("sha")
    parser.add_argument("directory", type=Path, help="Directory of the tested DMG")
    parser.add_argument("--notarized", action="store_true",
                        help="Only for a separately verified Developer ID signed and notarized build")
    stage = parser.add_mutually_exclusive_group(required=True)
    stage.add_argument("--preflight", action="store_true", help="Check visibility, main and the local DMG")
    stage.add_argument("--draft", type=int, metavar="ID")
    stage.add_argument("--published", type=int, metavar="ID")
    try:
        verify(parser.parse_args())
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"Release verification failed: {error}")


if __name__ == "__main__":
    main()
