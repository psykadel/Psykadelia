"""Standalone verifier tests. Run with python -B -m unittest discover -s Tests."""

import hashlib
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

with patch.object(sys, "path", [str(Path(__file__).resolve().parents[1] / ".agents/skills/kbb-go/scripts"), *sys.path]):
    import verify_release as go


TAG = "v2.10.0"
SHA = "a" * 40
HOSTS = ("win32", "darwin")


def asset(host, tag=TAG):
    data = host.encode()
    return {"name": go.filename(tag, host), "state": "uploaded", "id": HOSTS.index(host) + 1,
            "size": len(data), "digest": "sha256:" + hashlib.sha256(data).hexdigest()}


class ReleaseTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.args = [TAG, SHA, temp.name]
        for host in HOSTS:
            (Path(temp.name) / go.filename(TAG, host)).write_bytes(host.encode())
        self.live = {"id": 7, "tag_name": TAG, "name": f"Windows & macOS {TAG}", "target_commitish": SHA,
                     "draft": False, "prerelease": False, "immutable": False, "html_url": "test",
                     "body": "Gatekeeper. Has not been notarized. Unsigned. SmartScreen. "
                             + hashlib.sha256(b"win32").hexdigest(),
                     "assets": [asset(host) for host in HOSTS]}
        self.api = {"": {"visibility": "private"}, "git/ref/heads/main": {"object": {"sha": SHA}},
                    f"git/ref/tags/{TAG}": {"object": {"type": "commit", "sha": SHA}},
                    "releases/7": self.live, "releases/latest": self.live}
        self.pages = [[self.live]]
        self.download = self.enterContext(patch.object(go.subprocess, "Popen"))
        self.enterContext(patch.object(go.subprocess, "check_output", side_effect=self.github))
        self.enterContext(patch("sys.stdout", new=io.StringIO()))

    def github(self, command):
        self.assertEqual(command[:len(go.API)], go.API)
        path = command[-1].removeprefix(f"repos/{go.REPO}").lstrip("/")
        if path == "releases?per_page=100":
            self.assertIn("--paginate", command)
            self.assertIn("--slurp", command)
            return json.dumps(self.pages).encode()
        return json.dumps(self.api[path]).encode()

    def check(self, host, *stage, content=None):
        process = self.download.return_value.__enter__.return_value
        process.wait.return_value = 0
        process.stdout = io.BytesIO(host.encode() if content is None else content)
        go.verify(go.parse_args(self.args + list(stage)), host)

    def test_each_platform_can_publish_alone(self):
        for host, os_name in (("win32", "Windows"), ("darwin", "macOS")):
            self.live["name"] = f"{os_name} {TAG}"
            self.live["assets"] = [asset(host)]
            self.live["draft"] = True
            self.check(host, "--preflight")
            self.check(host, "--draft", "7")
            self.live["draft"] = False
            self.check(host, "--published", "7")
            self.check(host, "--reuse", "7")

    def test_add_in_either_order_and_verify_only_the_native_bytes(self):
        for host, other in (HOSTS, HOSTS[::-1]):
            self.live["assets"] = [asset(other)]
            self.live["name"] = f"{go.PLATFORMS[other]} {TAG}"
            self.check(host, "--attach", "7")
            with self.assertRaisesRegex(ValueError, "Missing"):
                self.check(host, "--published", "7")
            self.live["name"] = f"Windows & macOS {TAG}"
            self.check(host, "--attach", "7")
            self.live["assets"].append(asset(host))
            self.check(host, "--published", "7")
            self.assertTrue(self.download.call_args.args[0][-1].endswith(f"/assets/{asset(host)['id']}"))
            with self.assertRaises(go.AlreadyPublished):
                self.check(host, "--attach", "7")

    def test_legacy_title_only_on_reuse_or_attachment(self):
        self.live.update(name=TAG, assets=[asset("win32")])
        self.check("win32", "--reuse", "7")
        self.check("darwin", "--attach", "7")
        with self.assertRaisesRegex(ValueError, "title"):
            self.check("win32", "--published", "7")
        self.live["draft"] = True
        with self.assertRaisesRegex(ValueError, "title"):
            self.check("win32", "--draft", "7")

    def test_title_must_match_version_and_available_platforms(self):
        self.live["assets"] = [asset("win32")]
        for title in (f"macOS {TAG}", "Windows v2.9.0", f"Windows & macOS {TAG}"):
            self.live["name"] = title
            with self.assertRaisesRegex(ValueError, "title"):
                self.check("win32", "--published", "7")
        self.live.update(name=f"Windows {TAG}", assets=[asset(host) for host in HOSTS])
        with self.assertRaisesRegex(ValueError, "title"):
            self.check("win32", "--published", "7")

    def test_same_commit_blocks_new_tag_even_if_repackaged(self):
        self.api[f"git/ref/tags/{TAG}"]["object"] = {"type": "tag", "sha": "b" * 40}
        self.api["git/tags/" + "b" * 40] = {"object": {"type": "commit", "sha": SHA}}
        self.args[0] = "v2.10.1"
        for host in HOSTS:
            (Path(self.args[2]) / go.filename(self.args[0], host)).write_bytes(b"repackaged")
            with self.assertRaisesRegex(go.AlreadyPublished, "--reuse 7"):
                self.check(host, "--preflight")
            with self.assertRaises(go.AlreadyPublished):
                self.check(host, "--draft", "8")
        self.download.assert_not_called()

    def test_identical_bytes_across_commits_with_or_without_github_digest(self):
        self.api[f"git/ref/tags/{TAG}"]["object"]["sha"] = "b" * 40
        self.args[0] = "v2.10.1"
        for host in HOSTS:
            (Path(self.args[2]) / go.filename(self.args[0], host)).write_bytes(host.encode())
            with self.assertRaises(go.AlreadyPublished):
                self.check(host, "--preflight")
        self.download.assert_not_called()
        self.live["assets"][0].pop("digest")
        with self.assertRaises(go.AlreadyPublished):
            self.check("win32", "--preflight")
        self.download.assert_called_once()

    def test_changed_package_of_same_size_can_ship(self):
        self.api[f"git/ref/tags/{TAG}"]["object"]["sha"] = "b" * 40
        self.args[0] = "v2.10.1"
        for host in HOSTS:
            (Path(self.args[2]) / go.filename(self.args[0], host)).write_bytes(host.upper().encode())
            self.check(host, "--preflight")

    def test_reuse_highest_native_version_across_pages(self):
        def release(tag, host, **fields):
            return dict(self.live, tag_name=tag, id=8, assets=[asset(host, tag)], **fields)
        latest = release("v3.0.0", "darwin")
        self.api["releases/latest"] = latest
        self.pages.insert(0, [latest, release("v2.9.0", "win32"), release("v4.0.0", "win32", draft=True),
                              release("v5.0.0", "win32", prerelease=True)])
        self.check("win32", "--reuse", "7")
        with self.assertRaisesRegex(ValueError, "latest"):
            self.check("darwin", "--reuse", "7")
        with self.assertRaisesRegex(ValueError, "latest"):
            self.check("win32", "--published", "7")

    def test_no_attachment_to_immutable_wrong_tag_or_moved_main(self):
        self.live["assets"] = [asset("darwin")]
        self.live["immutable"] = True
        with self.assertRaisesRegex(ValueError, "immutable"):
            self.check("win32", "--attach", "7")
        self.live["immutable"] = False
        self.api[f"git/ref/tags/{TAG}"]["object"]["sha"] = "b" * 40
        with self.assertRaisesRegex(ValueError, "tag commit"):
            self.check("win32", "--attach", "7")
        self.api["git/ref/heads/main"]["object"]["sha"] = "b" * 40
        with self.assertRaisesRegex(ValueError, "main changed"):
            self.check("win32", "--attach", "7")

    def test_live_annotated_tag_and_draft_target(self):
        self.live["target_commitish"] = "main"
        self.live["name"] = f"macOS {TAG}"
        self.live["assets"] = [asset("darwin")]
        self.api[f"git/ref/tags/{TAG}"]["object"] = {"type": "tag", "sha": "b" * 40}
        self.api["git/tags/" + "b" * 40] = {"object": {"type": "commit", "sha": SHA}}
        self.check("win32", "--attach", "7")
        self.check("darwin", "--reuse", "7")
        self.live["draft"] = True
        with self.assertRaisesRegex(ValueError, "draft target"):
            self.check("darwin", "--draft", "7")

    def test_signing_is_platform_specific(self):
        self.live["body"] = hashlib.sha256(b"win32").hexdigest()
        for host, flag, wrong in (("win32", "--signed", "--notarized"), ("darwin", "--notarized", "--signed")):
            for visibility in ("private", "public"):
                self.api[""]["visibility"] = visibility
                with self.assertRaisesRegex(ValueError, "warning"):
                    self.check(host, "--published", "7")
                self.check(host, "--published", "7", flag)
            with self.assertRaisesRegex(ValueError, "only"):
                self.check(host, "--preflight", wrong)

    def test_public_locally_signed_mac(self):
        self.api[""]["visibility"] = "public"
        self.live.update(name=f"macOS {TAG}", assets=[asset("darwin")], draft=True,
                         body="This app is signed locally and has not been notarized by Apple. "
                              "Gatekeeper may block it from opening.")
        self.check("darwin", "--preflight")
        self.check("darwin", "--draft", "7")
        self.live["draft"] = False
        self.check("darwin", "--published", "7")
        self.check("darwin", "--reuse", "7")
        with self.assertRaisesRegex(ValueError, "Downloaded bytes"):
            self.check("darwin", "--published", "7", content=b"altered")
        for incomplete in ("Gatekeeper may block it.", "This app has not been notarized."):
            self.live["body"] = incomplete
            with self.assertRaisesRegex(ValueError, "warning"):
                self.check("darwin", "--reuse", "7")
        self.live.update(name=f"Windows {TAG}", assets=[asset("win32")])
        self.check("darwin", "--attach", "7")

    def test_public_unsigned_windows_requires_warning_and_checksum(self):
        self.api[""]["visibility"] = "public"
        self.live.update(name=f"Windows {TAG}", assets=[asset("win32")], draft=True)
        self.check("win32", "--preflight")
        self.check("win32", "--draft", "7")
        self.live["draft"] = False
        self.check("win32", "--published", "7")
        self.check("win32", "--reuse", "7")
        self.live["body"] = "Unsigned. SmartScreen. " + "0" * 64
        with self.assertRaisesRegex(ValueError, "SHA-256"):
            self.check("win32", "--published", "7")
        self.live["body"] = hashlib.sha256(b"win32").hexdigest()
        with self.assertRaisesRegex(ValueError, "warning"):
            self.check("win32", "--reuse", "7")

    def test_corruption_and_unexpected_assets_fail(self):
        with self.assertRaisesRegex(ValueError, "Downloaded bytes"):
            self.check("win32", "--published", "7", content=b"wrong")
        for extra in (asset("win32"), asset("darwin", "v2.9.0"), {"name": "debug.pdb"}):
            self.live["assets"] = [asset("win32"), extra]
            with self.assertRaisesRegex(ValueError, "Unexpected or duplicate"):
                self.check("win32", "--published", "7")
