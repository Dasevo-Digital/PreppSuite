#!/usr/bin/env python3
"""The device half of the release gate: run the native integration tests on
an iPhone simulator and write down that it happened.

    tool/release_device_check.py <release folder>

`tool/pre_release_check.sh` runs everything that needs no device. Every
`*_test.dart` in `preppsuite_flutter/integration_test/` is run separately;
together they check the Swift side of the storage bridge, the photo vault,
the archive reader, the web view and the other native app paths. Nothing else
notices if there is nobody on the other end of a channel. There is no runner
on Gitea to do this (#79), so it is done here, before a release, and the folder
gets a protocol that says so:

    GERAETETEST-v<version>.txt   summary, uploaded with the release
    geraetetest-v<version>.log   the full output, stays on this machine

The log stays because it carries absolute paths of this machine, which have
no business on a public release page. The summary carries none.

Only the simulator, never this Mac: `flutter test -d macos` would build and
start the app under its production identifier, next to the household's real
data. The simulator has its own container and nothing in it is anybody's.

Exits non-zero when a test failed, and writes the protocol either way: a
failed run is a fact about the release as well.
"""

import datetime
import json
import queue
import re
import subprocess
import sys
import threading
import time
from pathlib import Path

# The watchdog's limits and its way of stopping a stuck run come from the
# runner the CI uses (#165); the device check had none (#353). Imported
# without a __pycache__ under tool/: release.sh wants the tree clean.
sys.dont_write_bytecode = True
from run_ios_integration import ATTEMPT_LIMIT, SILENCE_AFTER_BUILD, restart, stop

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "preppsuite_flutter"


def version():
    line = next(
        l for l in (APP / "pubspec.yaml").read_text().splitlines()
        if l.startswith("version:")
    )
    return line.split(":", 1)[1].strip().split("+")[0]


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def pick_simulator():
    inventory = json.loads(subprocess.check_output(
        ["xcrun", "simctl", "list", "devices", "available", "--json"], text=True
    ))
    phones = [
        (runtime, device)
        for runtime, devices in inventory["devices"].items()
        if ".iOS-" in runtime
        for device in devices
        if device.get("isAvailable") and device["name"].startswith("iPhone")
    ]
    if not phones:
        sys.exit("Kein iPhone-Simulator verfügbar. In Xcode eine iOS-Laufzeit installieren.")
    booted = [p for p in phones if p[1]["state"] == "Booted"]
    runtime, device = (booted or phones)[0]
    ios = runtime.rsplit(".", 1)[-1].replace("iOS-", "iOS ").replace("-", ".")
    return device, ios


def flutter_version():
    out = subprocess.check_output(["flutter", "--version", "--machine"], cwd=APP, text=True)
    return json.loads(out[out.index("{"):]).get("frameworkVersion", "?")


# zstandard_ios 1.5.0 copied its zstd sources in with a build phase and
# deleted them again in another ("Remove synced zstd"), so the next
# incremental build found its inputs gone -- every second build, exactly.
# third_party/zstandard_ios is patched not to delete them (#100), and since
# then this has not fired. Kept as a safety net for an upstream update that
# brings the phase back: one retry on exactly this message, nothing else.
_PLUGIN_RACE = "Build input file cannot be found"


def build_translator(log_path):
    """The simulator's translator framework, before the first test file
    builds the app (#374). The Runner only warns when it is missing, so a
    build without it would run every test and pass over the translator.
    Ninja rebuilds what changed; with nothing changed it takes seconds."""
    with log_path.open("w") as log:
        result = subprocess.run(
            [str(APP / "native" / "translate" / "build_ios.sh"), "iphonesimulator"],
            cwd=APP, stdout=log, stderr=subprocess.STDOUT,
        )
    if result.returncode != 0:
        sys.exit(f"Übersetzer für den Simulator ließ sich nicht bauen, siehe {log_path}")


# Written into the log under a file's attempt when the watchdog ended it,
# and read back by summarise().
_HUNG = "WAECHTER: ohne Antwort abgebrochen"


def run_watched(command, attempt_limit=ATTEMPT_LIMIT, silence=SILENCE_AFTER_BUILD):
    """Exit code and output of one `flutter test`, the code None when it hung.

    Under the same watchdog as tool/run_ios_integration.py (#353): the
    simulator now and then never finishes installing or starting the app,
    and `flutter test` then waits for ever -- the release with it. At most
    `attempt_limit` seconds in all, build included, and at most `silence`
    seconds without a line once the build is done.
    """
    process = subprocess.Popen(
        command, cwd=APP, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        start_new_session=True,
    )
    lines = queue.Queue()

    def pump():
        for line in process.stdout:
            lines.put(line)
        lines.put(None)

    threading.Thread(target=pump, daemon=True).start()
    output = []
    started = time.monotonic()
    built = False
    while True:
        wait = attempt_limit - (time.monotonic() - started)
        if built:
            wait = min(wait, silence)
        try:
            line = lines.get(timeout=max(wait, 0))
        except queue.Empty:
            stop(process)
            return None, b"".join(output).decode(errors="replace")
        if line is None:
            return process.wait(), b"".join(output).decode(errors="replace")
        output.append(line)
        if line.startswith(b"Xcode build done"):
            built = True


def run_tests(udid, log_path, started_here):
    """Each test file on its own, so one retry costs one file."""
    code = 0
    with log_path.open("w") as log:
        for test in sorted((APP / "integration_test").glob("*_test.dart")):
            for attempt in (1, 2):
                result, output = run_watched(
                    ["flutter", "test", "--no-pub", "--reporter", "json",
                     # The start test then insists on the translator
                     # (#374) instead of passing over a build without it.
                     "--dart-define=PREPPSUITE_EXPECT_TRANSLATOR=true",
                     str(test.relative_to(APP)), "-d", udid],
                )
                log.write(f"=== {test.name}, Versuch {attempt} ===\n{output}\n")
                if result is None:
                    log.write(_HUNG + "\n")
                    log.flush()
                    # A hang is the simulator's, so it is started afresh
                    # for the second try -- when this run booted it; one
                    # somebody else booted is not this script's to restart.
                    if started_here and attempt == 1:
                        restart(udid)
                    continue
                if result == 0 or _PLUGIN_RACE not in output:
                    break
            code = code or (1 if result is None else result)
    return code, log_path.read_text(errors="replace")


def summarise(output):
    """Each test with its outcome, from the JSON reporter's events.

    The reporter emits one JSON object per line: `testStart` names a test,
    `testDone` gives its result and whether it was skipped. Only the test
    file's own name and the test's name are taken over -- never a path,
    never a stack. Each file is judged by its last attempt, so a build the
    plugin broke and the retry fixed does not count twice.
    """
    attempts = {}
    for file, text in re.findall(
        r"^=== (\S+_test\.dart), Versuch \d ===\n(.*?)(?=^=== |\Z)",
        output, flags=re.M | re.S,
    ):
        attempts[file] = text  # the later attempt replaces the earlier
    seen = {}
    for file, text in attempts.items():
        names, done = {}, 0
        for line in text.splitlines():
            if not line.startswith("{"):
                continue
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if event.get("type") == "testStart":
                test = event["test"]
                # Loading a file and the setUpAll/tearDownAll hooks are
                # reported as tests too; they are not what was checked.
                if test.get("url") is None and not test["name"].startswith("loading"):
                    continue
                if test["name"].startswith(("loading ", "(")):
                    continue
                names[test["id"]] = test["name"]
            elif event.get("type") == "testDone" and event["testID"] in names:
                done += 1
                name = f"{file}: {names[event['testID']]}"
                if event.get("skipped"):
                    seen[name] = "übersprungen"
                else:
                    seen[name] = "ok" if event["result"] == "success" else "FEHLER"
        if _HUNG in text:
            seen[f"{file}: (hing, vom Wächter abgebrochen)"] = "FEHLER"
        elif done == 0:
            seen[f"{file}: (ließ sich nicht starten)"] = "FEHLER"
    return seen


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    folder = Path(sys.argv[1]).expanduser()
    folder.mkdir(parents=True, exist_ok=True)
    v = version()

    build_translator(folder / f"geraetetest-uebersetzer-v{v}.log")
    device, ios = pick_simulator()
    udid = device["udid"]
    started_here = device["state"] != "Booted"
    try:
        if started_here:
            subprocess.run(["xcrun", "simctl", "boot", udid], check=True)
        subprocess.run(["xcrun", "simctl", "bootstatus", udid, "-b"],
                       check=True, stdout=subprocess.DEVNULL)
        # A simulator that was already running may still have a test app
        # open from an earlier run, with a photo or a sheet in front. The
        # app under test then starts behind it, draws no frames and its
        # test waits for ever -- 2.5.8's first run hung half an hour on
        # the backup test that way. Closed first, best effort.
        for bundle in ("de.dasevo.preppsuite", "de.dasevo.photovault.test"):
            subprocess.run(["xcrun", "simctl", "terminate", udid, bundle],
                           check=False, stdout=subprocess.DEVNULL,
                           stderr=subprocess.DEVNULL)
        code, output = run_tests(udid, folder / f"geraetetest-v{v}.log", started_here)
    finally:
        if started_here:
            subprocess.run(["xcrun", "simctl", "shutdown", udid], check=False)

    results = summarise(output)
    # Skipped is not failed: one archive test needs a real Kiwix file and
    # says so. It is listed, so nobody reads "all passed" as "all ran".
    passed = code == 0 and results and all(o != "FEHLER" for o in results.values())
    stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")
    lines = [
        f"PreppSuite {v} – Gerätetest",
        "",
        f"Ergebnis:   {'BESTANDEN' if passed else 'NICHT BESTANDEN'}",
        f"Zeitpunkt:  {stamp}",
        f"Stand:      {git('describe', '--tags', '--always', '--dirty')} ({git('rev-parse', 'HEAD')})",
        f"Gerät:      {device['name']}, {ios} (Simulator)",
        f"Flutter:    {flutter_version()}",
        f"Tests:      {sum(o == 'ok' for o in results.values())} bestanden, "
        f"{sum(o == 'übersprungen' for o in results.values())} übersprungen, "
        f"{sum(o == 'FEHLER' for o in results.values())} fehlgeschlagen",
        "",
        "Geprüft werden die nativen Kanäle, die kein Unit-Test erreicht:",
        "Speicherbrücke, Foto-Tresor, Archivleser, Artikelansicht und",
        "Übersetzer (preppsuite_flutter/integration_test/).",
        "",
    ] + [f"  [{o}] {name}" for name, o in results.items()]
    protocol = folder / f"GERAETETEST-v{v}.txt"
    protocol.write_text("\n".join(lines) + "\n")
    print(protocol.read_text())
    return 0 if passed else 1


if __name__ == "__main__":
    sys.exit(main())
