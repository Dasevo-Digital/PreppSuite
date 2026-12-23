#!/usr/bin/env bash
# The local release gate. It is deliberately runnable without a hosted CI
# runner, so a tagged package cannot skip the privacy, formatting and test
# checks just because an external forge worker is unavailable.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/preppsuite_flutter"

"$ROOT/tool/repo_privacy_check.sh"
bash "$ROOT/tool/repo_privacy_check_test.sh"
bash "$ROOT/tool/pre_push_hook_test.sh"
# Publishing and the device check's watchdog (#353), on stand-ins.
python3 "$ROOT/tool/release_tools_test.py"

if [[ "$(uname -s)" == Darwin ]]; then
  python3 "$ROOT/tool/storage_bridge_check.py"
  # The Mac install leaves an App Store copy alone (#477); needs PlistBuddy.
  bash "$ROOT/tool/macos_install_test.sh"
fi

# The hosted checks build with the Flutter pinned in the workflows, the
# release machines with their own. A release built with another one than
# the checks used is not what they tested (#218).
flutter_version=$(flutter --version --machine |
  python3 -c 'import json, sys; print(json.load(sys.stdin)["frameworkVersion"])')
pinned=$(grep -rnoE "flutter-version: '[^']*'|--branch [0-9][^ ]*" \
  "$ROOT/.github/workflows" "$ROOT/tool/docker/linux.Dockerfile" || true)
if [[ -z "$pinned" ]]; then
  printf 'No Flutter pin found in the workflows; this check needs updating.\n' >&2
  exit 1
fi
stale=$(printf '%s\n' "$pinned" |
  awk -v v="$flutter_version" '{ n = $NF; gsub("\047", "", n); if (n != v) print }')
if [[ -n "$stale" ]]; then
  printf 'Flutter %s here, another version pinned in:\n%s\n' \
    "$flutter_version" "$stale" >&2
  exit 1
fi

# The whole repository, as the pre-push hook checks it: third_party/
# carries Dart too, and a gate narrower than the hook only moves the
# surprise to the push.
dart format --output=none --set-exit-if-changed "$ROOT"
cd "$APP"
flutter analyze
TZ=Europe/Berlin flutter test --no-pub \
  test/features/inventory/inventory_calendar_export_test.dart \
  test/features/inventory/stock_today_test.dart \
  test/features/home/home_overview_test.dart \
  test/core/calendar_days_test.dart
flutter test --no-pub

# What the public services answer today (#263). Every other test reads
# answers kept from some earlier day, so a field a service has renamed
# leaves them green; the flood map called all of Lower Saxony dry for two
# months that way (#489). A warning and never a stop: a service that is
# down is not a reason to hold a release back, but somebody has to look.
live_log=$(mktemp "${TMPDIR:-/tmp}/preppsuite-live.XXXXXX")
printf '\nAsking the public services (test/live) ...\n'
if PREPPSUITE_TEST_NETWORK=1 flutter test --no-pub -j 2 test/live \
  >"$live_log" 2>&1; then
  rm -f "$live_log"
  printf 'The public services answer as the app expects.\n'
else
  {
    printf '\n!! WARNING: public services do not answer as the app expects.\n'
    printf '!! This does not stop the release. Find out for each whether the\n'
    printf '!! service is down or has changed, and what the app says then:\n'
    grep -E '\[E\]$' "$live_log" | sed -E 's|^.*/test/live/|   |; s| \[E\]$||' |
      sort -u || true
    printf '!! Full output: %s\n' "$live_log"
  } >&2
fi
