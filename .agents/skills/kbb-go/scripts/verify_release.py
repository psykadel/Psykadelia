#!/usr/bin/env python3
"""Read-only checks for the native Psykadelia package on GitHub."""

import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

REPO = "psykadel/Psykadelia"
API = ["gh", "api", "--hostname", "github.com", "--method", "GET"]
STABLE = re.compile(r"v(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}")
SUFFIX = {"darwin": "macOS-Universal.dmg", "win32": "Windows-x64.zip"}
PLATFORMS = {"win32": "Windows", "darwin": "macOS"}


class AlreadyPublished(Exception):
    """Switch to local verification and installation without any GitHub writes."""


def require(condition, message):
    if not condition:
        raise ValueError(message)


def get(path):
    endpoint = f"repos/{REPO}" + (f"/{path}" if path else "")
    return json.loads(subprocess.check_output(API + [endpoint]))


def filename(tag, host):
    return f"Psykadelia-{tag}-{SUFFIX[host]}"


def release_title(tag, assets):
    names = [name for host, name in PLATFORMS.items() if filename(tag, host) in assets]
    return f"{' & '.join(names)} {tag}"


def stable_releases():
    pages = json.loads(subprocess.check_output(
        API + ["--paginate", "--slurp", f"repos/{REPO}/releases?per_page=100"]))
    for page in pages:
        for release in page:
            tag = release["tag_name"]
            if not release["draft"] and not release["prerelease"] and STABLE.fullmatch(tag):
                yield tuple(map(int, tag[1:].split("."))), release


def latest_native(host):
    candidates = {}
    for version, release in stable_releases():
        if any(a["name"] == filename(release["tag_name"], host) for a in release["assets"]):
            require(version not in candidates, "Duplicate stable version")
            candidates[version] = release
    return candidates[max(candidates)] if candidates else None


def tag_commit(tag):
    ref = get(f"git/ref/tags/{tag}")["object"]
    if ref["type"] == "tag":
        ref = get(f"git/tags/{ref['sha']}")["object"]
    require(ref["type"] == "commit", "Tag does not resolve to a commit")
    return ref["sha"]


def check_main(args):
    head = get("git/ref/heads/main")["object"]["sha"]
    if args.main_sha is None:
        require(head == args.sha, "main changed")
        return

    # A README sync can advance main between the two platform uploads.
    require(re.fullmatch(r"[a-f0-9]{40}", args.main_sha) and head == args.main_sha, "main changed")
    require(get("releases/latest")["tag_name"] == args.tag and tag_commit(args.tag) == args.sha,
            "Expected the latest stable tag and its exact build commit")
    subprocess.run(["git", "merge-base", "--is-ancestor", args.sha, head], check=True)
    changes = subprocess.check_output(
        ["git", "diff", "--no-relative", "--no-renames", "--name-only", "-z", args.sha, head, "--"])
    allowed = {
        "README.md",
        ".agents/skills/kbb-go/SKILL.md",
        ".agents/skills/kbb-go/scripts/readme_downloads.py",
        ".agents/skills/kbb-go/scripts/verify_release.py",
    }
    require(all(path.decode() in allowed for path in changes.split(b"\0") if path),
            "Changes beyond README and release checks require a new release decision")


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


def remote_fingerprint(asset):
    asset_id = int(asset["id"])
    command = API + ["-H", "Accept: application/octet-stream",
                     f"repos/{REPO}/releases/assets/{asset_id}"]
    with subprocess.Popen(command, stdout=subprocess.PIPE) as download:
        remote = fingerprint(download.stdout)
        require(download.wait() == 0, f"Download failed: {asset['name']}")
    return remote


def reject_duplicate(host, sha, size, digest):
    release = latest_native(host)
    if release is None:
        return
    tag = release["tag_name"]
    matches = [a for a in release["assets"] if a["name"] == filename(tag, host)]
    require(len(matches) == 1 and matches[0]["state"] == "uploaded" and matches[0]["size"] > 0,
            "Invalid native package on the latest applicable release")
    asset = matches[0]
    commit = tag_commit(tag)
    same = commit == sha
    if not same and asset["size"] == size:
        if asset.get("digest"):
            same = asset["digest"] == "sha256:" + digest
        else:
            same = remote_fingerprint(asset) == (size, digest)
    if same:
        raise AlreadyPublished(f"Already published {asset['name']} at {commit}. "
                               f"Use --reuse {release['id']} for {release['html_url']}")


def check_asset(asset, path, size, digest):
    name = path.name
    require(asset["size"] == size, f"Size mismatch: {name}")
    require(asset["state"] == "uploaded", f"Upload incomplete: {name}")
    if asset.get("digest"):
        require(asset["digest"] == "sha256:" + digest, f"GitHub digest mismatch: {name}")
    require(remote_fingerprint(asset) == (size, digest), f"Downloaded bytes differ: {name}")
    print(f"{digest}  {name}  ({size} bytes)")


def verify(args, host):
    require(host in SUFFIX, "Run Go on Windows or macOS")
    tag, sha = args.tag, args.sha
    require(STABLE.fullmatch(tag), "Expected a stable vX.Y.Z tag")
    require(re.fullmatch(r"[a-f0-9]{40}", sha), "Expected a full commit SHA")
    require(not args.notarized or host == "darwin", "--notarized is macOS only")
    require(not args.signed or host == "win32", "--signed is Windows only")
    require(args.main_sha is None or args.preflight or args.attach is not None,
            "--main-sha is only for a missing package")
    visibility = get("")["visibility"]
    require(visibility in ("private", "public"), "Unknown repository visibility")
    path = args.directory / filename(tag, host)
    size, digest = local_fingerprint(path)
    if args.preflight or args.attach is not None or args.draft is not None:
        check_main(args)
        reject_duplicate(host, sha, size, digest)
    if args.preflight:
        print(f"{visibility}  {digest}  {path.name}  ({size} bytes)")
        return

    draft = args.draft is not None
    release_id = next(i for i in (args.draft, args.attach, args.published, args.reuse)
                      if i is not None)
    require(release_id > 0, "Invalid release ID")
    release = get(f"releases/{release_id}")
    require(release["id"] == release_id and release["tag_name"] == tag,
            "Wrong release ID or tag")
    require(release["draft"] is draft and release["prerelease"] is False,
            "Unexpected draft or prerelease status")
    # A live tag is authoritative. GitHub can retain the branch used to create it.
    if draft:
        require(release["target_commitish"] == sha, "Wrong draft target")
    if args.attach is None:
        body = (release.get("body") or "").lower()
        if host == "darwin" and not args.notarized:
            require("gatekeeper" in body and "not been notarized" in body,
                    "Missing Gatekeeper or notarization warning for local signing")
        if host == "win32" and not args.signed:
            require("unsigned" in body and "smartscreen" in body,
                    "Missing unsigned Windows build warning")
        if host == "win32" and (visibility == "public" or args.reuse is None):
            require(re.search(rf"\b{digest}\b", body), "Missing or incorrect Windows ZIP SHA-256 in notes")
    if not draft:
        require(tag_commit(tag) == sha, "Wrong tag commit")
        latest = latest_native(host) if args.reuse is not None else get("releases/latest")
        require(latest and latest["id"] == release_id, "Not the latest applicable stable release")

    assets = release["assets"]
    by_name = {asset["name"]: asset for asset in assets}
    allowed = {filename(tag, platform) for platform in SUFFIX}
    require(len(by_name) == len(assets) and by_name.keys() <= allowed,
            "Unexpected or duplicate release assets")
    require(all(a["state"] == "uploaded" and a["size"] > 0 for a in assets),
            "Incomplete release asset")
    titles = {release_title(tag, by_name)}
    if args.reuse is not None or args.attach is not None:
        titles.add(tag)  # Older live releases used just the version.
    if args.attach is not None:
        # The combined title and notes are staged before the second upload.
        titles.add(release_title(tag, allowed))
    require(release["name"] in titles, "Wrong release title for the packaged platforms")
    if args.attach is not None:
        require(release.get("immutable") is False, "Cannot add to an immutable or unknown release")
        require(len(assets) == 1 and path.name not in by_name,
                "Expected only the other platform's package")
        print(f"Ready to add {path.name}  {digest}  ({size} bytes)")
    else:
        require(path.name in by_name, f"Missing {path.name}")
        require(not draft or len(assets) == 1, "Only publish the native package from a draft")
        check_asset(by_name[path.name], path, size, digest)
    print(release["html_url"])


def parse_args(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("sha")
    parser.add_argument("directory", type=Path, help="Directory containing the native package")
    parser.add_argument("--main-sha", help="Pinned main after README maintenance for a second OS")
    parser.add_argument("--notarized", action="store_true",
                        help="Only for a separately verified Developer ID signed and notarized build")
    parser.add_argument("--signed", action="store_true",
                        help="Only for a separately verified Authenticode-signed Windows build")
    stage = parser.add_mutually_exclusive_group(required=True)
    stage.add_argument("--preflight", action="store_true", help="Check visibility, main and local file")
    stage.add_argument("--draft", type=int, metavar="ID")
    stage.add_argument("--attach", type=int, metavar="ID", help="Check before adding a missing package")
    stage.add_argument("--published", type=int, metavar="ID")
    stage.add_argument("--reuse", type=int, metavar="ID", help="Check the latest stable native package")
    return parser.parse_args(argv)


def main():
    try:
        verify(parse_args(), sys.platform)
    except AlreadyPublished as result:
        print(result)
        sys.exit(3)
    except (ValueError, KeyError, TypeError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f"Release verification failed: {error}")


if __name__ == "__main__":
    main()
