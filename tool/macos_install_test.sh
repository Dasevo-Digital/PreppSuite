#!/usr/bin/env bash
# Regression tests for tool/macos_install.sh (#477): an install from the
# Mac App Store is left alone, a leftover of root's stops the run before
# anything changes, and one that cannot be deleted no longer ends the run
# with the test app still to do.
#
# Runs against a folder of its own (PREPPSUITE_APPS_DIR), never against
# /Applications, and with a stub in place of macos_sign.sh.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/preppsuite-install-test.XXXXXX")
cleanup() { chmod -R u+w "$TEST_ROOT" 2>/dev/null; rm -rf "$TEST_ROOT"; }
trap cleanup EXIT

mkdir -p "$TEST_ROOT/repo/tool"
cp "$ROOT/tool/macos_install.sh" "$TEST_ROOT/repo/tool/"
printf '#!/usr/bin/env bash\nexit 0\n' >"$TEST_ROOT/repo/tool/macos_sign.sh"
chmod +x "$TEST_ROOT/repo/tool/macos_sign.sh"
INSTALL="$TEST_ROOT/repo/tool/macos_install.sh"
APPS="$TEST_ROOT/apps"

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

# A bundle with nothing in it but what the script reads.
make_bundle() {
  local app="$1" version="$2" id="${3:-de.dasevo.preppsuite}"
  mkdir -p "$app/Contents/MacOS"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string $id" \
    -c "Add :CFBundleName string PreppSuite" \
    -c "Add :CFBundleShortVersionString string $version" \
    "$app/Contents/Info.plist" >/dev/null
}
version_of() {
  /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$1/Contents/Info.plist"
}
snapshot() { (cd "$APPS" && find . | LC_ALL=C sort); }
# A folder rm cannot empty without an administrator, like the App Store's
# bundle owned by root.
make_undeletable() {
  mkdir -p "$1/Contents/locked"
  touch "$1/Contents/locked/file"
  chmod 555 "$1/Contents/locked"
}
reset_apps() {
  chmod -R u+w "$APPS" 2>/dev/null || true
  rm -rf "$APPS"
  mkdir -p "$APPS"
}
run_install() { PREPPSUITE_APPS_DIR="$APPS" bash "$INSTALL" "$@" 2>&1; }

make_bundle "$TEST_ROOT/source/PreppSuite.app" 9.9.9

# 1. An install from the Mac App Store: stopped, nothing changed.
reset_apps
make_bundle "$APPS/PreppSuite.app" 3.0.9
touch "$APPS/PreppSuite.app/Contents/_MASReceipt"
make_bundle "$APPS/PreppSuite Test.app" 3.0.9 de.dasevo.preppsuite.test
before=$(snapshot)
if output=$(run_install "$TEST_ROOT/source/PreppSuite.app"); then
  fail "an App Store install was replaced"
fi
grep -q 'Mac App Store' <<<"$output" || fail "no word of the App Store: $output"
grep -q -- '--app-store-ersetzen' <<<"$output" || fail "the way out is not named: $output"
[ "$(snapshot)" = "$before" ] || fail "the App Store case changed the folder"

# 2. A leftover of an earlier run that cannot be deleted: stopped before
#    anything changed, with the command that removes it.
reset_apps
make_bundle "$APPS/PreppSuite.app" 3.0.9
make_bundle "$APPS/PreppSuite.app.vorher" 3.0.8
make_undeletable "$APPS/PreppSuite.app.vorher"
before=$(snapshot)
if output=$(run_install "$TEST_ROOT/source/PreppSuite.app"); then
  fail "ran on with an undeletable leftover"
fi
grep -q 'sudo rm -rf' <<<"$output" || fail "no command for the leftover: $output"
# rm may empty part of a leftover of ours before it gives up (one of
# root's it cannot touch at all); the apps themselves must be as they were.
[ "$(snapshot | grep -v '\.vorher')" = "$(grep -v '\.vorher' <<<"$before")" ] ||
  fail "the leftover case changed the apps"

# 3. --app-store-ersetzen with a bundle that cannot be deleted: both apps
#    are replaced, and the old one is named at the end.
reset_apps
make_bundle "$APPS/PreppSuite.app" 3.0.9
touch "$APPS/PreppSuite.app/Contents/_MASReceipt"
make_undeletable "$APPS/PreppSuite.app"
make_bundle "$APPS/PreppSuite Test.app" 3.0.9 de.dasevo.preppsuite.test
output=$(run_install --app-store-ersetzen "$TEST_ROOT/source/PreppSuite.app") ||
  fail "replacing on request failed: $output"
[ "$(version_of "$APPS/PreppSuite.app")" = 9.9.9 ] || fail "app not replaced"
[ "$(version_of "$APPS/PreppSuite Test.app")" = 9.9.9 ] || fail "test app not replaced"
[ ! -e "$APPS/PreppSuite.app/Contents/_MASReceipt" ] || fail "store receipt still in the app"
grep -q "sudo rm -rf \"$APPS/PreppSuite.app.vorher\"" <<<"$output" ||
  fail "the leftover is not named: $output"
ls -d "$APPS"/.preppsuite-install.* >/dev/null 2>&1 && fail "staging folder left behind"

# 4. No App Store, no leftovers: replaced as before, nothing aside.
reset_apps
make_bundle "$APPS/PreppSuite.app" 3.0.9
make_bundle "$APPS/PreppSuite Test.app" 3.0.9 de.dasevo.preppsuite.test
output=$(run_install "$TEST_ROOT/source/PreppSuite.app") || fail "plain install failed: $output"
[ "$(version_of "$APPS/PreppSuite.app")" = 9.9.9 ] || fail "app not replaced"
[ "$(version_of "$APPS/PreppSuite Test.app")" = 9.9.9 ] || fail "test app not replaced"
[ ! -e "$APPS/PreppSuite.app.vorher" ] || fail "old app left aside"
grep -q 'Administratorrechten' <<<"$output" && fail "leftover reported without one: $output"

printf 'macos_install_test: ok\n'
