#!/usr/bin/env bash
# Builds every package of one release and checks it, in one run (#125).
#
#   tool/release.sh 2.4.6             build, test and checksum
#   tool/release.sh 2.4.6 --publish   … and create the release and upload
#   tool/release.sh 2.4.6 --publish-only   publish a folder built before, or
#                                     finish a publish that stopped: the
#                                     release stays a draft until every
#                                     file is up and read back (#353)
#   tool/release.sh 2.4.6 --resume    pick up a run that stopped while
#                                     waiting for Linux: the Mac, Android
#                                     and device-check results in the
#                                     upload folder are kept, the Linux
#                                     machine's run is waited for again --
#                                     or, where it ended without passing
#                                     its start test, started again on
#                                     fresh sources (#280).
#                                     With RELEASE_SKIP_REMOTE=1 it goes
#                                     straight to PDFium and checksums,
#                                     after a device check run again by hand
#
# Before it: the version is raised in pubspec.yaml, committed, tagged
# v<version> and pushed -- this script builds what the tag says and refuses
# a working tree that differs from it. The release text is written by hand
# into RELEASE-TEXT-v<version>.md in the upload folder; --publish takes it
# from there. The text names the device check's result, which only exists
# once the build has run -- so the usual order is a build without
# --publish, then the text, then --publish-only, which builds nothing and
# publishes what the folder holds after checking it against SHA256SUMS.txt.
#
# The machines and the upload target come from the environment, never from
# this file:
#   RELEASE_LINUX_HOST    ssh name of the Linux machine   (default TestKubuntu)
#   RELEASE_WINDOWS_HOST  ssh name of the Windows machine (default TestWindows)
#   RELEASE_DIR           upload folder (default ~/Desktop/PreppSuite-Release-v<version>-Upload)
#   RELEASE_API           https://<host>/api/v1/repos/<owner>/<repo>  (--publish)
#   RELEASE_TOKEN         access token for it                          (--publish)
#   RELEASE_SKIP_REMOTE   1 when the Linux and Windows machines cannot be
#                         reached and the household decided to release
#                         without them: macOS and Android only, every check
#                         on those still runs, and the release text has to
#                         say that Linux and Windows are missing
#   RELEASE_MAC_AD_HOC    1 for a Mac package signed ad hoc, as before
#                         #387: no Developer ID, no notarization, no data
#                         key on the Mac. Only when the household decided
#                         so; the release text has to say it.
#
# The Mac package is signed with the Developer ID in the login keychain,
# with its provisioning profile, and notarized (#387). Identity, profiles
# and the App Store Connect API key are checked before anything is built,
# so a missing one stops the run at once rather than after the Mac build.
#
# What it does, in the order that keeps the slow machines busy: the Linux
# build starts first and runs while the Mac builds macOS and Android and
# runs the device check in the iPhone simulator. Linux and Windows each
# run the start test (integration_test/app_start_test.dart) after their
# build, and a release whose start test did not pass is not published.
# Linux also starts the packed archive with its sources out of reach
# (tool/linux_package_check.py, #515). The Windows build needs
# the translator DLL the Linux machine cross-compiles, so it comes last.
set -euo pipefail

readonly ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly APP_DIR="$ROOT/preppsuite_flutter"

version="${1:-}"
publish=false
publish_only=false
resume=false
usage="Usage: $0 <version> [--publish|--publish-only|--resume]"
case "${2:-}" in
  "") ;;
  --publish) publish=true ;;
  --publish-only) publish=true publish_only=true ;;
  --resume) resume=true ;;
  *) echo "$usage" >&2; exit 2 ;;
esac
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "$usage" >&2
  exit 2
}

linux="${RELEASE_LINUX_HOST:-TestKubuntu}"
windows="${RELEASE_WINDOWS_HOST:-TestWindows}"
skip_remote=false
[ "${RELEASE_SKIP_REMOTE:-}" = 1 ] && skip_remote=true
out="${RELEASE_DIR:-$HOME/Desktop/PreppSuite-Release-v$version-Upload}"
tag="v$version"
log="$(mktemp -d)"
mac_ad_hoc=false
[ "${RELEASE_MAC_AD_HOC:-}" = 1 ] && mac_ad_hoc=true
if $mac_ad_hoc; then
  mac_zip="PreppSuite-$version-macos-local-ad-hoc.zip"
else
  mac_zip="PreppSuite-$version-macos.zip"
fi

step() { printf '\n== %s ==\n' "$*"; }
fail() { echo "FEHLER: $*" >&2; echo "Protokolle: $log" >&2; exit 1; }

# No package goes out that names the account it was built under (#518).
# Looked at as soon as a package is there, and once more before the upload:
# --publish-only takes a folder that somebody may have built before this.
no_build_paths() {
  step "Benutzerordner in den Paketen"
  python3 "$ROOT/tool/package_path_check.py" "$@" ||
    fail "Ein Paket nennt den Benutzerordner eines Build-Rechners (oben)"
}

# --- Publish ----------------------------------------------------------------
publish_release() {
  no_build_paths "$out"/PreppSuite-"$version"-* "$out/GERAETETEST-v$version.txt"
  step "Veröffentlichen"
  [ -f "$out/RELEASE-TEXT-v$version.md" ] || fail "RELEASE-TEXT-v$version.md fehlt"
  [ -n "${RELEASE_API:-}" ] && [ -n "${RELEASE_TOKEN:-}" ] ||
    fail "RELEASE_API und RELEASE_TOKEN setzen"
  # A draft first, released once every file listed in SHA256SUMS.txt is
  # read back intact; a stopped run is continued by --publish-only (#353).
  python3 "$ROOT/tool/release_publish.py" "$out" "$version" ||
    fail "Veröffentlichen abgebrochen; der Entwurf bleibt, --publish-only setzt ihn fort"
  step "Veröffentlicht"
}

if $publish_only; then
  [ -f "$out/SHA256SUMS.txt" ] || fail "$out/SHA256SUMS.txt fehlt – erst bauen"
  (cd "$out" && shasum -a 256 -c SHA256SUMS.txt) || fail "Prüfsummen stimmen nicht"
  publish_release
  exit 0
fi

# --- What is being built -------------------------------------------------
cd "$ROOT"
git rev-parse -q --verify "refs/tags/$tag" >/dev/null || fail "Tag $tag fehlt"
# A resumed run builds nothing more on this Mac; what it still sends out
# is the tag's own archive, whatever is checked out now.
if ! $resume; then
  [ "$(git rev-parse HEAD)" = "$(git rev-list -n 1 "$tag")" ] ||
    fail "HEAD ist nicht $tag – erst auschecken"
  # The whole repository, not only the app (#353): the root pubspec.yaml
  # carries the dependency overrides, pubspec.lock the resolved versions,
  # third_party/ the patched plugins and tool/ the scripts that build --
  # the Mac and Android packages from this working tree, Linux and Windows
  # from the tag. A change in any of them shipped different sources under
  # one tag. Tracked files count everywhere; untracked ones where a build
  # picks them up, so a local folder at the root stops nothing. A
  # pubspec_overrides.yaml is ignored by git but read by pub.
  [ -z "$(git status --porcelain --untracked-files=no)" ] &&
    [ -z "$(git status --porcelain -- preppsuite_flutter third_party tool pubspec.yaml pubspec.lock)" ] ||
    fail "Arbeitsverzeichnis nicht sauber"
  for overrides in pubspec_overrides.yaml preppsuite_flutter/pubspec_overrides.yaml; do
    [ ! -e "$overrides" ] || fail "$overrides liegt im Arbeitsverzeichnis"
  done
fi
line="$(git show "$tag:preppsuite_flutter/pubspec.yaml" | sed -n 's/^version:[[:space:]]*//p' | head -1)"
[ "${line%%+*}" = "$version" ] || fail "pubspec.yaml sagt $line, nicht $version"
build="${line#*+}"
[[ "$build" =~ ^[0-9]+$ ]] || fail "ungültige Build-Nummer in pubspec.yaml"

# What the Mac package needs, before anything is built: the Developer ID,
# its profiles for the app and for the test app tool/macos_install.sh
# makes of it, and the API key notarization signs in with (#387).
if ! $resume && ! $mac_ad_hoc; then
  step "Developer ID"
  developer_id="$ROOT/tool/macos_developer_id.py"
  python3 "$developer_id" identity >/dev/null || fail "kein Developer-ID-Zertifikat (RELEASE_MAC_AD_HOC=1 für ein Paket ohne)"
  for bundle_id in de.dasevo.preppsuite de.dasevo.preppsuite.test; do
    python3 "$developer_id" profile "$bundle_id" >/dev/null ||
      fail "kein Developer-ID-Profil für $bundle_id: python3 tool/macos_developer_id.py create-profile $bundle_id"
  done
  python3 "$developer_id" asc-key "$log" >/dev/null || fail "API-Schlüssel für die Notarisierung fehlt (docs/testflight.md)"
  rm -f "$log/AuthKey.p8"
  echo "Zertifikat, Profile und API-Schlüssel vorhanden"
fi

mkdir -p "$out"
archive="$log/src-$version.tar.gz"
git archive --format=tar.gz --prefix=src/ -o "$archive" "$tag"
# The scripts the two machines run come from the tag as well, like the
# sources they build (#353): a --resume after HEAD moved on, or a script
# changed and not committed, sent one that the tag never had.
git show "$tag:tool/linux_release.sh" > "$log/linux_release.sh"
git show "$tag:tool/windows_build.ps1" > "$log/windows_build.ps1"

remote_linux="preppsuite-release/$version"

# The Linux machine's run, on fresh sources: the tag's archive in a folder
# of its own, so nothing a run before it left there is built again.
start_linux() {
  step "Linux auf $linux starten"
  ssh "$linux" "rm -rf ~/$remote_linux && mkdir -p ~/$remote_linux"
  scp -q "$archive" "$linux:$remote_linux/src.tar.gz"
  scp -q "$log/linux_release.sh" "$linux:$remote_linux/linux_release.sh"
  ssh "$linux" "cd ~/$remote_linux && tar xzf src.tar.gz && \
    (nohup bash linux_release.sh \$HOME/$remote_linux $version $build \
     > build.log 2>&1 < /dev/null &)"
}

# Whether this version's run on the Linux machine is still going. A
# restart of the machine ends it without a word in its log: on 12 November
# 2026 TestKubuntu was restarted while the run waited for its keyring, and
# the release went on waiting for a run that no longer existed, and
# --resume too. Exit status 0: running; 1: gone; anything else (ssh's 255)
# says only that the machine did not answer, not that the run ended.
# Matched on this version's folder: a run of another version left hanging
# is not this one.
linux_run_pattern="[l]inux_release\\.sh [^ ]*/${remote_linux//./\\.} "
linux_alive() {
  ssh "$linux" "pgrep -f '$linux_run_pattern' >/dev/null"
}

# Where that run stands: none, running, passed, or failed -- ended, but
# not with its start test passed, or gone without ending at all.
linux_state() {
  ssh "$linux" "f=~/$remote_linux/build.log
    if [ ! -f \$f ]; then echo none
    elif grep -qx ALLES-FERTIG \$f && grep -q 'STARTTEST: BESTANDEN' \$f &&
      grep -qx 'PAKET-START: BESTANDEN' \$f; then echo passed
    elif grep -qx -e ALLES-FERTIG -e LINUX-FEHLGESCHLAGEN \$f; then echo failed
    elif pgrep -f '$linux_run_pattern' >/dev/null; then echo running
    else echo failed; fi"
}

if $resume; then
  for kept in "$mac_zip" \
    "PreppSuite-$version-Android-arm64-v8a.apk" \
    "PreppSuite-$version-Android-armeabi-v7a.apk" "GERAETETEST-v$version.txt"; do
    [ -f "$out/$kept" ] || fail "$kept fehlt – ohne --resume neu bauen"
  done
  grep -qE '^Ergebnis:[[:space:]]+BESTANDEN$' "$out/GERAETETEST-v$version.txt" ||
    fail "Gerätetest im Upload-Ordner nicht bestanden"
  step "Fortsetzen: Mac, Android und Gerätetest liegen schon vor"
  if ! $skip_remote; then
    # A run that ended without passing its start test is not waited for
    # a second time but started again (#280): twice on 4 November 2026
    # GitHub was out of reach for longer than the Linux machine tried,
    # and the run had to be started again by hand. One still running, or
    # one that passed, is waited for as it is.
    case "$(linux_state)" in
      none | failed) start_linux ;;
      running) echo "Linux läuft noch, es wird darauf gewartet" ;;
      passed) echo "Linux ist schon fertig und bestanden" ;;
      *) fail "Stand des Linux-Laufs auf $linux nicht lesbar" ;;
    esac
  fi
else
# --- Linux, in the background -------------------------------------------
if $skip_remote; then
  step "Linux und Windows ausgelassen (RELEASE_SKIP_REMOTE)"
else
start_linux
fi

# --- macOS ----------------------------------------------------------------
step "macOS"
app="$APP_DIR/build/macos/Build/Products/Release/PreppSuite.app"
# Whatever stops the run from here on, no bundle is left under build/
# (#353): the Mac build carries the production identifier, Spotlight
# finds it, and it opens the real household. The end of a run that went
# through removes them below as well.
remove_bundles() {
  find "$APP_DIR/build" \( -name '*.app' -o -name '*.appex' \) -prune \
    -exec rm -rf {} + 2>/dev/null || true
}
trap remove_bundles EXIT
# The translator library first: the Xcode build only copies it, and skips
# it with a warning when it is missing. Incremental, so a run with nothing
# changed takes a second.
"$APP_DIR/native/translate/build_macos.sh" > "$log/translate.log" 2>&1 ||
  fail "Übersetzer-Bibliothek"
(cd "$APP_DIR" && flutter build macos --release --build-name "$version" \
  --build-number "$build") > "$log/macos.log" 2>&1 || fail "macOS-Build"
[ -f "$app/Contents/Frameworks/libpreppsuite_translate.dylib" ] ||
  fail "Mac-Paket ohne Übersetzer-Bibliothek"
if $mac_ad_hoc; then
  "$ROOT/tool/macos_sign.sh" "$app" --allow-ad-hoc > "$log/sign.log" 2>&1 ||
    fail "macOS-Signatur, siehe $log/sign.log"
else
  "$ROOT/tool/macos_sign.sh" "$app" --identity auto --profile auto > "$log/sign.log" 2>&1 ||
    fail "macOS-Signatur, siehe $log/sign.log"
fi
codesign --verify --deep --strict "$app" || fail "Signatur ungültig"
[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' \
  "$app/Contents/Info.plist")" = "$version" ] || fail "falsche Version im Mac-Paket"
if ! $mac_ad_hoc; then
  "$ROOT/tool/macos_notarize.sh" "$app" > "$log/notarize.log" 2>&1 ||
    fail "Notarisierung, siehe $log/notarize.log"
fi
ditto -c -k --keepParent "$app" "$out/$mac_zip"
# No unpacked copy in the upload folder, unlike the general release
# layout: Spotlight lists every PreppSuite.app it finds, and each of them
# opens the real household. After a release there are exactly two,
# installed from this zip by tool/macos_install.sh.
rm -rf "$app"

# --- Android --------------------------------------------------------------
step "Android"
# The translator for arm64 first; Gradle picks it up when it is there
# (#185). 32-bit ARM gets none: the engine's ARM kernels are AArch64 only.
"$APP_DIR/native/translate/build_android.sh" > "$log/translate-android.log" 2>&1 ||
  fail "Übersetzer für Android"
"$ROOT/tool/android_release.sh" > "$log/android.log" 2>&1 || fail "Android-Build"
apks="$APP_DIR/build/app/outputs/flutter-apk"
cp "$apks/app-arm64-v8a-release-rotated.apk" "$out/PreppSuite-$version-Android-arm64-v8a.apk"
cp "$apks/app-armeabi-v7a-release-rotated.apk" "$out/PreppSuite-$version-Android-armeabi-v7a.apk"
# Listed into a file, not piped into grep -q: under pipefail the early
# close of the pipe fails unzip, and with it the check.
unzip -l "$out/PreppSuite-$version-Android-arm64-v8a.apk" > "$log/apk-arm64.txt"
grep -q 'lib/arm64-v8a/libpreppsuite_translate.so' "$log/apk-arm64.txt" ||
  fail "arm64-APK ohne Übersetzer-Bibliothek"
no_build_paths "$out/$mac_zip" "$out"/PreppSuite-"$version"-Android-*.apk
# The shrunk package, started once on the project's emulator (#206):
# 2.6.0 and 2.6.1 opened on "the household cannot be loaded", and nothing
# before this ran a release build. Never a phone.
step "Android-Start auf dem Emulator"
"$ROOT/tool/android_start_check.sh" "$out/PreppSuite-$version-Android-arm64-v8a.apk" \
  > "$log/android-start.log" 2>&1 || {
  tail -3 "$log/android-start.log"
  fail "Android-Paket startet nicht"
}
tail -1 "$log/android-start.log"

# --- Device check in the iPhone simulator ---------------------------------
step "Gerätetest im iPhone-Simulator"
python3 "$ROOT/tool/release_device_check.py" "$out" > "$log/device.log" 2>&1 || true
grep -E "Ergebnis|Stand|Tests:" "$log/device.log" || true
# The result line itself: "NICHT BESTANDEN" contains "BESTANDEN", and a
# plain grep let 2.5.8's first, failed device check through.
grep -qE '^Ergebnis:[[:space:]]+BESTANDEN$' "$log/device.log" ||
  fail "Gerätetest nicht bestanden"
# Bundles under build/ show up in Spotlight and can open the real data.
remove_bundles
fi

if ! $skip_remote; then
# --- Linux result ---------------------------------------------------------
step "Auf Linux warten"
# Two hours: since the translator (#184) the Linux machine also compiles
# Mozilla's engine twice, for Linux and for Windows.
keyring_told=false
for _ in $(seq 1 720); do
  ssh "$linux" "grep -q ALLES-FERTIG ~/$remote_linux/build.log" && break
  # A build that stopped says so (#227) and is not waited for.
  if ssh "$linux" "grep -q LINUX-FEHLGESCHLAGEN ~/$remote_linux/build.log"; then
    ssh "$linux" "grep -E 'ERROR|error:|FEHLGESCHLAGEN' ~/$remote_linux/build.log | tail -5" || true
    fail "Linux-Build abgebrochen, siehe ~/$remote_linux/build.log auf $linux; --resume startet ihn neu"
  fi
  # Gone without either word: the machine restarted under it. Asked for
  # the end once more first, in case it finished in between. Only a clear
  # "gone" and a clear "not finished" count: one ssh that did not get
  # through is a reason to ask again in ten seconds, not to give up.
  alive=0
  linux_alive || alive=$?
  if [ "$alive" -eq 1 ]; then
    finished=0
    ssh "$linux" "grep -q ALLES-FERTIG ~/$remote_linux/build.log" || finished=$?
    [ "$finished" -eq 1 ] &&
      fail "Linux-Lauf auf $linux endete ohne Ergebnis, etwa durch einen Neustart; --resume startet ihn neu"
  fi
  # The start test reads the desktop keyring, which waits for somebody to
  # unlock it; linux_release.sh says so in its log rather than hanging.
  if ! $keyring_told &&
    ssh "$linux" "grep -q SCHLUESSELBUND-GESPERRT ~/$remote_linux/build.log"; then
    echo "Linux wartet: Schlüsselbund auf $linux am Desktop entsperren."
    keyring_told=true
  fi
  sleep 10
done
ssh "$linux" "grep -q ALLES-FERTIG ~/$remote_linux/build.log" ||
  fail "Linux-Build nicht fertig, siehe ~/$remote_linux/build.log"
ssh "$linux" "grep -q 'STARTTEST: BESTANDEN' ~/$remote_linux/build.log" ||
  fail "Starttest unter Linux nicht bestanden, siehe ~/$remote_linux/build.log; --resume startet Linux neu"
# The packed archive as well, away from its sources (#515).
ssh "$linux" "grep -qx 'PAKET-START: BESTANDEN' ~/$remote_linux/build.log" ||
  fail "Das gepackte Linux-Archiv ist nicht gestartet, siehe ~/$remote_linux/build.log; --resume startet Linux neu"
ssh "$linux" "grep -q 'lib/libpdfium.so' ~/$remote_linux/inhalt.txt" ||
  fail "Linux-Paket ohne PDFium"
ssh "$linux" "grep -q 'lib/libpreppsuite_translate.so' ~/$remote_linux/inhalt.txt" ||
  fail "Linux-Paket ohne Übersetzer-Bibliothek, siehe ~/$remote_linux/translate-linux.log"
scp -q "$linux:$remote_linux/PreppSuite-$version-linux-x64.tar.gz" "$out/"
python3 "$ROOT/tool/linux_package_check.py" "$out/PreppSuite-$version-linux-x64.tar.gz" ||
  fail "Linux-Paket startet nur auf dem Rechner, der es gebaut hat"
scp -q "$linux:$remote_linux/src/preppsuite_flutter/native/translate/build/preppsuite_translate.dll" \
  "$log/preppsuite_translate.dll" ||
  fail "Übersetzer-DLL fehlt, siehe ~/$remote_linux/translate-win.log"

# --- Windows --------------------------------------------------------------
step "Windows auf $windows"
win="C:/src/preppsuite-release/$version"
winback="C:\\src\\preppsuite-release\\$version"
ssh "$windows" "cmd /c \"if exist $winback rmdir /s /q $winback\"" || true
ssh "$windows" "cmd /c \"mkdir $winback\""
scp -q "$archive" "$windows:$win/src.tar.gz"
ssh "$windows" "cmd /c \"cd /d $winback && tar -xzf src.tar.gz && \
  mkdir src\\preppsuite_flutter\\native\\translate\\build\""
scp -q "$log/preppsuite_translate.dll" \
  "$windows:$win/src/preppsuite_flutter/native/translate/build/preppsuite_translate.dll"
scp -q "$log/windows_build.ps1" "$windows:$win/windows_build.ps1"
ssh "$windows" "powershell -NoProfile -ExecutionPolicy Bypass -File \
  $winback\\windows_build.ps1 -Work $winback -Version $version \
  -BuildNumber $build" > "$log/windows.log" 2>&1 ||
  fail "Windows-Build, siehe $log/windows.log"
grep -q "== FERTIG ==" "$log/windows.log" || fail "Windows-Build unvollständig"
grep -q "STARTTEST: BESTANDEN" "$log/windows.log" ||
  fail "Starttest unter Windows nicht bestanden, siehe $log/windows.log"
scp -q "$windows:$win/PreppSuite-$version-windows-x64-unsigned-test.zip" "$out/"
fi

# --- Checks on the finished packages --------------------------------------
step "PDFium-Herkunft"
chmod 644 "$out"/*
pdfium_ok=true
"$ROOT/tool/pdfium_provenance.sh" "$out"/PreppSuite-"$version"-* \
  > "$log/pdfium.log" 2>&1 || pdfium_ok=false
grep -E "stimmt|WEICHT|weiteres|kein" "$log/pdfium.log" || true
# Its word first: it names every PDFium in the packages, and one more than
# the counted ones is none it knows (#513).
$pdfium_ok || fail "Ein Paket trägt ein anderes PDFium, siehe $log/pdfium.log"
# Seven: the universal Mac package once per architecture, Windows twice --
# the app's and the same build again for printing --, Linux and both APKs.
# Four without the two remote machines.
expected_pdfium=7
$skip_remote && expected_pdfium=4
[ "$(grep -c "stimmt" "$log/pdfium.log")" -eq "$expected_pdfium" ] ||
  fail "PDFium nicht in allen Paketen bestätigt"

no_build_paths "$out"/PreppSuite-"$version"-* "$out/GERAETETEST-v$version.txt"

step "Prüfsummen"
(cd "$out" && shasum -a 256 PreppSuite-"$version"-* "GERAETETEST-v$version.txt" \
  > SHA256SUMS.txt)
cat "$out/SHA256SUMS.txt"

if ! $publish; then
  step "Fertig, nicht veröffentlicht"
  echo "Upload-Ordner: $out"
  exit 0
fi

publish_release
