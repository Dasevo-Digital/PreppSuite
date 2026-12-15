#!/usr/bin/env python3
"""Checks the release tools that can be checked without a release (#353).

tool/release_publish.py against a stand-in for Gitea's release API on this
machine: draft first, released only once every listed file is read back
intact, a stopped run continued, a public release left alone. And the
watchdog of tool/release_device_check.py with commands that hang. Run by
tool/pre_release_check.sh; needs no network and no simulator.
"""

import contextlib
import hashlib
import http.server
import io
import json
import os
import re
import sys
import tempfile
import threading
import time
import unittest
import urllib.parse
from pathlib import Path

# No __pycache__ under tool/: release.sh wants the tree clean.
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import release_device_check  # noqa: E402
import release_publish  # noqa: E402


class FakeGitea:
    """Releases and their files in memory, behind the API paths used."""

    def __init__(self):
        self.releases = []
        self.blobs = {}
        self.next_id = 1
        self.calls = []
        self.corrupt = set()  # names stored with other bytes than sent

    def new_id(self):
        self.next_id += 1
        return self.next_id

    def add_release(self, tag, draft, files=None):
        release = {"id": self.new_id(), "tag_name": tag, "draft": draft,
                   "html_url": f"http://gitea/releases/{tag}", "assets": []}
        self.releases.append(release)
        for name, data in (files or {}).items():
            self.add_asset(release, name, data)
        return release

    def add_asset(self, release, name, data):
        aid = self.new_id()
        self.blobs[aid] = b"x" + data if name in self.corrupt else data
        asset = {"id": aid, "name": name, "size": len(data),
                 "browser_download_url": f"{self.base}/download/{aid}"}
        release["assets"].append(asset)
        return asset

    def find(self, rid):
        return next(r for r in self.releases if r["id"] == rid)

    def handle(self, method, path, body):
        self.calls.append((method, path))
        url = urllib.parse.urlsplit(path)
        query = urllib.parse.parse_qs(url.query)
        if m := re.fullmatch(r"/download/(\d+)", url.path):
            return 200, self.blobs[int(m[1])]
        if url.path == "/api/releases" and method == "GET":
            page, limit = int(query["page"][0]), int(query["limit"][0])
            return 200, self.releases[(page - 1) * limit:page * limit]
        if url.path == "/api/releases" and method == "POST":
            fields = json.loads(body)
            release = self.add_release(fields["tag_name"], fields["draft"])
            release["body"] = fields["body"]
            return 201, release
        if m := re.fullmatch(r"/api/releases/(\d+)", url.path):
            release = self.find(int(m[1]))
            release.update(json.loads(body))
            return 200, release
        if m := re.fullmatch(r"/api/releases/(\d+)/assets", url.path):
            release = self.find(int(m[1]))
            if method == "GET":
                return 200, release["assets"]
            return 201, self.add_asset(release, query["name"][0], body)
        if m := re.fullmatch(r"/api/releases/(\d+)/assets/(\d+)", url.path):
            release = self.find(int(m[1]))
            release["assets"] = [a for a in release["assets"] if a["id"] != int(m[2])]
            return 204, None
        return 404, {"message": path}


def serve(fake):
    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def answer(self):
            length = int(self.headers.get("Content-Length") or 0)
            body = self.rfile.read(length) if length else b""
            assert self.headers["Authorization"] == "token secret"
            code, payload = fake.handle(self.command, self.path, body)
            data = payload if isinstance(payload, bytes) else (
                b"" if payload is None else json.dumps(payload).encode())
            self.send_response(code)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        do_GET = do_POST = do_PATCH = do_DELETE = answer

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    fake.base = f"http://127.0.0.1:{server.server_port}"
    return server


class PublishTest(unittest.TestCase):
    def setUp(self):
        self.fake = FakeGitea()
        self.server = serve(self.fake)
        self.gitea = release_publish.Gitea(self.fake.base + "/api", "secret")
        self.dir = tempfile.TemporaryDirectory()
        self.out = self.dir.name
        self.files = {
            "PreppSuite-9.9.9-macos.zip": b"mac",
            "PreppSuite-9.9.9-linux-x64.tar.gz": b"linux",
            "GERAETETEST-v9.9.9.txt": b"Ergebnis:   BESTANDEN\n",
        }
        for name, data in self.files.items():
            Path(self.out, name).write_bytes(data)
        Path(self.out, "SHA256SUMS.txt").write_text("".join(
            f"{hashlib.sha256(d).hexdigest()}  {n}\n" for n, d in self.files.items()))
        self.files["SHA256SUMS.txt"] = Path(self.out, "SHA256SUMS.txt").read_bytes()
        Path(self.out, "RELEASE-TEXT-v9.9.9.md").write_text("# PreppSuite 9.9.9\n")
        # In the folder, not in the checksums: never uploaded.
        Path(self.out, "PreppSuite-9.9.9-alt.zip").write_bytes(b"old")

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.dir.cleanup()

    def publish(self):
        with contextlib.redirect_stdout(io.StringIO()):
            release_publish.publish(self.gitea, self.out, "9.9.9")

    def stored(self, release):
        return {a["name"]: self.fake.blobs[a["id"]] for a in release["assets"]}

    def test_a_new_release_is_a_draft_until_every_file_is_back(self):
        self.publish()
        [release] = self.fake.releases
        self.assertFalse(release["draft"])
        self.assertEqual(self.stored(release), self.files)
        # The draft flag was dropped last, after the final read-back.
        patches = [i for i, c in enumerate(self.fake.calls) if c[0] == "PATCH"]
        uploads = [i for i, c in enumerate(self.fake.calls) if c[0] == "POST"
                   and "/assets" in c[1]]
        self.assertEqual(len(patches), 1)
        self.assertGreater(patches[0], max(uploads))
        self.assertIn(("POST", "/api/releases"), self.fake.calls)

    def test_a_file_that_comes_back_different_leaves_the_draft(self):
        self.fake.corrupt.add("PreppSuite-9.9.9-linux-x64.tar.gz")
        with self.assertRaises(SystemExit):
            self.publish()
        [release] = self.fake.releases
        self.assertTrue(release["draft"])

    def test_a_stopped_run_is_continued_on_its_draft(self):
        release = self.fake.add_release("v9.9.9", draft=True, files={
            "PreppSuite-9.9.9-macos.zip": b"mac",            # right
            "PreppSuite-9.9.9-linux-x64.tar.gz": b"linu",    # cut off
            "PreppSuite-9.9.9-alt.zip": b"old",              # not listed
        })
        kept = release["assets"][0]["id"]
        self.publish()
        self.assertEqual(len(self.fake.releases), 1)
        self.assertFalse(release["draft"])
        self.assertEqual(self.stored(release), self.files)
        self.assertIn(kept, [a["id"] for a in release["assets"]])
        self.assertEqual(release["body"], "# PreppSuite 9.9.9\n")

    def test_a_public_release_is_not_changed(self):
        release = self.fake.add_release("v9.9.9", draft=False, files={
            "PreppSuite-9.9.9-macos.zip": b"mac"})
        with self.assertRaises(SystemExit):
            self.publish()
        self.assertEqual(len(release["assets"]), 1)
        self.assertFalse(any(m != "GET" for m, _ in self.fake.calls))

    def test_a_complete_public_release_is_left_as_it_is(self):
        self.fake.add_release("v9.9.9", draft=False, files=self.files)
        self.publish()
        self.assertFalse(any(m != "GET" for m, _ in self.fake.calls))

    def test_another_tags_release_on_a_later_page_is_not_taken(self):
        for n in range(60):
            self.fake.add_release(f"v0.0.{n}", draft=False)
        self.publish()
        self.assertEqual(self.fake.releases[-1]["tag_name"], "v9.9.9")
        self.assertEqual(len(self.fake.releases), 61)

    def test_a_file_whose_checksum_does_not_match_stops_before_any_call(self):
        Path(self.out, "PreppSuite-9.9.9-macos.zip").write_bytes(b"changed")
        with self.assertRaises(SystemExit):
            self.publish()
        self.assertEqual(self.fake.calls, [])


class DeviceCheckWatchdogTest(unittest.TestCase):
    def run_py(self, code, **limits):
        return release_device_check.run_watched([sys.executable, "-c", code], **limits)

    def test_a_run_that_ends_gives_its_code_and_output(self):
        code, output = self.run_py("print('{\"type\": 1}'); raise SystemExit(3)")
        self.assertEqual(code, 3)
        self.assertIn('"type"', output)

    def test_a_run_silent_after_its_build_is_stopped(self):
        started = time.monotonic()
        code, output = self.run_py(
            "import time; print('Xcode build done.', flush=True); time.sleep(60)",
            attempt_limit=60, silence=1)
        self.assertIsNone(code)
        self.assertIn("Xcode build done", output)
        self.assertLess(time.monotonic() - started, 30)

    def test_a_run_that_never_finishes_its_build_is_stopped_at_the_limit(self):
        started = time.monotonic()
        code, _ = self.run_py(
            "import time\nwhile True: print('building', flush=True); time.sleep(0.2)",
            attempt_limit=2, silence=60)
        self.assertIsNone(code)
        self.assertLess(time.monotonic() - started, 30)

    def test_a_hung_file_is_a_failure_in_the_protocol(self):
        log = ("=== a_test.dart, Versuch 1 ===\n"
               '{"type": "testStart", "test": {"id": 1, "name": "x", "url": "f"}}\n'
               '{"type": "testDone", "testID": 1, "result": "success"}\n'
               + release_device_check._HUNG + "\n")
        results = release_device_check.summarise(log)
        self.assertEqual(results["a_test.dart: (hing, vom Wächter abgebrochen)"], "FEHLER")


if __name__ == "__main__":
    unittest.main(verbosity=1)
