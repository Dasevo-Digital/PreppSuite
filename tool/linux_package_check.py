#!/usr/bin/env python3
"""Does the packed Linux app hold together away from where it was built? (#515, #534)

Until 3.2.0 every Linux package started on its build machine only: a
library in lib/ looked for its neighbour in the build tree of that machine
and nowhere else, and the loader gave up before the first window. The
start test could not see it, because it runs from the sources, on the one
machine where that path exists.

So this takes the archive that goes out, unpacks it in a folder of its own
and looks at it there:

  * no library may carry an absolute search path, or an empty one (the
    loader reads that as "the current folder"), and every library that
    needs another one of the package has to find it by its own path.
    Reads the ELF files itself and runs anywhere, on the Mac too.
  * no file may ask for a newer C or C++ library than NEWEST below. What
    is built here is linked against the build machine's, and one function
    that has a new version there keeps the file from loading on every
    older system.
  * --loader asks the system's loader where each library is taken from:
    nothing in the package may be missing, or come from outside it.
    Linux on x86-64 only.
  * --start starts the packed program in the Wayland session given by
    WAYLAND_DISPLAY and waits for its window, which it only shows after
    its first frame. With --hide <folder> (repeatable) that folder is out
    of reach meanwhile. Where bubblewrap works -- wherever WebKitGTK is
    installed -- it is covered up for the started program alone, along
    with the whole home folder, and nothing on the machine changes.
    Elsewhere the folder is renamed and named back however this ends.
    The program gets an empty home and no session bus: it reads and
    writes nothing of the account it runs under.

Usage:
  tool/linux_package_check.py <PreppSuite-…-linux-x64.tar.gz>
  tool/linux_package_check.py <archive> --loader --start --hide <sources>
"""

import argparse
import os
import re
import shutil
import signal
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path

PROGRAM = "PreppSuite"
START_LIMIT = 120  # seconds until the window has to be there
STAY = 5  # seconds it then has to stay

# The newest system libraries a file in the package may ask for (#534).
# glibc 2.38 is what the program itself needs: the headers of the build
# machine turn strtoll and its like into functions of that version. libstdc++ is held to GCC 13, of the same summer of 2023.
# Ubuntu 24.04 has glibc 2.39 and Debian 13 has 2.41, both with GCC 14's
# libstdc++, so both load everything below. The translator of 3.2.0 asks
# for 2.43 and loads on neither, which the app does not say: it only has no
# translator. A higher number here gives up systems.
NEWEST = {"GLIBC": (2, 38), "GLIBCXX": (3, 4, 32), "CXXABI": (1, 3, 14)}
# Versions with a name instead of a number, all older than those above.
NAMED = {"GLIBC_ABI_DT_RELR"}

DT_NEEDED, DT_STRTAB, DT_RPATH, DT_RUNPATH = 1, 5, 15, 29
DT_VERNEED, DT_VERNEEDNUM = 0x6ffffffe, 0x6fffffff
VER_FLG_WEAK = 2
PT_LOAD, PT_DYNAMIC, PT_INTERP = 1, 2, 3


class Elf:
    """What the loader reads of an ELF file: what it needs, in which
    version, and where it looks."""

    def __init__(self, path):
        data = Path(path).read_bytes()
        if data[4] != 2 or data[5] != 1:
            raise ValueError(f"{Path(path).name}: kein 64-Bit-ELF")
        offset, = struct.unpack_from("<Q", data, 32)
        size, count = struct.unpack_from("<HH", data, 54)
        segments = [struct.unpack_from("<IIQQQQQQ", data, offset + i * size)
                    for i in range(count)]
        self.interpreter = None
        dynamic = []
        for kind, _, start, _, _, length, _, _ in segments:
            if kind == PT_INTERP:
                self.interpreter = data[start:start + length].rstrip(b"\0").decode()
            if kind == PT_DYNAMIC:
                for at in range(start, start + length, 16):
                    tag, value = struct.unpack_from("<qQ", data, at)
                    if tag == 0:
                        break
                    dynamic.append((tag, value))

        def in_file(address):
            for kind, _, start, virtual, _, length, _, _ in segments:
                if kind == PT_LOAD and virtual <= address < virtual + length:
                    return address - virtual + start
            raise ValueError(f"{Path(path).name}: Zeichenkettentabelle nicht gefunden")

        strings = next((in_file(v) for t, v in dynamic if t == DT_STRTAB), 0)

        def text(value):
            return data[strings + value:data.index(b"\0", strings + value)].decode()

        self.needed = [text(v) for t, v in dynamic if t == DT_NEEDED]
        # One entry per folder, the empty ones kept: they mean something.
        self.search = [folder for t, v in dynamic if t in (DT_RPATH, DT_RUNPATH)
                       for folder in text(v).split(":")]
        # The versions of other libraries' functions. A weak one is only
        # wished for, and the loader goes on without it.
        self.versions = set()
        at = next((in_file(v) for t, v in dynamic if t == DT_VERNEED), 0)
        for _ in range(next((v for t, v in dynamic if t == DT_VERNEEDNUM), 0)):
            _, count, _, first, following = struct.unpack_from("<HHIII", data, at)
            entry = at + first
            for _ in range(count):
                _, flags, _, name, step = struct.unpack_from("<IHHII", data, entry)
                if not flags & VER_FLG_WEAK:
                    self.versions.add(text(name))
                entry += step
            at += following


def is_elf(path):
    with open(path, "rb") as file:
        return file.read(4) == b"\x7fELF"


def elf_files(bundle):
    return sorted(p for p in Path(bundle).rglob("*")
                  if p.is_file() and not p.is_symlink() and is_elf(p))


def check_search_paths(bundle):
    """What is wrong with the libraries' own search paths, a line each."""
    bundle = Path(bundle).resolve()
    files = elf_files(bundle)
    own = {p.name for p in files}
    problems = []
    if not (bundle / PROGRAM).is_file():
        problems.append(f"{PROGRAM} fehlt im Paket")
    for path in files:
        name = path.relative_to(bundle)
        elf = Elf(path)
        folders = []
        for entry in elf.search:
            if not entry:
                problems.append(f"{name}: leerer Eintrag im Suchpfad (aktueller Ordner)")
                continue
            relative = re.fullmatch(r"\$(?:ORIGIN|\{ORIGIN\})(/.*)?", entry)
            if not relative:
                # Not the path itself: it names the build machine's account.
                problems.append(f"{name}: Suchpfad außerhalb des Pakets "
                                f"({'absolut' if entry.startswith('/') else 'nicht $ORIGIN'})")
                continue
            folder = Path(os.path.normpath(str(path.parent) + (relative[1] or "")))
            if folder != bundle and bundle not in folder.parents:
                problems.append(f"{name}: Suchpfad {entry} führt aus dem Paket hinaus")
                continue
            folders.append(folder)
        for needed in elf.needed:
            if "/" in needed:
                problems.append(f"{name}: braucht {Path(needed).name} an einem festen Ort")
            elif needed in own and not any((f / needed).is_file() for f in folders):
                problems.append(f"{name}: findet {needed} aus dem Paket nicht")
    return problems


def check_versions(bundle):
    """Which files ask for a newer system library than NEWEST, a line each."""
    bundle = Path(bundle).resolve()
    problems = []
    for path in elf_files(bundle):
        for version in sorted(Elf(path).versions - NAMED):
            library, _, number = version.partition("_")
            if library not in NEWEST:
                continue
            limit = NEWEST[library]
            if (re.fullmatch(r"\d+(\.\d+)*", number)
                    and tuple(map(int, number.split("."))) <= limit):
                continue
            problems.append(f"{path.relative_to(bundle)}: verlangt {version}, "
                            f"erlaubt ist {library}_{'.'.join(map(str, limit))}")
    return problems


def loader_problems(name, output, bundle, own):
    """What the loader's list for one file says about the package's libraries."""
    problems = []
    for line in output.splitlines():
        if re.search(r"version `[^']+' not found", line):
            # Built against a newer system than this one: it will not load.
            problems.append(f"{name}: braucht {line.split('version ', 1)[1].split(' (')[0]}")
            continue
        match = re.match(r"\s*(\S+) => (.*?)(?: \(0x[0-9a-f]+\))?\s*$", line)
        if not match or Path(match[1]).name not in own:
            continue
        library, found = match[1], match[2]
        if found == "not found":
            problems.append(f"{name}: der Lader findet {library} nicht")
        elif Path(bundle).resolve() not in Path(found).resolve().parents:
            problems.append(f"{name}: der Lader nimmt {library} von außerhalb des Pakets")
    return problems


def check_loader(bundle):
    """Asks the system's own loader, for the program and every library."""
    bundle = Path(bundle).resolve()
    files = elf_files(bundle)
    own = {p.name for p in files}
    interpreter = Elf(bundle / PROGRAM).interpreter
    environment = {k: v for k, v in os.environ.items() if not k.startswith("LD_")}
    environment["LD_TRACE_LOADED_OBJECTS"] = "1"
    problems, absent = [], set()
    for path in files:
        name = path.relative_to(bundle)
        run = subprocess.run([interpreter, str(path)], env=environment, cwd="/",
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             text=True, check=False)
        if run.returncode != 0 or "=>" not in run.stdout and Elf(path).needed:
            problems.append(f"{name}: der Lader lehnt die Datei ab: "
                            f"{(run.stdout.strip().splitlines() or ['ohne Meldung'])[-1]}")
        problems += loader_problems(name, run.stdout, bundle, own)
        absent |= {m[1] for m in re.finditer(r"(\S+) => not found", run.stdout)
                   if m[1] not in own}
    if absent:
        # The system's, not the package's: this machine lacks them.
        print(f"  Auf diesem Rechner nicht installiert: {', '.join(sorted(absent))}")
    return problems


def bubblewrap_works():
    return shutil.which("bwrap") is not None and subprocess.run(
        ["bwrap", "--ro-bind", "/", "/", "--tmpfs", "/home", "true"],
        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        check=False).returncode == 0


def covering(program, work, home, hide):
    """The command that starts `program` with folders covered for it alone.

    Everything else is there to read, /tmp to write but empty: GTK keeps
    files there while it loads an icon, and ends the program if it cannot.
    `work` comes last, because the unpacked package may lie under a cover.
    """
    command = ["bwrap", "--die-with-parent", "--ro-bind", "/", "/",
               "--dev-bind", "/dev", "/dev"]
    for folder in ["/tmp", home, *(Path(f).resolve() for f in hide)]:
        command += ["--tmpfs", str(folder)]
    return command + ["--bind", str(work), str(work), "--chdir", "/", str(program)]


class OutOfTheWay:
    """Folders renamed for the length of a `with`, and named back after it.

    A signal that ends the script comes in as an exception, so the way back
    is taken then as well.
    """

    def __init__(self, folders):
        self.folders = [Path(f) for f in folders]
        self.moved = []
        self.before = {}

    def __enter__(self):
        def stop(number, _):
            raise SystemExit(128 + number)

        for number in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT):
            self.before[number] = signal.signal(number, stop)
        try:
            for folder in self.folders:
                aside = folder.with_name(folder.name + ".verdeckt")
                if aside.exists():
                    raise SystemExit(f"{aside.name} liegt schon neben {folder.name}")
                self.moved.append((folder, aside))
                folder.rename(aside)
        except BaseException:
            self.__exit__()
            raise
        return self

    def __exit__(self, *_):
        while self.moved:
            folder, aside = self.moved.pop()
            if aside.exists() and not folder.exists():
                aside.rename(folder)
        for number, handler in self.before.items():
            signal.signal(number, handler)


def children(pid):
    try:
        return [int(c) for c in
                Path(f"/proc/{pid}/task/{pid}/children").read_text().split()]
    except OSError:
        return []


def running_app(pid):
    """What the program below `pid` has mapped, once the app is loaded.

    The started process may be bubblewrap, and the program its child; the
    one that has the app itself, libapp.so, is the one meant.
    """
    waiting = [pid]
    while waiting:
        current = waiting.pop()
        try:
            maps = Path(f"/proc/{current}/maps").read_text()
        except OSError:
            maps = ""
        if "/libapp.so" in maps:
            return maps
        waiting += children(current)
    return None


def foreign_libraries(maps, bundle, own):
    """The package's libraries that a running program took from elsewhere."""
    foreign = set()
    for line in maps.splitlines():
        path = line.split(None, 5)[5] if len(line.split(None, 5)) == 6 else ""
        if Path(path).name in own and Path(bundle) not in Path(path).parents:
            foreign.add(Path(path).name)
    return sorted(foreign)


def check_start(bundle, work, hide):
    """Starts the packed program and waits for its window."""
    bundle, work = Path(bundle).resolve(), Path(work).resolve()
    program = bundle / PROGRAM
    display = os.environ.get("WAYLAND_DISPLAY", "")
    if display and not display.startswith("/"):
        display = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), display)
    if not display or not Path(display).exists():
        return ["keine Wayland-Sitzung (WAYLAND_DISPLAY, XDG_RUNTIME_DIR)"]
    runtime = work / "runtime"
    runtime.mkdir(mode=0o700)
    home = Path.home()
    covered = bubblewrap_works()
    if not covered:
        home = work / "home"
        home.mkdir()
    environment = {
        "PATH": "/usr/bin:/bin",
        "HOME": str(home),
        "LANG": os.environ.get("LANG", "C.UTF-8"),
        "XDG_RUNTIME_DIR": str(runtime),
        "WAYLAND_DISPLAY": display,
        "GDK_BACKEND": "wayland",
        # The program's own words with the desktop: its window shows there.
        "WAYLAND_DEBUG": "client",
        # No keyring, no portal: a desktop without them starts the app too.
        "DBUS_SESSION_BUS_ADDRESS": "unix:path=/nonexistent",
        "NO_AT_BRIDGE": "1",
    }
    if "LIBGL_ALWAYS_SOFTWARE" in os.environ:
        environment["LIBGL_ALWAYS_SOFTWARE"] = os.environ["LIBGL_ALWAYS_SOFTWARE"]
    command = covering(program, work, home, hide) if covered else [str(program)]
    log = work / "start.log"
    with OutOfTheWay([] if covered else hide), open(log, "wb") as output:
        process = subprocess.Popen(command, env=environment, cwd="/", stdout=output,
                                   stderr=subprocess.STDOUT, start_new_session=True)
        try:
            problems = watch(process, bundle, log)
        finally:
            try:
                os.killpg(process.pid, signal.SIGTERM)
                process.wait(10)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait()
            except ProcessLookupError:
                process.wait()
    if problems:
        said = [line for line in log.read_text(errors="replace").splitlines()
                if not re.match(r"\[ *\d+[.:]", line)]
        print("\n".join(f"  | {line}" for line in said[-20:]))
    else:
        how = "Ordner für das Programm verdeckt" if covered else "Ordner umbenannt"
        print(f"  Fenster da, Programm läuft ({how})")
    return problems


def watch(process, bundle, log):
    own = {p.name for p in elf_files(bundle)}
    deadline = time.monotonic() + START_LIMIT
    while True:
        if process.poll() is not None:
            return [f"{PROGRAM} endet beim Start (Code {process.returncode})"]
        # The runner shows its window with the first frame Flutter has drawn.
        if re.search(rb"get_toplevel\(", log.read_bytes()):
            break
        if time.monotonic() > deadline:
            return [f"nach {START_LIMIT} s kein Fenster"]
        time.sleep(0.5)
    time.sleep(STAY)
    if process.poll() is not None:
        return [f"{PROGRAM} endet kurz nach dem Start (Code {process.returncode})"]
    maps = running_app(process.pid)
    if maps is None:
        return ["die App ist nicht geladen (libapp.so)"]
    return [f"{name} ist von außerhalb des Pakets geladen"
            for name in foreign_libraries(maps, bundle, own)]


def main(arguments):
    parser = argparse.ArgumentParser(description="Prüft das gepackte Linux-Archiv (#515).")
    parser.add_argument("archive")
    parser.add_argument("--loader", action="store_true")
    parser.add_argument("--start", action="store_true")
    parser.add_argument("--hide", action="append", default=[], metavar="ORDNER")
    options = parser.parse_args(arguments)
    work = Path(tempfile.mkdtemp(prefix="preppsuite-paket."))
    try:
        subprocess.run(["tar", "xzf", os.path.abspath(options.archive), "-C", str(work)],
                       check=True)
        found = sorted(p.parent for p in work.glob(f"*/bundle/{PROGRAM}"))
        if len(found) != 1:
            print("PAKET: kein <Ordner>/bundle/PreppSuite im Archiv")
            return 1
        bundle = found[0]
        steps = [("Suchpfade",
                  lambda: check_search_paths(bundle) + check_versions(bundle))]
        if options.loader:
            steps.append(("Lader", lambda: check_loader(bundle)))
        if options.start:
            steps.append(("Start", lambda: check_start(bundle, work, options.hide)))
        for title, step in steps:
            print(f"{title}:", flush=True)
            problems = step()
            if problems:
                print("\n".join(f"  FEHLER: {problem}" for problem in problems))
                print(f"PAKET-{title.upper()}: FEHLGESCHLAGEN")
                return 1
            print(f"PAKET-{title.upper()}: BESTANDEN", flush=True)
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
