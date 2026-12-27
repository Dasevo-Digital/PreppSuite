#!/usr/bin/env python3
"""Checks the release tools that can be checked without a release (#353).

tool/release_publish.py against a stand-in for Gitea's release API on this
machine: draft first, released only once every listed file is read back
intact, a stopped run continued, a public release left alone. And the
watchdog of tool/release_device_check.py with commands that hang. Run by
tool/pre_release_check.sh; needs no network and no simulator.

And the looks into the finished packages, on small ones made here: does the
Linux archive stand on its own (#515), is every PDFium in it the checked
one (#513), does nothing name the builder's account (#518).
"""

import contextlib
import gzip
import hashlib
import http.server
import io
import json
import lzma
import os
import re
import shutil
import signal
import struct
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import unittest
import urllib.parse
import zipfile
from pathlib import Path

# No __pycache__ under tool/: release.sh wants the tree clean.
sys.dont_write_bytecode = True
TOOL = Path(__file__).resolve().parent
sys.path.insert(0, str(TOOL))
import linux_package_check  # noqa: E402
import package_path_check  # noqa: E402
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


def elf(needed=(), runpath=None, interpreter=None, versions=(), weak=()):
    """A 64-bit ELF file with just what the loader reads of it."""
    strings, at = b"\0", {}
    for text in [*needed, *([runpath] if runpath is not None else []), *versions, *weak]:
        at[text] = len(strings)
        strings += text.encode() + b"\0"
    dynamic = [(1, at[n]) for n in needed]
    if runpath is not None:
        dynamic.append((29, at[runpath]))
    # Header, three segments, dynamic section, strings, versions, interpreter.
    start = 64 + 3 * 56
    asked = [*((name, 0) for name in versions), *((name, 2) for name in weak)]
    length = 16 * (len(dynamic) + (4 if asked else 2))
    dynamic += [(5, 0x1000 + start + length)]
    if asked:
        dynamic += [(0x6ffffffe, 0x1000 + start + length + len(strings)), (0x6fffffff, 1)]
        strings_and_versions = strings + struct.pack("<HHIII", 1, len(asked), 0, 16, 0)
        for i, (name, flags) in enumerate(asked):
            strings_and_versions += struct.pack(
                "<IHHII", 0, flags, 2, at[name], 16 if i + 1 < len(asked) else 0)
        strings = strings_and_versions
    dynamic += [(0, 0)]
    path = (interpreter or "/lib/ld.so").encode() + b"\0"
    end = start + length + len(strings)
    size = end + len(path)
    segment = lambda kind, offset, length: struct.pack(  # noqa: E731
        "<IIQQQQQQ", kind, 5, offset, 0x1000 + offset, 0, length, length, 8)
    return (b"\x7fELF\x02\x01\x01" + bytes(9)
            + struct.pack("<HHIQQQIHHHHHH", 3, 62, 1, 0, 64, 0, 0, 64, 56, 3, 0, 0, 0)
            + segment(1, 0, size) + segment(2, start, length)
            + segment(3, end, len(path))
            + b"".join(struct.pack("<qQ", *entry) for entry in dynamic)
            + strings + path)


class LinuxPackageTest(unittest.TestCase):
    """tool/linux_package_check.py, without a Linux machine (#515)."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name).resolve()

    def tearDown(self):
        self.dir.cleanup()

    def bundle(self, plugin_runpath="$ORIGIN", with_neighbour=True):
        bundle = self.root / "PreppSuite-x64" / "bundle"
        shutil.rmtree(bundle, ignore_errors=True)
        (bundle / "lib").mkdir(parents=True)
        (bundle / "PreppSuite").write_bytes(elf(["libplugin.so", "libgtk.so"], "$ORIGIN/lib"))
        (bundle / "lib/libplugin.so").write_bytes(
            elf(["libzstd_like.so", "libc.so.6"], plugin_runpath))
        if with_neighbour:
            (bundle / "lib/libzstd_like.so").write_bytes(elf(["libc.so.6"]))
        (bundle / "lib/data.json").write_text("{}")
        return bundle

    def test_a_package_that_stands_on_its_own_passes(self):
        self.assertEqual(linux_package_check.check_search_paths(self.bundle()), [])

    def test_the_path_of_the_build_tree_is_refused_without_being_named(self):
        problems = linux_package_check.check_search_paths(
            self.bundle("/home/builder/src/zstd_build"))
        self.assertEqual(len(problems), 2)
        self.assertIn("absolut", problems[0])
        self.assertIn("findet libzstd_like.so aus dem Paket nicht", problems[1])
        self.assertNotIn("builder", "".join(problems))

    def test_a_path_beside_the_right_one_is_refused_as_well(self):
        problems = linux_package_check.check_search_paths(
            self.bundle("$ORIGIN:/home/builder/src"))
        self.assertEqual(len(problems), 1)
        self.assertIn("absolut", problems[0])

    def test_an_empty_entry_and_a_way_out_are_refused(self):
        for runpath, said in (("$ORIGIN:", "leerer Eintrag"), ("", "leerer Eintrag"),
                              ("$ORIGIN:lib", "nicht $ORIGIN"),
                              ("$ORIGIN:$ORIGIN/../../..", "hinaus")):
            with self.subTest(runpath):
                problems = linux_package_check.check_search_paths(self.bundle(runpath))
                self.assertIn(said, "".join(problems))

    def test_a_library_without_a_search_path_does_not_find_its_neighbour(self):
        problems = linux_package_check.check_search_paths(self.bundle(None))
        self.assertEqual(
            problems, ["lib/libplugin.so: findet libzstd_like.so aus dem Paket nicht"])

    def test_no_file_asks_for_a_newer_system_than_promised(self):
        bundle = self.bundle()
        library = bundle / "lib/libtranslate_like.so"
        library.write_bytes(elf(["libc.so.6"], versions=[
            "GLIBC_2.2.5", "GLIBC_2.38", "GLIBC_ABI_DT_RELR", "GLIBCXX_3.4.32",
            "CXXABI_1.3.14", "GCC_3.0"], weak=["GLIBC_2.43"]))
        self.assertEqual(linux_package_check.check_versions(bundle), [])
        for version, limit in (("GLIBC_2.39", "GLIBC_2.38"), ("GLIBC_2.43", "GLIBC_2.38"),
                               ("GLIBC_3", "GLIBC_2.38"),
                               ("GLIBC_ABI_GNU2_TLS", "GLIBC_2.38"),
                               ("GLIBCXX_3.4.33", "GLIBCXX_3.4.32"),
                               ("CXXABI_1.3.15", "CXXABI_1.3.14")):
            with self.subTest(version):
                library.write_bytes(elf(["libc.so.6"], versions=["GLIBC_2.4", version]))
                self.assertEqual(
                    linux_package_check.check_versions(bundle),
                    [f"lib/libtranslate_like.so: verlangt {version}, erlaubt ist {limit}"])

    def test_the_translator_takes_its_square_roots_from_the_processor(self):
        native = TOOL.parent / "preppsuite_flutter/native/translate"
        cmake = (native / "CMakeLists.txt").read_text()
        # Before the engine is added, or its files do not get it.
        self.assertRegex(cmake[:cmake.index('add_subdirectory("${BERGAMOT_SOURCE}"')],
                         r'STREQUAL "Linux"\)\s+add_compile_options\(-fno-math-errno\)')

    def test_the_loaders_word_counts_for_the_packages_libraries_only(self):
        bundle = self.bundle()
        own = {"libzstd_like.so", "libplugin.so"}
        problems = linux_package_check.loader_problems("PreppSuite", "\n".join([
            f"\tlibplugin.so => {bundle}/lib/libplugin.so (0x00007fff)",
            "\tlibzstd_like.so => not found",
            "\tlibgtk-3.so.0 => not found",
            "\tlibc.so.6 => /lib/x86_64-linux-gnu/libc.so.6 (0x00007ffe)",
        ]), bundle, own)
        self.assertEqual(problems, ["PreppSuite: der Lader findet libzstd_like.so nicht"])
        problems = linux_package_check.loader_problems("PreppSuite", "\n".join([
            "\tlibplugin.so => /home/builder/src/libplugin.so (0x00007fff)",
            "/x/libplugin.so: /lib/libm.so.6: version `GLIBC_2.99' not found "
            "(required by /x/libplugin.so)",
        ]), bundle, own)
        self.assertEqual(len(problems), 2)
        self.assertIn("von außerhalb des Pakets", problems[0])
        self.assertIn("GLIBC_2.99", problems[1])

    def test_a_library_a_running_app_took_from_elsewhere_is_named(self):
        bundle = self.bundle()
        maps = (f"7f00-7f01 r-xp 00000000 08:01 1    {bundle}/lib/libplugin.so\n"
                "7f02-7f03 r-xp 00000000 08:01 2    /home/builder/src/libzstd_like.so\n"
                "7f04-7f05 rw-p 00000000 00:00 0 \n"
                "7f06-7f07 r-xp 00000000 08:01 3    /usr/lib/libc.so.6\n")
        self.assertEqual(linux_package_check.foreign_libraries(
            maps, bundle, {"libplugin.so", "libzstd_like.so"}), ["libzstd_like.so"])

    def test_the_archive_is_taken_as_it_is_uploaded(self):
        for runpath, version, code in (("$ORIGIN", "GLIBC_2.38", 0),
                                       ("/home/builder/src", "GLIBC_2.38", 1),
                                       ("$ORIGIN", "GLIBC_2.43", 1)):
            (self.bundle(runpath) / "lib/libother.so").write_bytes(elf(versions=[version]))
            archive = self.root / "PreppSuite-9.9.9-linux-x64.tar.gz"
            with tarfile.open(archive, "w:gz") as tar:
                tar.add(self.root / "PreppSuite-x64", "PreppSuite-x64")
            with contextlib.redirect_stdout(io.StringIO()) as said:
                self.assertEqual(linux_package_check.main([str(archive)]), code)
            self.assertIn("BESTANDEN" if code == 0 else "FEHLGESCHLAGEN", said.getvalue())

    def test_the_covered_program_can_write_to_tmp_and_sees_its_package(self):
        # GTK ended the app while it loaded an icon: /tmp was read-only.
        command = linux_package_check.covering(
            "/tmp/work/bundle/PreppSuite", "/tmp/work", "/home/x", [self.root])
        covers = [command[i + 1] for i, word in enumerate(command) if word == "--tmpfs"]
        self.assertEqual(covers, ["/tmp", "/home/x", str(self.root)])
        last = max(i for i, word in enumerate(command) if word == "--tmpfs")
        self.assertGreater(command.index("--bind"), last)
        self.assertEqual(command[-1], "/tmp/work/bundle/PreppSuite")

    def test_the_sources_are_back_however_the_start_ends(self):
        sources = self.root / "src"
        sources.mkdir()
        (sources / "file").write_text("x")
        with linux_package_check.OutOfTheWay([sources]):
            self.assertFalse(sources.exists())
        self.assertEqual((sources / "file").read_text(), "x")
        with self.assertRaises(RuntimeError):
            with linux_package_check.OutOfTheWay([sources]):
                raise RuntimeError
        self.assertEqual((sources / "file").read_text(), "x")
        # Stopped from outside, as ssh or a restart of the run does it.
        run = subprocess.Popen([sys.executable, "-B", "-c", (
            "import sys, time; sys.path.insert(0, sys.argv[1])\n"
            "import linux_package_check as check\n"
            "with check.OutOfTheWay([sys.argv[2]]):\n"
            "    print('weg', flush=True); time.sleep(60)")
            , str(TOOL), str(sources)], stdout=subprocess.PIPE)
        self.assertEqual(run.stdout.readline(), b"weg\n")
        self.assertFalse(sources.exists())
        run.send_signal(signal.SIGTERM)
        run.wait(30)
        run.stdout.close()
        self.assertEqual((sources / "file").read_text(), "x")

    def test_the_build_gives_every_plugin_the_path_before_it_is_added(self):
        cmake = (TOOL.parent / "preppsuite_flutter/linux/CMakeLists.txt").read_text()
        plugins = cmake.index("\ninclude(flutter/generated_plugins.cmake)")
        for line in ('\nset(CMAKE_BUILD_WITH_INSTALL_RPATH TRUE)',
                     '\nset(CMAKE_INSTALL_RPATH "$ORIGIN")'):
            self.assertIn(line, cmake[:plugins])


@unittest.skipIf(sys.platform == "win32", "needs bash")
class PdfiumProvenanceTest(unittest.TestCase):
    """tool/pdfium_provenance.sh sees every PDFium in a package (#513)."""

    GOOD = b"\x7fELF" + b"FPDF_InitLibrary\0Chrom Serif OT\0" * 40
    OLD = b"\x7fELF" + b"FPDF_InitLibrary\0 2022 Chrom Serif OT\0"

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)
        (self.root / "tool").mkdir()
        shutil.copy(TOOL / "pdfium_provenance.sh", self.root / "tool")
        good = hashlib.sha256(self.GOOD).hexdigest()
        (self.root / "tool/pdfium_provenance.txt").write_text(
            "release\tchromium/1\n" + "".join(
                f"lib\t{platform}\ta.tgz\t0\tlib\t{good}\n"
                for platform in ("linux-x64", "windows-x64", "android-arm64")))

    def tearDown(self):
        self.dir.cleanup()

    def check(self, name, files):
        package = self.root / name
        if name.endswith(".tar.gz"):
            with tarfile.open(package, "w:gz") as tar:
                for path, data in files.items():
                    entry = tarfile.TarInfo(path)
                    entry.size = len(data)
                    tar.addfile(entry, io.BytesIO(data))
        else:
            with zipfile.ZipFile(package, "w") as archive:
                for path, data in files.items():
                    archive.writestr(path, data)
        run = subprocess.run(
            ["bash", str(self.root / "tool/pdfium_provenance.sh"), str(package)],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, check=False)
        return run.returncode, run.stdout

    # The app names PDFium's functions without containing it.
    APP = {"x/lib/libapp.so": b"\x7fELF FPDF_InitLibrary pdfium"}

    def test_the_checked_one_alone_passes(self):
        code, said = self.check("a-linux-x64.tar.gz", {
            **self.APP, "x/lib/libpdfium.so": self.GOOD})
        self.assertEqual((code, said.count("stimmt")), (0, 1), said)

    def test_a_second_one_is_found_under_any_name(self):
        for name in ("libpdfium_printing.so", "libplugin.so", "plugin.bin"):
            with self.subTest(name):
                code, said = self.check("a-linux-x64.tar.gz", {
                    **self.APP, "x/lib/libpdfium.so": self.GOOD, f"x/lib/{name}": self.OLD})
                self.assertEqual(code, 1, said)
                self.assertIn(f"WEICHT AB ({name})", said)

    def test_windows_prints_through_a_copy_of_the_same_one(self):
        code, said = self.check("a-windows-x64.zip", {
            "pdfium.dll": self.GOOD, "pdfium_printing.dll": self.GOOD})
        self.assertEqual((code, said.count("stimmt")), (0, 2), said)
        code, said = self.check("a-windows-x64.zip", {
            "pdfium.dll": self.GOOD, "pdfium_printing.dll": self.OLD})
        self.assertEqual(code, 1, said)

    def test_a_package_without_the_expected_one_is_refused(self):
        code, _ = self.check("a-linux-x64.tar.gz", self.APP)
        self.assertEqual(code, 1)

    def test_an_apk_is_searched_outside_its_libraries_too(self):
        good = {"lib/arm64-v8a/libpdfium.so": self.GOOD}
        code, said = self.check("a.apk", good)
        self.assertEqual((code, said.count("stimmt")), (0, 1), said)
        for extra in ("lib/arm64-v8a/libother.so", "assets/blob"):
            code, said = self.check("a.apk", {**good, extra: self.OLD})
            self.assertEqual(code, 1, said)


class PackagePathTest(unittest.TestCase):
    """tool/package_path_check.py finds the builder's folder (#518)."""

    NAME = "erikamuster"
    MAC = f"/Users/{NAME}/src/a.cpp".encode()
    LINUX = f"\0/home/{NAME}/src/a.cpp\0".encode()

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)

    def tearDown(self):
        self.dir.cleanup()

    def check(self, name, data):
        path = self.root / name
        path.write_bytes(data)
        with contextlib.redirect_stdout(io.StringIO()) as said:
            code = package_path_check.check(path)
        self.assertNotIn(self.NAME, said.getvalue())
        return code, said.getvalue()

    @staticmethod
    def zipped(files, compression=zipfile.ZIP_DEFLATED):
        buffer = io.BytesIO()
        with zipfile.ZipFile(buffer, "w", compression) as archive:
            for name, data in files.items():
                archive.writestr(name, data)
        return buffer.getvalue()

    @staticmethod
    def tarred(files):
        buffer = io.BytesIO()
        with tarfile.open(fileobj=buffer, mode="w") as archive:
            for name, data in files.items():
                entry = tarfile.TarInfo(name)
                entry.size = len(data)
                archive.addfile(entry, io.BytesIO(data))
        return buffer.getvalue()

    def test_every_way_to_write_it_is_found_in_raw_bytes(self):
        noise = bytes(range(256)) * 20
        for path in (self.MAC, self.LINUX, b"-I" + self.MAC,
                     f"C:\\Users\\{self.NAME}\\a".encode(),
                     f"c:\\\\users\\\\{self.NAME}\\\\a".encode(),
                     self.MAC.decode().encode("utf-16-le"),
                     self.LINUX.decode().encode("utf-16-le"),
                     f"C:\\Users\\{self.NAME}\\a".encode("utf-16-le")):
            with self.subTest(path):
                code, said = self.check("lib.so", noise + path + noise)
                self.assertEqual(code, 1)
                self.assertIn("1-mal", said)

    def test_it_is_found_however_deep_it_is_packed(self):
        inner = self.zipped({"lib/a.so": self.MAC, "b.txt": b"x"})
        for name, data in (
                ("a.apk", inner),
                ("a-macos.zip", self.zipped({"deep.jar": inner}, zipfile.ZIP_STORED)),
                ("a.tar.gz", gzip.compress(self.tarred({"x/lib/a.so": self.LINUX}))),
                ("a.tar.xz", lzma.compress(self.tarred({"x/a.zip": inner}))),
                ("a.zip", self.zipped({"assets/p.xz": lzma.compress(self.MAC)})),
                ("NOTICES.Z", gzip.compress(self.LINUX))):
            with self.subTest(name):
                code, said = self.check(name, data)
                self.assertEqual(code, 1)
                # Once: not again in the bytes of the archive around it.
                self.assertIn("1-mal", said)

    def test_a_name_in_the_archive_counts_and_is_not_repeated(self):
        code, said = self.check(
            "a.tar.gz", gzip.compress(self.tarred({f"/home/{self.NAME}/a.txt": b"x"})))
        self.assertEqual(code, 1)
        self.assertIn("<Name>", said)

    def test_a_clean_package_passes(self):
        code, _ = self.check("a.zip", self.zipped({
            "lib/libapp.so": b"package:app/features/home/presentation/home.dart",
            "b.so": b"translate/build/a.cpp /home/ /usr/lib/x"}))
        self.assertEqual(code, 0)

    def test_an_exception_holds_for_its_file_and_its_path_alone(self):
        jitpack = b"\0/home/jitpack/build/a.cpp\0"
        code, said = self.check("a.zip", self.zipped(
            {"lib/arm64-v8a/libtesseract.so": jitpack}))
        self.assertEqual(code, 0)
        self.assertIn("ausgenommen", said)
        self.assertEqual(self.check("a.zip", self.zipped({"lib/libb.so": jitpack}))[0], 1)
        self.assertEqual(self.check("a.zip", self.zipped(
            {"lib/libtesseract.so": jitpack + self.LINUX}))[0], 1)
        runner = b"/Users/runner/work/pdfium-binaries/pdfium-binaries/pdfium/out/obj/a.o"
        app = "Payload/Runner.app"
        self.assertEqual(self.check("a.ipa", self.zipped(
            {f"{app}/Frameworks/PDFium.framework/PDFium": runner}))[0], 0)
        self.assertEqual(self.check("a.ipa", self.zipped({f"{app}/Runner": runner}))[0], 1)
        registrant = b"file:///home/test/x/.dart_tool/flutter_build/dart_plugin_registrant.dart"
        self.assertEqual(self.check("a.zip", self.zipped({"lib/libapp.so": registrant}))[0], 0)
        self.assertEqual(self.check("a.zip", self.zipped({"lib/libapp.so": registrant.replace(
            b"/test/", f"/{self.NAME}/".encode())}))[0], 1)

    def test_what_cannot_be_read_does_not_pass(self):
        broken = self.zipped({"a": b"x" * 5000})
        self.assertEqual(self.check("a.zip", broken[:-40])[0], 2)
        self.assertEqual(self.check("a.zst", b"\x28\xb5\x2f\xfd rest")[0], 2)
        (self.root / "leer").mkdir()
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(package_path_check.check(self.root / "leer"), 2)
            self.assertEqual(package_path_check.check(self.root / "fehlt.zip"), 2)

    def test_nothing_is_uploaded_before_the_look(self):
        for script, upload in (("ios_testflight.sh", 'step "Hochladen zu'),
                               ("macos_appstore.sh", 'step "Prüfung bei Apple"'),
                               ("release.sh", 'step "Prüfsummen"')):
            with self.subTest(script):
                text = (TOOL / script).read_text()
                self.assertIn("package_path_check.py", text[:text.index(upload)])

    def test_the_translator_is_built_without_the_builders_folder(self):
        native = TOOL.parent / "preppsuite_flutter/native/translate"
        cmake = (native / "CMakeLists.txt").read_text()
        # Before the engine is added, or its files do not get it.
        self.assertIn("-ffile-prefix-map=${CMAKE_CURRENT_SOURCE_DIR}=",
                      cmake[:cmake.index('add_subdirectory("${BERGAMOT_SOURCE}"')])

    @unittest.skipUnless(sys.platform == "darwin", "needs the Mac's linker and codesign")
    def test_a_mac_app_is_signed_without_its_debug_references(self):
        source = self.root / "Users" / self.NAME
        source.mkdir(parents=True)
        app = self.root / "Probe.app/Contents"
        library = app / "Frameworks/zstandard_macos.framework/Versions/A/zstandard_macos"
        library.parent.mkdir(parents=True)
        (library.parents[1] / "Current").symlink_to("A")
        (library.parents[2] / "zstandard_macos").symlink_to("Versions/Current/zstandard_macos")
        (library.parent / "Resources").mkdir()
        (library.parents[2] / "Resources").symlink_to("Versions/Current/Resources")
        plist = ('<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleExecutable'
                 "</key><string>%s</string><key>CFBundleIdentifier</key><string>%s</string>"
                 "</dict></plist>")
        (library.parent / "Resources/Info.plist").write_text(
            plist % ("zstandard_macos", "org.example.zstd"))
        (app / "MacOS").mkdir()
        (app / "Info.plist").write_text(plist % ("Probe", "org.example.probe"))
        (source / "zstd.c").write_text(
            "int ZSTD_decompress(void){return 1;} int ZSTD_compressBound(void){return 1;}"
            "int ZSTD_getFrameContentSize(void){return 1;}")
        (source / "main.c").write_text("int main(void){return 0;}")
        # Compiled and linked in two steps: the linker refers to the .o.
        for name, extra, target in (
                ("zstd", ["-dynamiclib", "-install_name",
                          "@rpath/zstandard_macos.framework/Versions/A/zstandard_macos"], library),
                ("main", [], app / "MacOS/Probe")):
            subprocess.run(["xcrun", "clang", "-g", "-c", str(source / f"{name}.c"),
                            "-o", str(source / f"{name}.o")], check=True)
            subprocess.run(["xcrun", "clang", *extra, str(source / f"{name}.o"),
                            "-o", str(target)], check=True)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(package_path_check.check(app.parent), 1)
        signed = subprocess.run([str(TOOL / "macos_sign.sh"), str(app.parent), "--allow-ad-hoc"],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
                                check=False)
        self.assertEqual(signed.returncode, 0, signed.stdout)
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(package_path_check.check(app.parent), 0)


if __name__ == "__main__":
    unittest.main(verbosity=1)
