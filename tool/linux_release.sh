#!/usr/bin/env bash
# Runs on the Linux build machine (#125). Called by tool/release.sh with the
# directory the source archive was unpacked into and the version.
#
# Builds the translator library for Linux, the app, and the Linux package;
# runs the start test; then cross-builds the translator DLL the Windows
# build needs, because the Windows machine has no MinGW. Ends with
# ALLES-FERTIG on its own line, which is what the caller waits for.
set -euo pipefail

# Or LINUX-FEHLGESCHLAGEN, when a step stops the script. Without it the
# caller cannot tell a dead build from a slow one: 2.7.4's first Linux
# build died after five minutes on a download that timed out, and the
# caller waited out its full two hours (#227).
trap '[ $? -eq 0 ] || echo LINUX-FEHLGESCHLAGEN' EXIT

work="$1"
version="$2"
build_number="$3"

export PATH="$HOME/flutter/bin:$PATH"

# The translator's sources and the sqlite3 build hook's library come from
# GitHub, which drops connections from this network now and then: 2.7.4
# and 2.7.5 each lost a build to it (#227). And for minutes rather than
# seconds: on 4 November 2026 twice for five to ten, longer than three
# tries a minute apart, and 2.8.8 and 2.8.9 were each started again by
# hand (#280). Five tries, the wait doubling from a minute -- a quarter of
# an hour of waiting in all.
retry() {
  local attempt wait=60
  for attempt in 1 2 3 4 5; do
    "$@" && return 0
    [ "$attempt" = 5 ] && return 1
    echo "Versuch $attempt fehlgeschlagen, neuer Versuch in $wait s: $1"
    sleep "$wait"
    wait=$((wait * 2))
  done
}

cd "$work/src/preppsuite_flutter"
# Before the app, or CMake has nothing to bundle. Without it the run
# stops here (#280): it used to build on, and the start test failed a
# quarter of an hour later on the library it had never had. Stopped, it
# says LINUX-FEHLGESCHLAGEN at once, and `release.sh --resume` starts it
# again on fresh sources.
translator() { native/translate/build_linux.sh > "$work/translate-linux.log" 2>&1; }
retry translator || {
  echo "UEBERSETZER-LINUX: FEHLGESCHLAGEN"
  tail -n 20 "$work/translate-linux.log"
  exit 1
}
flutter pub get
# A start test run earlier in this folder leaves the debug kernel in the
# shared build/flutter_assets, and the release build copies it into the
# bundle: 2.7.5's rebuilt package carried 138 MB of it.
rm -rf build/flutter_assets build/linux/x64/release/bundle
retry flutter build linux --release --build-name "$version" --build-number "$build_number"

cd "$work"
rm -rf paket && mkdir -p paket/PreppSuite-x64
cp -a src/preppsuite_flutter/build/linux/x64/release/bundle paket/PreppSuite-x64/bundle
cd paket
tar czf "$work/PreppSuite-$version-linux-x64.tar.gz" PreppSuite-x64
# Listed into a file, not piped into head: under pipefail the early close
# of the pipe failed the script here and the Windows step below never ran.
tar tzf "$work/PreppSuite-$version-linux-x64.tar.gz" > "$work/inhalt.txt"
if grep -q 'kernel_blob.bin' "$work/inhalt.txt"; then
  echo "PAKET: enthält einen Debug-Kernel (kernel_blob.bin)"
  exit 1
fi
# The archive itself, unpacked somewhere else (#515): up to 3.2.0 a
# library in it looked for its neighbour under this machine's build tree,
# and the app started here and nowhere else. Stops the run.
package_check() {
  python3 "$work/src/tool/linux_package_check.py" \
    "$work/PreppSuite-$version-linux-x64.tar.gz" "$@"
}
package_check --loader

# The start test (#142): the package's native libraries, loaded for real
# in a running app. It needs a display; the build machine's own desktop
# session is used -- the user this runs as is signed in to it -- so no
# virtual one has to be installed. Without a session it is reported as
# not run, which the caller treats as a failure.
cd "$work/src/preppsuite_flutter"
runtime="/run/user/$(id -u)"
# And before it the packed program, on the same desktop, with the sources
# and the whole home folder out of its reach (#515): the start test runs
# from the sources, where every library is found whatever the package says.
if [ -S "$runtime/wayland-0" ]; then
  XDG_RUNTIME_DIR="$runtime" WAYLAND_DISPLAY=wayland-0 \
    package_check --start --hide "$work/src"
fi
# The app reads the desktop keyring before its first frame (it takes over
# the former identity's entry), and a locked keyring answers with an
# unlock dialog on that desktop -- the test then hangs without a word.
# Said in the log, and waited for, so the caller can tell somebody.
keyring_locked() {
  busctl --user call org.freedesktop.secrets \
    /org/freedesktop/secrets/aliases/default \
    org.freedesktop.DBus.Properties Get ss \
    org.freedesktop.Secret.Collection Locked 2>/dev/null | grep -q true
}
if keyring_locked; then
  echo "SCHLUESSELBUND-GESPERRT: auf dem Desktop entsperren, der Starttest wartet"
  while keyring_locked; do sleep 30; done
  echo "Schlüsselbund entsperrt"
fi
if [ -S "$runtime/wayland-0" ]; then
  if XDG_RUNTIME_DIR="$runtime" WAYLAND_DISPLAY=wayland-0 \
    flutter test integration_test/app_start_test.dart -d linux \
    > "$work/starttest.log" 2>&1; then
    echo "STARTTEST: BESTANDEN"
  else
    echo "STARTTEST: FEHLGESCHLAGEN"
    tail -n 40 "$work/starttest.log"
  fi
else
  echo "STARTTEST: NICHT GELAUFEN (keine Desktop-Sitzung)"
fi

native/translate/build_windows.sh > "$work/translate-win.log" 2>&1 || true
echo ALLES-FERTIG
