#!/usr/bin/env bash
#
# Builds the Mac app of a release tag for the Mac App Store and, with
# --upload, sends it to App Store Connect (#457). It never submits
# anything for review.
#
# The Mac App Store takes a different package from the one release.sh
# builds. That one is signed with a Developer ID, notarized and zipped for
# downloading. This one is an Xcode archive, signed for the store and
# exported as an installer package (.pkg). Both are the same app: the
# same bundle id, the same sandbox (macos/Runner/Release.entitlements),
# the same data container. The store's own requirements -- a category, the
# export compliance answer, a privacy manifest -- are in the project for
# both, so this script only checks them.
#
# The App Store entry is the iPhone and iPad one: the bundle id
# de.dasevo.preppsuite is registered for every platform, so the Mac
# version is a second platform of the same app (Universal Purchase). The
# upload is refused until that platform has been added in App Store
# Connect; the check before it, against Apple's own validation, says so.
#
# Built from the tag, in a worktree of its own, never from the checkout,
# as tool/ios_testflight.sh does: what goes out is what was tagged.
# Version and build number come from the tag's pubspec. Every build is a
# store build (PREPPSUITE_STORE=true): it leaves out the Ko-fi link, which
# App Review refuses (guideline 3.1.1, #197). The address of the published
# privacy notes goes in from the keychain; an upload needs it.
#
# Signing is Xcode's automatic signing with the App Store Connect API key:
# the archive is signed for development, the export for the store, and
# Xcode makes the certificates and the profile it lacks on Apple's side
# (cloud-managed, -allowProvisioningUpdates). Nothing of the account is
# in the repository. From the login keychain, as for TestFlight:
#   de.dasevo.preppsuite.team-id      the team id (or PREPPSUITE_TEAM_ID)
#   de.dasevo.preppsuite.asc-key-id   App Store Connect API key id
#   de.dasevo.preppsuite.asc-issuer   its issuer id
#   de.dasevo.preppsuite.asc-key      the .p8 key itself, base64-encoded
#   de.dasevo.preppsuite.privacy-url  https address of the privacy notes
# The key is written to a file only for the length of the run, readable
# by this user alone, and removed however the run ends. Nothing here
# prints the team id, the address or a certificate's holder.
#
# The built app is never started: it is the real app, with the real
# household's container. Nor could it be: a store-signed app runs only
# once the App Store or TestFlight has installed it. Every PreppSuite.app
# this run makes lives inside its own temporary folder and is taken out
# of Launch Services before the folder goes, so none is left for
# Spotlight to offer.
#
# Usage:
#   tool/macos_appstore.sh 3.0.9            # archive, package, check, and
#                                           # Apple's validation, no upload
#   tool/macos_appstore.sh 3.0.9 --upload   # and send it to App Store Connect
#   MACSTORE_REF=main tool/macos_appstore.sh 3.0.8
#       # a trial from another commit; never uploaded
#   MACSTORE_DRY_RUN=1 tool/macos_appstore.sh 3.0.9 --upload
#       # the checks before the build, then what would be built and how it
#       # would go up; nothing is checked out, built or sent
set -euo pipefail

readonly ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

fail() {
  echo "FEHLER: $*" >&2
  exit 1
}
step() { printf '\n== %s ==\n' "$1"; }

version="${1:-}"
upload=false
case "${2:-}" in
  "") ;;
  --upload) upload=true ;;
  *) fail "unbekannte Option ${2}, möglich ist --upload" ;;
esac
[ $# -le 2 ] || fail "zu viele Angaben"
dry_run=false
[ "${MACSTORE_DRY_RUN:-}" = 1 ] && dry_run=true
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ||
  fail "Version angeben, etwa 3.0.9"
tag="v$version"
ref="${MACSTORE_REF:-$tag}"
if [ "$ref" = "$tag" ]; then
  git -C "$ROOT" rev-parse -q --verify "refs/tags/$tag" >/dev/null ||
    fail "Tag $tag fehlt"
else
  # What goes to the store is what was tagged, and nothing else.
  $upload && fail "hochgeladen wird nur der Tag $tag, nicht $ref"
  git -C "$ROOT" rev-parse -q --verify "$ref^{commit}" >/dev/null ||
    fail "$ref ist kein Commit"
fi
# The build number as release.sh takes it, from the pubspec of what is
# built, whose version has to be the one asked for.
line="$(git -C "$ROOT" show "$ref:preppsuite_flutter/pubspec.yaml" |
  sed -n 's/^version:[[:space:]]*//p')"
[ "${line%%+*}" = "$version" ] || fail "pubspec.yaml von $ref sagt $line, nicht $version"
build="${line#*+}"
[[ "$build" =~ ^[0-9]+$ ]] || fail "ungültige Build-Nummer in pubspec.yaml von $ref"

secret() { security find-generic-password -s "$1" -w 2>/dev/null || true; }

# The API key as the .p8 text, from base64 or, stored straight from the
# file, from the hex `security -w` turns it into (see ios_testflight.sh).
api_key() {
  local raw
  raw="$(secret de.dasevo.preppsuite.asc-key)"
  if [[ "$raw" =~ ^([0-9a-f][0-9a-f])+$ ]]; then
    printf '%s' "$raw" | xxd -r -p
  elif [[ "$raw" == -----BEGIN* ]]; then
    printf '%s\n' "$raw"
  elif [ -n "$raw" ]; then
    printf '%s' "$raw" | base64 -D
  fi
}

team="${PREPPSUITE_TEAM_ID:-$(secret de.dasevo.preppsuite.team-id)}"
[ -n "$team" ] || fail "Team-ID fehlt (Schlüsselbund de.dasevo.preppsuite.team-id oder PREPPSUITE_TEAM_ID)"

# What the Dart side is built with; the address only as the app takes it
# (privacyPolicyOnlineUri): https with a host.
defines=(--dart-define=PREPPSUITE_STORE=true)
privacy_url="$(secret de.dasevo.preppsuite.privacy-url)"
if [ -n "$privacy_url" ]; then
  [[ "$privacy_url" =~ ^https://[^/?#[:space:]]+([/?#][^[:space:]]*)?$ ]] ||
    fail "de.dasevo.preppsuite.privacy-url ist keine https-Adresse"
  defines+=("--dart-define=PREPPSUITE_PRIVACY_URL=$privacy_url")
elif $upload; then
  fail "für den App Store fehlt die Adresse der Datenschutzerklärung (Schlüsselbund de.dasevo.preppsuite.privacy-url, siehe docs/testflight.md)"
fi

# How the archive leaves Xcode, for the team in $1: signed for the store,
# as a package, either into a folder (export) or straight to App Store
# Connect (upload). Never testFlightInternalTestingOnly: that is an
# iPhone matter, and a Mac build is for review either way.
export_options() {
  local team="$1" destination="$2"
  cat <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>$destination</string>
	<key>teamID</key>
	<string>$team</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
	<key>uploadSymbols</key>
	<true/>
</dict>
</plist>
PLIST
}

if $dry_run; then
  step "Probelauf: nichts ausgecheckt, gebaut oder hochgeladen"
  echo "Stand $ref, Version $version ($build), macOS"
  # The names, not the address: see the head of this file.
  for define in "${defines[@]}"; do
    case "$define" in
      *=PREPPSUITE_PRIVACY_URL=*)
        echo "--dart-define=PREPPSUITE_PRIVACY_URL=(aus dem Schlüsselbund)"
        ;;
      *) echo "$define" ;;
    esac
  done
  if $upload; then
    echo "Hochladen: ja, zu App Store Connect (nicht eingereicht)"
    export_options "(Team-ID)" upload
  else
    echo "Hochladen: nein (Paket bauen, prüfen und von Apple prüfen lassen)"
  fi
  exit 0
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/preppsuite-macstore.XXXXXX")"
cleanup() {
  # Every app bundle of this run out of Launch Services before it is
  # deleted, so Spotlight is not left with one that opens the household.
  if [ -x "$LSREGISTER" ] && [ -d "$work" ]; then
    while IFS= read -r -d '' bundle; do
      "$LSREGISTER" -u "$bundle" >/dev/null 2>&1 || true
    done < <(find "$work" -name '*.app' -type d -prune -print0 2>/dev/null)
  fi
  git -C "$ROOT" worktree remove --force "$work/src" >/dev/null 2>&1 || true
  case "$work" in
    "${TMPDIR:-/tmp}"/preppsuite-macstore.*) rm -rf -- "$work" ;;
  esac
}
trap cleanup EXIT

# The key is needed for every real run, not only an upload: the store
# signature comes from Apple's side through it.
key_id="$(secret de.dasevo.preppsuite.asc-key-id)"
issuer="$(secret de.dasevo.preppsuite.asc-issuer)"
[ -n "$key_id" ] && [ -n "$issuer" ] ||
  fail "API-Schlüssel fehlt (de.dasevo.preppsuite.asc-key-id, -asc-issuer, -asc-key)"
mkdir -p "$work/keys"
(
  umask 077
  api_key >"$work/keys/AuthKey_$key_id.p8"
) || fail "API-Schlüssel nicht lesbar (de.dasevo.preppsuite.asc-key)"
grep -q -- "-----BEGIN PRIVATE KEY-----" "$work/keys/AuthKey_$key_id.p8" ||
  fail "de.dasevo.preppsuite.asc-key ist kein .p8-Schlüssel (siehe docs/testflight.md)"
auth=(
  -authenticationKeyPath "$work/keys/AuthKey_$key_id.p8"
  -authenticationKeyID "$key_id"
  -authenticationKeyIssuerID "$issuer"
)

step "Quellen von $ref"
git -C "$ROOT" worktree add --detach "$work/src" "$ref" >/dev/null
app="$work/src/preppsuite_flutter"
# The translator's engine sources come along, as in ios_testflight.sh, so
# they are not fetched again; the build itself starts over in the
# worktree.
translate_build="$ROOT/preppsuite_flutter/native/translate/build"
if [ -d "$translate_build/translations" ]; then
  mkdir -p "$app/native/translate/build"
  for kept in "$translate_build"/translations "$translate_build"/pcre2-*.tar.gz \
    "$translate_build"/.source-ready-*; do
    [ -e "$kept" ] && cp -cR "$kept" "$app/native/translate/build/"
  done
fi

step "Übersetzer für den Mac"
"$app/native/translate/build_macos.sh" >"$work/translate.log" 2>&1 ||
  { tail -20 "$work/translate.log"; fail "Übersetzer"; }

step "Flutter $version ($build)"
(cd "$app" && flutter pub get >/dev/null &&
  flutter build macos --release --config-only \
    --build-name "$version" --build-number "$build" \
    "${defines[@]}") >"$work/flutter.log" 2>&1 ||
  { tail -20 "$work/flutter.log"; fail "flutter build macos"; }
# The defines reach the Dart build through Flutter-Generated.xcconfig,
# which xcodebuild reads: each one base64-encoded, separated by commas.
# Read back from there, so a store build that is none is noticed before
# it is archived.
built_defines() {
  local line entry
  line="$(sed -n 's/^DART_DEFINES=//p' "$app/macos/Flutter/ephemeral/Flutter-Generated.xcconfig")"
  for entry in ${line//,/ }; do
    printf '%s' "$entry" | base64 -D
    printf '\n'
  done
}
built="$(built_defines)" || fail "Flutter-Generated.xcconfig nicht lesbar"
for define in "${defines[@]}"; do
  name="${define#--dart-define=}"
  grep -qxF -- "$name" <<<"$built" || fail "Flutter-Generated.xcconfig ohne ${name%%=*}"
done

step "Archiv"
# Signed for development with the team's automatic signing; the project
# itself signs locally ("-"), which release.sh relies on before it signs
# with the Developer ID. Derived data inside the run's own folder.
archive="$work/PreppSuite.xcarchive"
(cd "$app/macos" && xcodebuild -workspace Runner.xcworkspace -scheme Runner \
  -configuration Release -destination generic/platform=macOS \
  -archivePath "$archive" -allowProvisioningUpdates \
  -derivedDataPath "$work/dd" \
  "${auth[@]}" \
  DEVELOPMENT_TEAM="$team" CODE_SIGN_STYLE=Automatic \
  CODE_SIGN_IDENTITY="Apple Development" \
  archive) >"$work/archive.log" 2>&1 ||
  {
    grep -E "error:|BUILD FAILED|ARCHIVE FAILED" "$work/archive.log" | head -20 || true
    fail "xcodebuild archive"
  }

step "Archiv prüfen"
bundle="$archive/Products/Applications/PreppSuite.app"
[ -d "$bundle" ] || fail "kein PreppSuite.app im Archiv"
plist() { /usr/libexec/PlistBuddy -c "Print :$2" "$1/Contents/Info.plist"; }
[ "$(plist "$bundle" CFBundleIdentifier)" = de.dasevo.preppsuite ] ||
  fail "falsche Bundle-ID im Archiv"
[ "$(plist "$bundle" CFBundleShortVersionString)" = "$version" ] ||
  fail "Version im Archiv ist nicht $version"
[ "$(plist "$bundle" CFBundleVersion)" = "$build" ] ||
  fail "Build-Nummer im Archiv ist nicht $build"
[ "$(plist "$bundle" LSApplicationCategoryType 2>/dev/null)" = public.app-category.utilities ] ||
  fail "Info.plist ohne Kategorie (LSApplicationCategoryType)"
plist "$bundle" ITSAppUsesNonExemptEncryption >/dev/null 2>&1 ||
  fail "Info.plist ohne ITSAppUsesNonExemptEncryption (docs/app-store.md, Abschnitt 1)"
[ -f "$bundle/Contents/Resources/PrivacyInfo.xcprivacy" ] ||
  fail "App ohne Privacy-Manifest"
[ -f "$bundle/Contents/Frameworks/libpreppsuite_translate.dylib" ] ||
  fail "Archiv ohne Übersetzer"
archs="$(lipo -archs "$bundle/Contents/MacOS/PreppSuite")"
[[ " $archs " == *" arm64 "* && " $archs " == *" x86_64 "* ]] ||
  fail "nicht universell: $archs"
echo "Version $version ($build), Kategorie, Verschlüsselungsangabe, Privacy-Manifest, Übersetzer, arm64 und x86_64: in Ordnung"

# The Swift packages' resource bundles (each plugin's privacy manifest,
# Contents/Resources/<package>_<target>.bundle) hold no code, but the
# archive signs them with the development certificate, because the
# identity above is given for every target. The export signs the app and
# its frameworks anew for the store and leaves these as they are, and App
# Store Connect then throws the whole upload away (ITMS-90284, seen on
# 8 December 2026) -- after altool's check below had found nothing.
# Unsigned, as in the Developer ID build, they are resources like any
# other, sealed by the app's own signature, which the export renews.
unsigned=0
for resource_bundle in "$bundle"/Contents/Resources/*.bundle; do
  [ -d "$resource_bundle/Contents/_CodeSignature" ] || continue
  [ -e "$resource_bundle/Contents/MacOS" ] &&
    fail "$(basename "$resource_bundle") enthält Code; so nicht vorgesehen"
  rm -rf "$resource_bundle/Contents/_CodeSignature"
  unsigned=$((unsigned + 1))
done
echo "Ressourcen-Bündel der Plugins: $unsigned ohne Entwicklungssignatur"

step "Paket für den App Store"
export_options "$team" export >"$work/ExportOptions.plist"
xcodebuild -exportArchive -archivePath "$archive" \
  -exportOptionsPlist "$work/ExportOptions.plist" \
  -exportPath "$work/export" -allowProvisioningUpdates \
  "${auth[@]}" >"$work/export.log" 2>&1 ||
  {
    grep -E "error|Error|FAILED" "$work/export.log" | head -20 || true
    fail "Export"
  }
pkg="$(find "$work/export" -maxdepth 1 -name '*.pkg' -print -quit)"
[ -n "$pkg" ] || fail "kein .pkg im Export"

step "Paket prüfen"
# Into variables first: under pipefail a grep -q that stops reading early
# fails the pipe (see ARCHITEKTUR.md on codesign and SIGPIPE). The holders'
# names stay in the variables; only what kind of certificate is printed.
# A store package is not "trusted" the way a Developer ID one is: pkgutil
# calls the installer certificate for the store a development one (seen on
# 8 December 2026), and only the App Store installs the package.
signature="$(pkgutil --check-signature "$pkg" 2>&1)" || fail "Paket nicht signiert"
# pkgutil's status line, and each certificate of the chain by its kind:
# the part before the colon, never the holder after it.
status="$(sed -n 's/^[[:space:]]*Status:[[:space:]]*//p' <<<"$signature")"
chain="$(sed -nE 's/^[[:space:]]*[0-9]+\.[[:space:]]*([^:]+).*/\1/p' <<<"$signature")"
echo "Paketsignatur: $status"
echo "Zertifikatskette: $(paste -sd '<' - <<<"$chain" | sed 's/</ < /g')"
[[ "$status" == signed* ]] || fail "Paket nicht signiert"
grep -qE "^(3rd Party Mac Developer Installer|Mac Installer Distribution)$" <<<"$chain" ||
  fail "Paket nicht mit dem Installer-Zertifikat für den App Store signiert"
pkgutil --expand-full "$pkg" "$work/pkg" >/dev/null
packed="$(find "$work/pkg" -name PreppSuite.app -type d -prune -print -quit)"
[ -n "$packed" ] || fail "kein PreppSuite.app im Paket"
codesign --verify --deep --strict "$packed" 2>/dev/null || fail "App im Paket: Signatur ungültig"
details="$(codesign -dvv "$packed" 2>&1)"
grep -qE "Authority=(Apple Distribution|3rd Party Mac Developer Application)" <<<"$details" ||
  fail "App im Paket nicht für den App Store signiert"
entitlements="$(codesign -d --entitlements - --xml "$packed" 2>/dev/null)"
grep -q "com.apple.security.app-sandbox" <<<"$entitlements" ||
  fail "App im Paket ohne Sandbox"
grep -q "com.apple.application-identifier" <<<"$entitlements" ||
  fail "App im Paket ohne application-identifier"
[ -f "$packed/Contents/embedded.provisionprofile" ] ||
  fail "App im Paket ohne Profil"
profile="$(security cms -D -i "$packed/Contents/embedded.provisionprofile" 2>/dev/null)"
grep -q "<key>ProvisionedDevices</key>" <<<"$profile" &&
  fail "App im Paket mit einem Entwicklungsprofil statt dem für den App Store"
# Nothing in the package may be signed by anyone but the store
# certificate: no bundle in Contents/Resources with a signature of its own
# (see above), and every framework signed as the app is.
for resource_bundle in "$packed"/Contents/Resources/*.bundle; do
  [ -d "$resource_bundle/Contents/_CodeSignature" ] &&
    fail "$(basename "$resource_bundle") im Paket trägt eine eigene Signatur (ITMS-90284)"
done
app_authority="$(awk -F'[=:]' '/^Authority=/ { print $2; exit }' <<<"$details")"
while IFS= read -r -d '' nested; do
  nested_details="$(codesign -dvv "$nested" 2>&1)" || fail "$(basename "$nested") nicht signiert"
  nested_authority="$(awk -F'[=:]' '/^Authority=/ { print $2; exit }' <<<"$nested_details")"
  [ "$nested_authority" = "$app_authority" ] ||
    fail "$(basename "$nested") ist mit ${nested_authority:-nichts} signiert, nicht mit $app_authority"
done < <(find "$packed/Contents/Frameworks" -maxdepth 1 \( -name '*.framework' -o -name '*.dylib' \) -print0)
# And no path of this machine's home folder in what the App Store hands on
# (#518). Symbolication/ lies beside the app in the package, not in it: the
# symbols for crash reports (uploadSymbols), which name every source file by
# its full path. They stay with Apple, are installed on no Mac, and go up
# beside the iPhone app the same way. Everything else is checked.
rm -rf "$work/pkg/Symbolication"
[ -d "$packed" ] || fail "PreppSuite.app lag unter Symbolication"
python3 "$ROOT/tool/package_path_check.py" "$work/pkg" ||
  fail "das Paket nennt den Benutzerordner dieses Rechners"
echo "Installer-Signatur, Store-Signatur (auch Frameworks), Sandbox, Profil, Ressourcen ohne eigene Signatur: in Ordnung ($(du -h "$pkg" | cut -f1))"

step "Prüfung bei Apple"
# Apple's own validation of the package, without uploading it: what App
# Store Connect would refuse shows here, a missing macOS platform in the
# App Store entry included.
validation="$(API_PRIVATE_KEYS_DIR="$work/keys" xcrun altool --validate-app \
  -f "$pkg" -t macos --apiKey "$key_id" --apiIssuer "$issuer" 2>&1)" || {
  grep -iE "error|fehler|platform|no suitable" <<<"$validation" | head -15 || true
  fail "Apple lehnt das Paket ab (oben); fehlt in App Store Connect die Plattform macOS? siehe docs/app-store.md, Abschnitt 8"
}
grep -iE "No errors|succeeded" <<<"$validation" | tail -1 || true

if ! $upload; then
  step "Fertig, nicht hochgeladen"
  if [ "$ref" = "$tag" ]; then
    echo "Hochladen mit: tool/macos_appstore.sh $version --upload"
  else
    echo "Probe von $ref; hochgeladen wird erst ein Tag mit diesem Stand."
  fi
  exit 0
fi

step "Hochladen zu App Store Connect"
export_options "$team" upload >"$work/UploadOptions.plist"
xcodebuild -exportArchive -archivePath "$archive" \
  -exportOptionsPlist "$work/UploadOptions.plist" \
  -exportPath "$work/upload" -allowProvisioningUpdates \
  "${auth[@]}" >"$work/upload.log" 2>&1 ||
  {
    grep -E "error|Error|FAILED" "$work/upload.log" | head -20 || true
    fail "Hochladen"
  }
grep -E "Upload succeeded|EXPORT SUCCEEDED|Uploaded" "$work/upload.log" | tail -3 || true
step "Hochgeladen"
echo "$version ($build) für macOS erscheint nach Apples Verarbeitung in App Store Connect und kann dort der Mac-Version zugeordnet und zur Prüfung eingereicht werden."
