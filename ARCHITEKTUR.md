# PreppSuite

Self-hosted-free household preparedness app (inventory, checklists,
official warnings, shelter map). The budget screen left the navigation in
1.1.0; its table stays, synced and backed up, so nothing entered is lost. **Everything runs on the device.** There is
no server, no account and no network dependency beyond the public feeds the
app fetches itself. Several devices share a household through a folder they
can all see — see [`docs/gemeinsamer-ordner.md`](docs/gemeinsamer-ordner.md).

Single Flutter package: `preppsuite_flutter` (Flutter + Riverpod + drift).
It used to be a three-package Serverpod workspace; the server and its
generated client were removed once warnings moved into the app and household
sharing moved to a shared folder.

## Commands

```bash
flutter pub get                                     # root
flutter analyze                                     # root
dart format --output=none --set-exit-if-changed .   # root
cd preppsuite_flutter && flutter test

# Only on a device or simulator: the storage bridge is Kotlin and Swift,
# and nothing else checks there is anyone on the other end of the channel.
cd preppsuite_flutter && flutter test integration_test/ -d <device>
```

**Before every release, both gates run, and the second leaves a record.**
There is no runner on Gitea (#79), so nothing checks this unless it is
run here:

```bash
tool/pre_release_check.sh                                   # no device needed
tool/release_device_check.py ~/Desktop/PreppSuite-Release-v<version>-Upload
```

`tool/release.sh <version>` runs the second one as part of building all
packages, and `tool/release.sh <version> --publish-only` publishes the
folder once the release text is written -- see
[`docs/desktop-bauen.md`](docs/desktop-bauen.md#ein-release-in-einem-lauf).
The hand-run steps below are what the script does, and what to fall back
on when one machine is not available.

The first one ends by asking the public services themselves
(`test/live`, #263) and names what failed there without stopping: the
other tests read kept answers and stay green when a service renames a
field, which is how the flood map came to call all of Lower Saxony dry
(#489). Each name on that list is a service that is down or one that has
changed; the second kind is an issue before the release goes out.

The device check runs the integration tests on an **iPhone simulator,
never this Mac** — `flutter test -d macos` would start the app under its
production identifier beside the household's real data. It writes
`GERAETETEST-v<version>.txt` into the release folder, which is uploaded
and listed in `SHA256SUMS.txt`, and keeps the full log beside it locally,
because that log carries this machine's paths. It runs every file in
`integration_test/` one at a time.

**The start test runs on every platform a release goes to** (#142).
`integration_test/app_start_test.dart` loads the native foundation for
real -- SQLite with its cipher and the daily copy, PDFium drawing a page,
Zstandard, the translator library where the package carries it -- and
draws the emergency help. The iPhone device check and the Android CI pick
it up with the other files; `tool/linux_release.sh` and
`tool/windows_build.ps1` run it after their build, and `tool/release.sh`
refuses to go on without `STARTTEST: BESTANDEN` from both. A Linux run
that ended without it is started again on fresh sources by
`tool/release.sh <version> --resume` (#280). On TestKubuntu
it uses the build user's own Wayland session (`/run/user/<uid>/wayland-0`),
so that user has to be signed in to the desktop -- no virtual display is
installed. On TestWindows it runs over ssh without a desktop. Measured
2026-10-09: five of five on the simulator, Linux and Windows.

**The Linux package is checked as it was packed, away from its sources**
(#515). A library in `lib/` finds its neighbours through `$ORIGIN` and
nothing else; `linux/CMakeLists.txt` sets that before the plugins are
added, because Flutter copies what they build as files and CMake then
leaves the build tree's path in them. Up to 3.2.0
`libzstandard_linux_plugin.so` looked for `libzstandard_linux.so` in the
build machine's home folder, the package started there and nowhere else,
and the start test, which runs from the sources, stayed green.
`tool/linux_package_check.py` unpacks the archive in a folder of its own,
refuses any absolute or empty search path and any library the package has
but does not find, asks the system's loader the same (`--loader`), and
starts the program until its window is there while the sources and the
home folder are out of its reach (`--start --hide`). `tool/release.sh`
goes on only with `PAKET-START: BESTANDEN` as well.

The same check holds every file of the package to **glibc 2.38 and GCC 13's
libstdc++** (`NEWEST`, #534), so that Ubuntu 24.04 and Debian 13 load all of
it, although the build machine is newer. A library that asks for more is
not reported by the app, it is just not there: the translator of 3.2.0
wanted `sqrtf` from glibc 2.43 and loaded on no older system. It is built
with `-fno-math-errno` since, which makes the square root an instruction.
If another function turns up, look for the option or the older name that
avoids it before raising the limit.

**One PDFium, and no other** (#513). `printing` brings its own to Linux and
Windows, from 2022; `native/printing_pdfium.cmake` gives it the release in
`tool/pdfium_provenance.txt` instead, the one pdfrx uses. Windows prints
through its copy (`pdfium_printing.dll`). The Linux package leaves it out,
because only `Printing.raster` would load it: **neither `Printing.raster`
nor `PdfPreview` may be used in the app**, pdfrx draws pages.
`tool/pdfium_provenance.sh` finds every PDFium in a package by what is
inside it, whatever it is called.

**No package names the account it was built under** (#518). Compilers keep
the folder of a source file, and a home folder is called after somebody:
3.2.0 had 185 such paths in the Android translator and 222 in the Mac app.
`native/translate/CMakeLists.txt` and `linux/CMakeLists.txt` map the
folder away (`-ffile-prefix-map`), Marian's list of CMake settings is left
empty, and `tool/macos_sign.sh` strips the debug references before it
signs; the dSYM beside the build keeps them. `tool/package_path_check.py`
reads the raw bytes of every file, unpacked, and `release.sh`,
`ios_testflight.sh` and `macos_appstore.sh` stop on a hit before anything
goes up. An exception belongs in its `ALLOWED`, with the reason. The
symbols for crash reports (`Symbolication/` in the Mac store package) are
not looked at: they name sources by their full path, go to Apple alone and
are installed nowhere.

**`zstandard_ios` and `zstandard_macos` are patched copies in
`third_party/`** (#100). Version 1.5.0 of both deleted its synced zstd
sources at the end of every build, so every second incremental build —
a device check runs four, and the release build after it was one more —
failed with "Build input file cannot be found". The copies leave the
sources in place; see [`third_party/LIESMICH.md`](third_party/LIESMICH.md).
The device check still retries once on exactly that message, which has
not fired since.

Linux is built in a container from here — see [`tool/docker/`](tool/docker/),
but on Apple silicon that produces **arm64**. Windows cannot be built on a
Mac at all.

**The shipped x64 packages for both come from two machines on the LAN**,
`TestKubuntu` and `TestWindows` in `~/.ssh/config`, each with Flutter
3.47.9 installed. `.github/workflows/build-desktop.yml` also builds both
targets after Gitea has mirrored a push to GitHub. Those runs are independent
post-push evidence, but they neither gate Gitea nor supply the packages in a
release. Gitea itself still has no Actions runner registered. Anything saying
the workflow is the only way to a Windows build is wrong and has cost a
detour before.

The source goes over as a tarball of the tag rather than a checkout, so
what is built is exactly what was tagged and no local build residue comes
along:

```bash
git archive --format=tar.gz --prefix=src/ -o /tmp/src.tar.gz v<version>
# TestKubuntu: extract, then
#   flutter pub get
#   preppsuite_flutter/native/translate/build_linux.sh   # before the app
#   cd preppsuite_flutter && flutter build linux --release
# TestWindows (cmd.exe over ssh): extract with `tar -xzf`, then
#   cd ...\preppsuite_flutter && flutter build windows --release
```

The translator step has to run **before** the app or CMake will not
bundle the library, and skipping it silently costs the translator.

**Windows gets the translator DLL from the Linux machine, and never builds
it itself.** Mozilla's engine is written for MSVC but is cross-built on
TestKubuntu with mingw-w64 (`native/translate/build_windows.sh`), copied
over, and placed beside the exe **before** the zip is made.
`tool/windows_build.ps1` checks it by name in the release folder; the file
count it prints was 115 for 2.5.7, with the Xapian DLL that has gone since
(the count grows with assets, so it is a hint, not the check).

**No GPL code in the packages** (#186). The app is under the PolyForm
Strict licence, which forbids what the GPL requires of a combined work, so
nothing GPL-licensed may be linked into what is shipped. The one kind of
exception is a runtime library under the GCC Runtime Library Exception:
libstdc++ and libgcc are linked statically into the Windows translator DLL
(#184), and that exception places no conditions on the program (#354).
Until 2.5.7 the desktop packages carried xapian-core (GPL-2.0-or-later) to
read the full-text index inside Kiwix archives; 2.5.8 took it out, and the
app's own index stems instead. Before adding a native library, check its
licence: MIT, BSD, Apache, MPL and LGPL used as a system library are fine,
GPL is not. Then put its licence text into `assets/licenses/` and the list
in `lib/core/third_party_licenses.dart` (#354).

**After every release, put this Mac back in order** — the machine that
builds is also the machine that uses the app, and a build leaves copies
behind:

```bash
tool/macos_install.sh ~/Desktop/PreppSuite-Release-v<version>-Upload/PreppSuite-<version>-macos.zip
```

It installs the released bundle as both `/Applications/PreppSuite.app`
and `/Applications/PreppSuite Test.app` (same build, own identifier, own
sandbox container), re-signs both from `Release.entitlements`, and then
runs `tool/macos_spotlight_clean.sh` so Launch Services and the file index
know these two and nothing else. Install from the **release zip**, not
from `build/`: that way what is on this machine is byte-for-byte what was
published. Without this step the two installed apps keep the previous
version while Spotlight also offers the build tree's copy — three
PreppSuites, two of them wrong, in the menu somebody uses to reach their
own inventory.

Generated data assets:

```bash
tool/dwd_warncells.py    # assets/dwd_warncells.csv, when the DWD list changes
```

Code generation (drift):

```bash
cd preppsuite_flutter && dart run build_runner build
```

l10n is generated on build (`generate: true` + `l10n.yaml`); the output under
`lib/l10n/generated/` is committed.

## Architecture invariants

These are load-bearing — breaking one produces bugs that only show up on a
second device or after a restart.

**Drift is the source of truth for the UI.** Screens and providers read from
[`AppDatabase`](preppsuite_flutter/lib/local_db/database.dart). The app is
fully usable offline; nothing blocks on the network.

**Third-party HTTP clients live in their feature's `application/` folder**
(BBK, MeteoAlarm, Krisinformation.se, OpenFoodFacts, Overpass, WWBOTA,
Nominatim) and are called from there. All are public and key-less.

**Every request names the app and its version** (#437). Each client
starts from `TimeoutClient` (`core/http_client.dart`), which sets
`appUserAgent` — `PreppSuite/<version> (+https://github.com/Dasevo-Digital/PreppSuite)`,
the version asked of the platform once, by `main` before the first
screen (`installedAppVersion`) — on any request that does not name
itself. `currentAppUserAgent` does not wait: a channel call before every
request would also stall widget tests, whose fake clock the platform
never answers in; a background isolate's first request goes without the
version and asks for it. Until 3.0.9 six places sent a fixed
`PreppSuite/1.0` and the warning feeds, gauges and probes went out as
`Dart/<version> (dart:io)`, which Overpass answers with 406 (#119).
Nominatim, Overpass, QLever, the flood map and the online map still set
the header themselves, from the same function, because their terms ask
for it and a client passed in must not drop it. Open Food Facts goes
through its package, which gets name, version and address in its own
format. `app_user_agent_test` refuses a client of its own (other than the
local handover, which talks to another phone) and a fixed User-Agent
string anywhere in `lib/`.

**Warnings are fetched by the app.** `WarningPollService` runs from two
places that must stay interchangeable: `WarningSyncController` while a screen
is open, and `runWarningBackgroundPoll` in a separate isolate via WorkManager.
The controller polls at start, every fifteen minutes after that and when the
warnings screen's refresh button asks, one poll at a time (#178); until then
it polled once at start, and the three desktops, which have no background
worker, showed the morning's warnings all day. Every poll asks every feed;
MeteoAlarm is left after its first kilobytes when it has not been rebuilt
since the last full read (#299, see the review of 6 November).
The isolate has no Riverpod, no widget tree and no profile object — it reads
`WarningRegionStore` (preferences) and the local database. That is why
relevance takes a plain `WarningRegionFilter` and not the profile itself.

**`warningRelevanceRank` ranks, it does not filter** — its 0 means both
"concerns everyone" and "concerns someone else". Use `isWarningRelevant`
wherever a yes/no is needed. The distinction became load-bearing when the
server stopped pre-filtering.

**The `notified` column is the record of what has been announced,** not an
in-memory list. A background isolate ends after every run.
Acknowledgement compares the complete stored warning to the version actually
sent, in one transaction. Source and external id alone are insufficient: a
foreground poll and a background poll can overlap, and an escalation must
stay pending even when its source reuses a timestamp. A row that continues
an announced version of the same warning at the same or a lower level
takes over that version's `notified` when it is written (#395) -- the same
rule that lets an unchanged row keep its own, not an acknowledgement --
and the other areas of an announced MeteoAlarm message are acknowledged
together with the one that was announced.

**A warning is claimed before it is shown and told after it** (#463,
#479). `WarningPollService.announce` takes one message at a time, the most
severe first: `claimed_at` right before its `show`, `notified` once the
notification is up. The claim is one UPDATE that only matches an
unannounced, unclaimed row, so of two polls in two isolates exactly one
shows it. It ends by itself after `warningClaimHoldsFor` (two minutes),
measured in both directions so that a clock that was set back cannot
stretch it: whatever ends a poll half way costs a second ring at worst,
never a warning. In 3.1.0 the claim was `notified` itself, set for
everything pending beforehand, and the rest of the list was lost with the
process. A row's level decides what a claim is worth: `upsertWarnings`
keeps `notified` and the claim of a row at the same level, whatever the
poll that writes it had read, and drops both when the level changed. The
column is this device's own; no folder and no backup carries it.

**What rings is narrower than what is shown** (#546).
`WarningNotificationScope` decides it: the own district or the whole Land,
the followed places or not, and the lowest level. `announcePendingWarnings`
reads it from the preferences itself, so the open app and the worker cannot
go by two answers, and nothing else may ask it -- list, banner, lamps and
widget keep to `isWarningRelevant`. The default is what the app did before.
A warning it leaves out is not booked as told: it rings when its level
rises, or when the choice is widened while it is in force. The nationwide
list knows a civil-protection warning only by its Land, and that it is for
the own district is what the district's dashboard adds. So "only my city"
may hold back a warning for the Land only after that dashboard has answered;
`WarningPollStatusStore.ownDistrictReadAt` says when it last did, and for
which district. A poll asks it twice, and without an answer the warning rings
at once (#550). It used to wait for the next poll, which on an iPhone can be
hours away, and every corrected text set the wait back to nothing. Two more
things follow from "nobody knows": a new version of a warning keeps the
district whose dashboard is silent (`silentDistricts` of `ingestBbk`), or the
one that rises to extreme during an outage would fall back to its Land; and a
row that a *followed* place's dashboard moved to that place says nothing about
the own one, so it rings like one known by the Land.

**A hazard at home rings below the chosen level** (#556). The civil
protection sends contaminated drinking water as "minor", like a frost
warning, so it stayed in the app even in the city concerned.
`WarningNotificationScope.isHazardAtHome` is the one exception from the level,
on by default and switchable in the card: messages of the civil protection for
the own district, neither the DWD's nor the flood centres' (`lhp.`), whose
standing reports come at every level. A message known only by its Land gets no
exception, because it may be for anywhere in it.

**Widening the choice does not ring for what is there** (#557). Going from
"severe" to "minor" made every minor warning in force ring at the next poll.
`choose` now books as told what is pending under the new choice and was not
under the old one (`keepQuietAboutKnownWarnings`), before it saves the new one:
the background worker reads the store and must not see the wider choice first.
Should the booking fail, the choice is saved all the same. The line below the
choice counts by message, as they are announced (`ringingWarningsProvider`),
and is there only while the warnings are current (`warningFreshness`): "no
warning is in force" must not come from a device that has not asked.

**An all-clear goes to whoever was told, and to nobody else** (#555). The BBK
sends it as a message of its own at the lowest level, so it never rang, and
who had been woken by "extreme" read of the end only by opening the app.
Neither its level nor its place decides now but what it ends:
`warnings.predecessors` (schema 35) keeps the ids from CAP's `references`, and
`endsWhatWasAnnounced` follows them through every message in between to one
that is `notified`. A warning ended under its own id carries that id among
them. An all-clear is notified at the minor level whatever its own is
(`warningNotificationLevel`): it breaks through no focus and never takes the
channel for extreme warnings.

**A watched query cannot say "now".** drift binds a value once, when the
query is built, and runs the query again with that value on every change.
`watchActiveWarnings` compared `expires` with the moment the banner first
asked, so whatever ended after the app started stayed "active" in the
banner, the badge, the overview, the lamps and the home screen widget
until the next start (#248). The query is now only a first cut;
`warningsInForce` measures each emission against the clock and emits
again when the next warning in it ends. Any other watched query that
needs the current time does the same.

**A screen that counts from today follows the day** (#262). What has
expired, what is due and how many days a medicine has left were counted
when a screen was built, and a screen is built again when its rows
change, not when the day does: a desktop left open overnight, or a
telephone picked up in the morning, showed a tin that ran out at
midnight under "soon" until something was edited. `calendarDayProvider`
holds today, moves on at midnight and is checked again when the app
comes back to the front (a sleeping device fires no timer). Such a
screen watches it -- overview, inventory list, rotation, medicines,
emergency cards, scenario, the preparedness hub, since #282 the badge
on the inventory and since #292 the daylight page -- and passes it on as
"now" where only the date matters. The hub also moves the hours of a
running blackout on every minute, and reads the energy plan and the
clock again when another device's settings arrive.

**A BBK warning is over only when a source that answered no longer has
it.** The nationwide sweep retires what is missing, and only after a
complete poll. A district whose dashboard did not answer -- an exception
or any status but 200, which until #250 read as an empty district --
keeps its rows (`keepRegionKeys`), because what only its dashboard knows
is not in the sweep. And a BBK row ended here that is back in the feed as
it was is in force again: BBK rows carry no end of their own, and until
#250 the unchanged row stayed ended until the source issued a new
version.

**`HouseholdProfile.id` is the partition key for every local table.** It is
generated once and changes exactly once more: joining a folder that already
holds a household adopts that id, and `adoptHouseholdId` re-stamps every
existing row onto it. Without the re-stamp those rows do not merge — they
stop being visible, because every query selects by this column.

**Moving into another household goes through
`HouseholdProfileController.moveInto`, on every road.** The folder, the QR
chain and the local handover each used to spell it out, and the copies
drifted: the folder's rebuilt the profile by hand and left the children and
the pets behind. "Replace" deletes this device's rows inside the move
(`discardOwnRows`), and the caller only moves once it holds what it is
moving into — the folder opened here and a state of the other household
read from it (#313), the other device's rows applied. Deleting first used
to leave a device with nothing whenever the join or the handover then
failed. The move also settles the household settings: "replace" forgets
this device's own, "merge" puts them below the other household's, and
every road applies the other household's settings after the move (#313).
Merging a handover still moves first,
because the offer is read under the new id. Should the handover then fail
before the other device's rows are in, `moveBack` takes the move back --
the rows, the settings' stamps from before it, the profile (#352): left
standing, the device sat in a household it had none of the data of, and a
folder it shares reported a different household. The move
takes turns with `HouseholdProfileController.forHousehold` and `forget`
(`HouseholdTurns`, #397): work for one household that starts on its own
-- the built-in checklists -- never runs beside it, and work queued
behind a move finds its household gone and does nothing.

**A device only ever writes its own file in the shared folder.** That is
what makes the whole design work without locking: two people editing at the
same time write different paths, so the cloud engine underneath never has to
resolve a conflict — and the way those engines resolve one is to keep a copy
and rename the other, which would silently split a household in two.

**Sync versions are ordered by `updatedAt`, then by shared contents.**
SQLite stores seconds. Every local upsert transaction advances the stored
row's timestamp by at least one second if the wall clock has not advanced.
Rapid edits and clock corrections therefore cannot reuse or decrease a
version. A timestamp is a logical version, not an exact audit time.
At equal timestamps, tombstones outrank live rows, then the lexicographically
larger canonical JSON of shared columns wins. Column names are sorted;
`dirty`, the three photo paths (`photo_path`, `second_photo_path`,
`third_photo_path`) and `updated_at` are excluded, and dates use epoch
seconds. Identical snapshots remain no-ops. All household devices need this
merge rule for guaranteed convergence; the on-disk and wire formats stay
unchanged. Unseen edits on a device with a fast clock can still win.

**An unchanged file of another device is not read twice.** The folder is
looked at every two minutes, and every other device's file used to be
decrypted (AES-GCM in pure Dart, some 80 ms a megabyte), decoded and
merged row by row on every round, on the interface's isolate (#254).
`SharedFolderSyncService` remembers, per database instance, each file's
length and hash beside the household's row count when it went in, and
skips a file that is exactly as it was into a household that has lost no
rows since. A database opened afresh or a household deleted here reads
everything again; so does every start of the app.

**Publishing acknowledges exact row versions, never a wall-clock cutoff.**
Only the client ids and timestamps actually included in the uploaded snapshot
may have `dirty` cleared. Edits made during the write remain pending, even
when the logical timestamp leads the clock. A row left out of the file --
health data in a folder in the clear (#428) -- therefore stays dirty, and
the check for something to publish leaves such rows out, or every run
would write the same file again.
The native storage channel must throw on any failed write, including missing
handles, directories or streams and coordination/close errors. A writable
preflight does not promise that the later write will work. macOS checks this
with `tool/storage_bridge_check.py` against the actual dispatcher and
Foundation, without starting an app; the device suite checks the real channel.
The first sync after upgrading republishes clean rows once, recorded per
household/device in `sync_state`, to recover old write/ack races.

**Rows seeded by `ChecklistSeeder` carry a fixed `updatedAt`
(`ChecklistSeeder.seededAt`), not `now()`.** A real timestamp would make a
fresh install's seed newer than another device's month-old edits, and the
merge would dutifully un-tick everything that had been ticked off.

**Nothing a controller writes is ever pushed by the controller.** A local
write only marks the row dirty; `SharedFolderSyncService` publishes on its
own schedule. Controllers hold no `Ref` and start no sync.

**Every local write must set `dirty: const Value(true)` explicitly.** The
column defaults to true, but a default only applies on INSERT, and
`insertOnConflictUpdate` writes just the columns the companion sets. Leaving
`dirty` out therefore updates an already-synced row's values while leaving it
marked clean. This was a real bug across all three controllers;
`inventory_controller_test` guards it. The flag now feeds shared-folder sync
rather than a server.

**Map labels come from the archive, never from the app.** There is no
list of city names in the code, and there must not be one: a hard-coded
"Braunschweig" marker existed until 1.6.0 on the theory that the renderer
dropped the label. It did not — the extract's own `place` layer carries
Braunschweig from zoom 7 — so the marker drew a second copy from 7 up and
invented one at 6, where the schema names no city of that size in any
country. It also only applied to the map screen and not to the shelter
map, so the two disagreed about the same place.
`test/live/offline_map_labels_test.dart` checks the archive instead.

**The offline map only renders an OpenMapTiles-schema archive.** The style
is `lightThemeData()` from `vector_tile_renderer` (darkened or not, through
`mapThemeProvider`), which reads
layer names like `water` and `transportation`; a Protomaps-schema archive
holds the same data under different names and would draw nothing.
`OfflineMapController` checks the archive's own `vector_layers` and refuses
before anything is stored. Its raster layer is filtered out of the theme —
that one fetches a shaded relief over HTTP, which has no place on a map
whose point is working without a network.

**ZIM title search reads the archive's own order; full text is a separate
index the app builds.** `searchTitles` binary-searches the title order the
archive carries — version 6 keeps it in an `X/listing` entry, version 5 in
the header — by namespace and then title, because that is how the order is
sorted and a version 5 table holds every entry, pictures and metadata
included. The order is by bytes, so the query is looked for in each of
`titleSpellings` — as typed, with a capital first letter, with every word
capitalised — and the results are merged in that order (#407).

**Full text has one index: the one the app builds.**
`knowledgeFullTextProvider` asks `KnowledgeIndexDatabase`, the FTS5 index
`KnowledgeIndexer` builds per archive. Kiwix archives carry an index of
their own, but it is a Xapian database, and reading it needs xapian-core,
whose GPL does not go with this app's licence; since 2.5.8 the app does
not read it (#186). What it gave -- stemming, and no indexing run -- is
half replaced: the app's own index stems German, English, Spanish and
French (`stemmers.dart`), and a large archive still takes one indexing
run. See [`docs/volltextsuche-xapian.md`](docs/volltextsuche-xapian.md).

**The indexer reads in cluster order, never entry order.** Entries are
sorted by URL and clusters are not; reading in entry order would
decompress the same cluster once per article inside it. The directory is
walked with `ZimArchive.entriesAt`, in blocks, never `entryAt` per entry:
that was two reads per entry, 19 million for a German Wikipedia, each a
platform-channel call on Android. The plan keeps each article's cluster
and blob, so the run does not read the directory again (#199). And
whatever turns an article into terms has to stay linear in its length:
`htmlToIndexableText` lower-cased the whole article once per tag until
#198, which was 98 % of the time and weeks for the whole encyclopedia. It also runs on
the main isolate on purpose: on Android the archive is a `content://`
document behind a platform channel, which a plain isolate cannot reach.

**PMTiles and ZIM are both read through `ByteRangeSource`, never a `File`
directly.** A country extract or a Wikipedia archive is gigabytes: neither
is ever copied or fully read, and on Android both are `content://`
documents that `dart:io` cannot open at all.

**A downloaded archive is validated against the server's length, never
the catalogue's.** Kiwix's OPDS catalogue rounds its stated file sizes up
— it offers 6,941,696 bytes for a file of 6,940,898 — so checking against
that figure rejects every download it describes. `estimatedLength` is
shown and nothing else; what a finished file has to match is the length in
the server's own `Content-Length` or `Content-Range`.

**`PmTilesWriter.add` serializes its writes, and has to.** The area
downloader fetches several tiles at once, and a `RandomAccessFile` throws
on a second pending write — besides which the offset bookkeeping is only
correct one tile at a time. The queue also has to survive a failed write,
or the first bad tile fails every tile after it.

**The tile journal is written after the bytes, never before.** A map
download survives the app closing because `PmTilesWriter` keeps a journal
of `tileId offset length` beside its scratch file — but only once the
bytes are flushed. A journal line describing bytes that are not there
produces a corrupt archive; bytes no line describes cost one tile, and
`PmTilesWriter.resume` truncates the scratch to what the journal accounts
for. That asymmetry is the whole reason the order is fixed.

**Cancelling a map download pauses it.** `MapAreaDownloader` calls
`writer.close()` rather than `abandon()` on the way out, and the session
file stays; only `discard()`, starting a new download and a download
stopped at its provider's byte limit before it was a map (#427, #503)
delete the working files. A country is over an hour of tiles, so treating a
cancellation as "start again" would mean the feature never finished for
anything larger than a town.

**A map download is a plan of rings, not one area.** `staggeredPlan`
gives each ring a band of zoom levels — the country coarse on the
outside, the chosen place at full detail — and searches for the deepest
bands that fit the budget, preferring the inner rings. That is what makes
a whole country possible at all, with the user's own MapTiler key: Germany
flat at zoom 14 is 319,812 tiles, staggered around Hannover it is 85,399
with every street in Niedersachsen still in it. Where no arrangement
brings the innermost ring to the deepest level, it gives up levels too,
rather than there being no plan (#427). A ring its neighbour already covers to the
deepest level drops out, or the plan would hold a level back for a town
that its state already contains. The world base under the rings is
fetched but is not the map's area: the plan's box, the header and the
metadata's `bounds` are the rings' (#389). Whatever asks what a map
covers reads `PmTilesArchive.bounds`, never the header fields.

**The tile limit is a request budget, never a storage one.** The app must
work offline, so the archive may be as large as the device allows; what
is rationed is what a tile server is asked for — how many tiles, and for
OpenFreeMap how many bytes one download fetches (#427). Anything that
reads the limit as "how much disk to use" has it backwards.

**The tile limit is where "a Bundesland at full detail" is decided — with
the user's own key.** `MapAreaDownloader.tileLimit` is 100,000 so that
every German state fits at zoom 14 — the largest, Bayern, is 68,028 tiles
by Nominatim's bounding box — and a country does not: Germany would be
319,812, some seven gigabytes and as many requests as tiles, against a
server run for other people. It is MapTiler's budget. OpenFreeMap allows
3,000 tiles and 50 MB a download since 24 November 2026
(`OpenFreeMapTerms`, #427), which is a town at full detail and its state
to zoom 9. Moving either changes which places the feature can promise,
so move it with the numbers in `docs/karte-offline.md`.

**A downloaded map must copy the source's `vector_layers` into the
archive's metadata.** That list is how `_schemaLooksRight` tells an
OpenMapTiles archive from a Protomaps one, and without it the app refuses
the archive it just built. It is also why the tile source has to be one
that speaks OpenMapTiles — OpenFreeMap and MapTiler's `tiles/v3` do; the
`.pmtiles` files circulating on the web mostly do not.

**Adding or removing a drift column means a migration.** Bump
`schemaVersion` and add the matching branch to `onUpgrade` in the same edit —
an existing install will not recreate its tables. Removing one needs
`m.alterTable(TableMigration(table))`, since SQLite cannot drop a column in
place; `migration_to_8_test` writes out the old schema by hand and upgrades
it for real, which is the only way that path is ever exercised.

**A column added to `inventory_items` has to be named in the schema-8
branch's `newColumns`.** `alterTable` recreates the table from the
definition as it stands *today* and copies every column in it — so a
column added later is one that SELECT reads out of a version-7 table
which never had it, and the upgrade dies. Naming it in `newColumns`
makes the rebuild create it empty instead; its own branch then has to
read `from == 8` rather than `from < 9`, because anything older already
got it from the rebuild. `migration_to_8_test` and `migration_to_9_test`
cover the two halves. **The schema-15 branch rebuilds the table too**
(`calories` became a real) and has the same list; a new column goes into
both, which schema 26 found again (`migration_to_15_test`).

**Every road a household travels goes through `snapshot_exchange.dart`.**
The shared folder, the QR chain, the local handover *and the encrypted
backup* all read and merge through the same two functions. The backup
service used to spell both out again, which meant a table added to the
snapshot was simply absent from every backup — with no error, and no way
to notice until somebody restored one. A second copy of the merge is a
second set of tie-break rules; a second copy of the read is silent data
loss. `backup_service_test` now asserts that a newer table comes back.

**What is not in the database is not in the backup — unless it says so.**
The crisis plan in `preparedness_hub_store.dart` is the one exception to
"drift is the source of truth": a radio frequency, a document location
and an evacuation route are deliberately kept out of the shared folder,
because they should not travel to every household device just because the
inventory does. For a while that also meant they were in no backup, so a
lost phone took the whole plan with it — the same silent loss as the
missing table above, one layer further out. The backup now carries the
plan in its own encrypted section (`'device'`), under the same passphrase
and outside the snapshot, so an older version reads the household from a
newer file and a newer version finds no plan in an older one. Restoring
merges rather than overwrites: every note, card and station carries the
date it was last checked, and the later one wins, so a restore onto a
device somebody kept using cannot wind the plan back. Crisis mode is not
in the plan at all — see below.

`preparednessHubV1`, `personalMapPlaces.v1` and, since #315,
`nearbyEmergencyContacts` are `deviceOnly` in the carried settings, as are
`reviewHere.v1` (#486) and `outageDevices.v1` (#488). Neither
setup nor synchronization accepts them from another device, including values
from older senders. The local backup retains them. Old
comparison baselines are filtered through the same boundary before use.

Settings have versioned deletions (`deleted: true`, no `v` field); an older
reader ignores this extension rather than installing a placeholder. Deletions
reach other devices once those devices understand the extension. A tombstone
wins a timestamp tie. Before receiving, the current local edits and deletions
are stamped, and publish/receive share one queue. Each write also compares the
stored value against its read token, after any encryption, so a concurrent
local edit is not overwritten or acknowledged as an applied remote value.

Carried numeric values must be finite and within their domain. The range
is named per key (`carriedNumberRanges`), and a test holds that list to
every number in the table, so a new number does not inherit the charge
interval's range or the longitude's. Daylight
coordinates stay within latitude/longitude bounds; unsupported stored values
are omitted from exports and the daylight screen offers location setup again.
Expiry lead times use the controller's comma-separated text; legacy single
integers are accepted at the boundary without installing the wrong type.

The kind in `carriedSettings` must be the shape the store really
writes. Three times it was not: the expiry lead times (#235), the energy
plan and the article bookmarks (#236) are kept as one string and were
listed as a number or a list of strings, so reading them failed in
silence and they reached no backup, no handover and no sync. Tests that
put values in by hand in the table's shape cannot see that.
`carried_settings_stores_test` writes every carried key through its real
store and expects each one back from `readCarriedSettings(forBackup:
true)`; a key added to the table without a line there fails it.

Settings written from elsewhere -- `applyCarriedSettings`,
`restoreBackupSettings`, `applySyncedSettings` -- call
`announceSettingsArrival()` when they changed anything (#237). A
controller that reads its preference once at start listens to
`settingsArrivalProvider` and reads again in place; a `FutureProvider`
that holds one watches it. A new controller of that kind does the same,
or it shows and acts on the old value until the next start.

A screen that reads such a setting as it opens and keeps it in its own
state does the same through `RereadOnSettingsArrival` (#258), and it edits
what is stored, not what it last showed: read, change, write, in one go.
A screen stays open while the app sits in the background and the shared
folder delivers, and until 2.8.3 these screens wrote their old state back
on the next edit -- the energy plan lost the reserve another device had
added, the check-in list the contact, a drill the other device's ticks,
and changing how full the freezer was started a blackout clock that
another device had stopped. The freezer answer is saved on its own for
that reason (`OutageClockStore.saveFill`), and "the power is off now"
keeps a clock another device started first: the earlier start is the
truer one, and a later one would give the food more time than it has.
The screens are the energy plan, the blackout clock, the check-in
contacts, the drills, the heavy rain answer, the Autobahnen and the
emergency directory's nearby contacts (#342); a new one that holds a
carried setting joins them.

The same writes go past every side effect a store has. The station
stores drop the kept reading when the station is changed on this
device, and a station arriving by sync, handover or backup kept the old
one: offline, the screen showed the new station's name over the old
station's value (#239). A kept reading therefore names its station
(`isReadingOf`), and the store hands it out only for that station. A
store that keeps anything derived from a carried setting checks it
against the setting when reading, rather than relying on its own save
to clear it.

A carried value must also mean the same on the other device. An id that
this device drew for itself does not: the knowledge archives get a
random one when added, and a bookmark that named only that id opened on
no other device and after no new setup (#240). Bookmarks also carry the
archive's own `M/Name`, which `KnowledgeBookmark.isIn` prefers wherever
both sides know it; the device that set an older bookmark names it when
it opens the archive (`adoptArchiveName`).

A `FutureProvider` that reads a store once is `autoDispose`, unless
something invalidates it after every write. Kept alive, it holds the
first answer for the rest of the run: the readiness screen showed the
backup check, the last warning poll and the places as they were at its
first opening (#241), and a language list that failed once left the
Kiwix library's language field dead (#242).

A provider family whose key changes with what it works on is
`autoDispose`. Kept alive, every old key goes on running:
`warningSyncControllerProvider` kept one controller per profile the run
had seen, each with its fifteen-minute timer, polling the old region,
writing it back for the background worker and announcing its warnings
(#249). And the key is only what the provider needs, compared by value.
Keyed by the household profile, which compares by identity, every tap on
the number of adults, children or pets was a new controller and a full
poll beside the one still running (#452). It is keyed by
`profile.warningFilter`: a new country, region or followed place is a
new key, a new count or a renamed place is not.

A provider that depends on the download folder watches
`downloadFolderProvider`, which the settings card invalidates when the
folder changes. The first aid video library read the folder once, so a
pack fetched after a change went to the old folder and was not found
after the next start (#246); the unfinished map download is asked of the
folder in use the same way.

Anything else that grows outside drift inherits this problem. A new
`SharedPreferences` key that holds something a household would be sorry
to lose is not finished until it is named here and in a backup test.
It is not finished either until deleting the household removes it.
`forgetHouseholdSettings` drops every carried key that is kept in step
or stays on the device, the private ones included, and the comparison
base of the settings exchange with them; what is only carried at setup
is how the device is set up and stays. Before #247 the crisis plan, the
meeting points, the check-in contacts and the home coordinates outlived
"delete the household", and a household set up afterwards found them.
A base left behind would have been worse: at the first exchange in
another household it reads every old value as deleted here and sends
that on. `carried_settings_stores_test` writes every key through its
store and expects only the setup-only ones to survive. The shelter cache
goes too (#255): it says, to a square kilometre, where somebody searched,
which is also why it is one sealed value since #342 rather than a key per
area. It also keeps at most ten areas and drops what is past its week
when it saves, where until then nothing ever removed an entry.

**What the app fetched says as much as what was typed in** (#535). Until
3.3.0 the last reading of each measuring station stayed, with the name of
the gauge; so did the ended warnings of the household's own district, and
both tile caches, whose file names are a list of the places looked at.
`forgetHouseholdSettings` now drops a reading with its station.
`forgetStoredWarnings` takes the rows **and** the poll bookkeeping, the
bookkeeping first: rows that go while it stays read as "no warnings, as of
just now", and the next household's first poll skips a feed whose stamp it
still knows. It runs after the region is gone, and every poll, in the app
and in the background, looks at its end whether there still is a region
and clears up behind itself: neither can be waited for. `reset_card_test`
puts a value under every other key the app writes and names the ones that
may stay.

**The snapshot format in `device_snapshot.dart` is a contract, not a dump.**
Row codecs are hand-written rather than drift's generated `toJson` precisely
so that a migration does not silently change a file format other installs —
and older app versions — have to keep reading. A decode returns null for
anything it cannot use, which costs one row instead of the whole sync.

**Who the household feeds lives in `HouseholdProfile`, nowhere else.**
The inventory screen used to keep a second, device-local person count
beside the household's own, and the two silently disagreed. The supply
calculator reads the profile. Since schema 24 a card can be an animal's (#151), and
that does not change this: the cards say who someone is, the profile
says how many are fed. Pet food is its own inventory category,
`petFood`, precisely so that it never reaches the human calorie total.

**A new inventory category must not reach an older app by name.** Apps
before 2.5.0 read a category they do not know with `byName`, which
throws, in the overview, the supply calculator and the inventory list.
So the snapshot writes `petFood` as `other`, with `exactCategory` beside
it, and a newer app reads the exact one back (`device_snapshot.dart`).
Since 2.5.0 an unknown name reads as `other` instead of throwing, so the
next category only needs the snapshot mapping as long as 2.4.x devices
are still about.

**The stockpiling tables are a citation, not the app's advice.**
`storage_plan.dart` reproduces the BLE's two *Vorratstabellen* — mixed
diet and ovo-lacto-vegetarian, one person and ten days at 2,200 kcal —
with the amounts and energy figures exactly as printed. Group totals are
stored as printed rather than summed from the rows, so a transcription
error shows up instead of being hidden, and `storage_plan_test` checks
every row's printed total against its own per-100 g figure, which is the
only thing that can catch a slipped digit in sixty copied numbers. The
food names live in that file with an English name beside each rather
than in the `.arb` files, for the same reason the built-in checklists do:
a table split across sixty translation keys cannot be checked against
the original. There is **no official vegan table** — the BLE publishes
two and the app prints no third; the screen names the rows a vegan
household has to replace instead. `StorageNutrient` is the one thing the
app adds, and it says so on screen.

**Nutrition figures are stored exactly as the label prints them**, per
100 g or per 100 ml, for all five. Nothing is converted at scan time any
more — see "Nutrition is per 100 g" below for the two bugs that came out
of converting there, and for why food and water are the only categories
whose unit must name a measure. A null means the label did not say and is
never stored as zero —
the supply calculator adds these up, and a guessed zero is
indistinguishable from a measured one. A figure that 100 of the basis
cannot hold is refused (#402): more than 900 kcal (`maxKcalPer100`, pure
fat), or a nutrient, or all four together, heavier than 100 g per 100 g
or 150 g per 100 ml (`maxGramsPer100`; syrup is denser than water). That
catches the common Open Food Facts error of a per-package figure typed
into the per-100 g field. The form refuses it, a scan leaves the field
empty and says so (`scannedNutritionOf`), and a stored row is not marked
broken for it: the form asks for the correction the next time it is
saved. Between 03fecf3 and #402 the form took any finite number: the
earlier check had gone with `package_energy.dart`.

**The home screen widget draws, it never computes** (#105). Android's
`PreppSuiteWidgetProvider.kt` and the iOS extension in
`ios/PreppSuiteWidget/` only show what `HomeWidgetPublisher` wrote: the
overview's two lamps from the same `supplyStatus`/`situationStatus` and
the same relevance rule, already translated, with the time of the last
complete poll as its "as of" (#394), and a situation state `stale` while
that is out of date, which both native widgets draw grey. A widget that
worked anything out on its own could disagree with the app. The one thing
it does itself is look at the clock (#492): `stale` used to be written by a
poll alone, and without a network, with notifications off or when iOS
starts none there is no poll, so "no official warning" stood for days. The
snapshot now carries `staleFrom` and the finished `staleText`; the iOS
timeline has a second entry for that moment, and Android redraws once an
hour (`updatePeriodMillis`) and compares. `staleBefore` is the other end,
for a clock that starts in the past (#494). Only for "no warning": a
warning in force is named however old it is.
On iOS the data travels through the App Group `group.de.dasevo.preppsuite`,
named in both entitlements files and registered on the signing account
once, in Xcode. Xcode writes the team ID into `project.pbxproj` when the
team is chosen there; it does not belong in the repository (Flutter passes
the team at build time) and is removed before committing.

**A package is a way of saying an amount, never a measure of its own.**
`packageName` and `packageSize` ("Glas", 370) let the consume dialog
count in jars, but the stock stays in the item's unit and nothing that
calculates ever reads the package: one jar consumed is 370 g taken off
the quantity, and the calories follow from that. The size is in the
item's unit, so a medicine can say "Packung à 20" with the same two
fields. Both or neither — `ItemPackage.of` ignores a half. The dialog
also no longer suggests "1" for an item counted in a measure: one gram
off a kilo moved the calorie total by four and read as "consuming does
not reduce the calories" (#90).

**A snapshot key a newer schema added leaves the column alone when it is
missing.** The package is the first column decoded that way, with
`Value.absent()` rather than null: an app before schema 21 writes no
package keys, including for a row it edited and wrote back, and reading
that as null would strip the size somebody typed on a newer device. A
newer device that clears a package writes the key with null, which does
clear it. `device_snapshot_test` holds both halves. Schema 23's three columns on a
medicine (`memberId`, `refillLeadDays`, `stockCountedAt`) follow the same
rule, so an older device's edit cannot switch a prescription reminder off;
so do schema 24's `species` and `chipNumber` on a card, so that it cannot
turn a dog's card into a person's, and schema 26's `chargeEveryDays` and
`chargeCheckedAt` on a device, so that it cannot switch its battery check
off (#179).

**Where a public authority publishes the interpretation, the app uses
theirs.** Three live feeds now show a bare number, and a bare number is
unreadable or frightening or both: a gauge reading, a gamma dose rate and
a fire-danger step. So every band is the issuing authority's own.
PEGELONLINE's long-run reference levels place a water level; the BfS
states 0.05–0.2 µSv/h as natural, rain lifting a reading by up to a
factor of three for hours as harmless, and an event only in question past
that or after a day; the DWD names its five WBI steps "sehr geringe" to
"sehr hohe Gefahr". None of the three screens invents a threshold, none
of them calls itself a warning, and each says so — a real warning arrives
through the BBK feed. `radiation_level.dart` and `fire_danger_level.dart`
carry the sources in their library comments.

A WBI row starts on the day it was issued for, which is not always
today: offline the screen shows the kept row, and before the DWD's run
in the small hours the newest row is yesterday's. "Heute" is the column
`todayIndex` names, counted in calendar days, and a row that has run out
of days names no today at all (#238).

**The DWD's outlook is shown as the text it is, and never as a warning**
(#484). `WeatherOutlookCard` sits under the warning list and fetches
`VHDL01_<area>_latest.json` from the DWD's open data: what a forecaster
expects up to 48 hours ahead (`WARND1`) and for the two days after
(`WARND3`), in prose, rewritten several times a day. It is the one thing
on that tab that comes days before a warning, so it may not look like one:
no colour, no level read out of the words, no notification, and the word
forecast under the title. What it leads to is the action cards for 24 to 48
hours and several days (`PreparednessHubScreen.actionsFirst`). It stands
under the list so that a forecast never pushes a warning down; above a list
of more than three, one line (`WeatherOutlookLink`) leads to it, because on
the day of a storm the card is dozens of warnings further down.

*Areas.* The state comes from the followed regions
(`outlookAreasFor`), the own one first. Bayern is two files and nothing in
them says where the line runs, so both are offered and the choice is kept;
the app does not assign a district to one of them.

*Silence is not calm.* When nothing is expected, the DWD writes that. A
section that is missing, or holds the "/" a forecaster leaves in it
(Berlin, 22 December 2026), says that no text came. A file with neither
section is an error, the last text stays, and with nothing kept the card
says that it is open whether severe weather is expected.

*Age.* The time of issue is always on the card. Past fourteen hours
(`WeatherOutlook.staleAfter`; the longest pause between two issues was ten
and a half, in the north) it is marked out of date, whether it came from
the store or from the DWD, and a section whose time is over is not shown.
Times in the file are UTC, also one without a `Z`. It is asked for when
the tab is opened or returned to, at most once an hour, with the `ETag` of
the kept one, and refused past 64 KB. It is kept sealed and on this device
only, and goes with the household.

**Where no German authority publishes the interpretation, a foreign
one is quoted by name.** The blackout clock in
`energy/application/outage_food_safety.dart` is the only place this
applies: four hours of refrigerator, forty-eight of a full freezer,
twenty-four of a half-full one, and perishables gone two hours above
4 °C. Those figures are FEMA's and the USDA's. The two hours follow a
freezer's window only (#273): a refrigerator's four hours are how long
it keeps food at 4 °C, and both sources discard its perishables once
they are over. Until 2.8.8 the clock added two more hours there and
told a household to keep milk and meat for six.
What is in the two stores comes from the stock (#276,
`cold_store_contents.dart`): a row whose storage location names a
fridge or a freezer -- "Kühlschrank", "Gefriertruhe", "TK-Fach",
"fridge", "congelador" -- is in it. Read from the household's own words
and not from a setting, because the location travels with every row
and a mapping would be one more thing to keep in step across devices;
a location that names neither ("Küche", "kühler Keller") is not
guessed at. Once a store's window is over its contents can be booked
out to nought in one go (`bookOutAll`, undone through `bookPurchases`).
Food is ticked; a medicine never is, because ready.gov gives it a clock
of its own -- a refrigerated medicine goes after more than a day without
power unless its label says otherwise -- and the dialog says so. And
food only once the store is spoilt (#278): a freezer past its window is
within its two hours, its card still says "discard in", and what has ice
crystals left may be refrozen, so nothing is ticked then. The BZfE, the BfR, the
BMEL and the Verbraucherzentrale were all checked and all describe the
principle without stating hours. So the rule above gains one sentence
rather than an exception: the source is named on the screen. A cold
chain is not a national quantity, and the alternative — this app
choosing its own number — is the thing the rule exists to prevent. See
[`docs/us-behoerden-abgleich.md`](docs/us-behoerden-abgleich.md) for the
whole comparison, including what was already covered and what was
deliberately left out.

**The possessions list is not the supply list, and mixing them would
break both.** `inventory_items` answers "how long do the stores last" —
quantities, expiry dates, calories, and the supply calculator adding it
up. `possessions` answers "what did we lose", which is what an insurer
asks after a fire and what nobody answers from memory. They are separate
tables on purpose: a washing machine in the calorie target is what one
table would produce. The photo on a possession stays on the device that
took it, like an inventory item's, which is why the PDF export exists at
all — a list of what burned that lives only in the flat that burned is
not a list.

**A dose rate is judged against its own probe, not against one national
number.** `baselineFrom` takes a median — precisely because every
rainfall is a spike of up to three times the baseline, and a mean would
fold the spikes into the thing they are measured against. Hausach reads
0.157 µSv/h in perfectly ordinary weather; against the national ceiling
of 0.2 the Black Forest would look permanently raised.

**The baseline is the probe's year, and a rise still going on is not
part of it** (#324). Until 3.0.9 the median was the station's last week,
the current rise included: a probe at 0.08 that went to 0.20 and stayed
read "weather" for about 84 hours and "ordinary for this station" after
that, while the BfS names a raised value lasting a day as the point where
an event comes into question. `historyFrom` now reads the BfS's daily
means for the past year (`odlinfo_timeseries_odl_24h`, under 5 KB
gzipped) and leaves out the longest trailing run of days whose lowest is
above the highest day before it. Its median is the baseline, its highest day
`yearHigh`. When every hour of the last day (`lowestOverDay`, twenty hours
at least) is above `yearHigh`, the band is `persistent` and the screen
says the rise has lasted, short of a warning. Without the year the week
stands in, minus its last day, and there is no `persistent` band. A
factor over the median would have been this app's own threshold, and 1.1
of it was crossed on up to 23 days a year by ordinary stations (40
sampled in December 2026); the year's highest day is the station's own.

**The DWD station list is Latin-1.** It is the only file in this app that
is, and reading it as UTF-8 mangles every umlaut in it — the same class
of mistake as `KiwixCatalogue` reading `response.body`, from the other
direction. `fire_danger_live_test` asserts "Großenkneten" against the
real server for exactly this.

**Figures that are official and figures this app invented are kept
apart.** `SupplyHead` carries one rate per kind of head and says at each
where it came from. The BBK's page states 1.5 + 0.5 litres and ~2200 kcal
for an adult and nothing for children or animals; its own pointer, the
BLE stockpiling table, does carry a children's figure in a footnote — 1
litre of drinking a day up to age 12, per DGE and MRI — and that is what
the app uses, plus the same 0.5 for cooking. The 1400 kcal for a child
and the veterinary water rates are still the app's own, labelled as such
in the code and on screen. The same footnote's 2 litres from age 65 is a
note on the inventory screen rather than a fifth head: age is not in the
profile, and asking for it to adjust one number would be a poor trade.
Pet food is never added to the calorie target: those are human calories,
and counting dog food in them would report a household as fed when it is
not.

**No hard-coded user-facing strings.** Every one goes through
`AppLocalizations` with entries in `app_de.arb`, `app_en.arb` and
`app_es.arb`. Enum-to-label mapping lives in the feature's `*_l10n.dart`
helper. gen-l10n falls back to the English template for a missing key
without a word, so `app_localizations_test` holds all three files to the
same keys, placeholders and plural cases.

**Spanish content: everything but the medical part** (#104, #108). The
comic, the BLE tables, the recipes and the built-in checklists have a
Spanish version, each in the shape its content needs: the comic a third
file held panel by panel against the German one, the BLE tables a map
keyed by the German text beside the transcription, the recipes a list
of dishes from a Spanish store cupboard (not a translation, like the
English list), and the checklists a map by clientId. The first aid
guides and the knowledge check are not translated: they are medical
text that has to be checked against the guideline it came from by
somebody qualified to, and an unchecked translation of a resuscitation
sequence is not shipped. A Spanish reader gets the first aid guides in
German and the knowledge check in English until then.

**The built-in checklists are translated on the screen, never in the
database.** They are seeded in German, and a seeded row is the
household's: ticked, deleted, merged with another device's copy.
`built_in_template_l10n.dart` shows a row in English or Spanish only
while its text is still exactly what `built_in_templates.dart` ships,
and as it stands otherwise -- so an edited row, an older wording, and a
list of the household's own stay as they are, and two devices in two
languages never rewrite each other's rows. A copy made with
"Duplizieren" is the household's own list and is written in the
language it was copied in. Changing a shipped German text means
changing both translations; `built_in_checklist_l10n_test` holds them to
the same ids and to the same numbers in the same order, because an
emergency number lost in translation is invisible to whoever reads the
translation.

**The first aid guides are the one deliberate exception to that,** and
they are content rather than interface: `content/first_aid/de.md` and
`en.md`, one file per language. Medical text has to be
reviewable as prose against the guideline it came from, and two hundred
strings scattered through fourteen hundred lines of interface wording
cannot be read end to end by anybody. Since #146 the Markdown is the
source and `tool/first_aid/generate.dart` writes `first_aid_guides_de.dart`
and `first_aid_guides_en.dart` from it; the app compiles those in and
parses nothing at run time, because first aid is the screen that has to
open when nothing else does. `first_aid_content_test.dart` fails while
the two disagree. `first_aid_guides_test.dart` holds
the two files to the same ids, the same order and the same number of
steps, cautions and figures — a translation that quietly drops a step
drops a step of a resuscitation. Buttons and headings on those screens go
through the ARB files like everything else.

**Which source wins where they disagree** (review of 11 October 2026,
every instruction against the DRK's first aid pages and ERC 2025). The
ERC 2025 guidelines over the DRK pages where those still show the 2021
teaching (child resuscitation: two thumbs on an infant, 30:2 without a
children's course; drowning: five breaths first), German specialist
sources over the IFRC where they are more specific or more recent
(croup: cool air, not warm steam; burns in children: the AWMF S2k
guideline; jellyfish: the DLRG), and the DRK over the IFRC where the
IFRC's advice needs equipment or training a household lacks
(hypothermia: no hot water bottle; frostbite: body heat, water only when
help is hours away). A medicine with a dose appears only where a
guideline itself recommends it to laypeople, with the amount named as
the guideline's — aspirin for chest pain after asking the dispatcher
(ERC 2025), a painkiller for frostbite (IFRC). Each such choice is a
comment at the guide in `de.md`, and the knowledge check's explanations
are the guides' own words, so changing one means changing the other.

**The children's comic is the second exception, for the same reason.**
"Mila und Nuss" is a story, and a story has to read end to end: its words
live in `kids_comic_de.dart`, `kids_comic_en.dart` and
`kids_comic_es.dart`, and `kids_comic_test.dart` holds them to the same
chapters, pictures and speakers in the same order. The comic exists as
three PDF editions, German, English and Spanish, kept outside the
repository; each language's words are its edition's, and the pictures are
the same pixels in all three. `tool/comic/cut_panels.py` takes each page
out as the JPEG it is stored as and cuts the cover and the four panels of
each chapter into `assets/comic/` as WebP, from inside the frames, leaving
the words drawn on the page behind. The pictures carry no words, only each
panel's number, so every language shares them; a new edition is cut
again, never a WebP edited by hand. The test checks that every picture the
text names is carried, in the shape the screen keeps for it, and the start
test decodes each one on every platform a release goes to. What the comic
advises was checked against the BBK's public advice in October 2026; the
characters are this app's own. The editions head some of their boxes "BBK
tip" or "Consejo del BBK"; the app leaves that off, because a paraphrase
is not the BBK's sentence, and names the source once, under the notes for
parents. The BBK declined the use of its "Max und Flocke" comics
on 2026-10-01, so nothing of theirs may go into the repository or a
package, and a link or embed was ruled out as well.

**A first aid picture repeats one step of its guide and never says
anything else** (#172). The drawn charts are gone: they failed review
after review on the pictures themselves and were rejected at acceptance.
The guides now show pictures by others under free licences, listed in
`first_aid/application/first_aid_images.dart` and recorded file by file
in `assets/first_aid/SOURCES.md`. They carry no words, so German and
English share them. Before a picture goes in it is looked at against its
guide's steps, and one that shows a different posture, hand position or
technique stays out — the one free picture for shock did. An action
picture takes the line drawing's place; a pictogram only names the topic.
A share-alike picture is shown as published, scaled down and stored as
WebP, never cropped, recoloured or written on, and every picture is
credited on the licence page. The steps are what was checked against the
guidelines; leaving something out is allowed, because they are right
underneath.

**First aid works on a fresh install with no network, no download and no
setting.** That is the whole reason it is its own feature rather than a
corner of `features/knowledge/`, which is an encyclopedia behind a
multi-gigabyte archive. Nothing on those screens may come to depend on a
download, a profile or a permission. The optional video pack is built so
that no guide needs it.

**A `FirstAidGuide.id` is a published name.** A downloaded video pack
names it to say which guide a clip belongs to, so renaming one orphans
every video that pointed at it. Adding is free; renaming is not.

**The compression pacer is a pure function of elapsed time,** never a
counter a timer increments. 110 a minute is 545,454.54… µs; a counting
pacer is several beats adrift after two minutes, which puts the count of
thirty — and therefore the breaths — in the wrong place. The pause for the
breaths is part of that function, and what tapping cuts from it is passed in
as `skipped`, so that the count moves on and the clock does not. See
`compression_pacer.dart`.

**A video pack manifest is untrusted input.** It arrives from an address
somebody typed or a zip somebody was handed, and is far likelier to be a
captive portal's login page than a manifest. `file` must be a plain
basename; anything with a path in it is dropped rather than written. On
import, only entries the manifest itself names are extracted. Size and
sha256 are checked after every download, and a file that fails is deleted
rather than kept under its final name.
ZIP imports apply the same checks in an owned sibling transaction directory. Missing
and ambiguous entries are refused; the manifest is bounded to 1 MiB, a video
to 2 GiB and the pack to 8 GiB before decompression. Only a complete verified
pack replaces the working directory, with the previous directory retained across
an interrupted swap. Recovery and cleanup require the transaction's ownership
marker; unrelated backup or staging directories are never removed. ZIP CRC is
checked even where a manifest provides no additional SHA-256.

**There is one folder, and it is a document, not five exports.** This
app is built on the assumption that the device may be gone — that is why
the database is local, why the maps download and why the knowledge
archive is offline. Paper is the last fallback under all of it, and it
used to come in five separate exports on five separate screens, each
partial, with the household expected to know all five existed. The crisis
hub even asked whether copies of the important papers were ready and then
gave no help answering. `emergency_folder_report.dart` is that help, and
it sits behind exactly that question.

Two things it deliberately leaves out: the possessions list is for an
insurer and belongs in another drawer, and the missing-equipment report
is a shopping list, not a record. Empty sections print as empty rather
than vanishing, because a folder that shows its own gaps is one somebody
can finish. The emergency cards are asked about every time and never
remembered, exactly as `EmergencyPlanReport` argues; `emergencyCardRows`
is shared between the two so the rule that an empty field is left off the
sheet cannot drift apart.

**The bundled font is a subset, and U+2192 is not in it.** `tool/font_instance.py`
cuts NotoSans down, and an arrow written into a PDF prints as nothing at
all — silently. The crisis briefing had been shipping an invisible one in
every evacuation line. PDF text uses `->`; the screen, which has the
system font, may keep the real arrow. Measured with a probe over the
bundled asset: U+2013, U+2014, U+00B7, U+00BB, U+203A and U+2026 are all
present, U+2192 alone is not.

**The app reports what is happening; the household decides what to do
about it.** "Crisis mode" used to be a switch on one screen that scaled
that screen's text by a quarter, while the app already knew when
something was going on — a severe warning over the household's own
region, a blackout clock somebody had started — and none of it reached
the page the plans are on. `current_situation.dart` is that join, and it
is deliberately narrow: severe and above only, because an app that cries
wolf over a wind advisory is one people learn to scroll past.

What it must not do is act. The larger display stays an offer, and the
incident log opens the ordinary dialog with the warning's own words
filled in rather than writing an entry itself.

**There is one crisis mode, and it belongs to the device.** The hub had a
second one, for its own page only, kept in the plan — and the plan
travels through the shared folder, so switching it on the telephone
switched it on the laptop two minutes later. Both the hub's switch and the
banner's offer now set `crisisModeProvider`, the same switch as in the
settings, stored in preferences that do not travel. It enlarges the whole
app (`crisisTextScaler`: at least 1.25, never below the system size) and
turns animations off: in a crisis it is the first aid steps and the
emergency numbers that need it, more than the plans. A plan written with
the old field still reads; the field is ignored and not written again.
An old page-only setting was deliberately not carried over — switching
the whole app to a larger display unannounced after an update would be
the screen rearranging itself that the rule above forbids. A screen that rearranges
itself because a feed said so is a screen nobody can rely on, and a log
the app wrote is not a record of what the household saw.

**A reach the app can divide, it does not ask for.** Four of the crisis
hub's five autonomy figures were already calculated elsewhere — water and
food in `supply_calculator.dart`, medicines in `medication_range.dart`,
stored energy in `energy_range.dart` — and the hub asked the household to
type them in anyway, beside an inventory that knew them. That is the same
second, silently disagreeing number the supply calculator itself had and
removed. `autonomy_overview.dart` divides the records; the hand-entered
figures survive only as the fallback for what cannot be divided.

The division has to be able to fail out loud. Water in crates rather than
litres, food with no calorie figure, a medicine with no daily dose, a
reserve nothing draws on: each of those is a gap the screen names, never
a zero, and never quietly dropped from a total — a reach that omits half
the cupboard reads as covering all of it. Hygiene has no calculation at
all and is not given one, because nothing in this app counts soap.

**A photo drawn small is decoded small.** `InventoryPhotoService` stores
pictures at up to 2000 pixels wide, and what a picture costs in memory is
the size it is decoded to, not the size it is drawn at: one of them is
eleven megabytes of pixels, and Flutter's whole image cache holds a
hundred. The possessions list draws them at 48 by 48 and builds every
tile at once, so without a `cacheWidth` eight photographed items filled
that cache and the ninth started evicting the others — after which every
rebuild decoded JPEGs again. Measured before and after in
`possessions_photo_memory_test`: 91.6 MB down to 0.8 MB.

Width only, never both axes: two of them stretch the picture to the
target rectangle before `BoxFit.cover` crops it. And the number is taken
from the picture's *short* side, because that is the one `cover` fills
the box from — on a landscape photo in a square tile that is the height.
The inventory list's thumbnail did both axes until #403 (96 by 96) and
squeezed every 4:3 photo; it now decodes 160 across
(`thumbnailCacheWidth`).

**Work that does not change is not repeated every frame.** Decoding a
warning's areas walks every coordinate pair it names; the situation map
draws many at once and rebuilds on every filter chip and every poll. At a
storm-day feed of 120 warnings that was 14 ms a rebuild and at a
saturated one 71 ms, on a desktop machine — a phone is slower and a frame
is 16 ms. `WarningPolygonCache` keys the result by the warning's identity
and the time it was last written, so a rewritten warning decodes again
and an ended one is forgotten. It is handed everything the feed holds,
not what a filter left of it: otherwise turning a filter on would discard
exactly what turning it off again needs.

**A Windows package is launched in a Windows Sandbox, not on the build
machine.** A developer machine has the Visual C++ Redistributable, and a
user's machine may not; starting it where everything is already installed
proves nothing. That is how the packages came to be shipped for months
needing a runtime they did not carry — the failure is silent, with no
crash, no message and no event-log entry, just a process sitting at five
megabytes with no window. The check runs a control package alongside the
new one, because a failure on its own does not say whether the package or
the environment is at fault. See `tool/windows-startcheck/`.

**The sandbox does not get past Smart App Control.** It inherits the
host's state, and TestWindows has it enforced, so no unsigned binary runs
there at all -- not from an archive and not straight out of the build
folder. Either that is turned off on the host (one way only: turning it
back on needs a reinstall of Windows) or the binaries are signed. Until
then the Windows launch check cannot run on this hardware.

**`CompanyName` and `ProductName` are `de.dasevo` and `preppsuite` since
the switch to `de.dasevo.preppsuite`** (they were `PreppSuite Contributors`
and `PreppSuite` before). `lib/core/former_identity.dart` carries the
household over from `%APPDATA%\PreppSuite Contributors\PreppSuite` on the
first start, by renaming the folder; the secure storage file moves with it,
and its Credential Manager entry is named after `BINARY_NAME`, which did not
change. What follows is the reasoning from before the switch, kept because
the risk it names is the same one the takeover answers.

**`CompanyName` stays `com.example` until a Windows build can be
launched, and that is a decision, not an oversight.** On Windows
`path_provider` builds its directory out of the executable's version
resource: `%APPDATA%\<CompanyName>\<ProductName>`, from `Runner.rc`, with
no fallback. Changing that string moves the household database, the
product photos and the WebView2 working directory in one step, and the
takeover that exists today only covers the documents folder of a much
older version, not one Application Support path to another.

So the change needs a second legacy candidate — `%APPDATA%\com.example\
PreppSuite` — and it needs to be *launched* against a real household
before it ships, because a takeover that silently does nothing leaves
somebody with an empty app and their data still on disk under a name
they will never look for. Smart App Control makes that run impossible
here today, so the change waits for the certificate rather than going
out unverified. When it does go out, the name is **MMDM**, in
`CompanyName` and in `LegalCopyright`, and the takeover ships in the
same release — not after it.

The cost of waiting is known and accepted: every release adds installs
that the takeover will later have to find.

## Feature layout

```
lib/model/         # plain types: categories, household profile
lib/local_db/      # drift tables and the database
lib/features/<feature>/
  application/     # logic, providers, HTTP clients — where the tests live
  presentation/    # widgets and screens
```

`features/maps/` is the offline map: a hand-written PMTiles v3 reader, a
`VectorTileProvider` over it, and the layer that falls back to
OpenFreeMap's vector tiles, drawn in the same style, when no archive is
configured or the map is switched online (#424).

`features/knowledge/` is the offline encyclopedia: a hand-written ZIM
reader, a loopback HTTP server in front of it, and a WebView pointed at
that. Several archives stay registered and one is open at a time, so the
reader, the server and the full-text index all belong to whichever that
is — the index is a database file named after the archive's id, which is
what lets switching keep it. The server is what makes links, images and stylesheets inside an
article resolve without any code — they come back to the same origin. It
is also what makes the platform split cheap: `articleViewer` picks an
embedded panel where `webview_flutter` reaches an engine and a window of
its own on Linux and Windows, where it does not, and both are handed the
same URL.

`features/downloads/` is the shared machinery for fetching things that
are measured in gigabytes: a resumable HTTP download, where the files
land, and the banner both features show. It knows nothing about maps or
archives — the caller passes a callback for what to do with the finished
file, and may pass one for what to let go of before the finished file
replaces one of the same name (#408).

`features/possessions/` is the household's inventory of what it owns,
with a PDF export meant to be kept somewhere else.

`features/translator/` is the free offline translator (#182): Mozilla's
model list, the packs on this device, and the FFI binding to the native
shim in `native/translate/`, which links Mozilla's translation engine
statically. **The library is optional**: a build without it runs and the
screen says the translator is not part of it.
Every release package carries it except armeabi-v7a (Marian's ARM
kernels are AArch64 only). The release builds it before each
package and refuses a package without it, because the Xcode phase, the
Linux/Windows CMake rules and Gradle all only warn when it is missing:
`build_macos.sh` before `flutter build macos`, `build_android.sh`
(arm64, API 28 -- Bionic lacks iconv and glob below it) before the APKs,
and on the Linux machine `build_linux.sh` before the app and
`build_windows.sh` (mingw-w64) after it, the DLL then going to the
Windows machine. The start test insists on it under Linux and Windows.
**iOS has it since #374**: `build_ios.sh` builds
`build/ios/<sdk>/preppsuite_translate.framework` for the devices and the
simulator, arm64 only, with a fixed armv8-a baseline (Marian's default
"native" would describe the Mac that builds) and without PCRE2's JIT,
which an iOS app may not use. iOS loads code only from a signed framework
inside the app, so the loader asks for
`Frameworks/preppsuite_translate.framework/preppsuite_translate` there,
and the Runner's "Embed Translator" phase copies the one for the SDK it
builds and signs it. There is no iOS package; the device check builds the
simulator framework first and its start test insists on it. A device
build needs `build_ios.sh` run before `xcodebuild`, or it goes without.
**TestFlight is built from the tag** (#379): `tool/ios_testflight.sh
<version>` checks out the tag into a worktree of its own, builds the
device framework and an App Store archive, and refuses it without the
right version and build number (taken from the tag's pubspec, as
`release.sh` does), the store build's defines in `Generated.xcconfig`, the
translator, the widget, both privacy manifests or the time-sensitive
entitlement. Every archive is a store build (`PREPPSUITE_STORE=true`,
#426), with the privacy notes' address from the keychain where there is
one. `--upload` then exports it to App Store Connect for internal testers
only; `--upload-store` exports it without `testFlightInternalTestingOnly`,
so it can go to review and to external testers, and refuses to without
the address or without `ITSAppUsesNonExemptEncryption` in the archive.
Team id and API key live in the login
keychain, never here, the key base64-encoded: `security -w` hands back a
secret with line breaks in it as hex, and a `.p8` file has several. The
key is a file only for the length of the run. The privacy manifests
(`ios/Runner/PrivacyInfo.xcprivacy`,
`ios/PreppSuiteWidget/PrivacyInfo.xcprivacy`) declare what App Store
Connect asks reasons for, in the app's own code and in the libraries that
bring no manifest of their own: `UserDefaults` (the storage bridge's
bookmarks, CA92.1; home_widget writing the widget's data into the app
group, 1C8F.1, which the widget's manifest declares for reading it), file
timestamps (the app's own files, C617.1, and documents somebody picked,
3B52.1) and disk space (E174.1), because the SQLite build `sqlite3mc`
calls `statfs` and `fstatfs`, which Apple counts as disk space APIs
whatever they are asked for. Checked on 13 November 2026 against the
built frameworks (`nm -u`) and the plugins' objects: the engine and the
plugins with a manifest of their own (shared_preferences,
flutter_local_notifications and a dozen more) speak for themselves; of
those without one -- home_widget, audioplayers, printing, pdfium_flutter
with PDFium, flutter_tts, zstandard_ios, sqlite3mc, objective_c and the
translator -- only home_widget and the `stat`, `fstat` and `statfs` calls
of PDFium, sqlite3mc and the translator touch Apple's list.
`test/ios_privacy_manifest_test.dart` holds the declarations;
`docs/testflight.md` is the setting up that only the account can do.
**The Mac App Store gets a package of its own** (#457):
`tool/macos_appstore.sh <version> [--upload]` builds the tag in a
worktree, as the TestFlight script does, but as an Xcode archive signed
for the store and exported as a `.pkg`, not the Developer ID zip that
`release.sh` notarizes. Same bundle id, same sandbox, same container: the
Mac version is a second platform of the iPhone app's App Store entry
(Universal Purchase), so it shares that entry's category, privacy label
and export answer. What the store asks of the bundle is in the project
for both packages -- `LSApplicationCategoryType` and
`ITSAppUsesNonExemptEncryption` in `macos/Runner/Info.plist`, and
`macos/Runner/PrivacyInfo.xcprivacy`, the iPhone manifest without the
widget's app group reason -- and the script only checks it, in the
archive and again in the package. Signing is automatic with the API key
(`-allowProvisioningUpdates`): Xcode makes the store certificates and the
profile on Apple's side; the project's own Release signature stays ad
hoc, which `release.sh` relies on. The archive also signs the Swift
packages' resource bundles (`Contents/Resources/<package>_<target>.bundle`,
each plugin's privacy manifest, no code) with the development
certificate, and the export leaves them so: App Store Connect then threw
the whole first upload away with ITMS-90284, after `altool
--validate-app` had passed it. The script takes their signature off in
the archive, before the export, and refuses a package in which anything
is signed by another certificate than the app. Before uploading, `altool
--validate-app` asks Apple; a missing macOS platform in the App Store
entry shows there, a wrong nested signature does not. The script never submits, and never starts what it
built: a store-signed app runs only once the App Store has installed it,
and it would be the real household's.
**The Mac's arm64 half has a fixed baseline too** (#375): armv8.4-a,
which every Apple silicon Mac runs, dot product included. Left at
"native", Apple clang on the M5 that builds it made that apple-m1 plus
v8.7, i8mm and bf16; none of those was in the library yet, but one a
newer compiler vectorised in would have stopped the translator on every
M1 with SIGILL while this machine ran it. `build_macos.sh` keeps a stamp
of SDK, toolchain and arguments per architecture and starts a directory
over when it changes, as `build_ios.sh` does, and ends with
`check_arm64_baseline.sh`: the arm64 slice is disassembled with every
extension on and refused if it holds i8mm, bf16, SVE or SME -- SVE and
SME by their z, p and za registers and by the few instructions that
touch only general ones (`cntw`, `rdvl`, `addvl`) -- and refused as well
when it counted no instruction at all, which an objdump printing another
layout would otherwise pass. Checked against libraries built to have
them (`test/translator_build_test.dart` builds them on a Mac), and
against 3.0.0's, which had none. Model packs are
checked against Mozilla's SHA-256 and get their manifest last. **A newer
version of a pack already here never replaces it in place** (#220): it is
fetched into `<code>.new` and swapped in by two renames once every file
has passed, so a broken-off update leaves the working pack as it was; a
`<code>.old` without its `<code>` is put back on the next read. The list's
`filter_expression` is read only in the one shape it has used (OS and
channel, `==`/`!=`, `||`/`&&`) and a record in any other shape is passed
over. See [`docs/uebersetzer-offline-plan.md`](docs/uebersetzer-offline-plan.md).

`features/first_aid/` is the instructions, the drawings the app paints
itself, the pictures by others beside them (#172), the compression pacer
and the optional video pack. It is the only
feature that is fully usable the moment the app is installed. See
`docs/erste-hilfe.md`.

`features/sharing/` is the shared-folder sync. `SyncFolder` is an interface
over "a directory" with a `dart:io` implementation, so the merge is tested
against an in-memory folder with several databases standing in for devices.

Keep decision logic in `application/` so it stays testable without a widget
tree; the test suite deliberately targets that layer rather than the UI.

## Gotchas worth knowing

- `flutter test integration_test/` leaves a
  `GeneratedPluginRegistrant.java` behind under
  `android/app/src/main/java/io/flutter/plugins/`, with the
  integration_test plugin registered in it. The file is git-ignored, so it
  never shows up in a diff, and the next `flutter build apk --release`
  compiles it against a classpath that has no integration_test: the build
  dies on "Package dev.flutter.plugins.integration_test ist nicht
  vorhanden" and points at a file nobody wrote. Deleting it is enough --
  the build regenerates it correctly. `tool/android_release.sh` removes it
  before building for exactly this reason.
- `file_picker` is pinned to `^8.3.7`; 9.x/12.x break file picking on macOS.
  The reason is written out in `preppsuite_flutter/pubspec.yaml` — read it
  before bumping.
- `notificationsEnabledProvider` returns `false` for one turn of the event
  loop before its persisted value loads. Anything that *acts* on the setting
  rather than displaying it must `await ensureLoaded()` first.
- Warning region filtering is coarse by design: BBK is Kreis-level at best,
  MeteoAlarm's area is free text that `DwdAreas` maps to a district where
  it can, and "concerns everyone" where it cannot (see "A `regionKey`
  must never be free text" below). See
  [`docs/warning-feeds.md`](docs/warning-feeds.md).
- Background polling is dependable on Android (15-minute floor, a platform
  limit) and opportunistic on iOS. The app never promises the iOS case.
  **Until #345 it never ran on iOS at all.** The plugin submits a
  `BGAppRefreshTask` under the task's *unique name*
  (`warningPollTaskUniqueName`, `preppsuite.warningPoll.periodic`), and
  `Info.plist` permitted only the task name; and BGTaskScheduler takes a
  launch handler only before launching ends, which nothing registered.
  The refused submit was logged by the plugin and looked like success in
  Dart. `AppDelegate.swift` now registers the handler and the background
  engine's plugins in `didFinishLaunching`, and `Info.plist` permits the
  unique name; `test/ios_background_poll_test.dart` keeps the three in
  step. The same delegate method sets `UNUserNotificationCenter`'s
  delegate: without it iOS shows no banner while the app is open, and a
  warning found by a foreground poll was marked as told unseen. The
  simulator has no background scheduler, so only a device shows a run.
  Such a run has about thirty seconds, and `workmanager_apple` 0.9.11 only
  logs when they are over; it neither stops the run nor completes the task,
  and iOS ends the app for that. The run therefore ends itself after
  `iosWarningPollLimit` (24 s) and closes its database first (#491).
- NINA delivers the same warnings in ~30 seconds against this app's 15
  minutes. The warning screen says so rather than pretending otherwise.
- Android and iOS both reach picked storage through the same channel
  (`NativeSyncFolder` and `NativeByteRangeSource` in Dart; `MainActivity.kt`
  and `StorageBridge.swift` natively), for different reasons: a
  `content://` tree is not something `dart:io` can open, and an iOS URL
  works only inside a security scope and only until the process ends. The
  method names on that channel must stay identical on both sides, and all
  implementations must produce the identical folder layout —
  `deviceFilePath` and friends in `sync_folder.dart` are the single
  definition of it. A few methods are one platform's own: `release` only
  on Android (#410) and iOS (#533), where `releaseStorageGrant` calls it
  for a handle; `excludeFromBackup` only on iOS, `resolvePath`,
  `remember` and `mount` only on macOS.
- **The scheme in a stored location is what picks the reader.**
  `content://` is Android, `bookmark://` an iOS bookmark, anything else a
  path. Read from the value rather than from the running platform, because
  a restored backup or a synced preference can carry another platform's
  handle. `isNativeStorageHandle` is the one place that decides.
- iOS must never copy a picked archive. `UIDocumentPickerViewController`
  is created with `asCopy: false`, and `LSSupportsOpeningDocumentsInPlace`
  is set — a country map extract or a Wikipedia archive is gigabytes, and
  the copy would land in the container and be swept away with the cache.
- The macOS build runs **in the app sandbox** (since 0.14.0), and the Mac
  App Store would take it no other way (#457). Under the sandbox a picked
  folder's permission dies with the process; the security-scoped
  bookmarks in `macos/Runner/StorageBridge.swift` keep it (see the
  sandbox entry further down). `test/macos_appstore_test.dart` refuses a
  `Release.entitlements` without the sandbox or with a temporary
  exception.
- **Linux has no scheduled notifications at all.** The freedesktop
  specification only knows notifications shown now, so the plugin
  implements neither `zonedSchedule` nor `pendingNotificationRequests` and
  throws when either is called — which, from a timer behind every tab, is
  an unhandled exception every few minutes. `supportsScheduledNotifications`
  gates both, and the settings screen explains rather than offering a
  switch that cannot work. Warnings still arrive there; they are shown,
  not scheduled.
- **Windows lists a pending reminder by its id alone, and schedules a
  second one under the same id beside the first** (#343). The plugin
  reads `GetScheduledToastNotifications` back as bare tags, without
  payload; `AddToSchedule` never replaces (measured on TestWindows
  2026-12-04: three times the same tag, three toasts); its cancel removes
  the first match and stops. Matching by payload therefore cancelled
  nothing, and every start added the whole set again. There every
  scheduled notification is a reminder, so `cancelReminders` takes every
  pending id except the three single reminders, once per listed entry,
  and those three are cleared before they are scheduled again.
  With notifications switched off, the inventory's scheduler cancels
  all seven kinds at every start: the other three schedulers only cancel
  at the moment of switching off, which there took one copy of many.
  `pendingNotificationsKeepPayload` and `schedulingReplacesSameId` say
  where this applies; `test/core/notification_windows_reminders_test.dart`
  drives the service against a fake built from the plugin's C++. A new
  kind of *scheduled* notification on Windows would be taken for a
  planned reminder: give it a fixed id in `_singleReminderIds` or think
  again.
- **The notification plugin is not ready when `initialize` is called, but
  when it has answered** (#517). Since `flutter_local_notifications_windows`
  4.1.0 the setup runs on a thread of its own, and every other call throws
  until it is done. Everything in `NotificationService` that touches
  `_plugin` therefore awaits `_ensureInitialized` first; it shares the
  setup under way and forgets a failed one, so the next call tries again.
  `_initialize` itself must not go through it. On Windows `false` is a
  failure, on Apple's systems it is the answer about a permission that was
  not asked for. `test/core/notification_setup_test.dart` holds a slow and
  a failing setup against it.
- iOS needs a deployment target of at least 14.0 — `workmanager-apple`
  brings the floor. It lives in three places in `project.pbxproj` plus
  `ios/Podfile`.
- The `zstandard` iOS and macOS pods copy zstd's sources in at `pod
  install` and **delete them again after every build**. A build that
  follows another without an intervening `pod install` therefore fails
  with "Build input file cannot be found". Running it again fixes it.
- `HomeShell` draws its nine destinations three ways — a bar below a
  phone, a rail beside anything wider, and a "more" sheet for what the bar
  has no room for — from one `ShellDestination` list, so a destination
  cannot reach one and not the others. `shellNavigationFor` and
  `shellSlotsFor` in `home/application/` decide, and are the testable
  half. `shellSlotsFor` guarantees the open destination is always on the
  bar, swapping it into the last slot when it would otherwise be hidden;
  without that the bar shows no selection while that screen is on display.
- Warnings are both a banner above every tab and a destination. The banner
  is the one that must be seen without looking; the screen behind it is
  where the history, the filter and the ones concerning somewhere else
  live. The overview card, the destination badge and the banner all count
  through `isWarningRelevant`, so none of them can report calm while
  another is red.
- Anything at the very top of `HomeShell`'s body is under the status bar.
  The shell consumes the top inset itself, once, so the warning banner
  does not sit beneath the clock and the tab below is not handed an inset
  nothing used. A second `SafeArea` inside either would double it.
- The photo editor's crop rectangle is a fraction of the *picture*, not
  of the box it is drawn in. `_CropArea` therefore sits inside an
  `AspectRatio` set to the image's own proportions and draws with
  `BoxFit.fill`; with `contain` the letterboxed margin would count as
  part of the picture and the crop would land somewhere else than the
  frame did. Rotation happens before the crop in `applyPhotoEdit` for the
  same reason: the rectangle was drawn on the turned picture.
- `img.decodeImage` throws on a truncated file rather than returning
  null — it sniffs the format by reading a header straight out of the
  buffer. `applyPhotoEdit` catches, because it runs on a worker isolate
  and an uncaught throw there loses both the picture and the message.
- **The distributable Android package is not what `flutter build apk`
  produces.** Since 0.11.0 the APK carries a signing-certificate lineage
  (`android/signing-lineage.bin`) proving the old debug key authorised the
  release key, which is the only thing that lets an existing 0.8.0-0.10.0
  install update instead of being uninstalled. The Android Gradle Plugin
  cannot attach a lineage, so `tool/android_release.sh` re-signs the Gradle
  output with apksigner and refuses to leave behind an APK where the
  certificate per SDK range is not exactly: debug for API 24-32, release for
  API 33+. Handing out the plain Gradle APK is not a cosmetic mistake — it
  breaks the update path silently and costs the user their local data.
  Consequence: `~/.android/debug.keystore` is part of the signature, not a
  leftover, until `minSdk` reaches 33. The 33 boundary is apksigner's
  default (rotation goes into a v3.1 block); see README for why it is not
  lowered to 28.
- **The first Windows build in a fresh checkout can produce a plugin DLL
  that will not load.** Seen while packaging 0.13.0: the build reported
  success, and the app died at startup with `0xC0000142`
  (`STATUS_DLL_INIT_FAILED`) before any Flutter code ran, so there is no
  log and no crash report. Swapping the rebuilt DLLs one at a time found
  `desktop_webview_window_plugin.dll`; the build had also printed "Nuget.exe
  not found, trying to download or use cached version", which is how it
  fetches the WebView2 package. `flutter clean` and a second build produced
  a working DLL from the same source. Nothing detects this except starting
  the binary — which is why every desktop package is launched before it
  ships, not merely compiled.
- **`android/gradlew clean` deletes every platform's build output, not
  Android's.** `android/build.gradle.kts` redirects
  `rootProject.layout.buildDirectory` to `preppsuite_flutter/build` — the
  directory Flutter puts *all* platforms under — and the `clean` task it
  registers deletes that whole directory. Running it in the middle of
  assembling a release throws away the macOS and Linux bundles that are
  already built. Use `flutter clean` if that is what you mean, and
  otherwise nothing: the Android build has no stale-output problem that
  needs it.
- **The shopping list answers two different questions and keeps them
  apart.** The gap to the household target (`calculateSupply`) says
  whether the stores would carry everyone through the planned days; the
  per-item lines say what goes in a basket, and only an item whose
  household gave it a `minQuantity` can be short of one. An item without a
  minimum is unanswered, not empty — counting it as missing would fill the
  list with everything ever entered.
  What was bought goes back the same way (#265): lines ticked as bought
  are offered at what they were short, changed to what was really
  bought, and `InventoryController.bookPurchases` adds that to each row
  **as stored**, not as the list showed it, in one transaction, with the
  count's date moved on. The undo takes the amounts off the rows as
  stored then. Before, the stock learned of the shopping one form at a
  time.
  **Stock is what is there today** (#268). For a pack of medicine in
  daily use the stored quantity is the count on the day it was counted;
  `stockToday` (`stock_today.dart`) takes a dose off for every calendar
  day since. Everything that compares stock with a minimum (shopping
  list, overview, badge, filter, list row, the missing-equipment report,
  linked checklist lines), shows it, or writes a new count from it
  (`consumeQuantity`, `bookPurchases`, the edit form's figure) goes
  through it. Working from the stored figure, the shopping list never
  listed such a pack until somebody recounted, and booking a purchase or
  a use onto it restarted the count from the old figure: thirty counted
  twenty days ago plus thirty bought was sixty from today instead of
  forty, and the prescription reminder came weeks late. A reserve put
  into daily use is counted from that day. The report no longer filters
  in SQL, which does not know the days.
  Since the form offers today's stock, a figure saved that differs from
  it is a count too, even where it equals the stored count (#471): a new
  pack of thirty after the last thirty is the commonest count there is,
  and compared with the stored figure alone it kept the old date, read
  as empty and brought no prescription reminder.
  2.8.7 missed four places (#272). A checklist line was ticked by
  today's stock but its subtitle named the count, printed as a double
  ("30.0 Tablette"), and so did the list a pack is linked from; the
  lists' progress now passes the calendar day too. The medicines screen
  said "Bestand 30" beside ten days left: it shows today's stock, with
  the count and its date after it. The CSV export wrote the count, and
  a file without a count date has to carry today's stock instead. And
  the rotation kept a pack that had been taken down to nothing.
  The raw `quantity` stays right where the count itself is meant: the
  sync and backup records, which carry `stockCountedAt` beside it.
  **Nothing left, nothing to expire** (#281). `isUsedUp` is today's stock
  at zero. Such a row keeps its date and stays in the list (the shopping
  list finds it through its minimum), but the overview, the badge, the
  filter, the list row, the expiry and battery reminders and the
  calendar export leave its date and its battery check alone. Only the
  rotation and the calendar export did before; since #276 books fridge
  food out to zero after a blackout, the milk thrown away counted as
  "expired" and a week later came a reminder that it was about to be.
  The expiry reminder asks about the morning it rings, so a pack in
  daily use that will be empty by then gets none. A figure that is not
  a number is not "nothing": its row is flagged as broken, and its date
  still counts. The badge counts through `countNeedingAttention`, the
  filter's own tests, so the number and the list behind it agree.
- **The rotation queue leaves out what cannot be rotated.** No expiry date
  (salt) and nothing left (nothing in stock today) are both excluded, and days are
  counted as calendar days rather than elapsed hours so "tomorrow morning"
  reads as 1 and not 0. Its `soon` window is the overview's `soonWindow`,
  re-exported rather than redeclared: the two must never disagree about
  the same item. The inventory filter's "expiring" is the same window
  through `expiresSoon` (#271); it was a week, and "5 soon" on the
  overview opened a list with two. The overview counts it in calendar
  days as well, not as thirty times 24 hours from the moment it is drawn,
  which lost the thirtieth day across the end of summer time.
- **Days between two dates are counted on the dates.**
  `calendarDaysBetween` (`lib/core/calendar_days.dart`) is the one way the
  rotation, the backup reminder, the charge check, the medicines and the
  warning day count them. Two local midnights are only 23 hours apart
  across the start of summer time, and `difference(...).inDays` rounds
  that down: until 2.7.6 every count from winter into summer was a day
  short, and the day after the change an item that ran out the day before
  read "heute" (#233). A date is also good through its day everywhere: the
  overview and the attention badge counted an item as expired from
  midnight on its date while the list and the rotation said "heute"
  (#234). `test/core/calendar_days_test.dart` runs a second time under
  `TZ=Europe/Berlin`, beside the calendar export's test; in UTC it cannot
  fail.
- **An encrypted folder is written as `household.json` version 2, a plain
  one stays at version 1.** Writing 2 unconditionally would lock every
  household out of its own folder the day one member updated, because an
  older app refuses a version it does not know. For an encrypted folder
  that refusal is right — it could not read the device files anyway — and
  for a plain one it would be a disaster.
- **Encryption cannot silently fall back to plaintext.** A household-specific
  requirement is persisted locally and survives forgetting its key. Missing or
  plain metadata for a previously encrypted household stops sync with
  `encryptionChanged`, including a second identity check before publication.
  Version 2 without vault metadata is invalid. A saved key must pass the
  folder's authenticated check value before reading or writing.
- **A new folder for such a household is founded sealed, with a new
  password (#214).** The requirement also forbids founding an empty folder
  in the clear, and the old key cannot be reused: the salt it was derived
  from lived in the old folder's `household.json`. Until 2.6.7 the join
  stopped there and said `unreadable` ("liegt bereits ein Haushalt") about
  a folder that was empty, with no way on. `joinFolder` now answers
  `needsPassphrase`; the settings card asks for a password and joins again,
  and `FolderEncryption.found` writes a sealed `household.json` with a
  fresh salt, the key stored first as in `enable`. A plain folder offered
  to an encrypted household is `notEncrypted`, its own message, no longer
  `unreadable`.
- **A device without the folder key writes nothing at all**
  (`SharedFolderSyncError.locked`). Publishing a plaintext device file
  into an encrypted folder would silently undo the encryption for every
  row that device owns, and no later sync would put it back.
- **A sealed folder reads sealed device files only.** The household id is
  in the clear in `household.json`, so anybody with write access to the
  folder could otherwise plant rows or tombstones without the passphrase,
  and every device would publish them onwards under the seal. A device not
  switched over yet loses nothing: its rows wait in its own database, and
  a plain file of its own in a sealed folder makes its next run publish
  regardless of `dirty`. Such files are not counted as skipped, so they do
  not turn into `unsupportedVersion`. They are named in
  `SharedFolderSyncResult.plainDevices`, the card counts them, and on
  request `deletePlainDeviceFiles` removes another device's file that is
  still plain (#342).
- **`HouseholdPlans.clientId` is the household id, not a generated one.**
  Every other table follows "a client id is generated once, on one
  device"; the plan deliberately does not, because it is a single record
  the whole household edits. Two devices writing the same key let
  last-writer-wins settle it; generated ids would give each device its own
  plan and the two would never converge. The price is that
  `adoptHouseholdId` has to *re-key* this row rather than re-stamp it —
  keeping its `updatedAt`, so the joined household's own plan can still
  win — and `_syncableTableNames` must not list it, because that list is
  read by the schema-6 repair, which runs before schema 10 creates the
  table.
- **`HouseholdMembers` is health data, and so is a stock row that is a
  medicine somebody takes** (`health_data.dart`). Both travel through a
  sealed shared folder like every other row and stay out of one in the
  clear (#428); the emergency-card screen says which of the two states
  the household is in before anyone types a diagnosis into it. Unlike the
  plan, the cards' client ids are generated: these are many rows, each
  created on one device, so `adoptHouseholdId` re-stamps them the
  ordinary way.
- **macOS ties every permission to the code signature, not to the bundle
  id.** The designated requirement of an ad-hoc signed app is a `cdhash`
  — a fingerprint of that exact binary — so every build is a different
  app as far as TCC is concerned, and folder and location access get
  asked for again after each update. A real signing identity is the only
  thing that fixes it for camera and location; the sandbox is what fixes
  it for folders. Since #387 the release is signed with the Developer ID
  (`tool/macos_sign.sh --identity auto --profile auto`), and its
  requirement names the team and the identifier instead of one binary.
- **The Mac package is signed with the Developer ID, with its profile,
  and notarized** (#387). The Developer ID alone would not have given the
  app a key: the data protection keychain wants
  `com.apple.application-identifier` and `keychain-access-groups`, and a
  Mac honours them only when a provisioning profile in the bundle allows
  them. A Developer ID profile (`MAC_APP_DIRECT`) needs no devices;
  Xcode's own automatic signing would not make one from the command line
  here, because it wants a development profile for a registered Mac
  first. `tool/macos_developer_id.py` finds the identity (by its hash --
  the name is a person's), finds or creates the profiles for
  `de.dasevo.preppsuite` and `de.dasevo.preppsuite.test` through the App
  Store Connect API, and adds the identifier, the team and the app's own
  keychain group to the entitlements at signing time. None of them is in
  `Release.entitlements`: an ad hoc build with them would not start, and
  the team id does not belong in the repository. `tool/macos_notarize.sh`
  submits with the API key `docs/testflight.md` stores, staples the
  ticket and refuses the app unless Gatekeeper calls it "Notarized
  Developer ID". `tool/release.sh` checks identity, profiles and key
  before it builds anything; `RELEASE_MAC_AD_HOC=1` is the old package.
  `tool/macos_install.sh` installs a notarized release as it is and signs
  the test copy again with its own profile. It refuses to replace a copy
  from the Mac App Store (`Contents/_MASReceipt`) unless given
  `--app-store-ersetzen`, because that copy belongs to root and would stop
  getting updates; a bundle it cannot delete afterwards is named with the
  `sudo` command instead of ending the run (#477). A household that ran
  unencrypted stays so until somebody starts the encryption on the
  "Lokale Verschlüsselung" card; a new one starts encrypted.
- **An ad-hoc signed macOS build has no data key, so nothing on it is
  encrypted at rest.** `flutter_secure_storage` uses the data protection
  keychain on macOS, and writing to it needs an application identifier the
  ad-hoc signature does not carry: every write fails with `-34018`
  ("A required entitlement is not present"), while reads return nothing.
  `initializeOrMarkUnavailable` then runs the installation as plaintext —
  database, private preferences and photos alike. Measured on 2026-10-01
  with `integration_test/native_photo_vault_test.dart` under a bundle id
  of its own; the pictures are still shown in that state, sealed or not.
  Run it the same way: switch `PRODUCT_BUNDLE_IDENTIFIER` in
  `macos/Runner/Configs/AppInfo.xcconfig` to a throwaway id for the run
  and back afterwards — under the ordinary id it would open the real
  household's container. The entries of different ids are kept apart (a
  read-only probe under the throwaway id saw none of the others).

  The same test passed on TestKubuntu (KWallet through the Secret
  Service) and on TestWindows on 2026-10-01: a key, an encrypted
  database, old pictures sealed and still shown. Each needs its own
  throwaway identity in the copied source, never in the repository —
  `APPLICATION_ID` in `linux/CMakeLists.txt`, `ProductName` in
  `windows/runner/Runner.rc` (the key store file lives under
  `%APPDATA%\<CompanyName>\<ProductName>`; the Credential Manager entry
  that wraps it is shared by every app using the plugin, so leave it
  alone). Linux runs over ssh with the Plasma session's `DISPLAY`,
  `WAYLAND_DISPLAY`, `XDG_RUNTIME_DIR` and `DBUS_SESSION_BUS_ADDRESS`
  exported. Windows does not run under `flutter test` at all from here:
  over ssh the Credential Manager has no logon session behind a key
  login, and in a scheduled task in the console session the tool never
  gets the app's log connection. What works is building the test as an
  app over ssh (`flutter build windows --release -t <test>`, with
  `C:\src\tools` on `PATH` for `nuget.exe`) and starting that exe from a
  scheduled task with `/it`, the test writing its results to a file.
  **Never configure that build from an elevated task:** a first CMake run
  there left `CMAKE_INSTALL_PREFIX` at `C:/Program Files/preppsuite_flutter`,
  the install step wrote the bundle there, and the build folder held
  nothing but the exe — which then exits with `0xC0000135`.
- **The macOS build runs sandboxed since 0.14.0**, with
  `macos/Runner/StorageBridge.swift` as the AppKit twin of the iOS file —
  same method names, same `bookmark://` scheme, same Dart above it. The
  panel is the one part that cannot be shared: picking and writing the
  bookmark must happen in a single native call, because the permission
  hangs on the `NSURL` the panel returns and not on its path.
- **The identifier changed from `de.status403.preppsuite` to
  `de.dasevo.preppsuite`** (and `.test`), for a store listing. On the
  desktops the first start under the new one carries the household over
  (`lib/core/former_identity.dart`): renamed where possible, copied
  through a sibling folder where not, never deleted. On macOS that needed
  a read-write temporary exception for the two former containers in both
  entitlements files, and `MainFlutterWindow.swift` read the preferences
  from the old container's `NSUserDefaults` plist before the engine
  started. Both went in 3.0.4 (#423), the same way #80 went: every
  installation had moved, and a store rejects the exception. **Coming to
  macOS from 2.x now means installing a version up to 3.0.3 first** and
  starting it once. Linux and Windows still carry the household over. Security-scoped
  bookmarks belong to the identifier that made them, so a chosen data
  folder, the shared folder and the download folder have to be picked once
  more; the overview already says so for the data folder (`missingChoice`).
  On Linux the database key is in the keyring under a name built from
  `APPLICATION_ID`; `linux/runner/former_identity.cc` copies the entry
  before the app starts, or the database would end in recovery. Android
  and iOS cannot be helped: a new identifier is a new app with its own
  sandbox, and the household moves through a backup.
- **Apple's automatic container migration only runs when the system
  creates the container.** A container left over from an earlier
  sandboxed launch makes it skip silently, and the app then starts on an
  empty household while the real one sits outside, unreachable. That is
  not hypothetical — it is what the development machine looked like.
  From 0.14.0 to 2.3.8 `SandboxMigration.swift` did it explicitly, with
  read-only temporary-exception entitlements for the app's own two old
  locations. Both were removed after 2.3.8 (#80): every installation had
  long been carried over, and an exception kept "for now" is one nobody
  ever removes. **Coming from 0.13.1 or older means installing a version
  up to 2.3.8 first**, starting it once, and only then updating.
- **`flutter build macos` puts `com.apple.security.get-task-allow` in the
  Release bundle** — a debug entitlement that would be rejected by
  notarization. `tool/macos_sign.sh` re-signs from `Release.entitlements`
  and strips it, which is one more reason to run it on anything shipped.
- **`FileHandle.read(upToCount:)` and `seek(toOffset:)` need macOS
  10.15.4**, and the deployment target is 10.15. `StorageBridge` keeps the
  older non-throwing pair behind an `#available` for those four point
  releases rather than raising the minimum.
- **Spotlight's app results come from Launch Services, not from the
  disk.** Deleting a copy of the app does not remove it from the search:
  the database keeps an entry per bundle it has ever seen and goes on
  offering it. Seventeen of the twenty PreppSuites registered on the
  development machine pointed at paths that no longer existed — old
  release folders, the Trash, an external volume. `lsregister -u <path>`
  removes one, and `tool/macos_spotlight_clean.sh` does the sweep;
  `tool/macos_install.sh` runs it. `.metadata_never_index` is not an
  alternative — on macOS 26 the marker is ignored, verified with a probe
  file next to it — so a build must be removed rather than hidden.
- **Nothing of this app goes into a cloud backup.** Android's is on by
  default and would have taken the shared folder's key out of
  `SharedPreferences` along with the household database — a second copy
  somewhere the household does not control, which is the exact thing
  `folder_crypto.dart` exists to prevent. `allowBackup="false"` plus
  `data_extraction_rules.xml` close it; device-to-device transfer stays
  allowed, because that is a cable between two phones in the same hands.
  On iOS the equivalent is per-file: `excludeFromBackup` marks every
  download, or a fifty-gigabyte encyclopedia would be uploaded to
  somebody's iCloud.
- **A failure reaches the screen as a sentence, not as a type.**
  `describeError` maps the failures that actually happen — no network, an
  archive that moved, a refused permission, a database complaint — onto
  plain language, and keeps `error.toString()` only for the ones nobody
  named. This app is opened when something has already gone wrong, which
  is the worst moment for "SqliteException(11)".
- **An index records how it was built.** `KnowledgeIndexDatabase` keeps
  the stemmer's name in its own state, and `search` reads it back rather
  than working it out again. A query stemmed differently than the text
  finds nothing, and nothing reads exactly like an article that is not
  there — there is no error to notice. It also settles the upgrade: an
  index from before 0.15.0 answers null, is searched unstemmed, and goes
  on working instead of being thrown away, which for a whole Wikipedia
  would be an hour of rebuilding. The layout is recorded the same way, as
  `format`: `fts5-ranked-v3` since #391, `fts5-terms-v2` for the unranked
  layout of 23 September to #391, nothing for the indexes before it. An
  outdated format is offered a rebuild, never rebuilt unasked.
- **The stemmers are transcriptions, not approximations, and stay at
  Snowball 2.** `germanStem`, `englishStem`, `spanishStem` and
  `frenchStem` follow the `.sbl` sources word for word and are measured
  against Snowball's own expected output -- 35 033 German, 29 417
  English, 28 390 Spanish and 20 805 French words, no disagreement
  (`tool/snowball_stems.sh` regenerates the fixtures from pinned files).
  Snowball 3 has changed several of the algorithms since; moving to it
  would make an existing index answer differently than its queries are
  stemmed, so it would need the stemmer name in the index to change and
  old indexes to be rebuilt or kept on the old name.
- **A `regionKey` must never be free text.** The region filter compares
  keys, and a key it cannot match does not read as "somewhere else" — it
  reads as nowhere, and the warning is dropped. MeteoAlarm's `areaDesc`
  went in unchanged until 0.15.0, which cost every severe-weather warning
  it carries: measured against a live feed, 121 of them, none reaching a
  household that had set a region. `DwdAreas` now maps the name to a
  district key, and `null` — "concerns everyone" — is the fallback,
  because for a civil-protection alert too many people is the safe error.
- **The six BBK sources are asked at once.** One after another meant six
  round trips to the same host before the warning list could be drawn —
  115 ms against 28 measured live. The number is small on a desk
  connection and is not the point: on mobile data at 200 ms a round trip
  that is a second and a quarter in front of the screen somebody opens
  first in an emergency. `BbkFetchResult.complete` still means every
  source answered.
- **The air quality index is the UBA's, class and thresholds alike.**
  `luftdaten.umweltbundesamt.de/api/air-data/v4`, no key. The
  `airquality` endpoint returns an index of 0 to 4 per hour per station
  and each pollutant's own index beside it; the class boundaries come
  from `thresholds` rather than being written down here, because they
  have already changed once — the UBA publishes both the classic index
  (`aq`) and its post-WHO-2021 revision (`aq4`) on the same endpoint.
  Version 3, which ends on 1 February 2027, returned `aq`; version 4
  returns `aq4` at scope 2, and the client takes exactly that (#320).
  Measured on 12 November 2026 over five stations and 236 hours, every
  class version 4 gave lies in its `aq4` span; `aq` disagreed for half
  the nitrogen dioxide and ozone hours. The particulate values differ
  too — 68 against 37 µg/m³ of PM₁₀ for the same hour and station — so
  the two versions do not average them the same way. A reading kept from
  before the change names no index and is not shown, and the live test
  checks real readings against the spans the screen prints. Spans that
  do not come leave a fresh reading standing, shown without them. **The UBA's
  behaviour advice is deliberately not shipped**: it is published only as
  images, and paraphrasing somebody else's health advice is exactly what
  the rule against invented scales exists to prevent. The screen names
  the class, names the pollutant the class came from, and points at the
  source. Two things the interface does that cost an hour to find: asking
  for every station at once answers 502, so it is asked per station; and
  the same request answers 404 now and then, which is why there is one
  retry.
- **The Autobahn service answers per road, so the roads are chosen.**
  `verkehr.autobahn.de/o/autobahn`, no key. Closures and warnings are
  fetched; roadworks are not — the same interface lists over a hundred
  per motorway, almost none of them blocking anything. Titles are mixed
  and there is no rule to lean on: of 25 closures on the A2, 16 began
  with "A2 | …" and the rest were free text out of a roadworks system, so
  the screen prefixes the road itself. `future` arrives as a real boolean
  and `isBlocked` as the string "true"/"false"; both are read for what
  they are. And an open road answers with an empty list, so failure is
  recorded as failure and never inferred from emptiness — "nothing is
  shut" and "could not ask" looking the same is the one way that screen
  could actively mislead somebody.
- **The DWD's fire-danger paths carry a dataset version.** `v2-3--0` is
  in every file name, so a bump there breaks every request at once while
  the code stays perfectly valid. It is a constant in
  `fire_danger_client.dart` and the live test is what notices.
- **Heavy rain is the BKG's map, read around the house, not at it**
  (#115). `sgx.geodatenzentrum.de/wms_starkregen`, the *Hinweiskarte
  Starkregengefahren*, dl-de/by-2-0, no key. One `GetFeatureInfo` per
  point asks the four group layers (depth and flow, both scenarios) at
  once and answers per state layer in plain text. Depth is in
  centimetres and flow in m/s; the classes are the service's own legend,
  colours included. Three things that cost a measurement to learn: the
  cell under a building answers `-9999`, so the screen samples seventeen
  points out to 25 m and reports the deepest water; a neighbouring
  state's layer answers `0` well past its border, so water counts from
  any layer and "hardly any" only from the state's own (#489: the
  Saarland has no layer for the extreme rain and was dry in it by
  Rheinland-Pfalz's zero, Saarbrücken with 37 cm in the milder one); and
  Baden-Württemberg and Bayern have no layer at all, so a point there is
  "not covered", never "dry" — the state comes from the same two-decimal
  Nominatim lookup as the warning region. A lookup that fails is not
  "outside Germany": the state of the last check at the place stands in,
  and without one only water is said. A text that is neither values nor
  "no features were found" is an error, not a place without a value. The map leaves out sewers and infiltration; the
  screen says so. The answer is kept in `PrivatePreferences`: it is the
  household's address.
- **River floods for all sixteen Länder** (#124, #148). The
  EU Floods Directive maps three floods per Land with the same five LAWA
  depth classes, but every Land runs its own service. Niedersachsen is
  the NLWKN's ArcGIS service on `umweltkarten-niedersachsen.de`
  (`HWSchutz_wms/MapServer`, raster layers 20–22), asked with `identify`
  per sample point. The service gives pixel values and not which class
  they are; read off the rendered map against the legend swatches on
  2026-10-07 (the layer draws at about 70 % opacity, which has to be
  taken out first): 1–5 in HQhäufig and HQ100, 11–15 in HQextrem, the five
  classes in order, `NoData` where the flood does not reach. The extreme
  layer's five "protected" classes behind defences turned up in no sample,
  so unknown values are dropped, not guessed. The source line names the
  NLWKN but not the contact address in the service's copyright text -- an
  e-mail address has no place in this repository.

  **Bayern** (#130) is the LfU's WMS `gdi/wms/wasser/wassertiefen`
  (`wt_hqhaeufig`, `wt_hq100`, `wt_hqextrem`), asked with GetFeatureInfo
  as GeoJSON. Its polygons name the class in words — "größer 0 - 0,5 m"
  up to "größer 4,0 m", read at Passau on 2026-10-08 — and several can
  overlap at one point, which the deepest-class rule already handles;
  "nicht ermittelt" is dropped. **Nordrhein-Westfalen** (#129) is the
  LANUV's WMS `umwelt/wasser/HW_Gefahrenkarte`, layers
  `Tiefen_Ueberflutungsgebiet_hw|mw|nw` (high, medium, low probability),
  which answer with the computed depth in metres as the pixel value and
  `NoData` where dry. NRW's own class number beside it is not the LAWA
  scheme (7.1 m came back as class 4), so the metres are classed here.
  The separate layers for land behind defences are left out in both, as
  the protected classes are in Niedersachsen. NRW's licence is the Data
  Licence Germany 2.0 and asks for "Land NRW (year)" as the source, which
  is the source line. WMS 1.3.0 in EPSG:4326 takes latitude first in the
  bounding box; the tests pin that.

  **Every other Land comes from the BfG's national map** (#148), which
  also closes **Baden-Württemberg** (#131): the LUBW's own depths are on
  the state intranet, but the Länder report their maps to the BfG, and
  `geoportal.bafg.de/arcgis3/rest/services/nHWGK_HWRK_2027` serves them
  as one ArcGIS map service per scenario for rivers -- `RWHi`, `RWMe`,
  `RWLo` -- with a polygon layer per Land. Read on 2026-10-09:

  - The legend is the same everywhere: 11–15 the LAWA classes, 31–35 the
    same "nachrichtlich" (taken over from another authority, counted),
    16/17 Saxony's own 0.5–2 m and >2 m (put at the deeper class), 18
    flooded without a depth (`floodDepthUnknown`, shown as such), 21–25
    behind defences (left out). The value field is not: `T_class`,
    `gridcode`, `SIGD_CD`, `WT_KL`, `rastervalue`, `LEGENDE` -- each
    layer's renderer names it, so it is read from there.
  - Layers are named after the Land (`DEHE`), except one per service
    called "Wassertiefen" that holds a different Land each time (Saxony
    in `RWHi` and `RWMe`, Baden-Württemberg in `RWLo`). The household's
    own layer is the named one, or else an unnamed one whose extent holds
    the point.
  - Only the own layer says whether a scenario is mapped. The extents are
    overlapping rectangles: Rhineland-Palatinate's covers Saarbrücken, and
    asking it called the Saarland's unmapped frequent flood "dry". Other
    Länder's layers are still asked, for border rivers, but can only add
    water. A scenario with no own layer is missing from the result, and
    the screen says "no map", never "dry". The Saarland has no frequent
    flood in the service.
  - One envelope query of ±25 m per layer and scenario instead of 17
    sample points; the layer list is read once per client.

  **The services move, so each scenario has a list of them** (#261). By
  2026-11-03 `RWHi`, `RWMe` and `RWLo` were gone from the folder and
  answered "Service … not started", and the national map said "not
  reachable" for thirteen Länder. Their successors are in
  `nHWGK_HWRK_live`, in pairs (`Wassertiefen_live_RWH` and
  `Wassertiefen_RW_H_live`, and so on), with the same legend and layers.
  Of each pair only one could be queried then -- `live_RWH` for the
  frequent flood, `RW_M_live` for the hundred-year one -- and for the
  extreme flood neither, not even with `identify`; only the second cycle
  (`nHWGK_HWRK/RWlo`, 2019 data) would answer, and an older cycle is not
  mixed in unnoticed. So `_nationalServices` lists the candidates per
  scenario, best first, and the first whose layers carry `Query` in
  their `capabilities` is used. The extreme flood is "no map" until one
  of its services can be queried, and is taken up then without a
  release. Checked against Koblenz (HQ100, class 2) and Dresden (5). By
  2026-12-23 the hundred-year flood could not be queried either. Since
  then such a scenario is `unanswered` in the result and the screen says
  the map could not be asked; "no map" is left for a flood no layer of
  the Land covers.

  **The renderer's field is checked against the layer's own fields.** In
  `RW_M_live` Saxony's layer is drawn by `LEGENDE` and its polygons carry
  only `T_Class`; Hamburg and Mecklenburg-Western Pomerania in the
  extreme service likewise. Read by the renderer's word every answer was
  empty, which is dry land. `nationalClassField` takes the renderer's
  field where the layer lists it, else the layer's one field of its own,
  else `T_Class`, else none (the layer is left out). And an answer with
  polygons none of which carries the field is unreadable
  (`parseNationalCodes` returns null), never "no codes".

  **A Land's own service that does not answer falls back to the national
  map.** The NLWKN's service was unreachable for an afternoon on
  2026-10-09; the fallback answered the Leine in Hannover with the same
  classes the NLWKN gives there (4/4/4). The result carries `national`,
  and the source line names the BfG and the Länder. The BfG states no
  licence on the service; the source line credits both.

  **A host that does not answer is asked once** (#270). A refusal (an
  error, a stopped service) holds for one service, and the next
  candidate is asked; silence (no connection, nothing within 20 s) holds
  for the whole host. Each candidate used to wait out its own 20 s, up
  to nine of them over the three scenarios: three minutes before "not
  reachable", where one candidate per scenario had taken one. `_get`
  tells the two apart. A Land's service that leaves a whole batch of four
  points silent is given up after that batch, not after all seventeen.

  **"Not flooded" is something the map says, never what is left when
  nothing was found** (#489). The NLWKN renamed an attribute
  (`UniqueValue.Pixelwert` to `UniqueValue.Pixel Value`), the parser
  skipped every hit, and with 0 as the default for each scenario all of
  Niedersachsen read "in none of the three cases", floodplains included.
  So each source's `parse` answers per scenario with a class, with 0
  where the answer says dry in so many words, and with nothing
  otherwise, and a scenario is dry only when every one of the seventeen
  points said so (a lost request is asked once more). Dry in so many
  words is `NoData` for the two rasters, and a valid list without a
  polygon for Bayern and the national map. An empty list from a raster is
  not: the NLWKN gives one for a layer number it does not have, and for
  Cuxhaven, which lies north of its inland rasters. A value outside the
  legend is no statement either. What stays open goes to the national
  map, and where that fails too, to "no usable answer". Water found is
  kept in every case. The live test asks that the Land's own service
  answered, because the fallback would hide the next renaming.

  A kept all-dry answer from the NLWKN's service without `reading` in its
  JSON was written by the old parser and is `outdated`: no classes, a card
  that says it is no longer reliable, and the map asked again on opening
  -- that one map only, with the point and the Land it was sent before.
  `RiverFloodResult.fromJson` decides this, not a migration, because the
  same JSON keeps arriving from household devices on older versions and
  out of backups.

  The maps are river maps. Emden, Wilhelmshaven or Borkum are `NoData` in
  them and under water in the NLWKN's separate layer for the coast's
  extreme storm surge (23, classes behind the dikes as 31 to 35), which
  this does not ask; the note under the card says so.

- **Overpass wants a name.** Since autumn 2026 `overpass-api.de` answers
  a request with Dart's default user agent (`Dart/3.x (dart:io)`) with
  406; the same query as `PreppSuite/1.0` answers 200 (measured
  2026-10-06). `askOverpass` sends it for every feature, and the tests
  check that it does. The mirror at `overpass.kumi.systems` did not
  answer at all that day, so the header is not optional.
- **Defibrillators come from OpenStreetMap, not from the map archive**
  (#117). OpenMapTiles has no `emergency=*` layer, so they are asked for
  through Overpass within 2 km of a place and kept encrypted. Germany has
  no national register; a few districts publish their own. The screen puts
  "112 and compressions first" above the list, shows
  `defibrillator:location` (in the app's language where a mapper wrote
  one), level, opening hours and `access`, and says the list is not
  complete.
- **Points near a place do not hang on Overpass alone, and come along
  with the offline map** (#366). From 8 November 2026 the public Overpass
  instances answered 502 or nothing for days; on 12 November all three
  failed together, and a household that had never searched from home had
  nothing. Three changes:
  - `askNearbyPoints` asks the main Overpass instance, then QLever
    (`qlever.dev/api/osm-planet`, University of Freiburg, the same
    OpenStreetMap data behind SPARQL), then the other two instances.
    QLever is second, not last, because two instances that do not answer
    cost fifteen seconds each: asked in turn, the defibrillator search
    took over half a minute to reach the one that answered in under a
    second. It gets the same box around the same grid point
    (`boxAroundCircle(gridCircle(...))`) and its tab-separated table is
    read by `parseQleverPoints`. That table only looks like N-Triples:
    quotes and backslashes in a value stay as they are, a line feed is
    written `\n`, a carriage return is left in. Anything that is not the
    table throws rather than reading as "nothing near", and so does a
    table QLever cut short: when a query fails while the answer is on its
    way, the status line said 200 already, and a line `!!!!>># An error
    has occurred ...` after a broken row is the only sign. Overpass does
    the like under load: 200, whatever it had by then, and `"remark":
    "runtime error: ..."`. `overpassGaveUp` moves on to the next instance
    on such an answer, and `overpassElements` refuses it, a page that is
    not JSON and one without elements -- each of them used to read as an
    empty list.
  - "No connection" only when no way was reached at all. With one
    instance the last error said so; with several, one name that no
    longer resolves had turned "the service is down" into "check your
    network". The screens now say that none of the search services
    answered, and from which day the list shown instead is -- not that
    the network is fine: a timeout counts as reached, and a weak network
    or a hotel's sign-in page times out or answers nonsense too.
  - When an offline map is taken into use, `OfflineNearbyPointsKeeper`
    asks QLever (Overpass as the way back) for every defibrillator, well,
    help point and siren in the map's area (`PmTilesArchive.bounds`;
    until #389 the header's box, which every map built in the app gave as
    the whole world, so no points were ever taken along with one) and
    keeps them packed in the
    support directory, only the tags the screens read
    (`osmPointKeys`). Germany's box was 49,804 points: 29 MB of table,
    3 MB packed on the way, in about six seconds on 13 November 2026, and
    read on an isolate of its own. Not encrypted: public points over a
    box the map itself already names, and nothing about which spot in it
    is home.
    Boxes over 400 square degrees are not taken (a continent would be
    hundreds of thousands of points for searches of two to ten
    kilometres), the points are asked for again after 60 days (the
    keeper looks every twelve hours, for a desktop app left open) or for
    another box. They go with the map: another map's points are removed
    before its own are fetched and are not shown meanwhile, a map too
    large keeps none, and a fetch that ends after the map changed or went
    is thrown away. Both files are written beside the old ones and
    swapped in by renames, the description last, so an interrupted write
    reads as nothing kept. The description names a format
    (`offlinePointsFormat`); a lower one is fetched again however young it
    is and shown until the new answer comes -- 2 since 3.0.2, because 3.0.1
    took a table QLever had cut short for the whole. The two screens
    look them up beside the search, never before it, show them as soon as they are
    read and replace them with the network's answer; a lookup that ends
    after a later search is dropped, and the map's points are never
    stored as the last search.
- **An authority's register is asked for whole, on a tap, and never for a
  place** (#530). `OfficialRegister` holds the two there are: the Swiss
  Notfalltreffpunkte (BABS, one GeoJSON, 1.5 MB, LV95) and Norway's public
  shelters (DSB, one GeoJSON, 0.1 MB, NLOD; until 3.3.1 the WFS of the
  mapping authority, switched off on 28 December 2026, #542). Both are
  small enough to take the country at once, so the request says nothing
  about where the household looks; a register that only answered for an
  area would need the grid of the other searches.
  - Offered to a household whose country it is, and where a place looked
    at lies in `register_outlines.dart`'s rough outline. The same outline
    is the check on the file: an answer with more than one entry in ten
    outside the country, or unreadable, is refused as a whole and the list
    from before stays. Swapped or reprojected coordinates end there
    instead of as markers in the sea.
  - Kept in the support directory, packed, unencrypted and without a table
    in the database, by the reasoning of the offline map's points; written
    beside the old file and renamed. It does not age out: the screen says
    of when it is, and fetching again is a tap.
  - One entry per place. OpenStreetMap's help point goes where an official
    one stands within `sameOfficialPlaceMetres`; at the shelters only what
    can be a public shelter goes, not the gun emplacement beside it. Two
    entries of one register stay two.
  - **Listed is not open.** Swiss meeting points are staffed once the
    authorities put them into operation, Norwegian shelters are used when
    ordered. The card says so before and after loading, and the shelters
    get their own `ShelterConfidence.official` (blue) instead of the green
    of the legend, which promises a shelter confirmed as usable.
  - Sweden's register is left out until its licence is known
    (`docs/anfrage-skyddsrum.md`). The cantons' own pages, which the Swiss
    file links to, are not opened: twenty-six more hosts for the privacy
    notes, for what the municipality announces anyway.
- **Only the woodland index ships.** The grassland index (GLFI) sits
  beside it in the same directory and is not used: the DWD publishes the
  five-step wording for the WBI and not, where this was written, for the
  GLFI — and a five-step scale described in words somebody made up is
  what this app refuses to ship.
- **zstd clusters are streamed, never size-guessed.** The `zstandard`
  plugin's own `decompress` reads the final size out of the frame header
  and, where the header does not carry one, allocates twenty times the
  compressed length. No ZIM frame carries one: Kiwix writes clusters with
  streaming compression, measured across all eight archives here — zero
  declared sizes. So the guess is all there is, and it is often wrong:
  688 of iFixit's 718 clusters expand past twenty times, the worst 114
  times; Wikiversity 37, Wikibooks 7, Wikipedia none at 18.9 times.
  Beyond the guess the plugin returns null, `decompressCluster` throws,
  and the article view says "the archive answered with 500" — which is
  what "iFixit shows nothing after the start page" always was. The app
  therefore drives `ZSTD_decompressStream` itself
  (`zstd_stream.dart`), through the same native library the plugin
  loads, which needs no size in advance. The 64 MiB bound moves into
  that loop. `integration_test/native_archive_test.dart` holds both
  halves: a frame with no declared size that expands 6835 times, and —
  with `PREPPSUITE_TEST_ZIM` set — the real archive served over its own
  loopback server with every link off the start page fetched.
- **The macOS build has to be checked for zstd symbols, because nothing
  else notices.** `zstandard_macos` compiles zstd into its own framework
  from C sources it syncs into the pub cache. CocoaPods collects that file
  list at `pod install`; the plugin's own clean-up phase deletes the
  sources after a build; and the `prepare_command` meant to restore them
  never runs, because CocoaPods runs it only for pods it downloads and a
  Flutter plugin is always a local one. So the glob can find nothing, and
  the result is a valid, signed, launchable 228 KB framework holding the
  Swift registrar and no zstd at all. Every Kiwix archive then fails to
  open — a ZIM keeps even its `M/Title` in a compressed cluster, so
  `_open` throws and the app says "a ZIM archive is expected" — and
  **1.4.0 through 1.7.1 all shipped that way**, checked against the
  packages on Gitea. Two guards: `macos/Podfile` syncs the sources in a
  `pre_install` hook, before the file list is collected; and
  `tool/macos_sign.sh` refuses to finish unless the framework exports
  `ZSTD_decompress`, `ZSTD_compressBound` and `ZSTD_getFrameContentSize`.
  Linux and Windows ship zstd as a library of its own and were never
  affected. `integration_test/native_archive_test.dart` is what proves it
  from the Dart side; a plain `flutter test` cannot, because the plugin
  needs a real engine.
- **A dropped connection is resumed, not reported.** These downloads run
  for hours — 11 GB from a public mirror is an ordinary ask — and over
  that span a mirror closing the socket is a normal event. The banner
  used to show the mirror's own words ("Connection closed while receiving
  data, uri=https://ftp.nluug.nl/...") and stop, leaving the user to press
  download again; that did resume from the partial file, and then usually
  stopped somewhere else. `ArchiveDownloader.download` now loops around
  one attempt, each picking up from what is on disk, so no byte is
  fetched twice. The budget resets whenever an attempt brings bytes in: a
  transfer that is making progress may drop as often as the mirror likes,
  while one that cannot get a single byte through gives up after six
  tries. What is *not* retried is anything the server said on purpose —
  `DownloadException.retryable` is false for a status code, because
  asking a mirror six more times for something it has already answered
  404 to is rude and cannot help. Two traps found while writing it: an
  error out of a `yield*`-ed stream goes straight to the listener and
  never touches the `try` around it, so the loop has to `await for`; and
  the waiting itself has to be visible (`DownloadProgress.resuming`),
  because a progress bar that stops for a minute without a word reads as
  a hung app. Speed and remaining time are dropped while it waits rather
  than left standing — both would be measurements of a transfer that is
  not happening.
- **A download outlives the screen that started it, so its take-up must
  not hold that screen's `ref`.** An archive is tens of gigabytes and takes
  hours; the progress banner exists precisely so the user can go
  elsewhere meanwhile. `ArchiveDownloadController.start` therefore hands
  its callback the notifier's own `Ref`. Closing over the library
  screen's `WidgetRef` instead threw the moment the file arrived —
  reading a provider through a disposed widget's ref is an error — and
  because the throw happened inside the stream's `onDone`, nothing caught
  it: the banner announced a finished download and the archive was never
  added. That is how a download folder came to hold nine archives and the
  library none. The map never had the bug because its take-up already ran
  from the download provider's own ref.
- **`_takeUp` turns any failure into a state that says so.** Silence
  there is worse than an error message, because the banner's other
  wording claims the opposite. Same rule as everywhere else here: where
  something can fail out of sight, the screen says what happened.
- **A library entry carries what the archive says about itself.**
  `StoredArchive` keeps the title, the one-line description and the 48x48
  cover out of the ZIM's own `M/` namespace, written when the archive is
  opened alongside its size and entry count. Read on demand instead, a
  library screen would mean opening every archive and decompressing a
  cluster per tile — and only one archive is ever open at a time. An entry
  from before 1.6.0 has none of the three until the next time it is
  opened, which is why every reader falls back to the file name.
- **`response.body` decodes as Latin-1 unless the header names a
  charset.** `KiwixCatalogue._get` carried a comment saying to use
  `bodyBytes` for years while the code below it used `body`, and
  "français" came through as "franÃ§ais". The live server does send
  `charset=utf-8`, so nothing showed it; a mirror that does not would
  mangle every non-ASCII title in the library. Same trap as PEGELONLINE.
- **The offline "what is nearby" search reads the map archive, not a
  service.** `OfflinePoiSearch` opens the same PMTiles file the map draws
  from, decodes the OpenMapTiles `poi` layer at zoom 14 and measures every
  point against a centre. It is the only search in this app that still
  answers when the network is gone, which is the same moment the shelter
  map, the warnings and the gauges all stop. Four things it turns on:
  **the layer exists only from zoom 14** — below it there is no `poi`
  layer at all, so an area downloaded at zoom 12 draws a fine map and
  holds not one pharmacy, and the screen says that rather than reporting
  an empty result; **the filter keys on `subclass`, never on `class`** —
  measured over 21 real tiles, `class=fuel` held 569 points of which 525
  were charging stations and 44 were filling stations, and in a scenario
  that starts with the power being off, merging those would be the most
  misleading answer the screen could give; **a point outside the tile's
  own square is dropped**, because the schema buffers each tile and the
  neighbour that owns the point writes it too; and **tiles are read
  nearest first and the result is a stream**, so the closest pharmacy is
  on screen long before the far edge of the radius has been touched.
  Reading is capped at 225 tiles — at German latitudes a zoom-14 tile is
  about 1.5 km across, so ten kilometres is already 196 of them. Each
  tile is decoded in `Isolate.run`: a city tile carries three and a half
  thousand features. Only its `poi` layer is unpacked, cut out of the tile
  first, and its points of every kind are kept while the centre and the
  archive stay the same (#502): a tap on a filter or a smaller radius
  measures what is there and reads nothing. That is why `NearbyScreen`
  holds one `OfflinePoiSearch` instead of making one per search.
  **`NearbyScreen.help`** is the same screen with one question (#527): the
  nearest hospital, police and fire station (`emergencyPlaceSubclasses`),
  for when no emergency call goes through. It starts at ten kilometres,
  names a kind it did not find, and says that a small station may be
  empty. Without a map it leads to the download and says what to do when
  that is exactly what does not work.
  `shelter` is deliberately **not** offered: 695 of
  them in the sample, 10 with a name — in OpenStreetMap it is a bus
  shelter, not a Schutzraum.
- **The almanac is arithmetic, not a feed.** `features/daylight/`
  computes sunrise, twilight, solar noon, moonrise, moonset and the
  moon's lit fraction on the device: the NOAA solar-position algorithm
  for the sun, the Astronomical Almanac's low-precision series for the
  moon. Nothing is fetched, so nothing can go stale — it is as right on
  the tenth day without a network as on the first, which is the whole
  reason it is here. It is checked against the **US Naval Observatory's**
  own tables (`aa.usno.navy.mil/api/rstt/oneday`) in
  `test/live/daylight_live_test.dart`: over 112 compared times across four
  places and four seasons, sun and moon are at most **one minute** out.
  The app never calls that service; the test exists so that an almanac
  shipped as fact can be shown to be one. Three traps, each found by
  being a minute or two wrong against the tables: **the moon's rise
  threshold is compared against the *geocentric* altitude** — Meeus's
  `0.7275 * parallax - 34'` already contains the parallax, so subtracting
  it as well put every moonrise six or seven minutes late; **a
  local-flavoured `DateTime` must never reach `toUtc()`** in this code,
  because the machine's own zone would then be applied on top of the one
  already added by hand, which put every moonrise two hours out; and
  **the conversion back to the wall clock is Dart's `toLocal` by
  default**, not a fixed offset taken at midnight, or every event on the
  morning the clocks change would be an hour out. An event that does not
  happen is `null` and said in words — "the sun does not set today" —
  never printed as `--:--`, which reads as a broken app rather than as a
  midnight sun.
- **The licence-free bands carry the allocation they come from.** The
  Notfunk screen now covers PMR446 and Freenet beside CB and amateur
  radio — the two bands a household is most likely to already own, and
  the only ones here needing neither a licence nor an examination. Both
  were re-regulated in 2025 and the two now live in *different*
  documents: Freenet in **Vfg. 45/2025** (corrected by Mitt. 193/2025,
  in force 1 October 2025, 1 W ERP, 0.5 W within 10 km of the Belgian and
  Polish borders, handhelds only, no coaxial antenna, no repeater or
  gateway, no transmission past 180 seconds), PMR446 in the SRD
  collective allocation **Vfg. 91/2025**, band 83 (500 mW ERP, built-in
  antennas only, peer-to-peer), which replaced Vfg. 46/2020. Every card
  names its Verfügung underneath, which is what lets a reader check a
  figure and see when it has been superseded. And the screen states that
  **no calling or emergency channel is laid down by the regulator** for
  either band: the "Kanal 3" convention is named as the private
  initiative it is, alongside the places that use channel 1 instead —
  the same rule as the DWD's Graslandfeuerindex, that where an authority
  publishes no scale this app does not invent one.
- **The energy range estimates nothing.** `features/energy/` is the
  supply calculator's other half: that one answers how long the food and
  water last, this one how long the cooking, the light and the radio do.
  It keeps the same rule about figures, and keeps it harder — **every
  number on that screen was typed in by the household**, off the stove
  ("160 g/h") and off the cartridge ("230 g"). The app supplies the
  division, the units and one question nobody asks themselves: which of
  the reserves runs out first, which is the household's actual range and
  is never the number anyone reads off the list. Three decisions worth
  keeping: the five kinds are counted in the unit their own labels use
  (gas in grams, not kilograms, because that is how a stove states its
  consumption — so no constant from anywhere is needed to divide), days
  are rounded **down** (a reserve lasting three days and twenty hours
  lasts three days), and "stored but nothing uses it" is a state of its
  own rather than an infinite range. The one conversion offered is
  mAh -> Wh for a power bank, with the caveat that it is the cell's
  rating and not what leaves the socket — and deliberately **without** an
  efficiency percentage, which would be exactly the invented figure the
  rest of the feature avoids.
- **A carried copy keeps its data beside the program.** A folder named
  `PreppSuite-Daten` next to the executable turns it on; nothing is
  created on its own, so an installed copy behaves exactly as before.
  See `core/portable_location.dart` and
  [docs/mitgefuehrte-fassung.md](docs/mitgefuehrte-fassung.md). Four
  things this turns on: **the settings store is ours**
  (`portable_preferences.dart`, a JSON file) rather than the platform's,
  because on macOS the platform's is `NSUserDefaults` — not a file in a
  directory and not pointable anywhere, so one implementation that
  behaves the same on all three desktops beats three that nearly do;
  **macOS cannot find the folder by itself** and is pointed at one
  instead, because the sandbox is deliberately on (it is what stops the
  system asking for folder access after every update) and a sandboxed app
  may not read a directory beside its own bundle — the same
  security-scoped bookmark machinery the shared folder uses; **paths
  inside the data folder are stored relative** with the `daten:` prefix
  and forward slashes (`portable_paths.dart`), because an absolute path
  is a claim about one machine and the stick is `E:` today and
  `/Volumes/PREPP` tomorrow — without this it is a portable program with
  a broken library, which is worse than none; and **taking over an
  installed copy's data copies, never moves**, because that installation
  is still somebody's; and it happens once, into a folder that holds no
  household yet, all or nothing and decrypted (`portable_takeover.dart`,
  #392). The pointer to a chosen folder lives in a file in
  the platform's own Application Support and deliberately **not** in the
  preferences — the preferences are one of the things that move, so the
  way there cannot be kept inside them. **What may be lost moves too**
  (#539): `throwawayDirectory()` in `core/throwaway_folder.dart` is the
  system's temporary folder in an installation and `zwischenspeicher/` on
  the disk in a carried copy. Map tiles are named by their coordinates, and
  shared files are partly in the clear; on somebody else's computer nothing
  ever came back for them. On Linux it is the app's cache in an
  installation as well (#540), because `/tmp` belongs to all accounts of the
  computer. New code takes that function and not
  `getTemporaryDirectory`; `throwaway_folder_test` names the exceptions.
- **An article is readable without a browser engine.** Where the system
  has one it is used — a panel on macOS, iOS and Android, a window on
  Windows. Linux always draws it itself since #421: WebKitGTK's window
  through `desktop_webview_window` only reports a navigation and loads
  it anyway, so a crafted archive could reach the internet before the
  app's `window.stop()`; a window there needs the plugin to decide in its
  native `decide-policy` handler first. Where it has not, `article_document.dart` parses the
  page into blocks and spans and `article_reader_screen.dart` draws them
  as ordinary widgets. That case is not exotic: WebKitGTK is not
  installed on a KDE desktop by default and the WebView2 runtime is not
  on every Windows 10, and neither can be fetched on a machine with no
  network — which is the situation this app is for. Parsing is the Dart
  team's `html` package (real markup is full of unclosed tags); the
  drawing is ours. **Bundling the engine was measured and rejected**:
  WebKitGTK finds its helper processes at a path compiled into the
  library, a release build carries no `WEBKIT_EXEC_PATH`, and it works
  the path out from neither `dladdr` nor `/proc/self/*` — a copied
  library finds nothing, quite apart from the ~170 MB and the two extra
  binaries it needs. Chromium through CEF is a 300 MB download against an
  app of 31 MB. Two traps met while writing it: text before a nested list
  inside an `li` has to be closed *as that list entry* or it falls out as
  a paragraph and the article loses its outline; and `SelectableText.rich`
  swallows the taps that follow links, so it is `SelectionArea` around
  `Text.rich` instead — which also gives selection across blocks rather
  than within one. On Linux and Windows the two are **offered as a
  choice** (`article_viewer_choice.dart`, settings card), defaulting to
  the window because it shows more of the article; the fallback still
  holds whichever is chosen, so the choice only decides what is tried
  first. The card appears on no other platform — there the embedded panel
  is both the best option and the only one.
- Comments in code are English; `docs/` prose is German.

### Moving a household

Three roads, one payload. `DeviceSnapshot` is what travels in every case,
and `sharing/application/snapshot_exchange.dart` is the only place that
reads one out of the database or merges one in. Adding a fourth road means
calling those two functions, never writing a second merge: two sets of
tie-break rules is how two devices come to disagree about what is in the
cellar, quietly.

  * the shared folder (`shared_folder_sync_service.dart`) -- the one that
    runs by itself;
  * the local handover (`transfer/application/local_handover.dart`) -- an
    HTTP socket on the local network, bootstrapped by a QR code that
    carries the address and a one-shot key. The key is the whole security
    model: whoever can see the screen gets in, nobody else. The body is
    encrypted with `folder_crypto.dart` anyway, because "local network" on
    a phone often means a café;
  * the QR chain (`transfer/application/qr_chain.dart`) -- frames shown in
    a loop and filmed. No back channel at all, which is why it loops.

The chain is deliberately **not** encrypted, and that is only defensible
because a picture on a screen can only be filmed by somebody present. The
same payload over radio, network or a file must be encrypted -- the
snapshot carries the emergency cards -- or leave the health data out, as
a shared folder in the clear does since #428.

**Two things travel beside the snapshot.** What both roads that reach a
second device now send is a *superset* of the snapshot JSON, not a wrapper
around it (`transfer/application/handover_payload.dart`): an older install
decodes it with `DeviceSnapshot.decode`, never sees the extra keys, and
the transfer works. A wrapper would have made the first handover between
an old and a new install fail as "different household", which is both
wrong and frightening. What rides along:

  * **the household's own setup** -- the profile, plus the allow-list in
    `sharing/application/carried_settings.dart`. Three kinds of setting
    are deliberately *not* on it: what identifies the device
    (`syncDeviceId`), anything naming a local file (the shared folder, the
    map archive, the knowledge archives) and anything secret (the MapTiler
    key lives in the platform keychain and must not be moved into a plain
    preferences file). The warning-region keys are off the list too, for a
    different reason: they are a copy of the profile kept where the
    background isolate can read it, so carrying them would carry the
    shadow. **Applied only by a device being set up** -- on one that has
    been in use, the same copy would silently replace its own region,
    energy plan and reminders. Carried by **both** the handover and the QR
    chain: a couple of kilobytes is a few more frames to film, and it
    spares somebody typing the whole energy plan again. The shared folder
    does not carry it -- every device writes there, so it would need a
    rule for whose settings win, and there is none;
  * **the photographs** (`transfer/application/handover_photos.dart`),
    beside the snapshot. They are in no snapshot because what the row
    stores is a path into one machine's own folder; the snapshot carries
    only *which* pictures a row has (`photoHashes`, see "Pictures through
    the shared folder" below). The QR chain cannot carry the bytes -- some
    two hundred extra frames per picture -- and the shared folder carries
    them as files of their own, never inside a device file, and only when
    it is encrypted (#376). The receiving side sends the
    names it already holds, so a second handover carries nothing twice,
    and a row that already has a working picture keeps it. The incoming
    file name is **not** trusted: it goes into a path, so it is rejected
    unless it is a bare file name.

    The guest cannot know what the host holds before it sends, so it asks
    first (#288): `GET /photos` answers with the host's picture names,
    sealed with the invitation key. Without that the guest offered its
    first twenty megabytes every time, and whatever lay beyond the budget
    never reached the host. A host too old to know the question answers
    404, and the guest sends what it has, as before. The host states the
    length of its answer, and the guest gives that answer the time its own
    size needs (`exchangeTimeoutFor`); it used to get the time the guest's
    request needed, which for a device being set up was half a minute for
    up to the host's whole photo budget.

**Moving into the other household keeps the newer plan** (#287). The plan's
`clientId` is the household id, so `adoptHouseholdId` moves it to the new
key instead of re-stamping it. A QR chain applies the other household's
rows first and moves afterwards, so the other plan can already be under
the new key; the moved plan replaces it only when it wins by the rule
`_mergeInto` applies to every row (later stamp, then contents). It used
to be written over, newer or not, and sent out again.

**The receive screen holds still while it works** (#289). Between the
last picture read and the result -- the exchange, the question about a
second household, the move -- back is refused and the screen shows that
it is still at work. Left during a handover that replaced this device's
data, the move never ran: the rows that came in stayed under the other
id while the profile kept its own.

Writing a received photo onto a row uses `setInventoryPhotoPath` /
`setPossessionPhotoPath` and deliberately **not** an upsert: the path is
local, so touching `updatedAt` or `dirty` would push the row straight back
out carrying a path that means nothing on the other device.

Two things about drawing the codes, both learned the hard way in
`qr_code_view.dart`: the four-module quiet zone is not decoration (without
it many readers cannot find the code at all), and anti-aliasing has to be
switched off. Measured on a 600-character frame, the default paint left
37% of the painted pixels neither dark nor light, and a grey module is not
a value a decoder can read -- a code that looks perfectly fine and does
not scan.

### Pictures through the shared folder (#376)

Until #376 a second device at the folder showed grey placeholders: the
row's photo columns are paths into one machine's folder, and the device
file is written whole on every change, so pictures inside it would be
uploaded again every few minutes. Now each place of a row is also named
by the SHA-256 of its picture -- `inventory_items.photo_hashes` (three
places) and `possessions.photo_hashes` (one), schema 30. In an
**encrypted** folder the list travels in the device file and the pictures
follow as files of their own (`sharing/application/folder_photos.dart`):
`preppsuite/photos/<name>-<device>.json`, sealed with the folder key in
the device files' envelope, written once. `<name>` is an HMAC of the
SHA-256 under a key derived from the folder key, so the folder does not
say which pictures they are; a fetched picture is checked against the
SHA-256 it was asked for. `<device>` keeps the folder's rule: no two
devices write or delete the same path, and a device removes only its own
pictures, once no row names them, and only after a run that read every
file in the folder. A plain folder carries neither the pictures nor the
lists: a hash lets anybody holding a copy of a picture confirm it is in
the household (`DeviceSnapshot.withoutPhotoLists`).

**Two kinds of list, because a device edits rows whose pictures it never
had** (`core/photo_hashes.dart`). The first version of #376 had one kind,
and the review found two ways to lose a picture with it: a device
without the pictures filled in "three empty places" and the device with
them took that for a removal, and a rename on a device that had only the
second picture rebuilt the list from what it held and took the first one
off everywhere. Now:

  * a **set** list comes from an edit -- the controllers read the files on
    save -- and an empty place in it is empty, everywhere;
  * a **seen** list is what one device holds, read off its files by
    `fillSeenPhotoLists` for rows from before #376 (and only where it holds
    a picture of the row). An empty place in it says nothing; two seen
    lists join place by place (`joinPhotoPlaces`), and a seen list never
    overrules a set one;
  * a newer version brings its set list, keeps the stored one when it
    brings none or only a seen one (which joins a stored seen list); the
    same version fills an unknown list and prefers set to seen
    (`photoListForNewer`, `photoListForSameVersion` in `_mergeInto`);
  * `_sharedContents` leaves the list out, so it never wins a row, and none
    of it moves `updatedAt` or raises `dirty`. A list learned counts as
    received, so the device republishes it.

On the wire a set list is `photoHashes`, a seen one `photoHashesSeen`, an
unknown one `photoHashes: null`; a reader that knows only `photoHashes`
cannot take what one device holds for an edit.

**Whoever changes a picture says which it is, at once, and keeps what it
cannot see.** The screen hands its photos over closed up, without the
gaps a picture not yet arrived leaves. If they are the ones it opened
with, the controller writes neither the places nor the list. If they
changed, the new list is the pictures on screen followed by the ones the
row has that this device does not show (`InventoryController._photosFor`).
Bookings leave the photo columns out of the write -- their copy of the row
can be older than a picture that arrived since. A local write that moves a
picture without a list turns the list unknown in
`upsertInventoryItem`/`upsertPossession`; unknown never clears anything.

A run fills the seen lists **before** it reads anybody else's file, so a
list that knows nothing of a picture here meets this device's own instead
of taking its place. Then it merges, exchanges the pictures (32 MB sent
and 32 MB fetched at most; a picture the folder would refuse sealed is
skipped by its size before it is read), publishes, and cleans up. A
picture arriving is written under a new name and set with a
compare-and-set on the place (`onlyIf`), so a picture saved during the run
is not written over; two places never share a file, and the file a place
gave up is deleted at the end of the run unless another place still
shows it. All of it is best effort: a picture that fails costs that
picture, never the rows. The bridges on iOS, macOS and Android have a
`delete` for the cleanup; on Android `list`, `write` and `delete` run on
the bridge's file thread, and `list` is one query instead of three per
file. `PhotoContentIndex` keeps each file's hash in the preferences
(files never change once written) and writes that table at most every
few seconds.

### A file on Android is written in place, so each kind answers for half of one (#545)

Every other platform writes beside the file and renames over it. A folder
picked on Android offers no such step: `rename` refuses a name that is
taken, delete-then-rename leaves a window without any file, and not every
provider can do either. `write` in `MainActivity.kt` therefore empties the
file and fills it, and a phone that dies in between leaves half of it.

  * **A device's snapshot** (`devices/<id>.json`) needs nothing: half of it
    does not parse, the others skip it, and its owner writes it again: in a
    plain folder because `_mustNotStay` finds that it does not read (#551),
    in a sealed one because half an envelope counts as a file in the clear.
    Until 3.3.2 a plain one stayed broken for as long as nobody changed
    anything on that phone.
  * **`household.json`** has a spare, `household.spare.json`, for as long as
    Android writes it: the spare first, then the file, then the spare goes.
    `readWholeHousehold` (`sync_folder.dart`) takes the spare **only when
    the file is there and is not JSON**, which includes one that is no
    text: broken off within an "ä" it cannot be decoded, and `read` then
    throws a `FormatException` (`read-no-text` from the Swift bridges, #551).
    A missing file stays missing (that
    is an empty folder), and a whole one of a later version is never
    overruled. Every platform reads it that way and puts the file right,
    since versions before this know no spare; a normal run asks for one file,
    as before. A write that atomically succeeds removes a spare left behind.
  * **A picture** is written once and never again, so half of one stayed
    half for good. The bridge's `sizes` gives the size with the name, from
    the one query `list` makes, and `FolderPhotoSync._holdsWhole` compares
    it with what the sealed picture must weigh (`sealedLengthForFolder`). A
    file that is too short is opened before it is given up, so a provider
    that reports wrong sizes costs one look per start and no upload. Each
    device writes its own file again; beside another device's broken one it
    puts its own. Where no size is known, the name counts as before.

### Nutrition is per 100 g, and nothing converts on the way in

`inventory_items.calories` and the four macronutrient columns hold what a
label prints: per 100 g, or per 100 ml on a drink. `calculateSupply`
multiplies against the stock reduced to grams or millilitres by
`food_amount.dart`, and that multiplication is the only conversion in the
feature.

**The column has meant three things, and the first two failed the same
way.** It began as a total for the stock, which nothing could maintain:
`consumeQuantity` lowers the quantity and cannot rescale a figure whose
basis it does not know. It then became a figure per stored unit, which
survived that but moved the conversion to scan time -- where it had to
guess a package size out of free text. Both bugs after it came from that
guess: a stockpiling-table row handed over as a per-unit figure was out by
a factor of 710, and the integer column the guess was rounded into made
"Kalorien je g" a field that accepted no usable number.

Per 100 has no conversion on the way in, so there is nothing to get wrong
on the way in. `package_energy.dart` -- the package-size parser, the
multipack rule, `kcalPerStoredUnit` -- is **gone**, 180 lines of it, and
`open_food_facts_service.dart` now copies five numbers across.

**Food and water are the only categories held to a measurable unit.** A
per-100 figure only becomes a total if the stock can be said in grams, and
"6 Dosen" cannot until somebody reads the tin. Everything else keeps free
text on purpose: a medicine is counted in tablets and its daily dose with
it, and `medication_range.dart` divides one by the other. Forcing grams
there would destroy a working calculation to tidy up a field.

Rows already counted in tins are **kept and named**, never converted --
`foodWithoutMeasure`, shown beside `foodWithoutCalories` on the crisis
hub. There is no honest factor for a tin, and guessing one would turn a
gap somebody can see into a wrong number nobody can.

**Mass and volume never mix for nutrition.** A hundred millilitres of oil
is not a hundred grams of it, and Open Food Facts states per 100 g for
solids and per 100 ml for liquids. `FoodAmount` carries which base it is in
so a caller cannot lose track.

**The supply groups are the one exception (#213).** The BLE table measures
fats and dairy by mass, and oil and milk are bought by the litre. Until
2.6.6 such a row stood under "Gruppe ja, Menge nein" and the group read as
empty with a full bottle on the shelf. `supplyGroupCoverage` now counts a
litre as a kilogram in every group. Oil is about 920 g a litre and milk
about 1030 g; the table's amounts are rounder than that error, which is
also why it is 1 : 1 and not a density per group. Only rows whose unit is
no measure at all ("Dose", "Stück") remain unmeasurable there.

### "Not reachable" must mean the network, and nothing else

`joinLocalHandover` tries each address the invitation names and steps over
the ones that do not answer, which is right: a machine can have several
and only one of them reaches. What it used to do as well was step over
every *other* failure the same way — so an exchange that timed out looked
exactly like an address that was dead, the loop ran out, and the person
was told "Das andere Geraet ist nicht erreichbar. Haengen beide im selben
Netz?" while standing next to their own router.

It became reachable once the photographs started travelling. The request
carries the whole household in one body, the ceiling for that was raised
from eight to thirty-two megabytes, and **the eight-second timeout was
left where it was** — which is roughly what the upload alone costs. So the
connection succeeded, the exchange ran out of time, and the app blamed the
wifi.

Two timeouts now, and they answer different questions. `connectTimeout`
decides whether an address answers at all and stays short. The exchange
gets `exchangeTimeoutFor`, which is a floor for the far side's own work
plus an allowance at a deliberately pessimistic half a megabyte a second.
And past the moment an address answers, a failure is no longer allowed to
fall through to the next address: it is `LocalHandoverFailure.interrupted`,
which says the connection was made and to try again, rather than sending
somebody to look at the one thing that was demonstrably fine.

**The same for OpenStreetMap's Overpass (#217).** `askOverpass` used to
swallow every transport error and end in `OverpassException(0)`, so the
defibrillator and emergency-point screens could not tell "this device has
no network" from "the servers took the request and never answered" -- and
said "Keine Verbindung. Gezeigt wird die letzte Suche." for both, also
above a list that did not exist. On 26.10.2026 every Overpass instance
held requests from the household's address without answering while the
rest of OpenStreetMap answered at once. The exception now carries the last
`cause`; `noNetwork` is true only for a `SocketException`, and
`nearbySearchProblemText` mentions a last search only where one is kept.
A failure with a working network goes into the error log, one without
does not. The defibrillator query waits fifteen seconds per instance,
not thirty: somebody may be kneeling next to a person while it runs.

**A dialog's text controller lives in the dialog's own state.** Three
address dialogs and the app-lock passphrase dialog created the controller
in the caller and disposed it as soon as `showDialog` returned. The
dialog is still fading out at that moment and builds its field again, so
a debug build stopped on a disposed controller; nothing had typed into
one of them in a test before #217. `askAddress` and `_PassphraseDialog`
now own theirs.

### base64 runs twice on the way out, and the ceiling has to know it

`localHandoverMaxRequestBytes` was a flat 32 MB, with a comment allowing
for base64 adding "a third". base64 runs **twice**: once to put each
picture's bytes into the JSON, and again on the ciphertext of the whole
sealed body. Sixteen ninths, not four thirds -- so the 20 MB photo budget
arrives as **35.6 MB** against a 32 MB ceiling, measured.

What that looked like from the outside was not a size error. The host threw
`_HandoverTooLarge` mid-stream, answered 413 while the guest was still
uploading, and the connection broke under the answer -- so the guest never
saw the status. It saw a broken pipe, reported a handover that started and
did not finish, and sent a household off to check its wifi.

Two things follow, and both are in the code now. The ceiling is **derived**
from `handoverPhotoBudgetBytes` rather than picked, so the two cannot drift
apart again. An oversized body gets only 64 KiB of drain allowance beyond
that ceiling, without retaining its buffer. Larger claims are rejected before
reading. A ten-second idle bound and a total deadline derived from the maximum
permitted body prevent slow unauthenticated requests from holding a connection
forever. At most two requests run together; further ones receive 503. Stopping
the host closes its sockets and waits for these workers before closing events.

An address that answers and then fails still lets the remaining addresses
have their turn -- a machine can have a VPN interface that accepts a
connection and leads nowhere -- but the final failure is `interrupted`
rather than `unreachable`, because something was demonstrably there.

### A QR chain is filmed, not scanned, and both ends have to allow for it

Two settings decide whether a run of frames can be read at all, and both
had drifted from what the comments beside them claimed.

**The frame size is for the whole frame.** `qrChainFrameSize` was 700 with
a comment saying that landed "around version 20". It did not: the
`PS1:<crc>:<index>:<total>:` header is another seventeen to twenty-three
characters, so a frame came to 717 and the encoder went to version 22 --
105 modules, about 3.4 logical pixels each on an ordinary phone. The size
is now derived from version 20's capacity minus the header, and
`qr_chain_test.dart` holds every full frame to that rather than trusting
the prose.

**A count on its own cannot say why a run is stuck.** Sitting at "1 von
18" has two very different causes: the camera reading the same picture
over and over, or every picture arriving under a different checksum and
clearing what came before. `QrChainReceiver` therefore reports `lastSeen`
and `discarded` beside the count, and the screen shows them -- the first
stands still in one case and moves in the other. The redraw is keyed to
those moving rather than to each detection, so a camera reading thirty
times a second does not rebuild the screen thirty times a second.

**The camera is watching a sequence, not a till.** `MobileScanner`'s
default is `DetectionSpeed.normal`, which ignores everything for 250 ms
after a read. That is right where the same barcode sits in front of the
lens and the saving is memory on an old phone. Here the thing being filmed
is a *run* of different codes, each up for about half a second, and every
one has to be caught -- so the throttle leaves roughly two chances per
frame instead of the fifteen the camera offers. The receive screen passes
its own controller with `DetectionSpeed.unrestricted`; the screen lives for
seconds and holds one small collector, so the memory the default protects
is not at stake.

### A value migration cannot simply be replayed

Every migration before schema 16 changed a shape, and a shape can be asked
about: `_addColumnOnce` reads `PRAGMA table_info` and steps over a column
that is already there. Schema 16 changes *values*, and nothing in
`calories = 213` says whether it was `2.13` a moment ago.

That matters because drift writes the new version as a **separate**
statement after `onUpgrade` returns. A process that dies in between leaves
the schema changed and the version where it was, and the next launch
replays the steps -- the exact state the real household database reached
between 1.7.4 and 1.8.0. Adding a column twice throws, which is at least
loud. Multiplying a figure by a hundred twice is silent and wrong.

So a value migration writes its name into `migration_marks` and a replay
reads it. `onCreate` writes every mark up front, because a database born
at today's schema already has today's meanings -- without that, a fresh
install is precisely the one a replayed upgrade would corrupt.
`migration_rerun_test.dart` is what caught both halves.

### The knowledge check must not know anything the guides do not

`first_aid/application/knowledge_check_*.dart` asks back about first aid,
because reading a guide again is not how anybody finds out what they have
forgotten. Every question names the guide it is answerable from, and its
explanation is **one caution or one step of that guide, word for word** --
not a paraphrase and not an addition. A test holds every question in both
languages to that, and it earns its keep: it caught four German and
sixteen English explanations where a sentence of reasoning had crept in
that no guide contains. The moment an explanation may say "because...",
the quiz has started giving medical advice of its own, arrived at by
whoever wrote the question.

The result is stored per device and deliberately **not** in the
household's carried settings, unlike the drill progress beside it.
Practising an evacuation is something a household does together; knowing
that a tourniquet stays on is something a person knows or does not.

### Wide windows

**A block is all-or-nothing, and that is a trap on a phone.** With one
column `AdaptiveColumns` is a plain `ListView`, which builds only what is
on screen -- but only per *block*. A room holding two hundred
photographed things was one block, so the first room to reach into the
viewport was built whole: measured at 400 by 800 with six tiles visible,
a household of 300 things in three rooms built **100 tiles and decoded
10.5 MB**, growing with the size of the room and with no limit. Anything
that is a heading plus an unbounded list of user data is an
`AdaptiveSection`, which stays one block while there are columns to be
separated by and is taken apart when there is only one (measured after:
11 pictures, 1.2 MB). The other screens with a loop inside a block --
energy, medication range, the first-aid guides -- were checked and build
cheap text rows, so they stay as they are.

Screens that are a list of sections lay themselves out with
`core/adaptive_columns.dart` rather than a plain `ListView`. It cuts the
page into columns of readable width and lets the window decide how many;
below about 1140 px it *is* a plain `ListView`, so phones are unchanged and
nothing lazy is given up there.

Pass `blocks`, not children: a block is whatever must stay together, a
heading with its list. Blocks are dealt into the lanes in order, so a
heading can never land in one column with its list in the next. Spacing
between blocks comes from the layout, not from `SizedBox`es in the caller.

"In order" means in turn: block one to the left lane, block two to the
right, block three to the left again. That is right for sections that
stand on their own, and wrong for a page that is read from the top. The
heavy rain screen had five blocks -- the address, two rain scenarios, the
river, the small print with the buttons -- and on a wide window the
rarer rain stood at the top right, the other under the address, the
buttons between it and the sources. It now lays out a header, the two
map cards side by side and the footer itself, with
`AdaptiveColumns.columnsFor` deciding only whether the cards share a row.

Two things it is deliberately not: it is not a way to centre a narrow
column in a wide window (the space is used, not abandoned), and it is not
for long or unbounded lists -- it builds every block. The warning list is
the one exception and says why in place: that list is what the subscribed
regions currently have out, tens of entries at worst. The inventory is not
converted for exactly this reason.

### Ein Arzt ist Teil einer Karte, kein eigener Datensatz

Auf einer Notfallkarte stehen mehrere Ärzte und mehrere Personen, die man
wegen dieser Person anruft. Beides sind Listen, und beides liegt weiterhin
in genau der Textspalte, in der vorher eine einzelne Zeile lag -- eine
Zeile je Eintrag, geschrieben wie man es sagen würde:

    Dr. Mira Sandoval (Hausärztin) · 0531 123456
    Anna Weber (Partnerin) · 0170 9876543

Keine zweite Tabelle, weil ein Arzt keine eigene Lebensdauer hat: Die Karte
ist das, was synchronisiert, gelöscht und gedruckt wird. Eigene Zeilen
müssten beim Löschen der Karte mitgelöscht, beim Zusammenführen mitgeführt
und durch Ordner, Übergabe und QR-Kette mitgeschleppt werden -- Maschinerie
für etwas, das ohne die Karte nicht existiert.

Und kein JSON, weil das Format auch dort lesbar bleiben muss, wo es niemand
auswertet: Ein Gerät auf einer älteren Fassung zeigt die Spalte roh an und
zeigt damit genau obige Zeilen. Deshalb braucht es auch keine
Wertmigration -- was vorher als freier Text dastand ("Dr. Müller, Praxis am
Markt"), liest sich als ein Eintrag mit Namen und schreibt sich unverändert
zurück. Siehe `features/household/application/card_people.dart`.

### Eine Karte zum Ausschneiden schneidet nichts still ab

Die Karten für Geldbeutel und Jacke (#487) sind 85,6 × 54 mm groß, und
Namen und Nummern sind so lang, wie sie sind. `core/pdf_cut_sheet.dart`
misst deshalb jede Zeile mit der Schrift, mit der gedruckt wird, statt
Zeichen zu zählen: erst eine Seite, dann Vorder- und Rückseite zum Falten,
dann kleinere Schrift bis 6,5 Punkt. Was auch so nicht passt, fällt als
ganze Angabe weg, nie mittendrin -- eine halbe Medikamentenliste liest sich
wie eine ganze --, und wird genannt: vor dem Druck auf dem Bildschirm und
auf der Karte selbst. Eine Rufnummer bricht nicht um. Geschützte
Leerzeichen helfen dabei nicht, `pdf` druckt sie mit der mitgelieferten
Schrift als anderes Zeichen.

Anschrift und Geburtsdatum stehen nur in den Textfeldern des Bildschirms
und im PDF im Speicher. Kein Entwurf, keine Einstellung, und auch die
Fehlermeldung nennt den Fehler nicht, weil er den Text enthalten könnte.
Der Bogen selbst weiß nichts von Personen: Er nimmt Zeilen aus Bezeichnung
und Wert und ein Kartenmaß, damit ein anderer Ausdruck zum Ausschneiden
(#449) ihn benutzen kann.

### Auf der gedruckten Karte ist ein Zentimeter ein Zentimeter

Ein Pixel der Webkarte ist je nach Breite verschieden viel Boden: In Oslo
nur halb so viel wie am Äquator. `paper_map.dart` teilt deshalb durch den
Kosinus der Breite, und der Test misst die Leiste gegen Entfernungen auf
dem Ellipsoid, nicht gegen dieselbe Formel (#529). Das Blatt ist 190 × 259
mm groß und passt so auf A4 *und* Letter. Auf kleinerem Papier schrumpft es
als Ganzes: Die Leiste schrumpft mit und stimmt weiter, das Verhältnis in
Zahlen wird neu ausgerechnet.

Gezeichnet wird einmal, bevor der Druckdialog aufgeht. iOS wartet im Dialog
auf die Seite, und jeder Papierwechsel würde sonst neu zeichnen; im Dialog
wird nur noch gesetzt, auf einem eigenen Isolate. `paper_map_drawing.dart`
zeichnet Kachel für Kachel in ein Bild von höchstens fünf Millionen
Pixeln und gibt jede gleich wieder her. Die Namen kommen dagegen in einem
Durchgang aus einer zusammengesetzten Kachel über das ganze Blatt: Einzeln
gesetzt enden sie am Kachelrand, und Papier lässt sich nicht verschieben.
Hauptstraßen schreiben zuerst, von den Punkten nur die, die auch „In der
Nähe“ sucht. Der Stil ist immer der helle, mit angehobenem Kontrast: Aus
seinen blassen Tönen macht ein Schwarzweißdrucker sonst ein Grau.

Auf dem Blatt steht die Quellenangabe des Archivs und dazu
`openstreetmap.org/copyright` ausgeschrieben, weil man auf Papier keinem
Link folgen kann. Ein eigener Ort kommt nur darauf, wenn er angekreuzt ist;
der Name des Druckauftrags nennt keinen.

Eine Karte, die mit eigenem Schlüssel von MapTiler geladen wurde, druckt die
App nicht (`mayBePrinted`): MapTiler führt das Drucken nur in den bezahlten
Tarifen auf, und welcher Tarif zu einem Schlüssel gehört, sieht die App nicht.

### Checklisten haben zwei Achsen, nicht eine

Eine Liste hat eine Kategorie (Wasser, Energie, Naturgefahren) *und* eine
Art: Vorsorge oder Im Ereignis. Die eine lässt sich nicht aus der anderen
ablesen -- "Strom- und Heizungsausfall" und "Wenn der Strom ausfällt" sind
beide `energy`, und die eine sagt, was zu kaufen ist, die andere, was zu
tun ist, während es dunkel ist.

Die Zuordnung der eingebauten Listen steht in `built_in_templates.dart` und
nirgends sonst. Sie erreicht bestehende Haushalte über den **Seeder**, nicht
über die Migration: Der Seeder überspringt eine Vorlage, die er schon
findet, läuft aber bei jedem Start -- also schreibt er bei jedem Start die
Art auf die eingebauten Zeilen. Das ist die einzige Stelle im Projekt, an
der sich eine Aussage über eingebaute Inhalte nachträglich korrigieren
lässt; die Migration läuft einmal, der Seeder immer.

Dieser Schreibvorgang ist bewusst **keine Änderung**: `updatedAt` und
`dirty` bleiben, wie sie sind. Sonst würde ein Gerät, das gestern die Hälfte
abgehakt hat, beim nächsten Abgleich von einem frisch gestarteten Gerät
überschrieben. Er muss auch nicht reisen -- jedes Gerät kommt aus derselben
Deklaration zur selben Antwort.

### Eine halb gezeichnete Karte hat zwei sehr verschiedene Ursachen

Ein Kartenausschnitt, der nur teilweise erscheint, heißt entweder "dieser
Bereich wurde nie heruntergeladen" oder "der Kachelserver hat nicht
geantwortet". Auf dem Bildschirm sehen beide gleich aus, und in beiden
Fällen weiß die App, welcher Fall vorliegt:

* `offline_map_coverage.dart` fragt das Archiv, wie viele Kacheln des
  gezeigten Ausschnitts es überhaupt hat. Ein Auszug endet an seinem Rand;
  darüber hinauszuschauen ist das Normale und nichts, worauf man warten
  könnte.
* `OpenFreeMapTileProvider` meldet fehlgeschlagene Netzkacheln an
  `onlineTileFailures`, `onlineMapReadyProvider` eine Beschreibung, die nicht
  kam (#424). Das kann sich von selbst erledigen.

`MapCoverageNotice` sagt es und bietet jeweils die andere Quelle an. Ohne
das wird aus "die Karte lädt nicht" ein Abend am falschen Ende des Hauses:
Die Offlinekarte wurde immer schon verwendet, wenn eine da war -- nur stand
das nirgends.


### Bewegung gibt es nur an den Nahtstellen

Bis 1.9.8 stand in der App keine einzige Animation -- sechzehn Arten
gesucht, null gefunden. Jeder Ladezustand sprang in einem Bild vom Kreisel
auf die fertige Seite, und ein harter Schnitt liest sich wie ein Fehler,
nicht wie ein Abschluss.

Es gibt genau ein Widget dafür, `core/content_swap.dart`, und es sitzt an
den `AsyncValue`-Nahtstellen: Kreisel wird Liste, Liste wird leerer
Zustand. Es wechselt nur, wenn sich die *Art* des Inhalts ändert, weil
`AnimatedSwitcher` Widgets so vergleicht, wie das Framework es tut. Eine
Liste, die eine Zeile dazubekommt, ist dieselbe Art Sache und bleibt
unangetastet -- sonst würde bei jedem Datenbank-Tick die Scrollposition
gegen eine Überblendung kämpfen.

Zwei Regeln für alles, was dazukommt: Es respektiert
`MediaQuery.disableAnimationsOf` -- wer sein Gerät gebeten hat, nichts zu
bewegen, bekommt die frühere Bild-zu-Bild-Änderung, nicht eine kürzere
Fassung dieser. Und es bleibt unter 250 ms; darüber liest sich eine
Überblendung als langsame App, was das Gegenteil des Zwecks ist.

Der Pfeil zum Ziel (#532) ist keine Animation, sondern ein Messwert: Er
steht da, wohin der Sensor zeigt, ohne Übergang dazwischen. Mit weniger
Bewegung geht er in Schritten von 15 Grad.

### Ein Pfeil sagt, wie falsch er sein kann

Der Pfeil im Wegdialog (`way_dialog.dart`, #532) zeigt vom eigenen Standort
zum Ziel und dreht sich mit dem Telefon. Er gilt nur vom Gerät aus: Der
Dialog misst selbst, auch wenn die Liste um eine Adresse gesucht wurde, und
geht mit, solange er offen ist (`followFix`). Aus einer alten Messung gibt
es keinen, und näher am Ziel als das Doppelte der Standortgenauigkeit auch
nicht.

Die Brücke ist eigener Code statt eines Pakets (`core/compass.dart`,
`Compass.kt`, `CompassBridge.swift`), denn auf drei Dinge kommt es an:

* **Rechtweisend Nord.** iOS liefert `trueHeading`, wenn es ungefähr weiß,
  wo es ist; deshalb läuft dort daneben eine grobe Ortung. Android liefert
  magnetisch Nord, die Missweisung rechnet `GeomagneticField` auf dem
  Gerät dazu.
* **Der gedrehte Bildschirm.** „Oben“ ist die obere Kante des Bildschirms,
  nicht des Telefons. Aufrecht gehalten zeigt die Rückseite, flach die
  Kante; `headingFromRotation` zählt beide zusammen, damit dazwischen
  nichts springt.
* **Die Genauigkeit.** iOS nennt sie. Android muss keine Schätzung
  mitgeben (die Sensorfusion von AOSP gibt 0), dann zählt die Kalibrierung
  des Magnetometers. Die sagt nichts über den Stahl daneben; deshalb gilt
  dort nichts, wenn das gemessene Feld um mehr als ein Viertel vom Erdfeld
  am Ort abweicht. Ab 35 Grad verschwindet der Pfeil, die Worte bleiben.

Der Sensor läuft nur, solange der Pfeil zu sehen ist, und einer Vorlesehilfe
wird das Drehen nicht gemeldet: Entfernung und Himmelsrichtung stehen
darüber als Text. Mac, Windows und Linux haben keinen Kompass
(`mayHaveCompass`).

### Wie die App aussieht, und was das kosten darf

Das Aussehen steht an drei Stellen und nirgends sonst: Farben, Schrift und
Abstände in `core/app_theme.dart`, die kleinen Teile in `core/app_ui.dart`,
die Warnstufen als eigene Leiter in `warning_severity_l10n.dart` (#298).

**Waldgrün und Ocker.** Rot heißt: etwas ist schon falsch. Ocker (`tertiary`)
heißt: bald ansehen, oder noch nicht am Ziel; Balken und Ringe stehen in
Ocker, bis der Wert erreicht ist. Grün heißt: erreicht, oder die Marke der
App. Eine Rolle aus `ColorScheme.fromSeed` wird von Hand gesetzt, sobald sie
aus der Palette fällt: Der Seed lieferte ein Limettengrün als
`primaryContainer` und ein Cyan als `tertiaryContainer`, und „niedriger
Bestand“ war hellblau wie eine harmlose Notiz. Von Hand gesetzte Paare hält
niemand mehr für uns ein, deshalb misst `app_palette_test` ihren Kontrast in
beiden Themen.

**Die Schriftgrößen stehen im Thema selbst.** `ThemeData.textTheme` trägt
beim Bauen nur Farben; die Größen mischt Flutter erst bei `Theme.of` hinein.
Ein Stil, der von dort in `listTileTheme` oder `appBarTheme` wandert, hat
keine Größe und fällt still auf 14 zurück. So standen Seitentitel lange bei
14, und die Listentitel wären auf 14 gefallen. `_theme` geht deshalb von
`Typography.englishLike2021` aus, und `app_palette_test` verlangt von jedem
Stil an einer Komponente eine Größe.

**Die Teile sind aus dem Grund da, dass sie weniger kosten.** `StatusTag`
statt `Chip` für ein Wort, das niemand antippt (ein Drittel der Elemente und
niedriger, damit eine Zeile mit Hinweis nicht höher wird als die daneben),
`IconBadge` statt `CircleAvatar`, `ThinMeter` statt
`LinearProgressIndicator`, wo nichts sich bewegt. Keiner hat einen Ticker,
eine Tintenfläche oder eine eigene Ebene, und `app_ui_test` hält das fest.
Ein `Chip` bleibt, wo man ihn antippt; ein runder Avatar bleibt, wo er eine
Person oder eine Nummer ist. Fotos in Listen sind eine `DecorationImage` mit
Rundung: die Ecken kosten so keine Clip-Ebene je Zeile.

**Was nicht in die App kommt:** eigene Schriftarten (die App nimmt die des
Systems; Noto Sans ist nur für PDFs dabei), Unschärfe, Verläufe über ganze
Flächen, Schatten außer dem einen am schwebenden Knopf, Ebenen mit
Deckkraft, Bilder als Dekoration. Alles davon kostet Grafikspeicher oder
Akku, auf dem Bildschirm, den jemand im Stromausfall offen hat. Die
Piktogramme der Erste Hilfe (#172) sind keine Dekoration: Sie benennen das
Thema einer Anleitung, sind 192 Pixel groß und werden in der Größe
dekodiert, in der sie stehen.

**Eine Karte beantwortet eine Frage.** Die Hauptkarte der Übersicht trug die
Warnung und dazu, ob Karte und Wissen da sind, und nahm ein Drittel des
Telefons ein. Sie ist jetzt halb so hoch, und was offline da ist, steht als
Zeile darunter und führt dorthin. Die Karten der Übersicht sind als Ganzes
der Weg hinein und sagen das mit einem Pfeil im Kopf; die Zeile „Öffnen“ unter
jeder kostete vierzig Pixel je Karte. Zeilen einer Gruppe stehen in einer
Karte, und der Seitenrand gehört der Seite, nicht jedem Block: Die
Warnungsliste hatte Lücken von bis zu 40 Pixeln, weil Blöcke ihre eigenen
Ränder zum Abstand der Spalten addierten.

`test/screenshots/design_review_test.dart` rendert die Hauptbildschirme mit
einem Beispielhaushalt, hell, dunkel, als Telefon und als breites Fenster,
und schreibt je Bildschirm die Zahl der Elemente und Ebenen in `costs.tsv`.
Wer das Aussehen ändert, vergleicht beides davor und danach:

    PREPPSUITE_REVIEW=/ein/ordner flutter test test/screenshots/design_review_test.dart

### Was eine Liste je Zeile kostet

Die Checklistenansicht hat lange je Kachel einen eigenen Strom ihrer
eigenen Punkte geöffnet *und* aus dem kompletten Inventar eine Map neu
gebaut, um darin nachzuschlagen. Bei neunzehn eingebauten Listen sind das
neunzehn Datenbank-Abonnements für einen Bildschirm und neunzehn Kopien
derselben Inventar-Map, die bei jedem Tick weggeworfen werden. Die Map ist
die teure Hälfte, weil sie so groß ist wie die ganze Vorratskammer und
nicht wie die Liste, die gerade gezeichnet wird.

`checklistProgressByTemplate` rechnet es einmal für den ganzen Bildschirm
aus, und die Kachel bekommt ihre Zahlen gereicht. Die Regel dahinter:
**ein `ref.watch` in einem Listenelement ist ein `ref.watch` mal Anzahl der
Zeilen.** `allChecklistItemsProvider` existierte bereits genau dafür und
wird von drei anderen Bildschirmen benutzt.

Dasselbe gilt fürs Schreiben (#259): **jedes `upsert…` ist eine eigene
Transaktion, und jede lässt alle beobachteten Abfragen der Tabelle neu
laufen.** Eine Liste mit vierzig Punkten zu kopieren oder zu löschen
waren einundvierzig Commits und einundvierzig Neuberechnungen von
Listenübersicht, Fortschritt und Bereitschaft; wurde die App dabei
beendet, blieb eine halbe Kopie stehen oder eine gelöschte Liste, deren
Punkte im Gesamtfortschritt weiterzählten. Wer mehrere Zeilen in einem
Zug schreibt, legt sie in `_db.transaction` (drift schachtelt die inneren
ein und meldet einmal beim Commit) und liest vorher, nicht darin.

### `async` verschiebt nichts

`HandoverPayload.seal` und `.unseal` laufen auf einem Isolate, und das ist
kein Feinschliff. Zwanzig Megabyte Fotos werden zu siebenundzwanzig
base64 in einem fünfunddreißig Megabyte großen JSON-String; AES-GCM ist
hier reines Dart und bewegt zehner- statt hunderter-Megabyte je Sekunde.
Zusammen sind das Sekunden, in denen nichts auf dem Bildschirm reagiert --
und ein `await` auf Arbeit, die nie nachgibt, ist genau derselbe
Stillstand mit einem Schlüsselwort davor.

Das Isolate bekommt die Nutzlast kopiert, was einen Durchgang über die
Bytes kostet gegen die mehreren, die das Kodieren ohnehin macht. Es ist
auch das, was den Fortschrittsbalken weiterdrehen lässt: Eine Übergabe,
die hängen zu bleiben scheint, ist eine, die jemand auf halbem Weg
abbricht.

Beide Richtungen halten ihre zwei Fehlerfälle auseinander: Was sich nicht
öffnen lässt, gehört jemandem im Netz, der den Bildschirm nie gesehen hat
(403); was sich öffnet und etwas anderes enthält, gehört zu einem anderen
Haushalt (409).


### Eine Liste sagt, was die App kann

`core/app_destinations.dart` ist die einzige Stelle, die den Funktionsumfang
als **Daten** führt statt als Widgets in Widgets. Sie entstand für die Suche,
denn zweiundsechzig Bildschirme hinter zehn Reitern werden nicht mehr
navigiert, sondern gesucht -- und eine Suche braucht etwas zum Durchsehen.
Wer die Blackout-Uhr sucht, muss sonst wissen, dass sie unter Notfall liegt
und nicht unter Energie.

Die Hub-Bildschirme zeichnen weiter ihre eigenen Kacheln. Beide lesen
dieselben `l10n`-Getter, ein umbenannter Bildschirm heißt also in beiden
sofort anders. Auseinanderlaufen kann nur die *Menge*: ein Bildschirm, der
einem Hub hinzugefügt und hier vergessen wird, ist ein Bildschirm, den die
Suche nicht findet -- und das merkt niemand beim Benutzen, sondern nur beim
vergeblichen Suchen.

Deshalb liest `app_destinations_test.dart` den Quellbaum: Jeder
`*_screen.dart` muss entweder im Register stehen oder namentlich mit Grund
ausgenommen sein. Ausgenommen sind die, die ohne einen vorhandenen Datensatz
nicht existieren -- ein Formular braucht die Zeile, die es bearbeitet, ein
Artikel ein geöffnetes Archiv, der Foto-Editor ein Foto. Der Test prüft auch
die Gegenrichtung: Eine Ausnahme für einen gelöschten Bildschirm würde still
den nächsten decken, der denselben Namen bekommt.

**Die Notfallkarten sind absichtlich nicht durchsuchbar.** Es sind
Gesundheitsdaten, und eine allgemeine Trefferliste, die eine Diagnose zwei
Zeilen unter eine Dose Bohnen setzt, ist der falsche Ort dafür -- auch vor
demjenigen, der das Telefon gerade in der Hand hält. Sie haben ihren eigenen
Bildschirm, der sagt, was sie sind, bevor etwas hineingeschrieben wird.

**Die Suche rät nicht.** Kein Scoring, kein Fuzzy-Abstand: Wer "Pegel" tippt,
will den Pegel, und eine Liste, die drei Beinahetreffer darüber setzt, hat
eine Frage beantwortet, die niemand gestellt hat. Was sie sehr wohl tut, ist
falten, wie Deutsch tatsächlich getippt wird -- "Notgepack" findet
"Notgepäck" und umgekehrt, samt der kombinierenden Akzente, die eine
Mac-Tastatur erzeugt.

**Die Erste-Hilfe-Anleitungen findet die Suche auch über ihre erste Zeile**
(#483). Dort stehen die Beschwerden, und wer Kopfschmerzen neben einem
Campingkocher hat, weiß nicht, dass die Seite „Kohlenmonoxid“ heißt. Das
`when` einer Anleitung nennt deshalb Beschwerden und Auslöser in den
Wörtern, die jemand tippt.


### Haptik ist eine Aussage, keine Vibration

`core/feel.dart` ist die einzige Stelle, die `HapticFeedback` überhaupt
aufruft. Aufrufer sagen, *was passiert ist* -- `Feel.removed()`,
`Feel.failed()` -- und diese Datei entscheidet, wie sich das anfühlt.
Verstreute Aufrufe sind der Weg, auf dem dieselbe Art Ereignis an zwei
Stellen unterschiedlich brummt und am Ende alles brummt.

Sie meldet sich nur in vier Fällen, alles andere bleibt still:

* die Augen sind woanders -- Kamera auf einem Strichcode, ein Telefon
  gegen ein zweites gehalten;
* die Hände sind voll und die Liste ist lang -- ein Notgepäck abhaken,
  während man es packt;
* es lässt sich nicht zurücknehmen;
* es ist schiefgegangen, und das einzige Zeichen ist eine Meldung, die von
  selbst wieder verschwindet.

Ein Brummen, das nichts hinzufügt, bringt Leuten bei, Brummen nicht mehr
zu beachten. Das Löschen im Vorrat bekommt deshalb **keins**: dort steht
acht Sekunden lang ein Rückgängig.

Die Plattformabfrage steht einmal in `Feel` und nicht an den Aufrufstellen.
Genau so war sie vorher: im Taktgeber vorhanden, im Notsignal vergessen.
Ein Desktop hat nichts zu fühlen, und jeder Aufruf wäre trotzdem eine
Runde über den Plattformkanal.

### Ein Hinweis kostet die Höhe, die er einnimmt

Die Notiz „Nicht mitgerechnet: Einheit ohne Maß" steht als **Fußnote in der
Vorratskarte**, nicht als eigene Karte und nicht als erste Zeile der Liste.
Beides wurde probiert, und beides schob die Liste um die eigene Höhe nach
unten -- auf einem kurzen Bildschirm landeten damit die Knöpfe des ersten
Eintrags unter dem schwebenden Aktionsknopf. Das ist ein schlimmerer Fehler
als der, den die Notiz meldet, und `inventory_list_test.dart` hat ihn
gefunden.

Die Regel daraus: Ein Hinweis, der dauerhaft dasteht, gehört zu der Zahl,
die er einschränkt, und bekommt eine Zeile. Der Absatz liegt hinter einem
Tippen (`showUnitInfo`), denn dort hat jemand danach gefragt.

Der Dialog beantwortet die Frage, die wirklich gestellt wird: Wird mein
Vorrat jetzt umgeschrieben? Nein -- die Zeile bleibt, sie zählt nur so
lange nicht mit, bis die Einheit ein Maß nennt. Die Einheiten darin sind
zum Antippen, nicht zum Lesen: Das Feld steht direkt hinter dem Dialog.


### Eine Ortung, die nicht kommt, heißt nicht „kein Standort"

`getCurrentPosition` wartet auf eine **frische** Messung. In der Wohnung,
am Rechner oder mit kaltem Empfänger reichen die fünfzehn Sekunden (für
eine genaue Messung dreißig) oft nicht — und das Gerät hält währenddessen
eine völlig brauchbare Position von vor drei Minuten in der Hand. Wer in
dieser Lage „Standort konnte nicht ermittelt werden" liest, geht eine
Einstellung prüfen, die nie aus war.

`GeolocationService._getPosition` fällt deshalb auf
`getLastKnownPosition` zurück. Zwei Dinge daran sind wichtig:

* Der Rückfall sitzt **nach** den Berechtigungsfragen, nie davor. „Ortung
  ist aus" und „für immer abgelehnt" werfen vorher, und eine alte Position
  darüberzulegen würde eine Frage beantworten, die der Haushalt nicht
  gestellt hat, und eine verdecken, auf die er reagieren muss.
  `geolocation_fallback_test.dart` prüft genau das mit.
* Eine alte Messung wird **als alt ausgewiesen**. `ReadablePosition`
  trägt `takenAt`, und jeder Bildschirm, der von der Messung aus rechnet
  oder sie weitergibt, sagt ab zwei Minuten dazu, von wann sie ist (#390):
  Meine Position und die Umgebungssuche das Alter, die Lebenszeichen-SMS
  „Position von hh:mm“, Weg zum Treffpunkt, Defibrillatoren und
  Notfallpunkte eine Warnung, dass Entfernung und Richtung ab dort
  gelten. Koordinaten über Funk sind eine Aussage darüber, wo jemand
  *jetzt* ist.

Das sitzt im Dienst und nicht in den Bildschirmen: Inzwischen fragen zwölf
Stellen nach dem Standort, und zwölf Rückfälle wären elf Gelegenheiten,
einen zu vergessen. Genau (`high`, 30 s) fragt `getCurrentFix`, grob
(`low`, 15 s) `getCurrentLatLng` und `determineBundesland`. Wer von seinem
Standort aus misst, nimmt `getCurrentFix` (#390).

### Die dunkle Karte wird gedreht, nicht geschrieben

Der Renderer bringt genau einen Stil mit und der ist hell. In dunkler
Oberfläche war die Offlinekarte damit ein weißes Rechteck — das hellste
auf dem Bildschirm, ausgerechnet auf der Funktion, die man nachts im
Stromausfall aufschlägt.

`dark_map_style.dart` läuft durch die Stildaten und dreht **jede** Farbe
darin um: Farbton bleibt, Helligkeit kippt, Sättigung wird gedämpft. Ein
Park bleibt dadurch grün, statt bei einer reinen Bildumkehr magenta zu
werden. Gelaufen wird über jede Zeichenkette in der Struktur, nicht über
die bekannten Farbschlüssel: ein Mapbox-Stil versteckt Farben auch in
Ausdrücken und Stützstellen, und genau die wären beim schemakundigen Weg
durchgerutscht.

Weiß geht nicht auf reines Schwarz und Schwarz nicht auf reines Weiß
(`clamp(0.06, 0.90)`). An den Enden verschluckt es die Haarlinien
zwischen zwei Flächen, und die sind es, die eine Karte lesbar machen.

Eines ist dabei in Kauf genommen:

* **Ein Implementierungs-Import.** `lightThemeData()` wird vom Paket nicht
  exportiert, nur das fertige helle `Theme`. Die Alternative wäre, sechzig
  Kilobyte Stil ins Repository zu kopieren, wo sie still gegen das Paket
  veralten; so ist eine Änderung ein Übersetzungsfehler.

Die Onlinekarte wird seit #424 genauso gedreht: Sie kommt als Vektorkacheln
von OpenFreeMap und läuft durch denselben Stil (`onlineMapThemeProvider`).
Der Filter `darkModeTileBuilder` über fertigen Rasterkacheln ist weg.

`mapThemeProvider` ist eine Familie über die Helligkeit, damit jeder Stil
einmal gelesen und dann behalten wird. Sechzig Kilobyte durch den
`ThemeReader` bei jedem Themenwechsel wären ein Ruckler jedes Mal, wenn
die Sonne untergeht. Die Kartenebene nimmt `archiveMapThemeProvider`, eine
Familie über Helligkeit und Archiv, die das Theme von hier mit dem
Fingerabdruck des Archivs in der Id weitergibt (#427, siehe „Gerenderte
Kacheln tragen das Archiv im Schlüssel“).


### Zwei Ampeln, und niemals eine

Oben auf der Übersicht stehen zwei Lampen: **Vorrat** und **Lage**. Jede
Karte darunter beantwortet eine Frage gut, und keine beantwortet die, mit
der jemand diesen Bildschirm aufschlägt — das hieß bisher vier Karten
lesen und selbst zusammenzählen.

**Sie werden nicht zu einer verrechnet.** „Vorrat reicht, aber Unwetter"
hat keine gemeinsame Farbe, und die Gewichtung, die eine ergäbe, wäre hier
erfunden. Genau das macht diese App mit Skalen nicht.

Beide Lampen nennen, wessen Zahl sie benutzen:

* **Vorrat** vergleicht gegen die Werte des BBK — zehn Tage, 2 l und
  2200 kcal je Person und Tag. Grün heißt erreicht, gelb heißt darunter,
  **grau heißt „zu wenig eingetragen, um etwas zu sagen"**. Grau und nicht
  rot: eine leere Datenbank ist kein leerer Keller, und Rot würde einem
  Haushalt Unvorbereitetsein vorwerfen, der nur noch nichts eingetippt
  hat. Was die Rechnung auslassen musste, steht auf der Lampe selbst —
  eine Zahl, die weniger abdeckt als der Schrank, muss das zugeben können.
* **Lage** zeigt die höchste amtliche Warnstufe, die gerade für eure
  Bereiche gilt, in der Leiter des Herausgebers. **Hier gibt es kein
  Grün.** Behörden veröffentlichen Warnungen, keine Entwarnungen; dass
  keine vorliegt, ist keine Aussage über Sicherheit und wird nicht als
  eine verkleidet. Gefiltert wird mit derselben Regel wie Banner und
  Benachrichtigung, sonst könnte die Lampe „ruhig" sagen, während das
  Banner eine zeigt.

Eine Skala, deren Herausgeber nicht mitliefert, wie sie zu lesen ist,
kommt weiterhin nicht in die App. Für Deutschland gibt es **keine
öffentliche Gefährdungs- oder Terrorwarnstufe** — nachgeschlagen am
22.09.2026, die Behörden warnen konkret über NINA, Katwarn und Sirenen und
veröffentlichen keine Zahl. Eine selbst gebaute „Kriegsgefahr: 3 von 5"
wäre genau die erfundene Skala, die hier nicht vorkommt, und auf einem
Bildschirm, den jemand in echter Sorge öffnet, besonders schädlich.

**Zum Layout:** die Reihe steckt in einem `IntrinsicHeight`. In einem
`ListView` hat eine Reihe, die sich streckt, nichts zum Strecken — das
ging beim ersten Mal als „BoxConstraints forces an infinite height"
hinaus und wurde von `optimization_layout_test` gefangen, nicht vom Test
neben dem Widget: der hatte einen begrenzten Kasten zum Sitzen. Der Test
rendert es jetzt in einer Liste.


### Einstellungen bleiben in Schritt, ohne dass ein Schreibort es merkt

`CarriedHousehold` brachte die Einstellungen **einmal** herüber, bei der
Einrichtung. Ein Pegel, der auf dem Telefon gewechselt wurde, erreichte
den Rechner nie. Der Grund dafür war gut: Einstellungen hatten keinen
Zeitstempel, und ohne den ist jede Zusammenführung auf einem benutzten
Gerät ein stiller Verlust.

Sie haben jetzt welche, und zwei Entscheidungen machen das billig:

**Gestempelt beim Veröffentlichen, nicht beim Schreiben.** Nichts fängt
`prefs.setString` ab. Stattdessen wird das, was hinausgeht, mit dem
verglichen, was beim letzten Mal hinausging; was sich unterscheidet,
bekommt diesen Moment. Kein Schreibort zu merken heißt kein Schreibort zu
vergessen — die Fehlerklasse, die dieses Projekt immer wieder findet. Der
Preis: eine Änderung ohne Netz trägt die Zeit der nächsten
Veröffentlichung statt der Änderung. Für „wer ist weiter" ist das
dieselbe Antwort.

**Ein Boden, damit niemand beim Start schreit.** Die erste
Veröffentlichung nach dieser Änderung würde sonst jeden Wert mit „jetzt"
stempeln, und zwei Geräte eine Minute auseinander ließen das spätere
alles überschreiben. Ungestempelte Werte starten deshalb bei
`settingsEpoch` — derselbe Kniff wie `ChecklistSeeder.seededAt`. Beide
Seiten stehen gleich, und die erste echte Änderung ist das Erste, was
gewinnt.

**Nicht alles reist.** `CarriedWhen` trennt, was dem Haushalt gehört, von
dem, wie *dieses Gerät* eingerichtet ist. Welchen Pegel der Haushalt
liest, gehört dem Haushalt. Ob dieser Bildschirm dunkel ist, ob dieses
Gerät benachrichtigt und ob es aus einem Archiv zeichnet, das es
vielleicht gar nicht hat, gehört ihm nicht — sonst würde der Rechner
dunkel, weil jemand im Zug das Telefon umgestellt hat. Die reisen weiter
**einmal**, bei der Einrichtung. Und was genau sagt, wo jemand ist, reist
nur durch einen versiegelten Ordner (`exactPlaceSettings`, #498).

**Und manches reist gar nicht.** `CarriedWhen.deviceOnly` steht in der
Liste nur, damit die eigene Datensicherung dieses Geräts es mitnimmt
(`readBackupHousehold`, `restoreBackupSettings`). Keine Übergabe und kein
Abgleich liest es, und was ein älteres Gerät davon noch schickt, wird
verworfen. Das sind der Krisenplan, die eigenen Orte der Karte (#231,
siehe „Ein Treffpunkt auf der Karte bleibt auf dem Gerät") und seit #315
die nahen Notfallkontakte.

**Die Zeilen zuerst, die Einstellungen danach.** Eine Einstellung, die
sich nicht speichern lässt, darf die Zeilen nicht kosten: `readSynced-`
und `applySyncedSettings` geben im Fehlerfall leer beziehungsweise null
zurück, statt zu werfen. Genau diese Reihenfolge stand beim ersten Wurf
falsch herum, und acht Abgleich-Tests haben es gemeldet.

Getragen wird das im `DeviceSnapshot`. Der gemeinsame Ordner schaut alle
zwei Minuten nach, schreibt die Datei aber nur, wenn es etwas zu sagen
gibt -- und eine geänderte Einstellung ist etwas zu sagen. Bis #253 war sie
es nicht: Die Datei wurde nur für geänderte oder empfangene Zeilen neu
geschrieben, und eine Einstellung allein erreichte kein anderes Gerät,
auch nicht über „Jetzt abgleichen". Seitdem liest `_publishIfNeeded` die
gestempelten Einstellungen vor der Entscheidung und vergleicht ihren
Fingerabdruck mit dem zuletzt veröffentlichten
(`sharedFolderSettingsPublished.v1.<Haushalt>.<Gerät>`, nur ein SHA-256,
weil manche Werte privat sind). Mit dem Vergleichsstand der Stempel geht
das nicht: Der Empfang schreibt lokale Änderungen ebenfalls hinein.
Damit reist es über **alle vier** Wege zugleich: gemeinsamer Ordner, Direktübergabe in beide Richtungen und
QR-Kette. `settings_sync_store_test.dart` liest den Quellbaum und meldet
jeden Weg, der Zeilen zusammenführt und die Einstellungen vergisst; die
Sicherung ist namentlich ausgenommen, denn ein Rückspielen ist eine Kopie
dieses Geräts aus seiner eigenen Vergangenheit und hat den anderen nicht
zu sagen, wer den Pegel zuletzt geändert hat.

### Bei den Videos steht die Zahl, nicht die Vermutung

Die App verweist auf kein fertiges Videopaket, weil es keines gibt — und
seit 1.9.9 sagt sie auch, **wo** man realistisch anfängt und wie dünn es
dort ist. Nachgesehen am 22.09.2026: `Category:Videos of first aid` auf
Wikimedia Commons existiert nicht, `Category:Videos of cardiopulmonary
resuscitation` enthält acht Dateien, überwiegend nicht auf Deutsch, eine
davon die Reanimation eines Hundes.

Das steht so auf dem Bildschirm und in `docs/erste-hilfe.md`. Eine
Quellenangabe ohne geprüfte Zahl wäre in dieser App dasselbe wie eine
erfundene Skala.


### Verschlüsselung im Ruhezustand: pro Datei, nicht pro Installation

**Fotos gehen durch `PhotoVault`, nie direkt über `File`.** Vorrats- und
Besitzfotos liegen versiegelt (`PSPHOTO1`, AES-256-GCM, Schlüssel per HKDF
aus dem Datenschlüssel, eigenes Label). Angezeigt werden sie über
`StoredPhotoImage`; `Image.file` oder `FileImage` sähen in einem versiegelten
Foto kein Bild. Wie bei `PrivatePreferences`: Klartext wird gelesen und dabei
versiegelt, `main.dart` versiegelt beim Start den Rest, und ohne Schlüssel
(mitgeführte Fassung, kein Schlüsselspeicher, Wiederherstellung) wird wie
früher im Klartext geschrieben. Die lokale Übergabe öffnet ein Foto vor dem
Versand — das andere Gerät hat einen anderen Schlüssel — und versiegelt es
beim Empfang neu.

`lib/core/local_database_encryption.dart` hält einen 256-Bit-Schlüssel im
plattformgebundenen sicheren Speicher und öffnet damit die Drift-Dateien,
seit #419 mit ChaCha20-Poly1305 (`chacha20`). Sieben Dinge daran sind teuer
erkauft und dürfen nicht zurückgedreht werden.

**`PRAGMA key` auf einer Klartextdatei macht sie unlesbar.** Nicht "ignoriert"
und nicht "verschlüsselt sie" — SQLite3MultipleCiphers versucht danach zu
entschlüsseln und scheitert mit *file is not a database*. Die erste Fassung
setzte vor dem `PRAGMA rekey` einen Schlüssel und konnte deshalb nie eine
einzige Datenbank umstellen. Der Weg ist: schlicht öffnen, nur `PRAGMA
cipher` wählen, `PRAGMA rekey` ausführen, danach mit dem Schlüssel neu
öffnen und lesen.

**Die Entscheidung fällt pro Datei, beim Öffnen.** `_configureCipherForFile`
liest den Dateikopf und legt den Schlüssel nur auf etwas an, das kein
lesbarer Klartext ist. Damit ist eine halb fertige Migration harmlos: die
umgestellten Dateien öffnen mit Schlüssel, die noch nicht erreichten ohne,
und eine Datei, die es noch nicht gibt, entsteht verschlüsselt. Ein Modus,
der für die ganze Installation gilt, hatte genau den gegenteiligen Effekt —
nach einem Abbruch war die Hälfte des Haushalts nicht mehr zu öffnen.

**Auch die Chiffre steht im Dateikopf, und sie wird nie ausprobiert**
(#419). Bis 3.0.3 war es `aes256cbc`, unter einem Kommentar, der das die
Vorgabe der Bibliothek nannte; die Vorgabe ist `chacha20`. AES-CBC trägt
kein Prüfzeichen je Seite: Ein gekipptes Bit wurde als Daten gelesen, und
`PRAGMA integrity_check` meldete ok. Neue Dateien entstehen mit `chacha20`,
`aes256cbc`-Dateien öffnen weiter. Welche Chiffre eine Datei hat, sagt
Byte 20 des Kopfes, das SQLite3MultipleCiphers unter jeder Chiffre im
Klartext lässt: der Platz, den jede Seite am Ende frei hält, 32 Byte für
Nonce und Tag bei `chacha20`, keiner bei `aes256cbc` (`_cipherOfFileSync`;
zu kurz oder unbekannt heißt `chacha20`). Ausprobieren ist keine
Abkürzung: Eine Verbindung mit Schreibrecht und falscher Chiffre spielt ein
heißes Journal durch diese Chiffre zurück. `aes256cbc` auf einer
`chacha20`-Datei schrieb Unsinn über die Seiten und löschte das Journal,
und lesend scheitert der Versuch schon am Journal und sagt nichts.

**Die Wiederherstellung sucht über die Namen, nicht über `.sqlite`.** Im
Moment zwischen den beiden `rename`-Aufrufen heißt die Datenbank weder wie
sie selbst noch irgendwie auf `.sqlite`. Eine Aufräumschleife über
`*.sqlite` besucht sie deshalb nie — der Haushalt blieb als
`.plaintext-recovery` liegen, und die App legte daneben einen leeren an.
`_databaseBaseFiles` faltet die Migrationsendungen (`.plaintext-recovery`
und `.encrypting`, seit #419 auch `.rekeying` und `.aes256cbc-recovery`)
auf den eigentlichen Namen zurück; `local_database_encryption_test.dart`
und `local_database_cipher_upgrade_test.dart` stellen jeden Abbruchpunkt
nach. Das gilt auch ohne die Marke `migrating` (#393): Eine Kopie ohne
ihre Datenbank wird beim Start zurückbenannt, und wo das nicht geht, ist
der Zustand `recoveryRequired`.

**Die Migration läuft in einem eigenen Isolate und ist wiederaufnehmbar.**
`VACUUM INTO` kopiert die ganze Datei, und die Wissensindizes können
Gigabyte groß sein. Ein zweiter Lauf überspringt, was bereits
verschlüsselt ist, und benutzt **denselben** Schlüssel — ein neuer würde
verwaisen lassen, was der erste Lauf geschafft hat.

**Der Start tauscht nur Dateien, die niemand offen hat** (#419). Der
Wechsel von `aes256cbc` auf `chacha20` läuft beim Start, bevor dieser
Prozess eine Datenbank geöffnet hat (`_opened`), und nur mit der Sperre
`.preppsuite-in-use` für sich allein (`_UseLock`): eine leere
SQLite-Datei neben den Datenbanken, über eine Transaktion gehalten. Der
Hintergrundlauf hält sie geteilt, bis `finishBackgroundRun` sie freigibt,
ein Desktop-Fenster für seine ganze Laufzeit
(`holdAgainstOtherInstances`). SQLite hält solche Sperren zwischen den
Isolates eines Prozesses wie zwischen Prozessen, und das System gibt sie
mit dem Prozess frei; eine Sperre auf den Datenbanken selbst ginge nicht,
denn eine offene, untätige Verbindung hält keine. Findet der Start die
Sperre belegt, bleibt die Datei bis zum nächsten Start, wie sie ist; der
Hintergrundlauf wartet `upgradeWait` und gibt mit `LocalDataBusy` auf, ein
zweites Fenster kommt dann in `recoveryRequired`. Eine Verbindung, die über
den Tausch offen bliebe, schriebe ins Original weiter, und ihr Journal, das
SQLite über den Namen findet, läge neben der neuen Datei.

**`sqlite3` bleibt auf 3.7.1, bis #434 erledigt ist.** Die Fassung bringt
SQLite3MultipleCiphers 2.6.1 mit, und dort rechnet ChaCha20 mit
Hardwarebeschleunigung (`PRAGMA mc_chacha20_hwaccel` ist `neon`, auf jedem
Gerät an) einen Überlauf des 32-Bit-Blockzählers anders als der skalare
Weg nach RFC 8439. Das Prüfzeichen gilt dem Geheimtext und stimmt trotzdem:
Eine Seite, die an diesem Punkt geschrieben wurde, liest ein anderer Weg
ohne Fehler falsch. 2.7.0 (ab `sqlite3` 3.9.2) rechnet überall skalar. Ein
schlichtes `flutter pub upgrade` hätte also jede Datei von 3.0.4 an einem
seltenen, unbemerkten Fehler ausgesetzt (etwa 1 zu 67 Millionen je
geschriebener 4-KiB-Seite). Deshalb steht die Fassung in `pubspec.yaml`
genau fest, und das Update kommt nur mit der Prüfung und dem Umschreiben
aus #434.

Ohne Schlüssel ist der Zustand `recoveryRequired`, und der hat seit 2.0.1
einen Bildschirm: `lib/core/local_data_gate.dart` steht vor der App-Sperre,
erklärt die Lage und bietet "Neu einrichten" an, das die unlesbaren Dateien
**umbenennt statt löscht** und einen noch lesbaren Schlüssel ebenso
aufhebt (`….key.v1.locked-<Stempel>`, #393). Gespeichert wird
`recoveryRequired` nie; jeder Start fragt den Schlüssel neu.


### Ein Hintergrundlauf, der nichts tun konnte, ist kein erledigter Lauf

`runWarningBackgroundPoll` meldete `true`, wenn der Geräteschlüssel nicht
zu bekommen war. Das ist die Antwort "fertig, nichts zu tun" — auf dem
einen Weg, über den diese App im Hintergrund überhaupt warnt. Ein Android,
das neu gestartet und noch nicht entsperrt wurde, hat keinen Keystore; das
Gerät hätte still aufgehört zu warnen.

Jetzt meldet der Lauf `false` und hinterlässt mit `recordBlocked()` die
einzige Spur, die er hinterlassen kann. Die Karte "Warnbereitschaft" in den
Einstellungen liest sie zurück — aber nur, solange kein späterer
vollständiger Abruf sie überholt hat.


### Private Einstellungen: was neben der Datenbank liegt

Die Datenbanken sind verschlüsselt, die Werte daneben waren es nicht — und
einige davon sind die interessantere Hälfte: wo jemand wohnt, wen er
anruft, der Schlüssel zu seinem gemeinsamen Ordner. `PrivatePreferences`
(`lib/core/private_preferences.dart`) legt sie als AES-GCM-Umschlag ab,
unter einem **abgeleiteten** Schlüssel: HKDF-SHA256 über den Datenschlüssel
mit eigener Beschriftung. Ein Schlüssel, der zwei Dinge öffnet, ist ein
Fehler davon entfernt, beide zu öffnen.

Drei Eigenschaften machen es unter bestehende Stores schiebbar, ohne einen
Migrationsschritt: Lesen nimmt beide Formen an, ein Klartextwert wird beim
Lesen verschlüsselt zurückgeschrieben, und ohne Schlüssel wird geschrieben
wie vorher. Die Migration ist der normale Gebrauch der App.

Verschlüsselt sind: Profil, Warnregionen, persönliche Orte, Krisenplan,
Dokumentliste, der Ordnerschlüssel, die Lebenszeichen-Kontakte, die
Starkregen-Auskunft, die letzten Suchen nach Defibrillatoren und
Notfallpunkten, die nahen Notfallkontakte, der Tageslicht-Ort und der
Schutzraum-Zwischenspeicher (#342). Absichtlich **nicht**: Sprache,
Farbschema, Benachrichtigungsschalter und die Zwischenspeicher öffentlicher
Daten, soweit sie nicht verraten, wo gesucht wurde — die App muss einen
Bildschirm zeichnen können, bevor sie irgendetwas geöffnet hat.

**Ein mitgeführter Ordner wird nie versiegelt.** Er geht zum nächsten
Rechner, der Schlüssel bleibt im Schlüsselbund dieses einen. Deshalb
versiegeln weder `PrivatePreferences` noch `PhotoVault` etwas, und die
Datenbankschicht legt keine Datei verschlüsselt an, wenn
`portableLocation.isPortable` gilt; die Einstellungskarte sagt warum. Der
Modus im Schlüsselspeicher des Rechners gehört der Installation und wird
von dort weder gelesen noch geschrieben (#392; bis dahin las die
Datenbankschicht ihn und legte neue Dateien verschlüsselt an). Was eine
frühere Fassung im Ordner verschlüsselt oder versiegelt hat, öffnet der
Schlüssel dieses Rechners, wo er passt; Einstellungen und Fotos werden
dabei im Klartext zurückgeschrieben. Ein verschlüsselter Ordner, der ohne
seinen Schlüssel ankommt, führt nicht in einen SQLite-Fehler drei
Bildschirme später, sondern in `recoveryRequired`.

**Was zwischen Geräten reist, reist im Klartext im verschlüsselten Kanal.**
`carried_settings.dart` liest die privaten Schlüssel (`_privateSettings`)
ebenfalls durch den Container, sonst bekäme die Gegenseite den Umschlag
dieses Geräts, den sie nie öffnen kann. Für `personalMapPlaces.v1` und
`nearbyEmergencyContacts` gilt das nur in der eigenen Sicherung; an andere
Geräte gehen sie nicht. Die Tageslicht-Koordinaten liest es als Zahl
(`getDouble`), damit sie weiter als Zahl reisen (#342).


### Die Einstellungsdatei: neben der Datenbank das Zweitwichtigste

Im Profil steht die Kennung des Haushalts, und ohne sie ist jede Zeile der
Datenbank unsichtbar. Im mitgeführten Ordner lag das alles in einer Datei
ohne zweite Fassung, und bis 3.1.0 galt jeder Fehler beim Lesen als „leer“:
ein Zeichen zu viel, ein Virenscanner, der die Datei gerade hielt, ein
Start zwischen Schreiben und Umbenennen. Die nächste gespeicherte
Einstellung schrieb dann die leere Fassung über den Haushalt (#496). Die
Installation unter Windows und Linux war nicht besser dran: Das Paket
`shared_preferences` schreibt dort ohne flush direkt in seine einzige
Datei, bei jedem Warnabruf mehrmals. Ein Stromausfall in diesem Moment
ließ sie halb zurück, und dann startete die App gar nicht mehr, oder leer,
und dann begann sie von vorn (#480).

`SettingsFileStore` (`lib/core/settings_file_store.dart`) steht deshalb an
beiden Stellen: im mitgeführten Ordner als `einstellungen.json`, und seit
#480 unter Windows und Linux (`useInstalledSettingsFile`, in `main` vor
`startPortableData`) in der Datei des Pakets, `shared_preferences.json`, an
ihrem alten Ort und in ihrem alten Format, damit auch eine ältere Fassung
sie weiter liest. Auf den Telefonen und unter macOS führt das System die
Einstellungen, ganz oder gar nicht; dort bleibt es dabei. Verschlüsselt
wird darüber, in `PrivatePreferences`: Datei und Kopie tragen dieselben
Umschläge. Nicht benutzen: `SharedPreferencesAsync` und
`SharedPreferencesWithCache`. Sie gehen am eingesetzten Speicher vorbei zum
Paket und schrieben dieselbe Datei auf die alte Weise.

Der Speicher hält sich an fünf Regeln:

- **Daneben schreiben, flush, umbenennen** (`….neu`), danach dasselbe für
  die letzte gute Kopie (`….vorher`). Nie beide zugleich.
- **Nicht lesbar ist nicht leer.** Ein Lesefehler wird etwa anderthalb
  Sekunden lang wiederholt und dann geworfen; `startPortableData` meldet
  den Ordner als unerreichbar, mit demselben Hinweis wie bei einem
  abgezogenen Stick. Geschrieben wird nie über eine Datei, die dieser Lauf
  nicht gelesen hat.
- **Beschädigt ist auch nicht leer.** Es gilt, in dieser Reihenfolge, eine
  vollständige `….neu`, die letzte gute Kopie, sonst jeder Eintrag, der in
  der Datei noch ganz ist. Lesen ändert nichts; erst der nächste
  Schreibvorgang legt die beschädigte Datei als `….defekt-<Zeit>` beiseite,
  höchstens drei davon.
- **Ein Schreibvorgang trägt nur die eigenen Änderungen ein**, in das, was
  gerade in der Datei steht, unter einer Sperre
  (`.<Dateiname>.sperre`). Ein zweites Fenster verliert nichts, und
  `reload()` sieht, was das andere schrieb.
- **Ein gescheiterter Schreibvorgang meldet `false`.** Der Wert bleibt für
  diesen Lauf im Speicher und geht mit dem nächsten mit.

„Haushalt löschen“ entfernt am Ende auch, was beiseitegelegt wurde
(`forgetDamagedSettings`): Darin steht dasselbe Profil. Ebenso die
Umstellung auf Verschlüsselung, denn eine beschädigte Fassung von vorher
liegt noch im Klartext.

**Fehlt das Profil und liegen Einträge in der Datenbank, bietet die
Einrichtung diesen Haushalt an** (`findLeftHouseholds`, #480), auf allen
Plattformen und vor allem anderen. Sonst legt sie einen neuen an, dessen
Kennung zu keiner Zeile passt. Gezählt wird wie bei der Frage nach zwei
Haushalten (`countOwnEntries`): keine gelöschten Zeilen, keine unberührten
mitgelieferten Listen. Bei mehreren kommt der mit den meisten Einträgen
zuerst, dann der zuletzt geänderte. Übernommen wird nur die Kennung;
Name, Ort und Personenzahl fragt das Formular neu, und gelöscht wird
nichts. Deshalb prüft `HouseholdGate` auch **vor** der Einrichtung, ob die
Datenbank aufgeht: Wer über einer beschädigten einen neuen Haushalt anlegt,
hat nach dem Zurückholen der Tageskopie die falsche Kennung.


### Sicherungsformat 2, und der Weg zurück

Die Sicherung trug Datenbankzeilen und den Krisenplan. Nicht dabei waren
Profil und die mitgeführten Einstellungen — ein wiederhergestellter Haushalt
kannte seinen ganzen Vorrat, aber nicht, für wie viele Personen er reichen
muss. Seit die Werte auf dem Gerät verschlüsselt liegen, ist die Sicherung
zusätzlich der einzige Weg, auf dem sie einen verlorenen Schlüsselbund
überleben. Format 2 legt sie in einen eigenen verschlüsselten Block;
Format 1 bleibt lesbar.

Der Plan wird dabei **nicht** aus diesem Block geschrieben, sondern weiter
von `_restorePlan`, das ihn *zusammenführt*. Beides zu tun hieße, die ältere
Fassung zurückzugeben — genau das, was die Zusammenführung verhindert. Ein
Test hält das fest.

`restoreAsNewHousehold` ist der Weg zurück nach einem verlorenen Schlüssel
und steht auf dem Einrichtungsbildschirm. `restore` besteht darauf, dass
Sicherung und Gerät vom selben Haushalt sprechen — richtig, solange es einen
zu schützen gibt, und eine Sackgasse nach „Neu einrichten": der eben
angelegte Haushalt trägt eine neue Kennung und würde seine eigene Sicherung
als fremde abweisen. Auf einem Gerät ohne Zeilen gibt es nichts zu
verlieren, also wird die Kennung aus der Datei übernommen.

**Über einen Haushalt, der noch da ist, dreht eine Sicherung nichts
zurück, auch keine Einstellung** (#257). Die Zeilen nehmen nur die neuere
Fassung, der Krisenplan ebenso. Profil und Einstellungen schrieb
`restoreOpened` bis 2.8.3 aber ungeprüft zurück: die alte Pegelstation,
die alte Personenzahl, eine längst beendete Stromausfall-Uhr. Mit
gemeinsamem Ordner galt das dann als neueste Änderung dieses Geräts und
ging an alle. Eine Sicherung ist ein Bild der Vergangenheit; was das Gerät
jetzt hält, ist gleich oder neuer. Deshalb übernimmt
`restoreBackupSettingsMissingHere` nur, was hier fehlt, und das Profil
kommt nur, wo keins ist. Was zusammengehört (Tageslicht-Koordinaten und
ihr Name), kommt zusammen oder gar nicht. Was nur sagt, was gerade
geschieht (`outageStartedAt`), kommt nie zurück. Ein Gerät ohne Haushalt
(`restoreOpenedAsNewHousehold`) nimmt weiter alles, auch eine laufende
Uhr: Ging das Telefon während des Stromausfalls verloren, läuft er weiter.
Eine hier gelöschte Einstellung, die in der Sicherung stand, kommt dabei
zurück; ohne gemeinsamen Ordner gibt es keine Löschmarke, die das
verhindern könnte.


### Sicherungsformat 3: der Haushalt und seine Dateien

Bis Format 2 trug die Sicherung Zeilen und Einstellungen. Was ein Haushalt
daneben hat, blieb auf dem Gerät: die Fotos von Vorrat und Hausrat, die
eigenen Dokumente, die Offline-Karte, die Wissensarchive. Seit #114 kommt
das alles mit. Eine Sicherung mit Wikipedia ist aber 50 GB groß, und eine
JSON-Datei, die im Speicher gebaut und dem Dateiwähler am Stück übergeben
wird, kann das nicht sein.

Format 3 ist deshalb ein Container (`backup_container.dart`), der Stück für
Stück geschrieben und gelesen wird. Sein Kopf ist **derselbe Umschlag wie
Format 2**, plus einem verschlüsselten Abschnitt `files` mit der Dateiliste.
Der Haushalt wird also mit demselben Code geöffnet und zurückgespielt wie
vorher. Format 1 und 2 bleiben lesbar. Ältere App-Fassungen können Format 3
nicht lesen.

- **Privat wird verschlüsselt, öffentlich nicht.** Fotos und eigene Dokumente
  liegen in Stücken von 1 MiB unter AES-GCM. Jedes Stück ist über AAD an
  seinen Eintrag und seinen Platz gebunden. Archive und eine
  heruntergeladene Karte liegen im Klartext, denn es sind dieselben Bytes,
  die jeder herunterladen kann. Eine Karte, die die App gebaut hat, ist es
  nicht und liegt verschlüsselt (#342); welcher Eintrag versiegelt ist,
  sagt die verschlüsselte Liste. AES-GCM
  in reinem Dart würde für eine Enzyklopädie den größten Teil eines Tages
  brauchen. Die Unversehrtheit sichert stattdessen ein **verschlüsselter Anhang
  je Eintrag** mit Index, Länge und SHA-256. Welche Archive ein Haushalt hat,
  steht nur in der verschlüsselten Liste.
- **Gelesen wird über `ByteRangeSource`.** Ein Eintrag, der nicht
  wiederhergestellt werden soll, wird übersprungen, nicht gelesen. Pfad,
  macOS-Bookmark und Android-`content://` gehen alle durch `openMapArchive`.
- **Geschrieben wird direkt dorthin, wo die Datei hin soll**, auf dem Rechner
  in den Pfad aus dem Speichern-Dialog. Unter iOS und Android will der Dialog
  die Bytes im Speicher. Dort entsteht die Datei deshalb im temporären Ordner.
  Bis 100 MB geht sie dann durch den Dialog, darüber an den Teilen-Dialog
  („In Dateien sichern“).
  Ein Teilen-Dialog, der ohne Auswahl geschlossen wird (`dismissed`), ist
  keine Sicherung und rückt „Letzte Datensicherung“ nicht weiter (#495);
  `unavailable` (Windows sagt nie, was geschah) zählt als übergeben.
- **Vier Einheiten zugleich, geschrieben der Reihe nach** (#501). Ein
  Foto wird zweimal gerechnet, im Tresor des Geräts und in der Sicherung,
  und lief bis 3.1.0 auf einem Kern. Jetzt sind bis zu `backupUnitsAhead`
  Stücke zugleich beim Versiegeln oder Öffnen, auch über Dateien hinweg, und
  bis zu drei Dateien vorab geöffnet. `_InOrder` lässt sie in der
  Reihenfolge der Datei wirken; am Format, an der AAD und an der eigenen
  Zufalls-Nonce je Stück ändert das nichts. Im Speicher liegen höchstens
  `backupMaxBytesAhead` (4 MiB) gelesen und noch nicht weitergegeben, dazu
  höchstens drei Fotos. Mehr voraus wäre auf einem Telefon Speicher ohne
  Gewinn. Nach Fehler oder Abbruch erst `settled()` abwarten, dann die Datei
  schließen: `dart:io` verträgt keinen zweiten Zugriff neben einem laufenden.
  Dass 3.1.0 die neuen Sicherungen liest und die neue Fassung die alten,
  halten eine feste Datei (`test/fixtures/backup_3_1_0.preppsuite`) und der
  eingefrorene Leser von 3.1.0 fest; beide nicht mit dem Code ändern.
  `runWithBackupProgress` hält so lange den Bildschirm an.
- **Auswahl.** Vor dem Schreiben sind alle Teile angehakt. Fotos und Dokumente
  sind je eine Gruppe, Karte und jedes Archiv einzeln abwählbar. Beim
  Wiederherstellen ist nicht angehakt, was das Gerät schon lesbar hat
  (`presentBackupFiles`, nach Name *und* Öffnen-Probe). Ein Dokument,
  Archiv oder eine Karte gleichen Namens, die sich nicht mehr öffnen
  lassen, machen dem wiederhergestellten Platz; ein Dokument wird dabei
  umgestellt und behält Fristen und Index. Ein Dokument gleichen Namens,
  das sich öffnen lässt, bleibt (#315).
- **Wohin.** Dokumente, Karte und Archive gehen in den Download-Ordner,
  Dokumente in den Unterordner `PreppSuite-Dokumente`. Erst als `.part`, nach
  bestandener Prüfung umbenannt, dann über `rememberStoragePath` und die
  Controller in Gebrauch genommen, genau wie ein Download. Eine Datei
  gleichen Namens und gleicher Größe wird erst nach Authentifizierung des
  Sicherungseintrags und SHA-256-Vergleich des tatsächlichen Inhalts genommen.
  Das liest beide Seiten als Streams, ohne eine zweite Archivkopie anzulegen.
  Bei unterschiedlichem Inhalt wird ein freier Name verwendet. Fotos gehen
  durch `applyHouseholdPhotos`, also
  **nach** den Zeilen, zu denen sie gehören.
- **Nicht dabei** sind die Suchindizes. Sie sind aus den Dateien abgeleitet
  und mit dem Schlüssel dieses Geräts versiegelt. Eigene Dokumente, die
  indiziert waren, werden beim Wiederherstellen neu indiziert, wenn sie neu
  in die Bibliothek kommen oder ihr umgestellter Eintrag keinen Index hat.
- Eine Datei, die sich beim Schreiben nicht öffnen lässt (Platte nicht
  angesteckt), steht in der Liste ohne Bytes. Die Sicherung wird trotzdem
  fertig, und beide Seiten sagen, was fehlt.

Tests: `test/features/settings/backup_container_test.dart` (Format,
Manipulation, beschädigte Blöcke (#405), Überspringen, Format 2),
`backup_ahead_test.dart` (Reihenfolge, Speicher, Abbruch, 3.1.0) und
`integration_test/native_backup_test.dart` (echter Fotospeicher und
Download-Ordner auf dem Gerät).


### Bis zu drei Fotos je Vorratsartikel, jedes an seinem Platz

Seit #211 hat ein Artikel bis zu drei Fotos (`maxItemPhotos`). Das erste
steht weiter in `photo_path` und ist das Bild, das die Liste zeigt. Das
zweite und dritte stehen in `second_photo_path` und `third_photo_path`
(Schema 27). Hausrat behält sein eines Foto.

- **Zwei Spalten, keine Liste in einer Spalte.** Die Übergabe bringt Fotos
  einzeln und nicht immer alle: Das Budget kann das zweite zurücklassen,
  während das dritte mitkommt. Mit einer Spalte je Platz bleibt das dritte
  an Platz 2 und das zweite findet beim nächsten Mal seine Lücke. Gelesen
  wird über `InventoryItem.photoPaths`, das die Lücken auslässt. Erst das
  Formular schließt sie, wenn es speichert.
- **Gilt nur auf dem Gerät**, wie `photo_path`: nicht im Snapshot, nicht in
  der kanonischen JSON des Abgleichs. Bei gleichem Zeitstempel entscheidet
  ein Foto also nicht, welche Zeile gewinnt.
- **Übergabe und Sicherung tragen den Platz** (`HandoverPhoto.slot`, 0 bis
  2). Platz 0 wird nicht geschrieben. Eine Fassung vor #211 liest deshalb
  jedes Foto als erstes und nimmt es nur dort, wo sie keins hat. Gesendet
  werden alle ersten Fotos vor jedem zweiten oder dritten. Reicht das
  Budget nicht, kommen die Bilder an, die die Liste zeigt. Ein Platz, der
  hier schon ein lesbares Foto hat, behält es. Ein Foto, das die Zeile hier
  an einem anderen Platz zeigt, wird nicht ein zweites Mal genommen: Jemand
  hat es hier nach vorn geholt, und eine Sicherung fragt nicht wie die
  Übergabe vorher, was schon da ist.
- **Ältere Umbauten der Tabelle müssen die Spalten kennen.** Die Neubauten
  der Tabelle in den Schritten zu Schema 8 und 15 kopieren jede Spalte, die
  sie *heute* hat. Deshalb stehen die beiden Spalten dort in `newColumns`,
  wie jede spätere Spalte (siehe den Kommentar dort).

Tests: `test/local_db/migration_to_27_test.dart`,
`test/features/transfer/handover_photos_test.dart` (Gruppe #211),
`test/widget/inventory_photos_test.dart`.


### Nach einem Update findet die App ihre Dateien selbst wieder

Nach Updates fehlten auf iPhone und Mac Offline-Karte und Wissensarchive,
obwohl die Dateien unverändert dalagen (#120). Kaputt ist jeweils nur der
Weg, auf dem die App sie sich gemerkt hat:

- **iOS** legt den App-Ordner unter einem Pfad mit Container-Kennung ab, und
  die kann sich mit einem Update ändern. Ein Download, gemerkt mit vollem
  Pfad, zeigt danach in einen Ordner, den es nicht mehr gibt.
- **macOS** merkt sich gewählte Dateien als Lesezeichen mit Freigabe. Die
  Sandbox bindet sie an die Signatur, und die ändert sich bei einem ad hoc
  signierten Build mit jeder Fassung. Eine Freigabe der Vorgängerversion
  geht dann womöglich nicht mehr auf, mit Sicherheit nicht über einen
  Kennungswechsel hinweg (2.4.1).

`relinkMovedFiles` läuft deshalb beim Start nach dem Schlüssel und vor den
Providern, nach einem Versionswechsel höchstens zehn Sekunden, sonst zwei
(#302). Danach schreibt er nichts mehr (#408): Ab dann gehören Karte und
Bibliothek der App. Es läuft bei jedem Start: Auch eine Wiederherstellung
aus einer Sicherung bringt ein iPhone in einen neuen Container, mit
derselben Version.
Es probiert Karte, Archive und eigene Dokumente. Was nicht aufgeht, sucht es in den Ordnern, die die App ohne
Rückfrage erreicht (Download-Ordner, Datenordner, je zwei Ebenen tief): nach
dem Namen, ein Archiv auch nach seiner genauen Größe, denn ein Archiv mit
Titel als Bezeichnung („Projekt Gutenberg-Bibliothek“) hat keinen
Dateinamen im Eintrag. Zwei Dateien gleicher Größe werden nicht geraten. Das
Archiv behält seine Kennung und damit seinen Suchindex. Was nicht gefunden
wird, bleibt unverändert: Eine nicht angesteckte Platte ist kein Grund,
etwas zu vergessen.

Ein eigenes Dokument außerhalb dieser Ordner findet der Start nie wieder,
etwa ein gescanntes Buch in iCloud Drive (#66). Dessen Lesezeichen löst sich
nicht mehr auf, und `reachableDocumentLocation` meldet das als
`PersonalDocumentUnreachable`. Den nativen Leser versucht es dann gar nicht
erst: Der löst dasselbe Lesezeichen auf, scheitert genauso und sagte dabei
nur „cannot open the archive“. Texterkennung und Leser fragen stattdessen,
ob die Datei neu ausgewählt werden soll. `relocate` richtet das Dokument auf
die neue Auswahl. Kennung, Suchindex, Lesestelle und der Vermerk
„per Texterkennung“ bleiben dabei erhalten.


### Lebenszeichen per SMS, ohne Server

Nach einem Ereignis ist das mobile Internet zuerst überlastet. Eine SMS
kommt oft noch durch: Sie ist klein und wird gespeichert und weitergereicht.
`CheckInScreen` (#116) baut deshalb die Nachricht (Zustand, Uhrzeit, auf
Wunsch Koordinaten mit Genauigkeit, bei einer alten Messung „Position von
hh:mm“ (#390), und ein OpenStreetMap-Link, ein Zusatz)
und übergibt sie über einen `sms:`-Link der SMS-App des Telefons, je Empfänger
einzeln. Gesendet wird erst, wenn die Person dort auf Senden drückt.

- iOS liest den Text hinter `&body=`, alle anderen hinter `?body=`.
  Leerzeichen gehen als `%20`, ein `+` käme als Pluszeichen an
  (`smsUri`).
- Mehrere Empfänger in einem Link sind nicht verlässlich (Trennzeichen je
  Hersteller verschieden), deshalb ein Knopf je Kontakt. Familiengruppen in
  Messengern erreicht „Mit anderer App senden“.
- Unter Windows und Linux gibt es keinen Standard-Handler für `sms:`. Dort
  bleiben Teilen und Kopieren.
- Die Empfänger liegen verschlüsselt (`checkInContacts.v1`) und reisen als
  mitgeführte Einstellung. Vorgeschlagen werden der Kontakt außerhalb der
  Region aus dem Notfallplan und Nummern aus dem Notfallkontakt der
  Notfallkarten.
- Eine Nummer mit Ländervorwahl verliert das „(0)“ dahinter
  (`withoutTrunkPrefix`, auch für die Anrufknöpfe): „+49 (0)171 …“ ist die
  übliche Schreibweise, und „+490171…“ erreicht niemanden (#251).


### Ein unlesbarer Schlüsselspeicher heißt nicht „nichts eingerichtet"

Als der macOS-Start daran scheiterte, dass die App keinen Schlüsselbund
bekommt, wurde in drei Speicherklassen jeder Lesefehler verschluckt. Für
die App-Sperre war das eine Umgehung: `isEnabled()` ist
`read(...) == 'true'`, und aus „nicht lesbar" wurde damit „keine Sperre" —
also eine App, die sich öffnet. Am selben Tag war die Weiche davor
ausdrücklich auf Fail-Closed gestellt worden; der Fehler erreichte sie nur
nicht mehr.

Unterschieden wird jetzt mit einer Markierung in den gewöhnlichen
Einstellungen: `appLockConfigured.v1` sagt **dass** eine Sperre besteht,
nie etwas über sie. Sie gehört genau deshalb nicht in den Schlüsselspeicher
— ihre Aufgabe ist, lesbar zu sein, wenn der es nicht ist. Daraus folgen
drei Regeln:

- Ohne Markierung und ohne lesbaren Speicher startet die App. Wo nie
  etwas geschützt wurde, ist ein fehlender Schlüsselbund kein Grund,
  jemanden auszusperren.
- Mit Markierung wirft `isEnabled()` `AppLockStatusUnavailable`, und die
  Weiche bleibt zu. Das gilt auch für fehlende oder ungültige sichere Werte,
  nicht nur für Ausnahmen. Die Markierung entfernen nur bewusstes Abschalten
  und „Neu einrichten“ in der Datenweiche (#222): Dort liegt der Prüfwert im
  selben Schlüsselspeicher, der die Datenbanken nicht mehr öffnet, und die
  leere Installation muss zur Einrichtung durchkommen, wo „Aus einer
  Sicherung wiederherstellen“ steht. Nach einer Android-Geräteübertragung
  ist das der Normalfall: `flutter_secure_storage` löscht, was es ohne den
  Keystore-Schlüssel nicht mehr entschlüsseln kann, und liefert `null`.
  `startOverLocalData` vergisst die Sperre erst, wenn die Dateien wirklich
  beiseitegelegt sind, und die Markierung auch dann, wenn der
  Schlüsselspeicher das Löschen verweigert.
- Ein unverschlüsselter Haushalt kommt nie in die Datenweiche: Nach der
  Übertragung öffnet sich seine Datenbank, und nur der Prüfwert fehlt.
  Bis 2.7.6 stand dann „Sperrstatus nicht verfügbar“ für immer davor,
  und keine Passphrase konnte es je öffnen (#223). Seit 2.7.7 bietet der
  Bildschirm „Sperre zurücksetzen“: Die Bildschirmsperre des Geräts
  bestätigt (PIN, Muster, Passwort, Gesicht oder Finger;
  `DeviceOwnerCheck`), danach vergisst `forgetUnreadable` die Sperre wie
  „Neu einrichten“, und die Daten bleiben. Hat das Gerät keine
  Bildschirmsperre oder kann die Plattform nicht fragen (Linux), genügt
  eine Bestätigung im Bildschirm: Wer ein solches Gerät hält, kann ohnehin
  alles andere darauf. Nur „nichts eingerichtet“ führt dorthin; eine
  Sperre nach zu vielen Fehlversuchen zählt als Ablehnung, sonst wären
  fünf falsche PINs der Weg um die PIN herum.
- Die Markierung wird beim Einrichten **zuletzt** gesetzt und beim
  Abschalten **zuletzt** entfernt. Andersherum sperrt ein fehlgeschlagener
  Schreibvorgang jemanden aus seinem eigenen Haushalt aus, für den es
  keine Passphrase gibt.

Für einen mitgeführten Ordner gilt nichts davon: Er hat keine App-Sperre
(`AppLockStore.available`), und die Sperre im Schlüsselspeicher dieses
Rechners ist die der Installation (#392).

Beide Weichen stehen im `MaterialApp.builder` vor dem gesamten Navigator,
zuerst der Datenschlüssel, dann die App-Sperre. `ProtectedNavigation` nimmt
auch geöffnete Seiten, Dialoge und Sheets aus Anzeige, Fokus und Semantik.
Vor dem ersten Öffnen wird der private Navigator nicht aufgebaut; nach einer
erneuten Sperre bleibt sein Zustand verborgen erhalten. Öffentliche Notfallhilfe
hat einen getrennten Navigator und eine eigene Textauswahl. System-Zurück
erreicht ausschließlich diesen Navigator, solange eine Weiche geschlossen ist.
Auf der Seite der Weiche selbst gibt es nichts zurückzunehmen, und
Zurück schickt die App wie auf jeder ersten Seite in den Hintergrund
(`SystemNavigator.pop`). Weitergereicht würde es `WidgetsApp` erreichen
und den verborgenen Navigator zurücknehmen. Von 2.7.3 bis 2.7.6 hielt ein
`PopScope(canPop: false)` die Seite fest; eine Weigerung gilt als
„erledigt“, und Zurück tat auf dem Sperrbildschirm gar nichts (#224).
Ein verspätetes biometrisches Ergebnis aus der vorigen Öffnung kann die neue
Sperre nicht aufheben; im Hintergrund wird kein neuer Dialog angefordert.

Beim **Datenschlüssel** darf derselbe Fehler verschluckt werden, und das ist
kein Widerspruch: „kein Schlüssel" wird dort von den Dateien auf der Platte
beantwortet — verschlüsselte ohne Schlüssel führen in die Wiederherstellung,
unverschlüsselte bleiben schlicht unverschlüsselt. Es öffnet sich nichts,
was zu bleiben hatte.

Was macOS ohne Signaturzertifikat angeht: dort nimmt der Schlüsselspeicher
gar nichts an. `keyStoreAccepts()` probiert das mit einem Wegwerfwert aus,
statt es zu behaupten, und die Einstellungskarte sagt es — vorher bot sie
eine Umstellung an, die beim Erzeugen des Schlüssels gescheitert wäre und
mit einer Aufforderung zum Neustart für nichts geendet hätte.


### Eine Warnung, die nirgendwohin führte

`hazard_response_lists.dart` ordnet einer Warnung die Schritte zu, die die
App dafür hat (`WarningSteps`): eine eingebaute Liste oder den Bildschirm
„Gefahrstoff in der Luft“. Einiges daran ist Absicht.

**Zuerst der amtliche Ereigniscode** (#526, Schema 34). Das BBK schickt mit
MoWaS-Meldungen einen Code wie `BBK-EVC-010` (Brandgase), der Titel gehört
dem Absender: „Feuerwehreinsatz“ sagt nichts von Rauch, und ein
„Sonnensturm“ ist kein Sturm. Jeder Code der amtlichen Liste steht deshalb
genau einmal in der Datei, auch die ohne Schritte;
`hazard_response_lists_test` vergleicht sie mit `bbk_event_codes.json`. Ein
Code, der nichts benennt („Ohne Benennung“), und einer, den diese Fassung
noch nicht kennt, überlassen es den Wörtern.

**Feuer in der Nachbarschaft ist nicht „Es brennt“.** Die Liste „Es brennt“
gilt dem eigenen Haus und sagt: raus. Vor Rauch und Großbrand warnen die
Behörden mit: drinbleiben, Fenster zu. Keine Warnung führt deshalb zu ihr,
und ein Waldbrand (077) führt nirgendwohin, weil er auch „weg hier“ heißen
kann. Ebenso ein Bombenfund: Der ist eine Räumung, kein Grund für den
innersten Raum.

**Für den Rest Schlüsselwörter statt einer Tabelle.** DWD, Hochwasser und
MeteoAlarm schicken keinen Code. Der Wortlaut gehört dem Dienst: der DWD
allein sagt „Sturmböen", „Schwere Sturmböen", „Orkanartige Böen" und
„Orkanböen" für dasselbe Wetter. Eine Tabelle wäre am Tag nach der nächsten
Textänderung still falsch.

**Eine Entwarnung bekommt keinen Knopf**, weder nach Code noch nach Wort.
Erkannt wird sie an der Art der Meldung (`Cancel`) oder am Wort im Titel;
für MeteoAlarm speichert die App die Art nicht.

**Die Wörter stehen gefaltet da.** `foldForSearch` macht aus `ö` ein `o`,
nicht `oe`. Ein Schlüsselwort in deutscher Schreibung träfe nie — und ein
nicht getroffenes Schlüsselwort sieht genauso aus wie eine Warnung, zu der
es keine Liste gibt.

**Kein Treffer ist eine Antwort.** Glatteis, Nebel, ein Erdrutsch: die
Karte bietet nichts an, statt das Nächstbeste vorzuschlagen. Ein Angebot,
das nicht passt, ist auf diesem Bildschirm schlechter als keines.
„Sturmflut" steht deshalb bei Hochwasser und nicht bei Sturm, obwohl das
Wort mit „Sturm" anfängt: was hereinkommt, ist Wasser.

**Zum Abkochgebot führt nur ein Satz, der das Abkochen verlangt** (#485,
#516). Die Liste sagt, wofür abgekochtes Wasser gut ist, und wäre unter
einer Warnung vor Chemie, Blei oder Nitrat gefährlich. `isBoilWaterNotice`
liest deshalb Titel, Beschreibung und Anweisung und irrt zum Nein. Es zählt
nur eine Aufforderung aus der Liste `_orders` („Abkochgebot“, „ist
abzukochen“, „nur abgekocht“, „kochen Sie … ab“ und die englischen); ein
Satz, der das Abkochen bloß nennt, zählt nicht, auch ohne „nicht“: „Abkochen
ist wirkungslos“ hat in 3.2.0 die Liste geöffnet. Und ein einziger Satz
dagegen genügt, auch unter dem Titel „Abkochgebot“: nicht trinken oder nicht
verwenden, ein Stoff, der beim Kochen im Wasser bleibt, ein aufgehobenes
Gebot, oder ein „nicht“ beim Abkochen, das keins der wenigen bekannten
harmlosen ist („zum Duschen nicht nötig“). Andere Sprachen als Deutsch und
Englisch ergeben Nein. Wer die Muster erweitert, ergänzt zuerst einen Satz
in `drinking_water_warning_test`. Eine Kochzeit nennt die App in der Liste
nicht, die steht in der Warnung.


### Ein Treffpunkt auf der Karte bleibt auf dem Gerät

Die Treffpunkte des Notfallplans haben seit #204 einen Ort, und der liegt
nicht im Plan. Der Plan geht über den gemeinsamen Ordner an jedes Gerät
des Haushalts; die eigenen Orte der Karte (`PersonalPlace`) tun das
bewusst nicht, weil die Lage eines Treffpunkts zu dem gehört, was auf dem
Gerät bleibt, auf dem man sie gesetzt hat. Also sind die beiden Punkte
zwei dieser Orte, mit festen Kennungen (`MeetingPoint.placeId`), über
`MeetingPointPlaces`: auf der Karte zu sehen wie die anderen, per GPX zu
exportieren wie sie, beim Speichern des Plans nach dessen Text benannt.
Der Notfall-Tab rechnet daraus Entfernung und Richtung (`way_dialog.dart`,
dieselbe Rechnung wie bei den Schutzräumen) aus dem GPS-Fix, ohne Netz; der
gedruckte Plan nimmt die Koordinaten dieses Geräts mit. Wer die Punkte
doch abgleichen will, braucht eine Schemaänderung samt der Regel für
Snapshot-Schlüssel neuer Schemata, und vorher die Entscheidung, dass die
Lage geteilt werden darf.

Bis 2.7.5 stimmte das nicht (#231). Die Orte standen in
`carried_settings.dart` als `CarriedWhen.always`, schon seit dem 22.09.,
und gingen so mit jedem Abgleich, jeder Übergabe und der QR-Kette an alle
Geräte des Haushalts, die Treffpunkte eingeschlossen -- während die Karte
sagte, sie blieben auf diesem Gerät, und dieser Abschnitt dasselbe
behauptete. Ein Test hielt das Mitreisen sogar fest. Seit 2.7.6 sind sie
`deviceOnly`. Was schon auf anderen Geräten angekommen ist, bleibt dort;
es zu löschen hieße, dort Daten zu verlieren, die jemand vielleicht schon
weiterbearbeitet hat.

### Nur ein Release-Build zeigt, was R8 zerbricht

2.6.0 und 2.6.1 öffneten unter Android auf „Der Haushalt lässt sich gerade
nicht laden“ (#206). `shared_preferences_android` 2.5 ruft seinen
Kotlin-Code über JNI (`package:jni`) und sucht Klassen und Methoden beim
Namen, `kotlin.coroutines.Continuation` und die Coroutine- und
Result-Klassen; R8 hatte sie im Release-Build umbenannt oder entfernt, und
jedes Lesen der Einstellungen schlug fehl. Kein Test und kein Debug-Build
sieht das, denn nur der Release-Build wird geschrumpft, und die App fängt
den Fehler ab, sodass auch das Log sauber bleibt. Seitdem:

- `android/app/proguard-rules.pro` behält diese Klassen, wie die
  JNI-Klassen von Tesseract.
- `tool/android_release.sh` prüfte in jedem Paket, dass `getAll` seine
  Signatur mit `Continuation` behalten hat. Seit 2.6.5 prüft es
  stattdessen, dass gar kein JNI-Registrar mehr im Paket ist, siehe den
  nächsten Absatz.
- `tool/android_start_check.sh` startet das fertige arm64-Paket einmal auf
  dem eigenen Emulator (`preppsuite_test`, nie ein Telefon) und liest den
  Bildschirm über den Bedienungshilfen-Baum: die Einrichtung muss kommen,
  die Fehlermeldung darf nicht kommen. `release.sh` ruft es nach dem
  Android-Build auf.

Wer eine Bibliothek aktualisiert, die über JNI oder Reflection arbeitet,
schaut zuerst in ihre eigenen R8-Regeln und lässt danach diesen Start
laufen.

**Zwei Engines, ein Eintrag (#210).** Auch nach der Korrektur öffnete
2.6.3 auf einem Telefon mit Haushalt manchmal auf dieselbe Meldung, jetzt
mit „ein unerwarteter Fehler“. `shared_preferences_android` 2.5 meldet
seine native Seite in einer prozessweiten Tabelle an, unter einem einzigen
Namen. Jede Engine trägt sich dort ein und überschreibt die vorige, und
jede, die endet, löscht den Eintrag, egal wer ihn zuletzt gesetzt hat. Der
Hintergrundabruf der Warnungen (WorkManager) ist eine zweite Engine im
selben Prozess. Endete er, während die App gerade startete, fand die
Oberfläche danach keine native Seite mehr: `ArgumentError: No instance
with no name has been registered.` Weder „Erneut versuchen“ noch erneutes
Öffnen half, nur ein neuer Prozess. Der Emulator zeigte das nicht, weil
dort kein Hintergrundabruf in den Start fiel; ein frischer Start auf dem
Emulator und das Update von 2.5.8 liefen sauber. Gefunden hat es erst das
Lesen des Plugins, nachdem 2.6.4 den Fehler auf dem Bildschirm
protokollierbar gemacht hatte.

Deshalb hält `pubspec.yaml` das Plugin auf 2.4.28, der Fassung bis 2.5.8
mit Kanälen je Engine. 2.5.3, die neueste beim Festlegen, hat denselben
Fehler. `test/core/dependency_pins_test.dart` schlägt an, wenn die
Lock-Datei wieder 2.5 auflöst, und `tool/android_release.sh` sucht im Paket
nach `SharedPreferencesApiRegistrar`. Die R8-Regeln für die
Coroutine-Klassen bleiben stehen, sie schaden nicht. Wer das Plugin wieder
anhebt, prüft zuerst `onDetachedFromEngine`: Es darf nur den eigenen
Eintrag entfernen.

**Store-Fassungen** baut man mit `--dart-define=PREPPSUITE_STORE=true`
(`core/store_build.dart`). Sie lassen den Ko-fi-Link weg (#197), weil
Apple und Google Trinkgeld nur über ihre eigene Bezahlung erlauben. Die
Pakete aus `release.sh` sind keine Store-Fassungen. Jedes Archiv aus
`tool/ios_testflight.sh` ist eine, auch das für interne Tester (#426).

### Extreme Warnungen haben unter Android einen eigenen Kanal

Ob eine Mitteilung durch „Bitte nicht stören“ kommt, entscheidet Android je
Kanal, und erlauben kann es nur, wer das Telefon hält. Eine App, die es
selbst setzt (`setBypassDnd`), braucht Zugriff auf die ganze
Nicht-stören-Richtlinie, und um den bittet eine Warn-App nicht. Solange alle
Warnungen im Kanal `warnings` liefen, hieß die Wahl alles oder nichts, und
niemand lässt sich von einer mäßigen Frostwarnung um drei wecken. Extreme
Warnungen laufen deshalb im Kanal `warnings_extreme` („Extreme Warnungen“,
höchste Wichtigkeit, auf dem Sperrbildschirm vollständig), der beim
Start der Benachrichtigungen angelegt wird, nicht erst mit der ersten
extremen Warnung (#264). Die Einstellungen öffnen ihn über
`preppsuite/notifications` → `openChannelSettings`
(`ACTION_CHANNEL_NOTIFICATION_SETTINGS`). **Die Kanalnamen folgen der
Sprache der App** (#344). Android behält den Namen, mit dem ein Kanal
angelegt wurde, und eine Mitteilung legt ihren Kanal nur an, wenn er
fehlt. Die Namen an den Mitteilungen bleiben deshalb deutsch (der
Hintergrundlauf kennt die Sprache nicht immer); `AndroidChannelNames` im
Shell gibt bei eingeschalteten Mitteilungen beim Start und bei jedem
Sprachwechsel `androidNotificationChannels(l10n)` an Android, das
vorhandene Kanäle umbenennt und Wichtigkeit und die Wahl der Person
lässt. `warnings_extreme` wird beim Initialisieren nur angelegt, wenn er
fehlt, sonst hieße er nach jedem Hintergrundlauf wieder deutsch. Ein neuer
Kanal gehört in die Liste; `notification_channels_test` vergleicht sie mit
den Kanälen in `notification_service.dart`. Unter iOS ist das Gegenstück die zeitkritische Mitteilung (#101):
schwere und extreme Warnungen tragen `InterruptionLevel.timeSensitive`
(`warningInterruptionLevel`) und kommen damit durch einen Fokus. Das wirkt
nur mit der Berechtigung `com.apple.developer.usernotifications.time-sensitive`
in `ios/Runner/Runner.entitlements`, und die bekommt nur ein bezahltes
Team: Mit dem persönlichen erzeugte Xcode kein Profil, und kein Gerätebau
ließ sich mehr signieren. Seit dem 12.11.2026 ist sie drin; das Profil
enthält sie. Unter macOS nicht: Die Mac-Pakete sind ad hoc signiert, und
eine Berechtigung, die ein Profil verlangt, ließe die App ohne eins nicht
starten. `test/ios_entitlements_test.dart` hält beides fest. Die Person
kann zeitkritische Mitteilungen in den iOS-Einstellungen der App
abschalten; ohne Fokus verhalten sie sich wie gewöhnliche.

**Eine angetippte Mitteilung öffnet ihre Seite** (#382). Jede Mitteilung
trug schon eine Payload, aber nur, damit die App ihre eigenen geplanten
Erinnerungen wiederfindet und abbestellt. Ein Antippen öffnete die App und
sonst nichts, auf jeder Plattform; unter iOS kam es vor #345 nicht einmal
bei der App an, weil der Mitteilungs-Delegate fehlte. Jetzt hört
`NotificationService` beim Initialisieren auf das Antippen (`taps`) und
reicht einmal die Payload weiter, mit der die App gestartet wurde
(`takeLaunchPayload`). `notificationTargetFor` bildet sie ab: die
Datensicherung auf „Daten und Sicherheit“, Ablauf, Rezept und Akku eines
Geräts auf den Vorratsartikel (gelöscht: der Vorrat), die
Akku-Prüfung des Haushalts auf die Übersicht, Dokumentfristen auf die
eigenen Dokumente, Warnungen und den Warntag auf die Liste der Warnungen.
Warnungen tragen jetzt `warning:<id>`; die Kennung öffnet noch nicht die
einzelne Warnung, steht dafür aber bereit. `NotificationTaps` sitzt neben
`AppShortcuts` im Shell und öffnet das Ziel. Ist eine Seite über dem Shell
offen, kommt ein Reiter als eigene Seite darüber, statt darunter zu
wechseln: Schließen könnte eine angefangene Eingabe verwerfen. Eine so
geöffnete Übersicht öffnet auch ihre Verweise auf andere Reiter als
Seiten, sonst wechselte der Reiter unsichtbar darunter. Die Payload, mit
der die App gestartet wurde, kommt nach dem nächsten Frame, um den die
App dafür bittet. Eine Payload, die diese Fassung nicht kennt, öffnet nur
die App.

### Radio ohne Internet: Programme ja, Frequenzen nein

Fallen Internet und Mobilfunk aus, informiert das Radio; amtliche Warnungen
gehen über MoWaS auch an die Rundfunksender. `broadcast_radio.dart` nennt je
Land das Programm der Landesrundfunkanstalt und ihr Nachrichtenprogramm,
dazu überall Deutschlandfunk (#267). Die Namen und ob ein Programm über UKW
und DAB+ läuft, stammen aus der amtlichen Veröffentlichung der
Hörfunkprogramme nach § 29 Abs. 4 MStV (Stand 1. Februar 2022, Amtsblatt
Bremen 2022 Nr. 35); SWR Aktuell läuft danach über UKW nur in Stuttgart.

**Frequenzen trägt der Haushalt ein, nicht die App.** Jedes Programm hat
Dutzende Sender, jede Anstalt veröffentlicht ihre eigene Liste, und keine
davon ließ sich automatisch lesen und prüfen (ihre Seiten sperren
automatische Abrufe). Eine falsche Frequenz wäre ein Radio, das in der
einen Stunde, in der es zählt, ins Leere sucht. Deshalb schreibt der
Haushalt die Frequenz an seinem Ort einmal auf, solange das Netz geht, und
sie reist als `radioFrequencies` mit dem Haushalt (eine Küche, ein Ort).
`parseUkwFrequency` nimmt 87,5 bis 108 MHz im 50-kHz-Raster. Ohne
Frequenz findet ein Suchlauf das Programm über RDS beziehungsweise die
DAB+-Liste.

Die Seite steht auch im Notfallzugang, und der zeigt nichts Privates.
Dort öffnet sie als `BroadcastRadioScreen.withoutHousehold()` (#269):
ohne das Land des Haushalts, ohne seine Frequenzen und ohne Eintragen.
Beides verrät grob, wo der Haushalt wohnt, und eingetragen hätte sie
jeder, der das gesperrte Telefon hält. Sie fragt dann nach dem Land wie
ohne Haushalt.

Kein Nachrichtenstrom und keine eigene Lageeinschätzung (#62): Offline
veraltet er und täuscht Aktualität vor, die Auswahl der Quellen wäre eine
redaktionelle Entscheidung, und die Tagesschau-Schnittstelle erlaubt nach
ihrer Dokumentation nur private, nicht-kommerzielle Nutzung.

### Sprechen kann nicht jede Plattform

`core/speech_capabilities.dart` hat dieselbe Form wie
`notification_capabilities.dart`, aus demselben Grund: `flutter_tts`
liefert keine Linux-Umsetzung, und es gibt nichts, worauf es dort
ausweichen könnte. Eine Schaltfläche, die nichts tut, ist schlechter als
keine.

Dass das Plugin für eine Plattform existiert, heißt aber noch nicht, dass
auf dem Gerät eine Stimme liegt. Deshalb zwei Tore: die Plattform wird
statisch beantwortet, das Gerät wird gefragt (`StepSpeech.isAvailable`).
Die Schaltfläche erscheint einen Frame später als der Rest des
Bildschirms — besser als eine, die sich als wirkungslos herausstellt.

Auf Android braucht es dafür seit Version 11 einen `<queries>`-Eintrag für
`android.intent.action.TTS_SERVICE`. Ohne ihn ist die Sprachausgabe für
die App unsichtbar, und jedes Gerät meldet, es könne nicht sprechen.

**`isLanguageAvailable` muss mit einem `bool` antworten** (#519), alles
andere heißt für die App „kann nicht sprechen“. Unter Windows fehlte die
Methode im Plugin, und der Knopf erschien dort nie. Unsere Kopie
beantwortet sie seitdem (`third_party/LIESMICH.md`). Wer `StepSpeech` eine
weitere Frage an die Sprachausgabe stellen lässt, sieht nach, ob Windows
sie kennt; `windows_speech_plugin_test.dart` schlägt sonst an.

**Ungeprüft:** ob auf Android, iOS, macOS und Windows tatsächlich eine
deutsche Stimme vorliegt, ist hier nicht festzustellen. Der Code ist so
gebaut, dass die Antwort „nein" nichts kostet.


### Ein Medikament ist Vorrat oder in Gebrauch, und das ändert die Rechnung

Die Reichweite eines Medikaments war immer „Bestand durch Tagesdosis, ab
heute“. Für einen Notvorrat stimmt das: Aus ihm wird nichts genommen, er
reicht so viele Tage, wie Tabletten da sind, ab dem Tag, an dem er
gebraucht wird. Für eine Packung in täglichem Gebrauch stimmt es nicht.
Sie wird jeden Tag leerer, ob jemand abbucht oder nicht. Wer nicht
abbucht, sah jeden Tag dieselbe Reichweite, und eine Erinnerung an ein
neues Rezept, die von heute aus rechnet, rutschte bei jedem Öffnen der App
einen Tag weiter nach hinten und kam nie (#150).

Deshalb unterscheidet `medication_range.dart` die beiden, und der Haushalt
sagt, welcher Fall vorliegt, indem er die Rezept-Erinnerung einschaltet
(`refillLeadDays`). Nur dann zählt die Rechnung ab `stockCountedAt`, also
ab dem Tag, an dem die Menge zuletzt eingetragen, auf eine neue Zahl
geändert oder abgebucht wurde. Das ist bewusst nicht `updatedAt`: Ein
umbenanntes Medikament ist nicht neu gezählt, und von der Umbenennung aus
gerechnet sähe eine angebrochene Packung wieder voll aus. Zeilen von vor
Schema 23 haben keine Zählung und rechnen ab `updatedAt`.

Die Erinnerungen plant `refill_reminder_planner.dart`, rein und ohne Uhr
wie die Ablauf-Erinnerungen, und sie gehen vom selben Kontingent ab: iOS
hält höchstens 64 ausstehende Benachrichtigungen, und ein Rezept zählt mehr
als das letzte Glas Marmelade. Die Vorlaufzeiten 7, 14, 21 und 28 Tage
sind die Wahl des Haushalts, wie lange ein neues Rezept bei ihm dauert,
keine Aussage über das Medikament.

Dieselbe Falle hatte die Akku-Prüfung des Haushalts (#244). Ohne
bestätigte Prüfung rechnete sie ab „heute“, und jeder Start der App schob
sie um das ganze Intervall hinaus: Wer die App alle paar Wochen öffnete
und nie „Erledigt“ tippte, wurde nie erinnert. Eine Erinnerung muss von
einem gespeicherten Datum aus rechnen. Ohne Prüfung ist das jetzt der
erste Tag, an dem sie auf diesem Gerät geplant wurde
(`ChargeCountingStart`); wer sie ausschaltet, beginnt beim Einschalten
neu.

`memberId` ordnet ein Medikament einer Notfallkarte zu, ohne Fremdschlüssel
– seit Schema 24 auch einem Tier, und ebenso Tierfutter, dessen
Tagesbedarf in `dailyDose` steht und ab heute zählt wie ein Vorrat (#151).
Eine Karte kann auf einem Gerät gelöscht werden, während die Zeile auf
einem anderen bearbeitet wird; eine verwaiste Kennung liest sich als „für
den ganzen Haushalt“. Die Karte zeigt den Vorrat neben der getippten
„Dauermedikation“, nicht an ihrer Stelle.

### „Stimmt das noch?“: eine Bestätigung ist keine Änderung

Lebensmittel haben ein Datum, eine Telefonnummer nicht. Die Durchsicht
(#486, `review_items.dart`) fragt deshalb Karte für Karte, ob die eigenen
Angaben noch stimmen, und merkt sich den Tag. Wer etwas ändert, hat es
dabei angesehen: Auch das Änderungsdatum zählt.

**Die Bestätigung steht in einer eigenen Zeile** (`review_confirmations`,
Schema 33), nie im `updatedAt` der Karte. Das ist eine Versionsnummer für
den Abgleich: Eine mittags bestätigte alte Karte hätte sonst die neue
Nummer verdrängt, die ein anderes Gerät um elf eingetragen hat. Eine Zeile
je Karte und nicht eine Einstellung für alle, weil eine Einstellung als
Ganzes gewinnt oder verliert und dann von zwei Geräten eines seine
Bestätigungen verlöre. `state` nennt, was bestätigt wurde: bei einer Karte
ihre Version, bei einem Teil des Plans eine Prüfsumme seiner Felder, denn
der Plan ist eine Zeile und trägt nur ein Datum. Passt `state` nicht mehr
zum heutigen Stand, gilt die Bestätigung nicht, wie spät sie auch kam.

Welche Karten es gibt und wann jemand sie durchgesehen hat, stand nie in
einem offenen Ordner. Die Tabelle bleibt deshalb ganz draußen, wie die
Notfallkarten (`withoutHealthData`, #428). Personenzahl und Warnregion
gehören zum Profil, das jedes Gerät für sich hat; ihre Bestätigung bleibt
auf dem Gerät (`reviewHere.v1`, nur Sicherung). Auch eine Prüfsumme davon
verriete den anderen Geräten die Region: Kreisschlüssel lassen sich
durchprobieren.

**Es gibt eine Erinnerung, nicht eine je Karte.** Ist ein Punkt fällig,
sind alle gemeinsamen offen, und was in den letzten 30 Tagen bestätigt
wurde, gehört schon zu dieser Runde. Dadurch braucht Abbrechen keinen
gespeicherten Zustand. Einen eigenen Tag bringen nur Punkte mit eigenem
Rhythmus mit: die Prüfungen der Krisenorganisation (`everyDays`) und, was
an einem festen Datum endet (`dueOn`, gedacht für #469 und #364). Das
Notgepäck ist hier und dort derselbe Punkt. Gezählt wird ab
`ReviewHere.since`, und in den ersten 30 Tagen ist nichts fällig: Ein
Haushalt mit einem drei Jahre alten Plan hat mit dem Update nichts
versäumt. Linux kann keine Mitteilung vorausplanen; dort ist die Zeile auf
der Übersicht die Erinnerung.

Wer den Plan oder die Karten druckt, ruft danach
`ReviewController.recordPrintout` auf, sonst weiß die Durchsicht nichts
vom Ausdruck.

### Die Stromausfall-Uhr meldet sich, ohne dass die App läuft

Angekündigt wird genau das, was die Uhr zeigt (#444): vier Stunden
Kühlschrank, 24 oder 48 Stunden Gefriergerät und die zwei Stunden danach.
`outageSteps` rechnet die drei Zeitpunkte aus denselben Regeln wie der
Bildschirm, als Zeitpunkte in UTC, damit eine Zeitumstellung nichts
verschiebt. `OutageReminderScheduler` hängt in der Shell und nicht am
Bildschirm der Uhr, weil ein Ausfall auch auf einem anderen Gerät beginnt
und endet; er folgt `OutageClockStore.changes` und
`settingsArrivalProvider`. Ist die App auf einem Gerät geschlossen, erfährt
es davon erst beim nächsten Öffnen.

Die Kennungen sind fest (90420 bis 90431, der Countdown 90440 bis 90442),
damit „Der Strom ist wieder da“ alle findet, auch die schon gezeigten.
Beim Start der App bleibt eine gezeigte stehen, nach einer Korrektur von
Beginn oder Füllung nicht: Dann war sie falsch. Unter Windows zählen die
Kennungen nicht zu den geplanten Erinnerungen (`plannedReminderIds`), sonst
räumte der Vorrat sie bei jeder Buchung ab.

Android stellt ohne die Berechtigung für genaue Wecker verspätet zu.
Deshalb nennt jeder Text die Uhrzeit („Seit 22:30“) und nicht nur, dass
etwas um ist. Die laufende Mitteilung dort ist ein Countdown, den das
System zeichnet; sie nimmt sich mit `timeoutAfter` selbst weg. Die Texte
nennen nie, was im Vorrat steht.

**Eigene Geräte sind ein Zeitgeber, kein Medizinprodukt** (#488). Die Liste
rechnet aus Startzeit und eingetragener Laufzeit ein Ende aus und zeigt,
was vereinbart ist; mehr nicht. Deshalb gibt es keine Vorlage, kein
Beispiel und keinen Vorschlag für eine Zahl, keine Bewertung und kein
Wort, nach dem die App etwas überwacht, und was sie nicht kann, steht über
jeder Liste. `outage_devices_test.dart` sucht in den drei Sprachen nach
Wörtern, die das ändern würden. Eine Mitteilung sagt nie, welches Gerät
gemeint ist.

Gespeichert wird in den privaten Einstellungen (`outageDevices.v1`,
`deviceOnly`) und nicht in einer Tabelle. Worauf jemand angewiesen ist,
sagt mehr als die meiste Notfallkarte, und eine Tabelle stünde in jedem
Snapshot, bis jeder Weg nach draußen sie einzeln auslässt. Folge: Startet
ein anderes Gerät die Uhr, plant dieses seine Mitteilungen erst, wenn die
App hier offen war; das steht auf dem Bildschirm. Ein gewechselter Akku
zählt nur, wenn der Wechsel nach dem Beginn des laufenden Ausfalls liegt,
sonst gälte er noch im nächsten. Geplant werden höchstens neun auf einmal
(`maxOutageDeviceNotices`), die nächsten zuerst, für jeden Ersatzakku auch
dann, wenn niemand den Wechsel antippt.

**Ein Wecker weiß nur, wann er klingelt** (#528). Der Knopf an einem
eigenen Gerät stellt ihn für die Vorwarnung, danach für das Ende des
laufenden Akkus. Der Text ist immer „PreppSuite: Zeit abgelaufen“ und
nennt nie das Gerät: Es bleibt ein Wecker und wird keine Überwachung.
`OutageAlarms` führt keine eigene Liste, sondern fragt das System und
erkennt einen Wecker an seiner Zeit, auf die Minute abgerundet.
`OutageReminderScheduler` nimmt jeden weg, dessen Zeit zu keinem Akku mehr
passt, und alle, wenn der Strom wieder da ist; der Bildschirm sagt, dass
einer entfernt wurde. Neu gestellt wird nie von selbst. Lässt sich die
Geräteliste gerade nicht lesen (`loadReadable` liefert null), bleibt jeder
Wecker stehen.

- iOS und iPadOS ab 26: `AlarmBridge.swift` mit AlarmKit, schwach
  gebunden, weil der Kern ab iOS 15 läuft. Nötig sind die Zustimmung, die
  erst der Knopf erfragt, und `NSAlarmKitUsageDescription`, kein
  Entitlement. Der Wecker hat nur einen Alarm und keinen Countdown: Für
  einen Countdown verlangt Apple eine Darstellung in der
  Widget-Erweiterung, sonst kann das System Wecker verwerfen, ohne zu
  klingeln.
  Ohne Zustimmung klingelt ein gestellter Wecker nicht, steht aber weiter
  in der Liste des Systems (gemessen mit iOS 26.5). `OutageAlarms` fragt
  deshalb nach beidem (`allowed` und `list`), und der Bildschirm nennt
  einen solchen Wecker nicht gestellt.
- Android: `ACTION_SET_ALARM` an die Wecker-App, mit `SET_ALARM` und einem
  Eintrag unter `<queries>`. Die App erfährt nicht, was daraus wird, und
  kann ihn nicht löschen; das steht vor dem Knopf. Übergeben werden nur
  Stunde und Minute, deshalb gibt es den Knopf nur, wenn die nächste
  solche Uhrzeit die richtige ist (`nextTimeOfDayIs`).
- Mac, Windows und Linux: kein Knopf, der Rat in der Liste bleibt.

### Texterkennung: die Systeme lesen, die App zeichnet

Ein gescanntes PDF wird seit #66 auf Wunsch Seite für Seite gelesen. Die
Seiten zeichnet PDFium (pdfrx) in Dart, mit 150 dpi und höchstens 4000
Pixeln an der langen Seite, und jede Plattform bekommt dieselben
BGRA-Pixel über den Kanal `de.dasevo.preppsuite/text_recognition`:
`TextRecognitionBridge.swift` (Vision, macOS und iOS, dieselbe Datei),
`windows/runner/text_recognition.cpp` (`Windows.Media.Ocr`, in einem
eigenen Thread, die Antwort über eine Fenster-Nachricht, weil ein Kanal
nur auf dem Fenster-Thread antworten darf), `TextRecognition.kt`
(Tesseract4Android mit `tessdata_fast` für Deutsch und Englisch aus den
Assets, ebenfalls in einem eigenen Thread) und unter Linux die
Kommandozeile von Tesseract, falls installiert. Erkannter Text wird als
solcher markiert (`PersonalDocument.recognized`), weil eine Erkennung
Lücken haben kann, ohne sie zu melden.

Seit #203 liest dieselbe Erkennung auch ein Foto für den Übersetzer
(`translator/application/photo_text.dart`): das Bild wird mit `package:image`
aufrecht gedreht, auf 4000 Pixel verkleinert und als BGRA übergeben, in
einem eigenen Isolate. Dabei bekommt die Erkennung die Sprache des Textes
(`support`/`recognize` mit `languages`). Vision und `Windows.Media.Ocr`
nehmen sie an. Tesseract liest mit den Daten, die da sind; seit #205
bekommt es dafür seine eigenen Namen (`tesseract: rus+eng`), und die
Daten weiterer Sprachen kommen auf Wunsch dazu
(`knowledge/application/tesseract_data.dart`). **Android** lädt sie aus
derselben Quelle und mit demselben Tag wie die mitgelieferten
(`tessdata_fast` 4.1.0) in den Ordner, den die Engine liest, über eine
`.part`-Datei und gegen eine hier festgeschriebene Prüfsumme; welcher
Ordner das ist, sagt die Engine selbst (`tessdataPath`), weil er nach der
Datenversion benannt ist. Die Engine hält ihr Modell für eine Sprachkombination
und baut sich neu, wenn eine andere verlangt wird. **Linux** nimmt die
Pakete der Distribution (`tesseract-ocr-rus`) und nennt das fehlende,
statt eigene Daten neben die des Systems zu legen, die die
Kommandozeile nicht zusammen lesen könnte. Der Übersetzer fragt vorher,
ob die Sprache da ist (`TesseractData.has`): Kyrillisch, Arabisch und
Persisch werden ohne ihre Daten gar nicht gelesen, eine lateinische
Schrift auf Wunsch mit Deutsch und Englisch, wobei ein ł zum l werden
kann. Unter Windows antwortet `support` in diesem Fall
`needsLanguagePack`; auf die Profilsprachen des Kontos fällt die
Erkennung nur für lateinische Schrift zurück (#409). Der Gerätetest liest
unter Android und auf Apple-Systemen ein kyrillisches Schild
(`native_text_recognition_test`).

**Kein Erkenner, der Daten an Dritte schickt.** Android liest deshalb mit
Tesseract und nicht mit ML Kit, obwohl ML Kit in der Messung etwas besser
las: ML Kit sendet nach seinen Bedingungen Nutzungsdaten an Google. Ein
neuer Erkenner muss auf dem Gerät laufen und nichts senden. Dasselbe gilt
seit #158 für Strichcodes und QR-Codes: `mobile_scanner` las unter Android
mit ML Kit, die Kopie in `third_party/mobile_scanner` liest mit zxing-cpp
(Einzelheiten in `third_party/LIESMICH.md`). Wer eine Bibliothek
hinzufügt, prüft mit `./gradlew :app:dependencies --configuration
releaseRuntimeClasspath`, dass weder `com.google.mlkit` noch
`com.google.android.datatransport` im Baum steht. Den Standort fragt die
App unter Android beim Android-eigenen Standortdienst
(`forceLocationManager`), nicht bei Googles Fused Location in den Play
Services. Die
Sprachdaten liegen als Assets im APK (`android/app/src/main/assets/tessdata`,
Herkunft und Prüfsummen in `third_party/tessdata_fast`) und werden beim
ersten Erkennen in `filesDir` kopiert, über eine `.part`-Datei, damit ein
abgebrochenes Kopieren nicht als fertige Datei liegen bleibt. Die
ProGuard-Regeln halten die JNI-Klassen von Tesseract und Leptonica, die
R8 sonst entfernt, weil nur nativer Code sie aufruft.

### Angebote an die Nachbarschaft: ein QR-Code aus Klartext

Seit #152 kann der Haushalt Nachbarn etwas anbieten und deren Angebote
sammeln (`features/neighbourhood`, Tabelle `neighbour_offers`, Schema 25).
Es gibt keinen Server dazwischen: Ein Angebot verlässt das Telefon als
QR-Code auf dem Bildschirm und kommt über eine Kamera oder als
eingefügter Text an.

**Der Code ist das Angebot, lesbar ohne die App.** Die meisten Nachbarn
haben kein PreppSuite, und jede Kamera-App zeigt den Text eines
QR-Codes. Deshalb ist der Inhalt kein Datenpaket, sondern zwei Zeilen in
der Sprache des Anbieters und eine Zeile für die App
(`neighbour_offer_code.dart`):

```text
Wasser: 20 l Trinkwasser, abzugeben
Kontakt: Haus 4, 2. Stock
PreppSuite-Angebot/1 water 2026-10-10
```

Beim Lesen fällt alles bis zum ersten „: “ weg, also die Beschriftung in
einer Sprache, die der Leser vielleicht nicht spricht. Die letzte Zeile
trägt Formatversion, Art als festes Wort und den Tag des Angebots; eine
höhere Version wird abgelehnt und als „neuere PreppSuite“ benannt, eine
unbekannte Art liest sich als „Sonstiges“.

**Nur, was getippt wurde.** Kein Haushaltsname, keine Adresse, kein
Standort, nichts aus dem Vorrat: Das Formular füllt nichts vor und sagt
unter den Feldern, was der Code enthält. Wer den Bildschirm filmt, hat
genau das. Empfangene Angebote werden vor dem Übernehmen gezeigt, das
gleiche Angebot zweimal ist ein Angebot (gleiche Art, gleicher Text,
gleicher Kontakt, gleicher Tag), auch auf zwei Geräten des Haushalts: Ein
empfangenes Angebot trägt eine Kennung, die aus Haushalt und diesen vier
Angaben berechnet ist (#399).

**Beide Richtungen in einer Tabelle**, unterschieden durch `received`,
und wie jede andere Tabelle mit den Geräten des Haushalts abgeglichen:
Das Telefon, das ein Angebot gescannt hat, ist nicht unbedingt das, das
jemand in der Hand hat, wenn es gebraucht wird. Der Tag des Angebots
wird als Mitternacht UTC gespeichert und so gelesen, weil die Datenbank
Zeiten in Ortszeit zurückgibt und westlich von Greenwich Mitternacht UTC
der Vorabend ist.

### Markierbar ist jeder Bildschirm für sich

Ein Flutter-`Text` lässt sich nur markieren und kopieren, wenn eine
`SelectionArea` über ihm liegt. Lange lag die einzige um die Startansicht,
also im Navigator. Jeder weitere Bildschirm und jeder Dialog ist dort aber
eine eigene Route neben ihr, nicht unter ihr. Rechtsklick → Kopieren ging
deshalb auf der ersten Seite und sonst nirgends (#39).

Eine einzige Fläche um den Navigator erreicht alle Routen und wurde
gemessen und verworfen: „Alles auswählen“ nimmt dann auch jeden Bildschirm
mit, den der Navigator unter dem sichtbaren aufbewahrt, und das Kopieren
bringt dessen Text mit. Deshalb gibt es zwei Stellen
(`core/selectable_everywhere.dart`):

- **Jeder Bildschirm** bekommt eine eigene Fläche über den Seitenübergang
  (`SelectablePageTransitions` im `pageTransitionsTheme` von
  `app_theme.dart`). Ein neuer Übergang für eine Plattform muss dort
  hinein, sonst ist der Bildschirm nicht mehr markierbar. Ein Test prüft
  das für jede Plattform.
- **Dialoge und Sheets** sind keine Seiten. Für sie liegt eine Fläche im
  `builder` von `MaterialApp`, um den Navigator, mit einem eigenen
  `Overlay` für Markierungsgriffe und Kopiermenü. Text auf einer Seite
  gehört zur näheren Fläche der Seite und erreicht diese nie.

Karte, Listen und Schieberegler bleiben bedienbar, weil ihre Gesten das
Gestenrennen gewinnen. `test/widget/selection_test.dart` misst beides.

Ein Eintrag „ConcurrentModificationError … handleClearSelection“ im
Fehlerprotokoll ist ein Fehler in Flutter, nicht in der App
(flutter/flutter#192081, #208). Wird eine Markierung aufgehoben, während
eine Zeile in einer Liste sich abmeldet, ändert sich die Liste, über die
Flutter gerade läuft. Es geht nur diese eine Aktualisierung der
Markierung verloren, und die App kann es nicht verhindern, weil die
betroffene Klasse im Inneren von `Scrollable` sitzt. Er bleibt im
Protokoll, bis Flutter ihn behoben hat.

### Was das Fehlerprotokoll nicht aufnimmt

SQLite-Ausnahmen werden auch nach dem Verpacken durch einen Datenbank-Isolate
auf Ergebnis- und erweiterten Fehlercode reduziert. SQL-Anweisungen, gebundene
Werte und der rohe Exception-Text gehören nicht in das unverschlüsselte Log.
Die Stackframes bleiben für die Diagnose erhalten.

Ins Protokoll kommt alles, was bis nach oben durchschlägt, mit genau
einer Ausnahme: Kartenkacheln, die der Renderer verwirft (#207).
`vector_map_tiles` beendet die Arbeit an Kacheln, die niemand mehr
ansieht, mit einer eigenen `CancellationException`. Beim Zusammensetzen
einer Kachel startet er aber einen Auftrag und gibt auf, bevor er auf ihn
wartet. Der verworfene Auftrag hat dann niemanden, der zuhört, und Dart
meldet ihn als unbehandelten Fehler, einen je Kachel. Eine geschlossene
Karte hinterließ so ein Dutzend „CancellationException: Cancelled“ ohne
Stack. `isDroppedTileWork` erkennt genau diese Klasse aus `executor_lib`.
Drifts gleichnamige Klasse ist eine andere und bleibt im Protokoll.

### Der Rundgang zeigt die echten Bildschirme

Der Rundgang (#173, `features/tour/`) hat acht Stationen, und jede ist
ein Ziel der Navigation, kein Bild davon. `HomeShell` hört auf
`appTourProvider` und wechselt den Bereich; am Fuß des Shells steht ein
Band mit Titel, „3/8“, dem Text, Zurück, Weiter und einem Kreuz. Drei
Entscheidungen tragen das:

- **Kein Overlay-Paket, keine Kreise um Knöpfe.** Solche Hervorhebungen
  brechen bei doppelter Schrift, im Querformat, mit der Seitenleiste auf
  dem Desktop und vor einem Screenreader, und sie kosten eine
  Abhängigkeit. Das Band steht *in* der Spalte des Shells, nicht darüber:
  Der Bildschirm wird niedriger, statt dass seine letzte Zeile und sein
  schwebender Knopf verdeckt werden, und er bleibt bedienbar. Wer an
  einer Station etwas einrichten will, tut es dort und tippt danach auf
  „Weiter“. Deshalb hat das Band keine eigenen Einrichtungsknöpfe, die
  neben den echten auseinanderlaufen könnten. Sein Text hat eine
  Obergrenze von einem Sechstel der Höhe und scrollt darunter, mit
  sichtbarer Leiste; die Knöpfe bleiben darunter in Reichweite.
- **Die Texte nennen Knöpfe mit deren eigenem Label.** Jeder Knopf, auf
  den ein Text zeigt, kommt als Platzhalter aus dem Getter, der ihn auf
  dem Bildschirm beschriftet (`app_tour_l10n.dart`). `tourStopAnchors`
  führt dieselben Labels, und `test/widget/app_tour_test.dart` geht den
  Rundgang in allen drei Sprachen durch und sucht jedes auf dem
  Bildschirm seiner Station, notfalls nach unten gescrollt. Ein Knopf,
  der umzieht oder umbenannt wird, lässt den Test scheitern, statt einen
  Text zu hinterlassen, der ins Leere zeigt.
- **Angeboten, nie aufgedrängt.** Die Übersicht zeigt eine Karte, bis das
  Angebot angenommen oder abgelehnt ist (`appTourOfferAnswered`). Das
  gilt für einen neuen Haushalt nach der Einrichtung wie für jeden schon
  vorhandenen nach dem Update. Die Antwort gehört diesem Gerät: Sie reist
  nicht mit den Einstellungen des Haushalts und steht in keiner
  Sicherung, denn vor einem zweiten Telefon sitzt ein zweiter Mensch. Im
  Krisenmodus und bei einer schweren Warnung für den Haushalt bleibt die
  Karte weg und kommt danach wieder. Später führen das Fragezeichen in
  der Übersicht und ein Eintrag in den Einstellungen hinein.

Die Reihenfolge ist zum Lernen sortiert, nicht wie die Leiste zum
Benutzen: Warnungen kommen gleich nach dem Notfall, weil wer nur zwei
Stationen sieht, diese zwei sehen soll. Wo der Rundgang gerade steht,
liegt nur im Speicher; ein Neustart beginnt ohne ihn.

## Conventions

### Jede Änderung kommt sofort in CHANGELOG.md

Wer eine Änderung auf `main` bringt, die man in der App bemerkt, schreibt
sie im selben Zug unter „Unveröffentlicht“ in `CHANGELOG.md`: ein Satz, was
sich für die Nutzer ändert, mit Issue-Nummer, nach Bereich gruppiert. Reine
Werkzeug-, Test- und Doku-Arbeit kommt nicht hinein. Bei der Veröffentlichung
wird der Abschnitt zu „<Fassung> – <Datum>“ (im selben Commit wie die
Versionsnummer), darüber beginnt ein neuer, leerer „Unveröffentlicht“, und
aus dem Abschnitt der Fassung entstehen der Release-Text und die Neuigkeiten
für den App Store. `test/changelog_test.dart` verlangt, dass
„Unveröffentlicht“ oben steht und die Fassung aus `pubspec.yaml` einen
Abschnitt mit Datum hat.

### Document deadlines and offline checks

Personal documents can carry an expiry date, a reminder date, the date of
the last review and a note about the original's location. These stay in the
device's existing private document preferences, alongside its local file
handles; they are not household sync data. Dates are stored as calendar dates
(`YYYY-MM-DD`), so a restore in another time zone does not change them. Old
documents and backups need no migration. File backups carry these fields in
the encrypted document manifest and restore only the four allowed fields.

`PersonalDocumentStore` serializes read/modify/write operations. Indexing,
reading position, relinking and deadline edits must preserve one another's
fields, and must not resurrect a removed document. Its change stream refreshes
the list and notification planner. The due filter also refreshes at local
midnight and when the app resumes. A review dismisses an earlier reminder;
it never extends the document's validity. Expiry today remains valid through
the day. Reminders are optional, future dates at 09:00 local time, and use
generic lock-screen text without document titles or original locations.
They share one budget of 48 (`maxScheduledExpiryReminders`): prescription
refills, device charging, documents, then inventory expiry. The other
sixteen of iOS' 64 are the four single reminders with a fixed id
(equipment, warning day, backup, review) and the twelve of a running
blackout (#444). None is left to spare. The global notification switch cancels all of them. Linux keeps the in-app due list without scheduled delivery.
A plan that is already pending schedules nothing: the scheduler compares
what it would schedule (id, time, title, text) with what it last left
pending, and only a difference cancels and schedules again, with one look
at what is pending (`cancelReminders`) instead of one per kind (#252).
Before, every change to the inventory and every return to the app cost up
to 64 cancellations and 60 schedules, each rewriting the Android plugin's
whole list.

The readiness screen's `OfflineProbe` reads actual samples after an explicit
start: PMTiles metadata and up to two vector tiles, a ZIM main page, document
text extraction, and a translation with each installed model where supported.
A missing sample, unsupported platform, cancellation or limit is **not
checked**, never a successful result. This is a readability sample, not an
exhaustive archive, map coverage, rendering or translation-quality check.
Results remain in memory and do not change readiness scores or backup checks.

The probe creates no downloads or online-service requests. Its HTTP guard is
scoped to the operation; it must not disable warning polling or global network
access. OS file providers can still fetch a cloud file outside Dart's HTTP
stack. The interface therefore calls the default a read test and asks the user
to disconnect the network before confirming an offline run. It never changes
system network settings or claims to have verified that confirmation.

Checks run sequentially, with 100 targets, 20 seconds per operation, 32 MB
per document, 64 MiB of requested archive reads and 2 MiB per decoded vector
tile as probe limits, in addition to each format's decompression limits. A
timeout stops subsequent work; native work already running may finish later.
Document extraction can be cancelled by killing its worker isolate. Archive
and map sources are closed independently after their check.

`NativeByteRangeSource` owns a unique `fileToken`. Android, iOS and macOS key
open descriptors by that token, with a URI fallback for older callers. Two
readers of one file must not close one another; the probe must leave an active
map or article usable. Android uses positional reads without stream wrappers
that would close the descriptor after the first range. The macOS storage
bridge gate checks two simultaneous readers and compatibility with an older
caller; the Android integration test reads an actual cache-backed content URI
repeatedly, then closes one of two readers and reads with the other.

Comments explain *why*, not *what* — the existing ones are the model to match,
including their density. Prefer extending an existing service over adding a
parallel one.

### Resource and interaction limits

- `HomeShell` creates destinations on first use and preserves their navigation
  state afterwards. `FeatureActivity` releases a map renderer a minute after
  the map leaves the screen (`BaseMapLayer.releaseGrace`), not the instant it
  does: reading and decoding a screenful of 48 tiles out of a country extract
  is 117 ms, and dropping the cache on every tab switch paid that again on
  every return. Memory pressure ends the grace period early. Map camera
  state stays in the screen. Shelter search requests location only after a user
  action.
- Vector map caches have a 16 MiB tile budget on mobile and 48 MiB on desktop,
  with 32/80 parsed entries and 2/4–8 render workers. Memory pressure recreates
  the renderer with 8 MiB, 16 entries and one worker. These are cache budgets,
  not a bound on total process memory. They hold for the online map too
  (#424); its disk cache is the library's default (50 MB) in a folder of its
  own, kept seven days rather than thirty.
- The points kept by the nearby search (#502) are at most 20,000, some 4 MB
  (`OfflinePoiSearch.defaultPointBudget`), nearest tiles first; what does not
  fit is read again. They go with a new centre, with the screen and under
  memory pressure.
- ZIM clusters are limited to 64 MiB stored and decompressed. The LRU cluster
  cache holds at most four clusters and 32 MiB in total. Larger permitted
  clusters are returned uncached. Memory pressure clears the open archive's
  cache. Zlib/XZ output is bounded while decoding; Zstandard frame windows,
  content sizes and conservative block expansion bounds are checked before the
  native decoder is called. Archives requiring larger clusters are refused.
- Personal documents (PDF, EPUB, Markdown) are read and extracted by
  `PersonalDocumentTextJob`, for the reader and the search index alike, in
  an isolate that cancelling kills — neither the ZIP decoder nor the PDF
  parser can be stopped from outside. A file on disk is read inside that
  isolate; only an Android content URI is read on the main isolate, in
  chunks, because the platform channel lives there. One limit for both,
  `personalDocumentByteLimit()`: 128 MB on Android and iOS, 512 MB
  elsewhere since #64, decimal so the message can name it. The file is
  read whole, so the limit is the peak allocation. The text kept per
  document follows the same split, `personalDocumentCharacterLimit()`:
  4 Mi characters on a phone, 16 Mi on a computer. The reader lays the text out one
  paragraph at a time in a lazy list; it used to extract on the interface's
  thread and set up to four million characters as a single `Text`.
- PMTiles reads and gzip output are limited to 32 MiB each
  (`PmTilesArchive.maxBytes`). Every length in a map archive is a claim the
  file makes about itself, and a few kilobytes of gzip can expand into
  gigabytes. A refused tile is missing on the map and skipped by the nearby
  search and the coverage count (`tileOrNull`); it does not end either run.
  A directory may not claim more entries than a quarter of its bytes, its
  first entry may not have the relative offset 0, and a varint longer than
  64 bits is refused; `tileOrNull` and the tile provider treat an
  `ArgumentError` as a damaged tile too (#327).
- The built-in article reader draws only pictures served from the archive's
  own origin, and hands links out only as `http`, `https` or `mailto`. The
  desktop article window refuses navigation off the archive on Windows; on
  Linux the plugin only reports it, so the load is stopped after the fact.
- `ShelterSearch` starts both sources together and publishes partial results.
  Timeouts produce a source failure, not an empty successful search. A generation
  counter rejects responses to superseded or canceled searches. A search for
  a new box starts from that box's cache entry or from an empty list, never
  from the previous box's (`ShelterListing`, #404). Each source keeps its own
  answer and date, on screen and in the cache (#493): Overpass is the one
  that refuses, and WWBOTA's answer used to take every shelter from
  OpenStreetMap out of both. Lists of both from before are split by the
  prefix of their ids; a source such a list does not name is unknown, not
  "none here". An empty list is "nothing found" only when both have said so
  (`ShelterList.incomplete`). Geocoding has a 15-second timeout; WWBOTA and
  Overpass requests have 20/30-second timeouts.
- Inventory search combines terms across name, barcode, location and notes.
  Category, location and status filters can be combined; sorting supports name,
  expiry and attention. Expiry filters use calendar dates (today remains valid)
  and a seven-day upcoming window. Search and filters leave supply totals intact.
- Leaving an edited inventory form requires discarding the changes explicitly.
  Original photos survive until a successful save; abandoned temporary photos
  are removed. Delete offers eight seconds to undo. Undo restores the latest
  stored fields with a new dirty version so the restoration synchronizes too.
- The overview offers a direct first-item action for an empty household,
  visibly marks cards as links, and uses two columns on wide screens when text
  size permits. Displayed supply quantities follow the selected locale.


### Fremde Eingaben sind begrenzt und abbrechbar

Dateigrößen werden vor dem Dekodieren geprüft und während des Lesens nochmals
gezählt. CSV und GPX/KML erlauben höchstens 8 MiB und 10.000 Zeilen beziehungsweise
Orte; XML zusätzlich höchstens 64 Ebenen und 100.000 Elemente, ohne DTD. Die
Parser laufen in beendbaren Isolates mit einer Minute Zeitbudget. Eine
CSV-Vorschau baut nur sichtbare Zeilen auf. Abbruch oder ein überschrittenes
Budget verändert keine gespeicherten Bestände oder Orte.

Ein fremdes ZIP (EPUB, Videopaket) geht zuerst durch `checkZipEntryCount`
(`zip_limits.dart`, höchstens 4096 Einträge) und erst dann in `ZipDecoder`
(#512). Eine Grenze auf dem, was der Decoder zurückgibt, kommt zu spät: Er
baut vorher jeden Eintrag und packt das Ziel jeder symbolischen Verknüpfung
aus, bis `archive` 4.8.2 ohne Obergrenze (2 GB aus 1 MB). Darum verlangt
`pubspec.yaml` mindestens 4.8.3. Beide melden `ArchiveLimitException`; für
Dokumente wird daraus `PersonalDocumentTooLarge`.

Nach außen gilt dasselbe für Tabellen (#522): Der CSV-Export stellt Text, der
mit `=`, `+`, `-`, `@`, Tabulator oder Wagenrücklauf beginnt, ein Hochkomma
voran, damit ein Tabellenprogramm ihn nicht als Formel rechnet, und der Import
nimmt genau dieses wieder weg. Damit das eindeutig bleibt, bekommt auch `'=x`
eines dazu. `escapeCsvText` und `unescapeCsvText` stehen nebeneinander und
gehören zusammen; Zahlenspalten gehen daran vorbei.

Ein Geräte-Snapshot darf höchstens 64 MiB, die gemeinsame Identitätsdatei
höchstens 1 MiB belegen. Diese Grenzen gelten auch in den nativen Lesern, bevor
Daten über den Plattformkanal gelangen. Eine zu große Identitätsdatei ist ein
Fehler, kein vermeintlich leerer Ordner, der neu gegründet werden dürfte.
Lokale Übergaben begrenzen Antworten ebenso wie Anfragen vor der Entschlüsselung.

HTTP-Zeitüberschreitungen brechen die jeweilige Transportanfrage ab. Lange
Archivdownloads dürfen weiterlaufen, solange Daten eintreffen; Warnungsantworten
haben zusätzlich ein Gesamtbudget von 20 Sekunden. Kreis-Dashboards und
Warnungsdetails enden nach 80 Sekunden, damit die unabhängige Wetterquelle
noch abgefragt werden kann. Der Hintergrundlauf unter iOS hat engere Grenzen
(#491, `iosWarningPollLimit`).

Argon2id bleibt bei 64 MiB und drei Durchläufen. Eingelesene Parameter sind auf
128 MiB, sechs Durchläufe, vier parallele Bahnen und ein kombiniertes Budget von
393.216 KiB-Durchläufen begrenzt; Salze haben 8 bis 64 Bytes. Die Ableitung läuft
in einem beendbaren Worker, höchstens eine Minute. Nicht unterstützte Parameter
werden vor der Speicherbelegung abgelehnt, nicht heruntergesetzt. Die
App-Sperre ruft Argon2id direkt auf, weil `cryptography` die Durchläufe auf
nativen Plattformen schon in einem eigenen Isolate rechnet, mit Speicher
außerhalb des Dart-Heaps (#453); ein Test in `app_lock_test.dart` wacht darüber.

Private Einstellungen bleiben auch in den Vergleichsdaten des Abgleichs
verschlüsselt. Lesen samt Altdatenmigration, Schreiben und Löschen sind je
Schlüssel geordnet, damit eine verspätete Migration keine Löschung oder neuere
Änderung überschreibt. Ein kalter Hintergrundlauf lädt den Geräteschlüssel vor
der privaten Warnregion; ein gesperrter Schlüssel ist ein blockierter Abruf.

Mengen, Mindestbestände, Dosierungen und Nährwerte müssen endlich und nicht
negativ sein. Ungültige Altwerte bleiben bearbeitbar, werden sichtbar markiert
und nicht als verfügbare Vorräte gezählt. Ein Export verlangt eine Korrektur.
Die Meldung nennt die betroffenen Einträge (`InventoryNeedsCorrection`), auch
im Ordnerabgleich, der dann `invalidRows` meldet statt eines Fehlers, der sich
von allein erledigt (#397).
Gelöschte fehlerhafte Zeilen können als Tombstone mit neutralen Zahlen übertragen
werden; das Original bleibt lokal für die Rücknahme erhalten. Kalenderdaten
aus CSV müssen nach der Konstruktion mit Jahr, Monat und Tag übereinstimmen.

Geldbeträge (Budget, Kaufpreis eines Besitzstücks) liest `readMoneyCents`:
Dezimalkomma oder -punkt, endlich, nicht negativ und höchstens eine
Milliarde, damit die Cents im exakten Ganzzahlbereich bleiben. Das Budget
las den Betrag mit `double.tryParse` allein und nahm deshalb „12,50“ von
einer deutschen Tastatur nicht an; „Infinity“ oder „1e400“ ließen in beiden
Formularen das Speichern an `round()` abbrechen (#245).

Der Energieplan liest seine Zahlen mit `readNonNegativeNumber` und
verlangt mehr als null; die Stunden am Tag höchstens 24
(`maximumHoursPerDay`). Bis 2.8.3 prüfte er nur `> 0`, und
`double.tryParse` liest auch „Infinity“, „1e400“ und „NaN“: Gespeichert
werden konnte das nicht (`jsonEncode` wirft), und die Reichweite warf beim
Abrunden (#256). Gelesene Einträge mit einer nicht endlichen oder negativen
Zahl verwirft `fromJson`, weil `jsonDecode('1e400')` unendlich ergibt.
Endlich reichte aber nicht: Zwei Vorräte von je `1e308` ergaben zusammen
unendlich, und ein winziger Verbrauch gegen einen großen Vorrat einen
Quotienten, den kein `int` fasst. Die Reichweite warf dann im `build`, auf
jedem Gerät, das den Plan bekam, und gerade auf dem Bildschirm, auf dem man
ihn reparieren müsste. Seitdem nimmt der Plan höchstens
`maximumEnergyFigure` (eine Milliarde) je Zahl an, beim Tippen und beim
Lesen, und `days` hört bei `maximumEnergyDays` (hundert Jahren) auf.

Dieselbe Regel gilt für Koordinaten und Codes (#260): Der Tageslicht-Ort
verlangt endliche Zahlen, bevor er den Bereich prüft, denn NaN ist weder
kleiner als -90 noch größer als 90. Die Versionsnummer eines
Nachbarschafts-Codes liest `int.tryParse` (zwanzig Ziffern sind mehr, als
ein `int` fasst, und `int.parse` warf bei jedem Kamerabild), und ein Datum
muss nach `DateTime.utc` noch dasselbe sein, statt dass „2026-13-45“ in den
Februar rollt. Ein Geburtsjahr liegt zwischen 1900 und dem laufenden Jahr.
Die Modellversionen in Mozillas Übersetzer-Liste werden als Ziffernfolgen
verglichen, nicht mit `int.parse` gelesen: eine Version mit zwanzig Ziffern
warf, und mit ihr fiel der ganze Katalog aus, nicht nur der eine Eintrag.
Eine Sirenen-Reichweite aus OpenStreetMap muss endlich sein und unter
hundert Kilometern liegen; vierhundert Ziffern sind für ein `double`
unendlich, und `round()` warf beim Zeichnen der Sirenen-Seite (#277).

Zahlen, die ein Formular zum Überschreiben vorbelegt, stehen mit dem
Dezimalkomma da, wo die Sprache eines schreibt (`localiseDecimal`, #279);
gelesen wird beides. Vorrat, Budget und Hausrat setzten „1.5“ und „12.50“
vor einen deutschen Leser. Gesetzt wird das im ersten
`didChangeDependencies`, weil `initState` die Sprache nicht erfragen darf,
und im Vorratsformular vor dem Start der Änderungserkennung, damit das
Öffnen nicht schon als Änderung gilt. Geschrieben wird so eine Zahl an
einer Stelle, `fieldNumber` (#284): Einkaufsliste und Verbrauchsdialog
hatten je eine eigene Kopie, und der CSV-Import keine, seine Vorschau und
sein Bearbeiten-Dialog zeigten „1.5“. Der Import rundet auf sechs Stellen
statt drei, damit eine Zahl aus der Datei auf dem Weg durch den Dialog
nicht gekürzt wird.

Ein Tausenderpunkt wird auf Deutsch und Spanisch abgewiesen, nicht
geraten (#323). Jedes Feld las den Punkt auch als Dezimalzeichen, und
„1.500“ Wh/h wurde 1,5: die Laufzeit stand tausendfach zu hoch, „5.000“ g
Gas waren fünf Gramm, ein Hausratstück für „1.200“ € kostete 1,20 €.
`hasThousandsPoint` erkennt eine Gruppierung (`1.500`, `12.000`,
`1.500,5`) in einer Sprache mit Dezimalkomma; `readNonNegativeNumber` und
`readMoneyCents` lesen sie mit `localeName` als nichts, und das Feld zeigt
`numberThousandsPoint` statt „keine gültige Zahl“. „1.5“ und „1.25“
bleiben Dezimalzahlen, ebenso alles auf Englisch und alles aus einer
Datei (ohne `localeName`). Was `fieldNumber` vorbelegt, sieht nie so aus.
Jedes Feld, in das jemand eine Menge tippt, liest über diese Stelle, auch
die Nährwerte im Vorratsformular (vorher `double.parse` neben einem
Validator, der anders prüfte) und die Packungsumrechnung.
Koordinaten lesen `readFiniteNumber`, mit Vorzeichen und ohne die
Tausenderregel: Ihr Bereich lässt „48.137“ nur als Dezimalzahl zu, und
die UKW-Frequenz ist aus demselben Grund ausgenommen.
Wasser zählt in Litern nach der Einheitenliste von `food_amount.dart`,
derselben, an die das Formular Wasser hält; `normalizeToLiters` kannte nur
fünf Schreibweisen, und 40 „litres“ waren null Liter. Es skaliert mit dem
Faktor der Einheit und nicht über das Produkt von `measure()`, das einen
Überlauf als „kein Maß“ verschluckte. Die Liste kennt
auch die spanischen Namen, die der spanische Text als gültig nennt
(gramo, kilo, mililitro, litro, mit Plural).

Datum und Zahl stehen in der Sprache der App, auch wo ein Bildschirm
keine nennt (#294). Flutters Lokalisierung setzt `Intl.defaultLocale`
nicht, also schrieb `intl` ohne Angabe en_US: die Rotationsliste den
5. November als „11/5/2026“, die Einkaufsliste „44,000 kcal“ (auf Deutsch
und Spanisch vierundvierzig). `app.dart` setzt die Standardsprache bei
jedem Bauen auf die der App; Bildschirme geben sie trotzdem mit, wo sie
sie haben. `formatByteSize` schreibt jede Dateigröße der App, dezimal
und mit Dezimalkomma („1,4 GB“); die eigenen binären Formatierer der
Wissensbildschirme sind weg. Kein Formatierer ersetzt den Punkt mehr
selbst durch ein Komma: die Vorratsgruppen schrieben das auch auf
Englisch.

Namen werden sortiert wie in einem Wörterbuch (`name_order.dart`, #283):
ohne Groß und Klein, ä, ö und ü wie a, o und u, ß wie ss, die Akzente
der anderen Sprachen ebenso; nur ñ bleibt ein eigener Buchstabe nach n,
wie im Spanischen. `String.compareTo` vergleicht Code-Einheiten und
setzte jeden Großbuchstaben vor jeden kleinen und jeden Umlaut hinter
„z“: „apfelmus, Nudeln, Zucker, Äpfel, Öl“. SQLite vergleicht ebenso,
deshalb sortieren `watchInventoryItems` und `watchPossessions` in Dart,
und jede Liste ohne eigene Sortierung (Medikamente, Auswahllisten, Suche)
erbt die Reihenfolge von dort. Dieselbe Funktion ordnet die Messstellen
von Pegeln, Strahlung, Waldbrand und Luft, die Lagerorte im Filter und
die Geräte mit Akku-Prüfung. Wo zwei Namen denselben Schlüssel haben,
entscheidet der Name selbst, damit die Reihenfolge auf jedem Gerät
dieselbe bleibt. Die Checklisten-Übersicht ordnet ihre Listen innerhalb
einer Kategorie nach dem angezeigten Titel (#294); die Datenbank kennt
nur den gespeicherten, bei eingebauten Listen den deutschen.

Auch aus endlichen Eingaben dürfen keine unendlichen Ergebnisse entstehen:
Nährwertprodukte, Packungsumrechnungen und Dosierungsquotienten werden vor dem
Schreiben geprüft. Medikamentenreichweiten über zehn Millionen Tage sind kein
unterstützbarer Kalenderhorizont. Ein Überlauf der Haushaltssumme liefert den
fachlichen Korrekturhinweis, bevor Ganzzahl- oder Datumsoperationen erfolgen.
Die Vorratssummen bleiben zusätzlich im exakt darstellbaren JSON-Ganzzahlbereich
bis 2^53-1. Ein typisierter Rechenfehler wird in Vorrat, Übersicht, Einkauf und
Szenario als Korrekturhinweis gezeigt; Ampel und Autarkie erfinden daraus keine
verfügbare Reichweite. Die Bestandsliste bleibt zum Bearbeiten erreichbar.

Änderungen an eigenen Kartenorten gehen über `PersonalPlaceStore.update` und
die gemeinsame Schlüssel-Queue von `PrivatePreferences`. Treffpunkte, Import,
Umbenennen und Löschen arbeiten damit auf dem neuesten bestätigten Bestand.
Die Oberfläche meldet erst nach erfolgreichem Schreiben Erfolg. Ein Backend-
Fehler wird weitergereicht und die vorzeitig geänderte Preferences-Kopie neu
geladen, damit ein ungespeicherter Wert nicht zum nächsten Ausgangsstand wird.
Jeder Aufrufer beantwortet diesen Fehler; auch der Haushaltsplan zeigt ihn
beim Festlegen, Entfernen und Leeren der Treffpunkte an (#235).

`ArchiveDownloader` besitzt pro Download einen eigenen Standard-Client und
schließt ihn bei Ende, Fehler oder Abbruch. Ein übergebener Client bleibt beim
Aufrufer. Auch verworfene Statusantworten und der 416-Abschluss abonnieren und
beenden den Body, damit der native Transport seine Verbindung freigibt.
Ein Abbruch beendet bereits das Warten auf Header oder eine Wiederholung.

Ein Wissensarchiv bekommt seinen Namen erst, wenn es zur SHA-256 von Kiwix
passt (#520). Die Bytes schickt ein Spiegel, die Länge nennt er selbst; die
Summe kommt deshalb nur von Kiwix' eigenem Server: aus `<Adresse>.sha256`,
ersatzweise aus der `digest`-Kopfzeile auf der Umleitung, und nie von einer
Adresse hinter ihr. Gefragt wird vor dem ersten Byte und, wenn der Server
nicht erreichbar war, noch einmal am Ende. `GrowingFileDigest` rechnet in
einem eigenen Isolate und liest dafür die wachsende Datei, statt die Bytes
gereicht zu bekommen: Beim Fortsetzen holt es den vorhandenen Teil nach,
während der Rest ankommt, der Rückstand liegt auf der Platte statt im
Speicher, und geprüft wird, was geschrieben wurde. Vor dem Löschen,
Neubeginnen oder Umbenennen der Teildatei muss es sie schließen (Windows).
Passt die Summe nicht, wird die Teildatei gelöscht, sonst fände der nächste
Versuch sie vollständig vor. Nennt Kiwix keine Summe, wird das Archiv
übernommen und trägt `matchedChecksum: false`; die Kachel sagt es.
Übersetzer, Texterkennung und Videopakete kennen ihre Summe vorher und
vergleichen selbst.

Der Downloader folgt Umleitungen selbst, Schritt für Schritt, und lehnt eine
von https auf http ab; `dart:io` folgt ihr ohne ein Wort (#520). Das gilt für
jede Quelle.

**Welche Artikel gelesen wurden, bleibt nicht liegen** (#521). Ein Archiv ist
öffentlich, das Gelesene nicht. `ZimHttpServer` schickt jede Antwort mit
`no-store`, auch Bilder und 404, denn deren Namen sagen dasselbe. Mit dem
früheren `max-age` lag der Artikel im Festplattenspeicher der Browser-
Komponente, ohne Nutzen: Jeder Start hat einen neuen Port und damit andere
Adressen. Was eine Seite gerade zeigt, hält die Komponente trotzdem im
Arbeitsspeicher. `ArticleTraces` leert sie einmal nach dem Update
(`articleTracesCleared`) und mit dem Haushalt. WebView2 schreibt unabhängig
davon einen Verlauf, deshalb geht der Ordner `webview2` bei jedem Start, bevor
ein Fenster aufgehen kann. Er wird erst umbenannt und dann gelöscht: Windows
verweigert das Umbenennen, solange eine Datei darin offen ist, und ein
benutzter Ordner bleibt so ganz. `native_article_traces_test` sucht den
Artikel nach dem Lesen in den Dateien der Komponente. Speicher, den Skripte
eines Archivs in IndexedDB anlegen, leert das Paket unter iOS und macOS nicht.

### Übergebene Dateien haben eine einzige Tür (#533)

„Öffnen mit“, das Teilen-Menü und das Ziehen ins Fenster enden alle in
`IncomingFiles`. Die nativen Seiten sammeln nur (`preppsuite/incoming`:
`arrived` meldet, `take` holt), auch bevor Dart läuft. Es fragt allein
`IncomingFileIntake`, und zwar in der `HomeShell`: Dort gibt es einen
Haushalt, und die Abfrage ruht, solange `ProtectedSurface.isOpen` nein sagt.
Eine gesperrte App nennt nicht einmal den Dateinamen. Wer einen weiteren Weg
für Dateien baut, füllt diese Warteschlange und öffnet keinen Import selbst.

- **Nichts kommt ohne Antwort herein.** `checkIncomingFile` entscheidet am
  Inhalt, bei CSV und Markdown am Namen, und liest dafür 4 KB und ein Byte an
  der Grenze des Imports. Danach fragt ein Dialog, und erst dann öffnet sich
  der vorhandene Import mit seinen Grenzen und seiner Vorschau. Eine
  Sicherung wird nie eingespielt, nur in der Karte „Datensicherung“ angeboten.
- **Der Name ist fremd.** Angezeigt und gespeichert wird
  `safeIncomingName`, ohne Pfad und ohne Zeichen, die die Schreibrichtung
  drehen, und mit der Endung, die zum Inhalt passt.
- **Kopiert wird nur, was sonst verloren wäre.** iOS legt beim Eintreffen ein
  Lesezeichen an, macOS beim Übernehmen, Android fragt nach einer dauerhaften
  Berechtigung (`keep`). Nur wo Android sie verweigert, wird in Stücken in den
  Download-Ordner kopiert. Eine Kopie des Systems (`isCopy`:
  `Documents/Inbox`, `tmp/Drops`) wird verschoben oder nach der Antwort
  gelöscht, sonst einen Tag später von `sweepIncomingCopies`.
- **Ein nur lesbares Laufwerk bekommt unter macOS ein Lesezeichen nur zum
  Lesen** (`StorageBridge.bookmark`). Das gewöhnliche verweigert das System
  dort, und eine Karte vom Abbild war nach dem Neustart unlesbar. Nur für
  Dateien, nicht für Ordner.
- **Android nimmt Dateien über `ReceiveFileActivity` an**, nicht über Filter
  an `MainActivity`: Die liefe sonst ein zweites Mal in der Aufgabe der
  anderen App, mit einer zweiten Engine auf derselben Datenbank. Weitergereicht
  wird als `ClipData`, nie als `data`, was Flutter für eine Route hält.
  `MainActivity` ist für jede App offen und prüft deshalb selbst: nur
  `content://` und nichts aus den eigenen Anbietern der App.
- Aus demselben Grund ist unter iOS `FlutterDeepLinkingEnabled` aus. Wer
  Links in die App einführt, muss Dateien vorher aussortieren.
- Im System steht die App überall als `Alternate`, nur für `.preppsuite` als
  `Owner`. Neue Arten gehören in `Info.plist` (iOS und macOS), ins Manifest
  und in `_identify`; `incoming_files_registration_test.dart` vergleicht sie.

### Aus der Durchsicht vom 5. November (#286–#296)

**Ein abgebrochener Durchlauf baut keinen Index fertig** (#286). Wird das
Durchsuchen der Einträge abgebrochen, trägt der Plan `complete: false`,
und `KnowledgeIndexer.run` lehnt ihn ab. Fortgesetzt mit einem halben
Plan stand die erreichte Position hinter dessen Ende, nichts blieb zu
tun, und der Index galt als vollständig. Ein angehaltener Index liest
seinen Stand (`progress`) aus der Datenbank, damit „Angehalten bei x von
y“ stimmt.

**PDFs lesen aus der Datenbank, nicht aus Providern** (#290). Personen und
Krisenplan für Notfallmappe und Krisenplan-PDF kommen aus
`householdMembersOnce` und `watchHouseholdPlan(…).first`. Die
autoDispose-Provider liefern ohne Beobachter nichts, und vom Suchergebnis
oder der Vorsorge-Zentrale aus beobachtete sie niemand. Jedes PDF wird in
NotoSans gesetzt (`unicodePdfTheme`): Helvetica deckt nur U+0000–00FF.
„Fehlende Ausrüstung“ listet nur offene Zeilen der Vorbereitungslisten,
die nicht schon verknüpfter Vorrat erfüllt (`openEquipment`).

**Wartung zählt Kalendertage, und der Wasserfilter heißt zweimal anders**
(#291). Der Wartungsplan führt seine Aufgaben in camelCase, die Zentrale
hakt den Wasserfilter als `water_filter` ab; `maintenanceCheckKey`
übersetzt beim Nachschlagen, gespeicherte Intervalle bleiben unter ihrem
Schlüssel. Eine bearbeitete Evakuierungskarte behält ihre Kennung
(`EvacuationCard.edited`), sonst brachte eine ältere Sicherung die alte
Karte daneben zurück.

**Karte und Position** (#292). Der Vektorkartenlayer hat das Archiv im
Schlüssel, weil `vector_map_tiles` neue Kachelquellen nicht bemerkt; und
`clearVectorTileDiskCache` leert `<temp>/.vector_map`, wenn ein anderes
Archiv in Gebrauch geht, weil dessen Schlüssel kein Archiv kennt. Flutters
Bild-Cache erreicht beides nicht; seit #427 trägt deshalb auch die Id des
Themes das Archiv (siehe „Gerenderte Kacheln tragen das Archiv im
Schlüssel“). Die Onlinekarte hat einen eigenen Ordner,
`<temp>/.vector_map_online`, den `clearVectorTileDiskCache` nicht leert
(#424). „Meine Position“ bekommt von der Karte die ganze Messung mit
Genauigkeit und Zeitpunkt, damit eine alte als alt erscheint. `describeError` erklärt
`LocationUnavailableException` mit Worten statt mit dem Namen des Grundes.
Die Karte liest gespeicherte Defibrillator- und Notfallpunkt-Suchen und
eigene Orte neu, wenn ihr Tab wieder sichtbar wird.

**Die eigene Position geht gerundet hinaus, auch für Defibrillatoren und
Notfallpunkte** (#293). `gridCircle` legt den Overpass-Kreis um einen
Rasterpunkt mit zwei Nachkommastellen und vergrößert den Radius um die
größte mögliche Verschiebung; was dadurch jenseits des Radius
hereinkommt, wird verworfen. Das Sperrbildschirm-Bild der Notfallkarte
liegt in einem eigenen Ordner unter `temp` und wird nach dem Teilen und
bei „Haushalt und lokale Daten löschen“ gelöscht
(`deleteLockScreenCardFiles`).

**Ein Archiv ist eine Datei, wo immer sie liegt** (#295). „Noch einmal
herunterladen“ setzt `replace` und lädt wirklich, statt die vorhandene
Datei wieder zu öffnen. `useArchive` erkennt dasselbe Archiv auch an
seinem Kiwix-Dateinamen: unter macOS bekommt jede gemerkte Datei ein neues
Lesezeichen, der Ort allein passte nie. `StoredArchive.relocated` behält
Name und Dateinamen, die der Relinker verlor. Die Titelliste eines
Archivs wird einmal geladen, und jede Suche wartet auf diese Ladung; ein
Fehler wird vergessen. Der Lesezeichen-Knopf folgt Links im Artikel.

**Checklisten** (#296). Eine neue Zeile kommt hinter die letzte
(`max(sortOrder) + 1`), nicht auf die Zahl der Zeilen. Die Erstbefüllung
schreibt eine Liste mit ihren Zeilen in einer Transaktion: eine
abgebrochene Befüllung ließ sonst eine Liste für immer unvollständig.

### Aus der Durchsicht vom 6. November (#299–#302)

**MeteoAlarm wird nur gelesen, wenn es neu gebaut wurde** (#299). Der Feed
für Deutschland hatte an diesem Tag 1,2 MB. Der Server komprimiert nicht,
kennt weder ETag noch Last-Modified und ignoriert Range. `fetchCountry`
liest deshalb als Strom und schließt die Verbindung, sobald das `<updated>`
im Kopf des Feeds dasselbe ist wie beim letzten vollständigen Lesen. Das
kostete im Versuch 7,8 kB und 53 ms statt 1,2 MB und 835 ms. Das Parsen
läuft in `Isolate.run`.

`<updated>` ist die Bauzeit, nicht der Stand: Der Feed wird alle 30 Minuten
neu gebaut (:05 und :35), auch wenn sich nichts geändert hat. Gemessen am
6. November: Kopien desselben Baus waren Byte für Byte gleich, zwei Bauten
nacheinander unterschieden sich nur im Stempel. Derselbe Stempel beweist
also, dass nichts neu ist; ein neuer beweist nichts. Bei einem Abruf alle
15 Minuten fällt jedes zweite Lesen weg, nicht fast alle. Die
`Content-Length` ist bei unverändertem Inhalt gleich und würde mehr sparen,
ist aber kein Beweis: Eine neu ausgegebene Warnung hat oft dieselbe Länge,
mit neuer Kennung und neuem Ablauf. Sie wird deshalb nicht verwendet.

Ein abgebrochener Abruf zählt als beantwortet: Er ist derselbe Feed wie
beim letzten vollständigen Lesen, und was dem fehlte, wurde damals beendet.
Was ein vollständig gelesener Feed nicht mehr hat, endet (#395); sonst
enden MeteoAlarm-Zeilen über ihr eigenes `expires`. Der Stempel
liegt je Land in `WarningPollStatusStore`, wird erst nach dem Speichern
geschrieben und gilt nur, solange für das Land etwas gespeichert ist:
sonst bliebe eine geleerte Tabelle bis zum nächsten Bau leer. Nach einer
Stunde zählt er in keinem Fall mehr. Eine Sperre nach Zeit, wie zuerst
vorgeschlagen, gibt es nicht. Sie hätte nur noch ein paar Kilobyte gespart
und `lagging` eine dritte Bedeutung gegeben, nämlich „nicht gefragt“.

**Lange Warnlisten bleiben eine Spalte** (#300). `AdaptiveColumns` baut in
Spalten jeden Block. Bei 808 Warnungen waren das 722 ms und 67.930 Elemente
je Neuaufbau, für jeden Tastendruck im Suchfeld. Ab 41 sichtbaren Warnungen
hält die Liste deshalb eine Spalte und baut nur noch, was zu sehen ist. Wer
`AdaptiveColumns` mit `maxColumns: 1` in einem breiten Fenster benutzt,
bekommt eine lesbare Zeilenlänge: Der Rest des Fensters wird Rand.

**Der Start liest weniger** (#302). `sealDirectory` prüft die ersten 36 Byte
einer Datei statt die ganze Datei. `_open` liest Titel, Name, Beschreibung
und Titelbild nur noch, wenn sie fehlen oder wenn Größe oder Eintragszahl
zeigen, dass unter der Kennung eine andere Datei liegt, und schreibt die
Bibliothek nur nach einer Änderung. Offen bleibt, dass die Übersicht für
ihre Statuszeile das Archiv öffnet (#302, Punkt 3).

### Aus der Durchsicht vom 7. November (#307–#322)

**Die Kennung einer Warnung nennt den Absender, nicht das Gebiet** (#307).
Der Warntag 2025 heißt `mow.DE-NW-BN-SE030-20250911-30-001`, weil das BBK aus
Bonn sendet; sein Gebiet ist „Deutschland“. Die App las daraus Nordrhein-
Westfalen, und jeder Haushalt mit einem Kreis anderswo hatte die Warnung als
fremd: keine Meldung, kein Banner, unten in der Liste. Eine echte
Zivilschutzwarnung wäre genauso gelaufen. Jetzt gilt zuerst das Gebiet:
`bbkAreaIsWholeCountry` macht aus „Deutschland“ und seinen Schreibweisen
`regionKey = null`, auch für schon gespeicherte Zeilen, weil das Gebiet
mitgespeichert ist. Danach gilt das Dashboard: `_narrows` lässt einen Kreis
jedes Land ersetzen, nicht nur das eigene. Eine Warnung aus Ulm kann Neu-Ulm
betreffen, und dass das Dashboard des Kreises sie führt, ist die stärkste
Aussage, die es gibt. Eine Zeile, die noch nicht gemeldet war, bleibt dabei
ungemeldet, also meldet der Abruf sie, sobald sie den Haushalt betrifft. Eine
schon gemeldete wird nicht noch einmal gemeldet.

**Eine neue Datenbank liest die eigene Gerätedatei, bevor sie schreibt**
(#311). Die eigene Datei wurde immer übersprungen, mit der Begründung, sie
könne nur enthalten, was man schon hat. Das stimmt erst, wenn diese Datenbank
sie geschrieben hat. Die Gerätekennung überlebt „Neu einrichten“ und „Haushalt
löschen“, und `needsRepair` veröffentlichte dann den leeren Stand über die
Datei, ohne Fehlermeldung. Im Probetest waren 40 Zeilen danach 0. Für einen
Haushalt, dessen einzige Kopie der Ordner ist, war das alles. `sync()` liest
die Datei jetzt, solange der Eintrag `sharedFolderVersion2` fehlt. Lässt sie
sich dabei nicht lesen und die Datenbank ist leer, wird nichts geschrieben:
Eine leere Datenbank hat nichts zu sagen, und die Datei kann ein laufender
Download sein. Die erste Zeile hebt das auf, deshalb kann ein dauerhaft
beschädigter Stand kein Gerät stumm halten.

**Fehlt und unlesbar sind verschiedene Antworten** (#312). `readHouseholdFile`
gab bei einem Lesefehler null zurück, auf allen Plattformen, und null heißt
„dieser Ordner war nie in Gebrauch“. `joinFolder` schrieb dann eine neue
Kennung über die vorhandene. Alle anderen Geräte hätten mit
`differentHousehold` gestoppt, und in einem versiegelten Ordner wären Salz und
`check` weg gewesen. Jetzt wirft `readHouseholdFile`, wenn die Datei da ist und
sich nicht lesen lässt, in `IoSyncFolder` und über `read-failed` aus
`MainActivity.kt` und `StorageBridge.swift`, unter Android seit #410 auch,
wenn der Anbieter das Verzeichnis gar nicht auflisten kann. Eine Gerätedatei
darf weiter als fehlend gelten, sie kostet nur diese Datei. `joinFolder`
gründet außerdem nichts, solange in `devices/` etwas liegt.

**Eine Sicherung bekommt ihren Namen erst, wenn sie vollständig ist** (#314).
`FilePicker.saveFile` schreibt die übergebenen Bytes, sobald eine Datei gewählt
ist, und `bytes` ist Pflicht. Mit `Uint8List(0)` war die gewählte Datei also
sofort leer, und schlug die neue Sicherung danach fehl, waren beide Stände weg.
Auf den Desktops wird deshalb ein Ordner gewählt, die Sicherung entsteht dort
als `.part`, und `finishBackupFile` benennt sie um, neben eine vorhandene
gleichen Namens statt über sie. Der Umweg über den Temp-Ordner hätte den Dialog
behalten, aber die ganze Sicherung müsste auf die Systemplatte passen. Mit
Archiven auf einer externen Platte tut sie das oft nicht. Der Download-Ordner
arbeitet im Sandkasten schon genauso.

**Ein Videopaket darf nur Filme enthalten** (#318). Auf den Desktops bekommt
das System die Datei zum Öffnen, und für Windows ist ein geöffnetes `.bat` ein
laufendes Programm. `hasSafeFileName` prüft deshalb auch die Endung gegen
`firstAidVideoExtensions`, vor jedem Lesen und vor dem Öffnen.

**Ein Farbpaar wird ganz benutzt** (#322). Der Stufen-Chip in den Warndetails
nahm Hintergrund und Symbol aus `warningSeverityColors`, die Beschriftung aus
dem Thema: 1,32:1 im dunklen Design, bei der höchsten Stufe.
`warning_severity_colors_test` konnte das nicht sehen, er misst das Paar.
`warning_details_chip_test` misst deshalb den fertigen Chip. `TabBarThemeData`
nennt die Farben jetzt ausdrücklich, weil eine Farbe im `labelStyle` vor den
Vorgaben gewinnt. `ThinMeter` steht ohne eigene Farbe in Ocker, bis der Wert
erreicht ist.

**Lebenswichtige Medikamente werden nicht weggeworfen** (#309). Der Text nannte
ready.gov als Quelle fürs Entsorgen nach einem Tag, nannte Insulin als Beispiel
und ließ den nächsten Satz der Quelle weg: Hängt ein Leben daran, wird das
Medikament weiterverwendet, bis Ersatz da ist.

### Aus der Durchsicht vom 9. November (#319, #331–#339)

**Geplante Erinnerungen brauchen ihre Empfänger im Manifest** (#331).
`flutter_local_notifications` trägt sie seit Version 16 nicht mehr selbst
ein. Ohne `ScheduledNotificationReceiver` kam unter Android nie eine
Erinnerung an, und nichts zeigte das: Der Alarm war gestellt, die Liste der
geplanten Mitteilungen stimmte. `android_manifest_test` hält die Einträge
fest. Ein Medikament wird in einer Erinnerung nicht genannt (#319): Der Text
steht auf dem Sperrbildschirm und beim Plugin im Klartext in den
Einstellungen.

**Fremde Verbindungen sieht Drift nicht** (#332). Der Hintergrundlauf
schreibt über eine eigene Verbindung. Was er speichert, meldet er als
Mitteilung, und in der offenen App war es weder im Banner noch in der Liste,
auch nach dem nächsten Abruf nicht, denn für den war die Zeile unverändert.
`refreshWarningWatchers` läuft bei der Rückkehr in die App und nach jedem
Abruf im Vordergrund. Der Hintergrundlauf setzt auch die Lage im
Startbildschirm-Widget; den Vorrat kann er nicht rechnen, ihm fehlt das
Profil. Der Stand trägt immer das Datum, und er ist der letzte vollständige
Abruf, nicht der Lauf (#394).

**Der Schalter sagt, was jemand will, das System, was geht** (#333).
`systemAllowsNotifications` wird vor jedem Melden gefragt. Ohne Erlaubnis
bleibt eine Warnung ungemeldet, statt als gemeldet verbucht zu werden, und
sie kommt mit dem ersten Abruf nach der Freigabe. Ein Schalter, der aus einer
Sicherung oder Übergabe auf „an“ ankommt, wird einmal je Gerät dem System
vorgelegt. Ob das geschehen ist, steht seit dem 10. November in einer Datei
im Cache-Ordner, die weder eine Sicherung noch die Android-Geräteübertragung
mitnimmt; die Einstellung, die es vorher war, reiste mit der Übertragung.

**Nur der Start der App repariert eine Umstellung** (#334). Von einem anderen
Isolate aus sieht eine laufende Umstellung aus wie eine abgebrochene, und die
Reparatur löscht die gerade entstehende Kopie. Die Umstellung öffnete dann
eine neue, leere Datei, ihre Prüfung bestand, und der Haushalt war weg. Der
Hintergrundlauf ruft `initialize` deshalb mit
`repairInterruptedMigration: false` auf, und `_encryptFileSync` vergleicht vor
dem Tausch Tabellen und Zeilenzahlen. Jede Verbindung setzt
`busy_timeout = 5000`, sonst scheitert der Verlierer zweier Schreibvorgänge
sofort mit „database is locked“.

**Ein Lesefehler löscht keinen Schlüssel** (#335). `appSecureStorage` ist der
einzige Weg zum Schlüsselspeicher und setzt `resetOnError: false`. Mit der
Vorgabe des Plugins löscht jede Ausnahme beim Lesen unter Android den Eintrag
oder alles. Ein Test verbietet weitere `FlutterSecureStorage(`-Aufrufe.

**„Haushalt löschen“ nimmt auch mit, was neben den Zeilen liegt** (#336):
die Marken in `sync_state`, seit #397 die aller Haushalte, die sonst beim
erneuten Beitritt die eigene Datei ungelesen überschreiben ließen, alle
sieben Arten von Erinnerungen, die letzten Suchen nach Defibrillatoren und
Notfallpunkten, das Datum der letzten
Sicherung, alte Ordnerschlüssel, das Fehlerprotokoll und das Widget.

**Der Taktgeber wartet auf die Beatmung** (#337), siehe oben. Solange er
läuft, bekommt die Scheibe den Platz, die Hinweise scrollen in ihrem Anteil,
und Stopp bleibt stehen. Jeder Schlag wechselt die Farbe des Kreises hart:
Das ist das Blinken, das der Text verspricht, und mit zwei Wechseln je Sekunde
bei 120/min liegt es unter der Grenze von drei Blitzen je Sekunde.

**`amenity=shelter` ist Wetterschutz** (#338): Bushaltestellen und
Grillhütten. Die Abfrage fragt es nicht mehr ab, und jeder `historic`-Wert
außer `no` sowie `abandoned=yes` zählen als rot. Der Zwischenspeicher trug
deshalb `v2`, damit keine alten Treffer eine Woche stehen bleiben; seit #342
ist er der versiegelte Wert `shelterCache.v3`, in den `v2` übernommen wird.

**110 ist die deutsche Polizei** (#339). Im Notfallbereich gibt es den Knopf
nur bei `countryCode == 'DE'`. Vor der Sperre ist das Land nicht lesbar, dort
sagt die Beschriftung, wofür die Nummer gilt.

### Aus der Durchsicht vom 10. November (#336–#357)

**Ein Lauf, unter dem der Haushalt gelöscht wird, schreibt nicht** (#336).
Die Korrektur vom 9. November löschte mit dem Haushalt auch die Marke, dass
diese Datenbank ihre Ordnerdatei geschrieben hat. Ein Abgleich, der die Marke
vor dem Löschen gelesen und die eigene Datei deshalb übersprungen hatte, fand
sie danach nicht mehr, hielt das für eine Reparatur und schrieb den leeren
Haushalt über die Datei. Verschwindet die Marke während eines Laufs, schreibt
dieser Lauf nicht; der nächste liest die Datei zuerst. „Haushalt löschen“
verlässt außerdem zuerst den Ordner und wartet auf einen laufenden Abgleich.

**Ein Regionalschlüssel nennt ein Bundesland** (#349). Eine Postleitzahl im
Feld galt als Region, „77“ ist aber kein Land, und Warnungen für den eigenen
Kreis und das eigene Land standen unter „anderswo“. Ein gespeicherter
Schlüssel, dessen erste zwei Ziffern nicht 01 bis 16 sind, gilt als keiner;
beide Formulare weisen Schlüssel ab, die kein Kreis hat.

**Gedrucktes darf länger als eine Seite sein** (#351). `pw.Bullet` lässt sich
nicht teilen, und ein langer Eintrag ließ das ganze Dokument scheitern.
`lib/core/pdf_blocks.dart` setzt Zeilen, die auf die nächste Seite
weiterlaufen, und hält eine Notfallkarte auf einer Seite, wo sie passt; eine
längere nennt die Person in jeder Zeile. Eine Tabellenzeile lässt sich nicht
teilen; ihre Zellen kürzt `pdfCell` (#403).

**Warnungen in der Sprache der Oberfläche** (#357). Das BBK schickt MoWaS- und
DWD-Meldungen mit amtlichen Übersetzungen (Leichte Sprache, Englisch,
Spanisch, Französisch, Polnisch, Russisch, Türkisch, Arabisch). Sie stehen als
JSON in `warnings.translationsJson` (Schema 28): null, solange die
Detailseite nicht gelesen ist, `{}`, wenn sie keine hatte. Deutsch bleibt die
Fassung, mit der die App rechnet: Relevanz, Trinkwasser, Listen und die
Quittung vergleichen die deutschen Spalten. Gezeigt, gemeldet und vorgelesen
wird in der Sprache der App, wo es eine Übersetzung gibt, und eine zweite
Sprache lässt sich je Gerät wählen (`warningExtraLanguage`, wird nicht
mitgenommen). Gespeicherte Warnungen ohne Übersetzungen holt der Abruf im
Rahmen von `detailRetriesPerPoll` nach, ohne sie noch einmal zu melden.

### Aus der Durchsicht vom 11. November (#349, #351, #357)

**Was MoWaS übersetzt, ist keine Überschrift** (#357). In den übersetzten
Blöcken einer MoWaS-Meldung steht im Feld `headline` nur der Name des
Ereignisses („Power outage“), die Beschreibung ist die deutsche, übersetzt
ist nur, was zu tun ist. Die deutsche Überschrift sagt „Entwarnung“,
„1. AKTUALISIERUNG“ und wo. 2.9.6 zeigte den Namen statt ihrer: Eine
Entwarnung sah aus wie eine laufende Gefahr, und zwei Trinkwasserwarnungen
für verschiedene Orte hießen gleich. Jetzt steht der übersetzte Name vor der
deutschen Überschrift („Power outage – Entwarnung: Stromausfall …“), und eine
Entwarnung trägt das Wort der App-Sprache davor (`warningAllClearTitle`). Dafür
speichert `warnings.messageType` (Schema 29) CAPs `msgType`, den
`mapData.json` als `type`, das Kreis-Dashboard als `payload.data.msgType` und
die Detailseite als `msgType` liefern. Nur DWD übersetzt die Überschrift
selbst (`bbkTranslatesHeadline`).

Gespeichert wird je Sprache nur, was sich vom Deutschen unterscheidet
(`WarningTranslation`); `textIn` füllt den Rest mit dem Deutschen auf. Ganz
gespeichert waren die Übersetzungen achtmal so groß wie der deutsche Text.
Die Umstellung auf Schema 29 verwirft die Übersetzungen aus 2.9.6, die
Abrufe holen sie in der neuen Form nach, mit eigenem Rahmen
(`translationRetriesPerPoll`) und erst nach fehlenden Details.

Vorgelesen wird in der App-Sprache nur eine ganz übersetzte Meldung
(`isWhollyTranslatedFor`), sonst das Deutsche mit deutscher Stimme, auch
wenn das Gerät für die App-Sprache keine Stimme hat. Die Mitteilung trägt
den Titel wie die Liste; darunter steht das Ereignis, wo es mehr sagt als
der Titel, sonst das Gebiet, nie mehr „Gefahreninformation“. Die Suche
durchsucht auch die Übersetzungen. In einem Abschnitt in weiterer Sprache
steht nur, was diese Sprache sagt, und jeder Teil läuft in der Richtung
seiner Wörter.

**Ein Regionalschlüssel ist ein Kreis, den es gibt** (#349). Die Prüfung vom
10. November sah nur auf die ersten zwei Ziffern, und viele Postleitzahlen
beginnen wie ein Land: Mit „04109“ (Leipzig) galt eine Bremer Warnung als
eigenes Land und Leipzigs eigene als anderswo. `isGermanRegionKey` prüft
jetzt gegen `germanDistrictKeys`, die 401 Kreise der Warnzellentabelle als
Konstante, damit der Filter ein reiner Wert bleibt, den auch der
Hintergrund-Isolate ohne Laden liest. `tool/german_district_keys.py` schreibt
sie aus `assets/dwd_warncells.csv`, `region_key_test` hält beide gleich. Ein
eigener Schlüssel, der keinen Kreis nennt, gilt als keiner, auch wenn
weitere Orte gefolgt werden: Sonst entschieden die allein, und der eigene
Wohnort lag anderswo. Gefolgte Orte, die nichts nennen, zählen nicht, und
das Formular für zusätzliche Regionen weist sie ab.

**Die Schätzung darf sich irren, der Druck nicht** (#351). `pdfCard` hält
eine Karte zusammen, wenn sie nach geschätzten Zeilen passt. 90 Zeichen je
Zeile waren zu viel (mit Noto passen 70 bis 75): Eine Karte mit 24
mittellangen Zeilen galt als 27 Zeilen, war 812 von 728 Punkten hoch, und
das Dokument scheiterte, das 2.9.5 noch gedruckt hatte. Die Schätzung nimmt
60 Zeichen an, und `pdfKeepingCardsTogether` setzt das Dokument einmal neu,
mit jeder Karte fortlaufend, wenn das Zusammenhalten trotzdem an einer Seite
scheitert.

**Eine Entwarnung sagt es in jeder Ansicht** (#367). Manche Absender lassen
in einer Entwarnung die alten Anweisungen stehen: Husums sagte am
11. November noch, das Gebiet zu meiden und die Fenster zu schließen. Die
Details tragen deshalb über dem Text einen Hinweis, dass die Meldung die
Warnung aufhebt (`WarningAllClearNote`), der Abschnitt in weiterer Sprache
ebenso, wo die App diese Sprache spricht (Englisch, Spanisch). Für die
übrigen gibt es kein amtliches Wort, und die App erfindet keines. Wo das
Wort der App-Sprache vor dem Titel steht, fällt das deutsche „Entwarnung:“
weg. Das Banner zeigt drei Zeilen, die Liste der Lagekarte zwei: Mit zwei
und einer blieb von einem übersetzten Titel der Name des Ereignisses, der
Ort fiel weg. Die Abrufe fragen nur gefolgte Kreise, die es gibt, und der
Rahmen für das Nachholen gilt je Durchgang, bundesweit und je Kreis.

### Aus der Übergabe vom 11. November (#368–#372)

**Eine Seite, die den Haushalt ändert, liest ihn selbst** (#368). „Meine
Warnorte“ wird als eigene Seite geöffnet und bekam den Haushalt vom Öffnen
mit. Was dort hinzukam, entfernt oder geändert wurde, war gespeichert, aber
erst nach einem Neustart zu sehen. Die Reiter baut `HouseholdGate` mit jedem
neuen Stand neu, eine geöffnete Seite nicht. `FollowedPlacesScreen` liest
deshalb `householdProfileProvider` und nimmt den übergebenen Wert nur, bis
der da ist.

**Ein Eintrag, der nicht zu lesen ist, kostet nur sich selbst** (#369).
Die Umwandlungen in `BbkClient` liefen über die ganze Liste auf einmal und
außerhalb jeder Fehlerbehandlung. Ein einziger Eintrag ohne `startDate` ließ
den ganzen Abruf scheitern: keine Warnung gespeichert, MeteoAlarm nicht
gefragt. Jetzt wird jeder Eintrag für sich gelesen; einer, der nicht geht,
macht die Quelle unvollständig, und dann endet keine gespeicherte Warnung.
Scheitert BBK ganz, kommt MeteoAlarm trotzdem dran, und der Fehler steht im
Fehlerprotokoll.

**Was nicht geantwortet hat, steht im Status** (#371). Ein Kreis-Dashboard,
das nicht oder nicht ganz antwortete, schützte zwar seine Warnungen vor dem
Beenden (#250), der Abruf galt aber als vollständig. Jetzt ist er
unvollständig, und BBK gilt nicht als aktuell. Ob Warnungen enden, ist davon
getrennt: Die bundesweiten dürfen es weiter, die des Kreises nicht.

**Ein Abruf hinterlässt in jedem Augenblick das Wichtigste** (#373, #491).
Gespeichert wurde erst, wenn die Detailtexte aller neuen Warnungen im Land
gelesen waren, das eigene Kreis-Dashboard kam danach und gemeldet wurde nach
MeteoAlarm. An einem Tag mit 300 neuen Warnungen war ein Hintergrundlauf
unter iOS vorher zu Ende, mit nichts. `WarningPollService.poll` geht jetzt so
vor: alle Listen und Dashboards zugleich; was seinen Ort kennt, sofort
speichern; dann die Detailtexte in Stapeln zu 16, zuerst was den Haushalt
betrifft und was extrem ist, jeweils nach Warnstufe, dann der Rest; zuletzt
MeteoAlarm. Nach jedem Schritt ruft er `onStored`, und beide Aufrufer melden
darüber (`announcePendingWarnings`). Zwei Dinge warten dabei mit Absicht:
Eine neue Warnung, deren Kennung kein Land nennt (DWD-Karte, KATWARN,
BIWAPP), wird erst mit ihrem Detail gespeichert, sonst stünde sie für
Sekunden im Banner des ganzen Landes; reicht die Zeit dafür nicht, ist der
Abruf unvollständig und beendet keine Warnung. Und gemeldet wird eine Warnung
erst, wenn ihr Detail da oder gescheitert ist, denn nur dort steht, ob sie
eine schon gemeldete ersetzt (#395).

**Ein Ordnerabgleich zur Zeit** (#370). `syncNow` galt erst als laufend,
nachdem der Ordnerpfad gelesen war. Rückkehr in die App, Takt und Knopf
konnten so zwei Läufe zugleich starten, die dieselbe Gerätedatei über
dieselbe Zwischendatei schrieben; `leaveFolder` sah den zweiten nicht, und
ein Auftrag zum Neuschreiben nach dem Einschalten der Verschlüsselung ging
verloren. Jetzt ist der Lauf vor dem ersten `await` angemeldet. Eine Anfrage
während eines Laufs wird ein weiterer Lauf danach, mehrere werden einer,
und wer anfragt, wartet auf den Lauf, der seine Anfrage abdeckt.

**Fortgesetzt wird nur dieselbe Datei** (#372). Beim Fortsetzen hängte der
Downloader an, was die Adresse gerade lieferte. War die Datei inzwischen
ersetzt, entstand eine Mischung aus Anfang alt und Ende neu, die als fertig
galt. Neben der Teildatei liegt jetzt `….part.id` mit `Last-Modified` und
starkem `ETag` der ersten Antwort. Weicht die Antwort beim Fortsetzen davon
ab oder beginnt ihr Bereich woanders, fängt der Download neu an. Verglichen
wird selbst statt über `If-Range`: Die Spiegel von Kiwix nennen dieselbe
Datei mit verschiedenen ETags, und mit `If-Range` käme ein großes Archiv nie
über einen Abbruch hinaus. Das Datum zählt vor dem ETag. Ein Server, der
nichts davon nennt, wird wie bisher fortgesetzt.

### Aus der Durchsicht vom 26. November (#388–#412)

#### Warnungen

**Eine Warnung ohne Ort wartet auf ihre Detailseite** (#395). DWD-, KATWARN-
und BIWAPP-Kennungen nennen kein Land. Ohne Detailseite hatte die Zeile
keinen Schlüssel, galt als „betrifft alle“ und ging mit leerem Text an jeden
Haushalt in Deutschland. `pendingNotifications` hält eine solche BBK-Zeile
zurück (`WarningPollService.waitsForItsDetail`), bis das Detail da ist,
längstens `unplacedDetailWait` (30 Minuten ab `updatedAt`). Banner und Liste
zeigen sie in der Zeit schon.

**Ein mehrdeutiger Ortsname macht keine bundesweite Warnung** (#509). Der DWD
nennt bis zu zwanzig Gemeinden und „N weitere“. `statesForAreaNames` verlangte
Einstimmigkeit über gekürzte Namen: Ein „Rimbach“ (Bayern und Hessen) unter
neunzehn bayerischen Gemeinden, und die Warnung blieb ohne Ort. Jetzt zählt
zuerst der volle Name der Tabelle („Stadt Grafenau“ gibt es nur in Bayern),
und ein Name in mehreren Ländern geht mit den übrigen, wenn es ihn auch in
deren Land gibt und die eindeutigen Namen überwiegen. Dass die Zuordnung nichts
versteckt, sichern die Dashboards des eigenen und der gefolgten Kreise, die
jeder Abruf einzeln fragt.

**Nennt eine Warnung Orte in zwei Ländern, gilt sie für beide und nicht für
alle** (#549). Bis dahin blieb sie ohne Ort, und ohne Ort heißt: betrifft
jeden. Am 30.12.2026 waren das drei von dreizehn Wetterwarnungen; eine vor
Sturmböen in Ludwigsstadt meldete sich in Kiel. `statesForAreaNames` gibt
jetzt alle genannten Länder zurück. Ein Name, der in mehreren Ländern
vorkommt und zu keinem der übrigen passt, zählt nur beim DWD für alle seine
Länder (`asListed`): Der schreibt die Namen so, wie sie in der Tabelle stehen.
In den Texten anderer Absender ist „Lauterbach“ das hessische, das die Tabelle
unter diesem Namen nicht kennt, und die Warnung bleibt ohne Ort. Seegebiete
haben in der Tabelle kein Land; `DwdAreas._coasts` gibt ihnen das ihrer
Küste, sonst meldete sich ein Sturm östlich von Rügen in München.

**Ein `regionKey` kann mehrere Orte nennen** (#548), durch Komma getrennt und
sortiert: die Län einer schwedischen Meldung, beide Kreise von „Kreis und
Stadt München“. Nie als Ganzes vergleichen, sondern über `regionKeysOf`
(`warning_region_key.dart`); maßgeblich ist der nächste der Orte. Bis dahin
standen die rund dreißig Paare aus Stadt und Umland, die MeteoAlarm vom DWD
übernimmt, nur unter ihrem Land: In München zählte die Warnung für München als
eine für anderswo in Bayern. `dwd_areas_test` verlangt, dass jeder Kreis, jede
Stadt, jede Gemeinde und jede Insel der ausgelieferten Tabelle einen Kreis
ergibt; schlägt das nach einer neuen Tabelle fehl, fehlt ein Name in
`DwdAreas._otherNames`.

**Die Gebietstabelle wird abseits der Oberfläche gelesen, die Region nur bei
Änderung geschrieben** (#514). `DwdAreas.load` liest die 373 KB in einem
eigenen Isolate, samt den gekürzten Namen: Erst bei Bedarf gerechnet, fielen
sie doch wieder mitten in den Abruf, weil die Listen des DWD auf „und 38
weitere“ enden, was kein voller Name trifft. `WarningRegionStore.save` läuft
bei jedem Abruf und tut nichts, wenn schon genau das gespeichert ist; neu
versiegelt gälte jeder Wert als geändert, und unter Windows und Linux sowie im
mitgenommenen Ordner schreibt das je Wert die ganze Einstellungsdatei samt
Kopie. Verglichen wird, was geschrieben würde, nicht der Filter: Dessen `==`
übergeht die Bezeichnung eines Orts.

**Eine MeteoAlarm-Meldung ist eine Zeile je Gebiet** (#395). Eine
DWD-Meldung nennt im Feed oft Dutzende Gebiete unter einer Kennung, und nach
der Kennung allein gespeichert gewann der letzte Eintrag. Die Zeile heißt
jetzt `<identifier>#<EMMA_ID>` (`meteoAlarmExternalId`;
`meteoAlarmMessageId` liest die Meldung daraus). Gemeldet wird je Meldung
einmal, im Controller wie im Hintergrundlauf: `announcementsFor` nimmt das
Gebiet, das dem Haushalt am nächsten ist, und `announce` verbucht alle
anstehenden Zeilen der Meldung mit ihm. Eine Zeile aus der Zeit davor gibt ihr
`notified` an die Gebietszeilen weiter und endet mit dem nächsten
vollständigen Abruf.

**MeteoAlarm endet auch durch Fehlen im Feed** (#395). Der DWD ersetzt eine
Warnung durch eine Fassung mit neuer Kennung, und die alte verlässt den
Feed. Nur über `expires` beendet, blieb sie neben der neuen stehen, auch
nach einer Herabstufung oder vorzeitigen Aufhebung. Nach einem vollständig
gelesenen Länder-Feed setzt `expireMissingWarnings(countryCode: …)` bei
allem, was in Kraft ist und fehlt, `expires` auf jetzt, und zwar nach dem
Einlesen, damit die neue Fassung die alte noch findet. Ein Feed, der wegen
seines bekannten Stempels nach dem Kopf verlassen wurde, beendet nichts, ein
abgebrochener oder kaputter ebenso wenig. Kehrt eine so beendete Zeile
zurück, gilt ihr eigenes Ende wieder (`revives`, jetzt für beide Quellen).

**Nur ein frischer, ganz lesbarer Feed sagt, was vorbei ist** (#490). Jede
Antwort mit Status 200, die als XML durchging, galt als der Feed, und was
darin fehlte, endete: eine Wartungsseite, ein Feed in einer anderen Fassung
von CAP, ein leerer von vor drei Tagen. `MeteoAlarmClient` verlangt jetzt
`feed` als Wurzel und ein lesbares `<updated>` (sonst `MeteoAlarmNotAFeed`)
und zählt Einträge ohne Kennung oder `cap:sent`. Gibt es welche oder ist der
Bau älter als `meteoAlarmStaleAfter` (drei Stunden, sechs ausgefallene
Bauten), wird gespeichert, was da ist, aber nichts beendet, und der Abruf
ist unvollständig: Außerhalb Deutschlands steht dann nach einer Stunde
„nicht aktuell“, in Deutschland nennt der Status MeteoAlarm. Das bleibt so,
solange der Eintrag im Feed steht, auch wenn derselbe Bau nach dem Kopf
verlassen wird; dafür merkt sich der Stempel, ob der Bau ganz lesbar war
(`feedWasWhole`).

**Eine Aktualisierung derselben Warnung wird nicht noch einmal gemeldet**
(#395). `_prepare` bekommt `predecessors`: Ist einer gemeldet und mindestens
so hoch eingestuft, gilt die neue Zeile als gemeldet. Bei MeteoAlarm ist der
Vorgänger dasselbe `cap:event` für dasselbe Gebiet und Land mit
überlappender Zeit, denn der Feed nennt keinen. Beim BBK nennt ihn CAPs
`references` (`bbkReferencedIds`), und das zählt nur für den DWD
(`bbkIsDwd`), weil eine aktualisierte MoWaS-Warnung neue Anweisungen bringen
kann. Eine Aufhebung (`Cancel`) erbt nichts. Grenzen: Ein umbenanntes
Ereignis („heavy snowfall“ → „snowfall“) gilt bei MeteoAlarm als neu, und
dieselbe DWD-Warnung kommt weiter je Quelle.

**Rückkehr in die App fragt die Feeds, wenn es Zeit ist** (#396). Ein
schlafendes Gerät hat keinen Takt. `WarningSyncController.resumed` liest den
Abrufstand neu und ruft ab, wenn der letzte Versuch, auch einer des
Hintergrundlaufs, älter als `warningForegroundPollInterval` ist.

**Der Abrufstand des Hintergrundlaufs erreicht die offene App** (#396).
SharedPreferences hält je Isolate eine Kopie; `WarningPollStatusStore.load`
und `feedStamp` rufen deshalb zuerst `prefs.reload()` auf. Sonst stand
„veraltet“ über frisch abgerufenen Warnungen, und MeteoAlarm wurde nach
jedem Hintergrundlauf noch einmal ganz gelesen.

**MeteoAlarm wird als UTF-8 gelesen** (#396). `response.body` nimmt ohne
`charset` Latin-1, aus „Lörrach“ wurde „LÃ¶rrach“, und `DwdAreas` fand
keinen Kreis. Gelesen wird mit
`utf8.decode(response.bodyBytes, allowMalformed: true)`.

**Den Warntag gibt es nur in Deutschland** (#396). `WarningDayScheduler`
bekommt das Land des Haushalts und bestellt die Erinnerung anderswo ab.

#### Übersicht und Erste Hilfe

**„Keine Warnung“ nur bei aktuellem Stand, und nie in Grün** (#394).
Lagekarte, Warnungskarte und Notfall-Reiter meldeten Ruhe, ohne nach dem
Alter des Stands zu fragen. Jede Stelle, die das Fehlen einer Warnung
meldet, fragt jetzt `warningFreshness` über `warningPollStatusProvider` und
sagt bei veraltetem oder fehlendem Stand „Warnungen nicht aktuell“ mit der
Zeit des letzten Abrufs; eine geltende Warnung nennt sie trotzdem. Ohne
Warnung ist die Lagekarte neutral (`surfaceContainerHigh`; entschieden in
`home/application/operational_briefing.dart`), und der Notfall-Reiter hat
keinen Haken.

**„Keine Warnung“ sagt nur, wonach die App gefragt hat** (#524). Außerhalb
Deutschlands fragt sie MeteoAlarm, also nur das Wetter, und schrieb trotzdem
„Keine amtliche Warnung“. `warningCoverage(countryCode)` sagt, was die Quellen
eines Landes abdecken, und jeder Satz, der das Fehlen einer Warnung meldet,
kommt aus `QuietWarningWords` (Lampe, Widget, Lagekarte, Warnungskarte, Liste,
Lagebild, Notfall-Reiter, Bereitschaft, Rundgang). `warning_coverage_test`
schlägt an, wenn ein Bildschirm einen dieser Texte direkt nimmt. In der
Warnungsliste steht an der Stelle des NINA-Hinweises, wer dort vor allem
anderen warnt. Eine Adresse in `nationalWarningService` muss am Tag des
Eintrags geöffnet worden sein und der zuständigen Stelle gehören; ohne Beleg
steht der Satz ohne Link (Polen, Tschechien, Irland).

**Schweden hat zwei Quellen, und „keine Warnung“ braucht beide** (#531).
Krisinformation.se liefert die VMA, MeteoAlarm das Wetter, und keine
vertritt die andere: `currentAt('SE')` ist der ältere der beiden Stände und
null, solange eine nie geantwortet hat (`decidingSources`). Darum darf
`WarningCoverage.weatherAndVma` von beiden sprechen, ohne nach dem Abruf zu
fragen. Fällt eine aus, nennt `laggingFeedTexts` sie beim Namen; der Satz über
das BBK gilt nur in Deutschland. Eine VMA endet durch Fehlen in einer ganz
gelesenen Liste, ein unlesbarer Eintrag beendet nichts. Das Län steht als
`SE-<Länskod>` im `regionKey`, bei mehreren mit Komma; nennt ein Gebiet kein
Län, gilt die Meldung für alle. In einem schwedischen Haushalt zählt nur das
Län, ein liegengebliebener deutscher Schlüssel sagt nichts. Testmeldungen
erkennt `KrisinformationClient` an drei festen Zeichen und nicht mehr: Eine
Warnung, die als Test gälte, fehlte allen. Felder, Belege und Bedingungen:
`docs/warning-feeds.md`.

**Liegt der letzte Abruf in der Zukunft, ist die Uhr falsch** (#494). Ein
Rechner mit leerer Pufferbatterie startet nach einem Stromausfall in der
Vergangenheit. Das negative Alter galt als aktuell, und eine laufende Warnung
fehlte im Banner, weil sie „noch nicht begonnen“ hatte. `warningFreshness`
nennt den Stand jetzt veraltet, sobald der Abruf mehr als
`warningClockTolerance` (5 Minuten) in der Zukunft liegt, und jeder Hinweis
nennt die Uhr (`staleWarningsHint`). Für den Beginn einer Warnung nimmt das
Banner dann die Zeit des Abrufs (`warningClock`). Für das Ende gilt weiter
die Uhr: Eine beendete Warnung zu viel ist der kleinere Fehler. Gerechnet
wird in UTC, die Sommerzeit ändert nichts.

**Das Widget stempelt den letzten vollständigen Abruf** (#394). Der
Hintergrundlauf stempelte jeden Versuch, auch ohne Antwort, und ein Tag ohne
Netz hieß „Stand: vor einer Minute“. Der Stempel ist jetzt `currentAt` des
Feeds, der für den Haushalt zählt (`homeWidgetSnapshotAt`), in Ortszeit;
veraltet und ohne Warnung trägt die Lage `stale`. Die nativen Widgets
zeichnen alles außer einer Warnstufe grau. Eine eigene Farbe für `stale`
darf nie Grün sein.

**„Grundlagen angelegt“ muss verdient sein** (#394). Eine einzige Kerze im
Vorrat genügte dafür. Jetzt braucht der Satz eine Vorratslampe auf
„erreicht“ (`supplyStatus`), nichts aus `needsAttention` und eine erledigte
Akku-Prüfung; bis dahin nennt die Karte den nächsten offenen Punkt.
„Bereitschaft öffnen“ öffnet `ReadinessScreen`.

**Die Warnungskarte nennt, was das Banner nennt** (#394). Sie nahm die erste
relevante Warnung nach `sent` und zeigte unter „Extrem: Orkan“ den Frost,
der eine Minute später kam. `overviewWarning` nimmt die erste aus
`bannerWarnings`, sonst die relevanten nach Stufe, Nähe und Alter.

**Der Wissenstest mischt die Antworten** (#400). Die Fragen sind mit der
richtigen Antwort zuerst geschrieben und wurden so gezeigt, und erratene
Runden zählten als Wissen. `knowledgeRound` mischt jede Frage in jeder Runde
neu (`KnowledgeQuestion.withAnswersShuffled`). Die Fragendateien bleiben so,
weil sie sich so gegen die Anleitung prüfen lassen.

**Vorlesen endet, wenn die Stimme endet** (#412). `PlatformStepSpeech.speak`
kehrte mit dem Beginn der Ausgabe zurück, und der Knopf blieb auf „Vorlesen
beenden“. Es wartet jetzt mit `awaitSpeakCompletion(true)` auf das Ende;
`stop` und das nächste `speak` beenden das Warten, weil iOS und macOS eine
abgebrochene Ausgabe nie beantworten. Wer einen Stopp-Zustand zeigt, setzt
ihn zurück, wenn `speak` zurückkehrt, und nur für das eigene Vorlesen (wie
`SpeakWarningButton`).

**Kleinere Punkte** (#412). Die Checklisten-Karte zählt nur Vorsorge-Listen,
wie das PDF seit #290. Die Funk-Seite hat ihre Texte in den ARB-Dateien und
schreibt Frequenzen mit `NumberFormat` der App-Sprache. Ein Kontakt im
Notfallverzeichnis ohne Namen fiel beim Speichern still weg, die Nummer mit
ihm; jetzt verlangt das Formular einen Namen. Der Senden-Knopf des
Lebenszeichens steht unter Name und Nummer, weil er als `trailing` bei
Krisenmodus-Schrift die Zeile sprengte. Ob SMS angeboten wird, fragt
`CheckInScreen` über `defaultTargetPlatform`, damit `large_text_test` den
Knopf auf jedem Rechner auslegt.

#### Karte und Ortung

**Eine Karte aus der App nennt als Gebiet ihre Ringe, nicht die Welt
darunter** (#389). `MapDownloadPlan` nahm die Box über alle Schritte, auch
über die Weltbasis aus `staggeredPlan`, und jede in der App gebaute Karte
nannte die ganze Welt: keine Punkte zur Karte, jeder Ort „in der Karte“,
„nichts gefunden“ statt „außerhalb“. Der Plan nimmt sein Gebiet nur aus den
Ringen (`MapArea.coversWholeWorld`), der Download schreibt es zusätzlich als
`bounds` in die Metadaten. `PmTilesArchive.bounds` nimmt den Kopf, wenn er
eine Region nennt, sonst ein regionales `bounds`, sonst schließt es aus den
Kacheln auf den äußersten Ring: die erste nicht ganz belegte Ebene, nach
unten verfolgt, solange jede Ebene dieselbe Box in doppelter Auflösung hält.
Gelesen werden nur Blätter bis Zoom 12 und höchstens 50.000 Einträge, und
ganz belegt ab Zoom 5 bleibt Welt. Das gilt für eine Weltbasis bis Stufe 4
wie für eine bis Stufe 2 (#503).

**Ein Kartenverzeichnis glaubt seiner Eintragszahl nicht** (#327). Eine Zahl
um 2^27 ließ den Leser bei jedem Start Listen von Gigabyte anlegen, und ein
erster Offset 0 las `offsets[-1]`, ein RangeError, den niemand fing. Die
Grenzen stehen unter „Resource and interaction limits“.

**Wo jemand steht, wird genau gemessen, und eine alte Messung sagt, dass sie
alt ist** (#390). Jede Ortung lief mit `LocationAccuracy.low`, unter iOS und
macOS ein Kilometer genau. Wer wie genau fragt, steht unter „Eine Ortung,
die nicht kommt“. `ReadablePosition.approximateOnly` meldet, wenn das System
der App nur den ungefähren Standort gibt; „Meine Position“ nennt dann die
Einstellung statt „draußen noch einmal messen“. Ist die Messung älter als
`ReadablePosition.staleAfter`, sagt die SMS „Position von hh:mm“
(`takenAtLabel`), die Listen sagen „an der Position von hh:mm“ statt „hier“,
und der Weg zum Treffpunkt bietet „Neu messen“ an. Ein Höchstalter für den
Rückfall gibt es weiter nicht: Eine gekennzeichnete alte Position ist mehr
wert als keine.

**Eine neue Schutzraumsuche zeigt ihre eigene Box oder nichts** (#404). Mit
beiden Diensten gestört blieben nach einem Wechsel von Radius oder Ort die
alten Treffer stehen, mit Entfernungen ab dem neuen Mittelpunkt.
`ShelterListing.startingWith` beginnt jede Box mit ihrem eigenen
Zwischenspeicher oder leer, `after` ersetzt nur, wo eine Quelle geantwortet
hat. Eine gespeicherte Defibrillator- oder Notfallpunktsuche per Standort
heißt „an der gespeicherten Position“ (`nearbyPlaceLabel`). Die Sirenenkarte
nennt die Sirene, von der die Antwort kommt
(`EmergencyPointSearch.audibleSiren`), und sagt, wenn eine andere näher
steht.

#### Wissen und Downloads

**Die Volltextsuche ordnet wieder nach Relevanz** (#391). Der kompakte Index
vom 23. September (`detail=none`) weiß nur, ob ein Wort vorkommt, nicht wie
oft: Jeder bm25-Rang war 0, und `ORDER BY rank LIMIT 30` gab dreißig Treffer
in URL-Reihenfolge. Neue Indizes behalten die Positionen und tragen
`fts5-ranked-v3`; ohne Artikellängen fehlt bm25 nur die Längennormierung.
Ein Index in `fts5-terms-v2` sucht weiter, `ranksResults()` sagt nein, und
die Index-Karte bietet den Neuaufbau an. `titleMatchesFirst` stellt Treffer
voran, deren Titel die Suche ist oder alle ihre Wörter enthält, verglichen
wie der Index vergleicht. Wer das Layout ändert, schreibt ein neues Format
in `index_state` und legt fest, welche alten als veraltet gelten.

**Unter Android ersetzt ein fehlendes Bild nicht mehr den Artikel** (#407).
`onHttpError` kommt für jede Ressource und ohne Angabe des Hauptframes; der
404 eines Bildes zeigte die Fehlerseite. Die Artikelansicht führt die Seite,
die gerade lädt, und `isPageHttpError` lässt nur deren Fehler gelten (ohne
Fragment, Pfad dekodiert). WebKit meldet nur die Navigation selbst.

**Ein Indexlauf endet mit seinem Archiv** (#407). Wurde das Archiv neu
geöffnet, las ein laufender `buildIndex` aus dem geschlossenen Leser weiter,
zählte jeden Fehler als unlesbaren Artikel und endete mit `markComplete`.
Jetzt beendet `ZimArchive.isClosed` den Lauf, ebenso acht unlesbare Cluster
in Folge (eine abgezogene Platte); der nächste setzt an, wo die Fehler
begannen. Gezählt wird in Clustern, damit ein einzelner defekter Cluster mit
hunderten Artikeln den Index nicht für immer aufhält. Als vollständig
markiert nur ein Lauf, der bis zum Ende gelesen hat, und einer mit
geschlossenem Archiv schreibt keinen Index-Zustand mehr. Ein unverändert
erneut gewähltes offenes Archiv (`_isStill`) wird nicht neu geöffnet.

**Die Titelsuche fragt mehrere Schreibweisen und liest Version 5 nach
Namensraum und Titel** (#407), siehe die Invariante zur ZIM-Titelsuche.
Vorher fand sie keine klein geschriebenen Titel (iFixit, Stack Exchange,
zimit), und in Version 5 landete die Binärsuche für späte Wörter bei den
Bildern in `I`. Gesucht wird in den Namensräumen `A` und `C`, die die
Reihenfolge wirklich enthält.

**Ein Archiv, das Windows offen hält, wird vor dem Ersetzen geschlossen**
(#408). Windows benennt nicht auf eine offene Datei um, und das offene
Archiv noch einmal herunterzuladen scheiterte jedes Mal am Umbenennen.
`ArchiveDownloader.download` ruft `beforeReplace`, kurz bevor die fertige
Datei eine gleichnamige ersetzt; über `onReplacing` schließt die
Wissensbibliothek das Archiv, wenn es diese Datei ist (`release`). Es bleibt
ausgewählt und öffnet sich mit der neuen Datei wieder.

**Der Index eines entfernten Archivs wird erst geschlossen, dann gelöscht**
(#408). Unter Windows scheiterte das Löschen der offenen Index-Datei still,
und Gigabyte blieben liegen. `deleteFor` schließt zuerst (`close` ist
idempotent), und die Bibliothek löscht erst nach dem Wegwechseln. Beim Start
löscht `deleteAllBut` Index-Dateien ohne Archiv, aber nur
`preppsuite_knowledge(_<hex>).sqlite` samt Journalen, keine offene, nichts
während einer Verschlüsselungsumstellung und nichts, wenn
`libraryIsReadable` nein sagt: Eine unlesbare Bibliothek liest sich als
leer.

**Die Teildatei eines ersten Downloads ist nicht mehr im iCloud-Backup**
(#408). `excludeFromBackup` lief vor dem Anlegen der `.part`, und
`StorageBridge.swift` antwortet für eine fehlende Datei still mit false. Die
Teildatei wird jetzt vor dem ersten Byte angelegt und markiert.

**Der Relinker schreibt nach seiner Zeitgrenze nichts mehr** (#408).
Die Zeitgrenze aus #302 setzte `Future.timeout`, und das beendet nur das
Warten: Der Lauf ging weiter und schrieb Karte und Bibliothek im Stand
seines Beginns über die Änderungen der App. `FileRelinker.run(stopped:)`
fragt vor jedem Schreiben, und
`relinkMovedFiles` setzt das Signal mit einem Timer, der vor dem Timeout
angelegt wird und deshalb vor ihm auslöst.

**Der Ausweichleser behält, was in Tabellenzellen steht** (#408). Absätze,
Listen und Bilder in Zellen fielen weg, und `querySelectorAll('tr')` mischte
die Zeilen innerer Tabellen in die äußere. Jetzt werden die Blöcke einer
Zelle ihre Zeilen, ein Bild steht als Alt-Text, eine innere Tabelle als
Textzeilen, und gelesen werden nur die eigenen Zeilen der Tabelle.

#### Verschlüsselung, Sicherung und mitgeführter Ordner

**Ein Lesefehler des Schlüsselspeichers sperrt den Haushalt nicht für
immer** (#393). Die Reparatur einer abgebrochenen Umstellung speicherte
`recoveryRequired`, wenn der Schlüssel gerade nicht lesbar war, und kein
Start prüfte das wieder; „Neu einrichten“ löschte dann den Schlüssel, der
die Dateien geöffnet hätte. Jetzt wird `recoveryRequired` nie gespeichert
(ein gespeichertes aus 3.0.3 gilt als `encrypted`), und jeder Start fragt
den Schlüssel neu. „Neu einrichten“ hebt einen lesbaren Schlüssel unter
`….key.v1.locked-<Stempel>` auf, mit dem Stempel der beiseitegelegten
Dateien, und nimmt ihn vom alten Namen erst, wenn die Kopie lesbar ist. Eine
neue Installation nimmt einen vorhandenen gültigen Schlüssel, statt ihn zu
ersetzen.

**Ein Umstellungsrest ohne seine Datenbank führt in die Wiederherstellung,
nie in einen leeren Haushalt** (#393). Scheiterte die Rückbenennung
`.plaintext-recovery` → Datenbank (unter Windows etwa an einem
Virenscanner), legte der Start eine leere Datenbank an, und die nächste
Umstellung löschte die Sicherungskopie. Ein Rest ohne Datenbank daneben wird
jetzt auch ohne die Marke `migrating` repariert; geht das nicht, ist der
Zustand `recoveryRequired`. Solange eine `.plaintext-recovery` da ist,
beginnt keine Umstellung, und `_encryptFileSync` bricht ab, bevor es etwas
anfasst.

**Die Datenbanken des Haushalts sind `chacha20`, und ein Wechsel, der
scheitert, sperrt niemanden aus** (#419). Bis 3.0.3 verschlüsselte die App
mit `aes256cbc`, ohne Prüfzeichen je Seite (siehe „Verschlüsselung im
Ruhezustand“). Der erste Start danach verschlüsselt jede Datenbank in
`_databaseBaseFiles` außer den Wissensindizes neu (`_upgradeCipher`):
`VACUUM INTO` nach `<Datei>.rekeying` mit Schlüssel und alter Chiffre, dort
`PRAGMA cipher = 'chacha20'` und `PRAGMA rekey` mit demselben Schlüssel.
Die Kopie muss `chacha20` im Kopf tragen, `quick_check` bestehen und
`user_version`, Schema und jede Zeile des Originals halten, und ins
Original darf seit der Kopie nichts geschrieben worden sein. Dann wird das
Original zu `<Datei>.aes256cbc-recovery`, die Kopie bekommt den Namen, und
das Original geht erst, wenn die neue Datei unter ihrem Namen aufgeht.
Scheitert ein Schritt davor, bleibt das Original in Gebrauch, der Fehler
steht im Fehlerprotokoll, und der nächste Start versucht es wieder. Ein
Abbruch lässt höchstens eine Kopie neben ihrer Datenbank (wird gelöscht),
das Original allein unter dem Wiederherstellungsnamen (bekommt den Namen
zurück, `_settleCipherUpgrade`) oder neue Datei und Original (das Original
geht, sobald die neue Datei `quick_check` besteht, sonst bleiben beide).
Nur ein Zurückbenennen, das scheitert, führt nach `recoveryRequired`, und
„Erneut versuchen“ holt es nach. Die Wissensindizes behalten `aes256cbc`,
bis sie neu gebaut werden. Tagessicherungen von vorher bleiben `aes256cbc`
und lassen sich zurückspielen; der nächste Start stellt die Datei dann
wieder um. Ältere Versionen öffnen eine umgestellte Datei nicht mehr.

**Ein mitgeführter Ordner richtet sich nach seinen Dateien, nicht nach dem
Schlüsselspeicher des Rechners** (#392). Installation und mitgeführte
Fassung auf einem Rechner teilen Modus und Schlüssel. So entstanden auf dem
Stick Dateien, die nur dieser Rechner öffnet, ein vom Ordner geschriebenes
`plaintext` ließ die Installation ihren nächsten Haushalt unverschlüsselt
anlegen, und „Neu einrichten“ im Ordner löschte den Schlüssel der
Installation. `_initializeCarried` liest aus dem Schlüsselspeicher nur noch
den Schlüssel und schreibt nichts. Der Ordner ist Klartext, solange keine
seiner Datenbanken verschlüsselt ist; was eine frühere Fassung dort
verschlüsselt hat, öffnet der Schlüssel dieses Rechners (`encrypted` nur für
Dateien, die es schon sind: `_isEncryptedFileSync`), sonst gilt
`recoveryRequired`. Neue Dateien entstehen immer im Klartext, und was 3.0.3
versiegelt in den Ordner kopiert hat, schreiben `PrivatePreferences` und
`PhotoVault` entsiegelt zurück.

**Die Übernahme in einen mitgeführten Ordner geschieht einmal, ganz oder gar
nicht und unverschlüsselt** (#392). Bisher kopierte jeder Start, was dem
Ordner fehlte, auch Fotos eines fremden Haushalts, ein Journal neben die
Datenbank des Sticks und verschlüsselte Dateien, die nirgends sonst
aufgehen. `takeOverInstallation` (`portable_takeover.dart`) läuft, bevor
etwas den Ordner öffnet, und nur, wenn er weder Datenbank noch Einstellung
hat. Zusammengestellt wird in `.preppsuite-uebernahme` mit der Marke
`vollstaendig` zuletzt, dann wird eingeräumt, `preppsuite.sqlite` zuletzt;
eine vollständige Zusammenstellung räumt der nächste Start zuerst ein.
Datenbanken gehen durch `copyDatabaseAsPlaintext`: `VACUUM INTO` behält die
Verschlüsselung, danach folgen `PRAGMA rekey = ''` und ein Vergleich der
Zeilenzahlen, nie ein Journal. Ohne lesbaren Schlüssel oder mitten in einer
Umstellung wird nichts übernommen; das steht unter `portableTakeover.v1`,
und die Karte „Datenordner“ sagt es. Die Installation wird nur gelesen, ihre
Datenbank aber lesend und schreibend geöffnet, damit SQLite ein heißes
Journal zurückrollt wie bei ihrem nächsten Start. In der mitgeführten
Fassung sucht `resolvePhotoPath` ein Foto nur nach seinem Namen im eigenen
Fotoordner: Der gespeicherte absolute Pfad war auf demselben Rechner die
Datei der Installation, und „Haushalt löschen“ auf dem Stick löschte sie
mit. Der Umzug aus dem Dokumentenordner nimmt ein Journal nur mit seiner
Datenbank mit.

**Ein mitgeführter Ordner hat keine App-Sperre** (#392). Der Prüfwert der
Sperre liegt im Schlüsselspeicher, den beide Fassungen auf einem Rechner
teilen: Die Sperre der Installation sperrte den Stick, eine dort gesetzte
sperrte ihn auf jedem anderen Rechner, und „Neu einrichten“ oder „Sperre
zurücksetzen“ im Ordner löschte den Prüfwert der Installation. Ihn in den
Ordner zu legen, wurde verworfen: Die Daten dort sind absichtlich
unverschlüsselt, und der Ordner bekäme einen Passphrase-Hash, den jeder
offline raten kann. Mitgeführt gilt `AppLockStore.available == false`: keine
Sperre, kein Zugriff auf den Schlüsselspeicher, und eine Marke
`appLockConfigured.v1` im Ordner zählt nicht.

**Ein beschädigter Block kostet in Format 3 nur seine Datei** (#405).
Scheiterte die Authentifizierung eines Blocks, gab `copyEntry` mitten im
Eintrag auf, `nextEntry` las eine Blocklänge als Kennung, und alles danach
war verloren, auch die schon gelesenen Fotos des Stapels. Jetzt springt der
Leser an den Anfang des Eintrags zurück und überspringt ihn samt Anhang, und
die Datei steht in `failed`. Ein beschädigtes Längenfeld oder eine
abgeschnittene Datei beendet die Wiederherstellung weiterhin: Die Längen
sind nicht authentifiziert.

**Eine Tageskopie nimmt den Platz der Datenbank erst ein, wenn sie fertig
und geprüft danebenliegt** (#497). `DatabaseSnapshots.restore` benannte zuerst
die beschädigte Datenbank um und kopierte dann; scheiterte die Kopie an einem
vollen Datenträger, lag unter dem Namen nichts mehr, und „Erneut versuchen“
legte einen leeren Haushalt an. Jetzt: Kopie nach `<Datei>.restoring`,
`flush`, `opensCleanly`, dann `<Datei>` und ihre Journale nach
`.damaged-<Stempel>`, zuletzt die Kopie unter den Namen. Die Datenbank geht vor
ihren Journalen und kommt nach ihnen zurück: Fehlt sie, während eine
`.damaged-<Stempel>` da ist, wurde ein Zurückholen unterbrochen
(`strandedDamagedDatabase`). Zurückgestellt wird das nur beim Start, mit der
Sperre für sich allein, und von „Erneut versuchen“ (`putBackDamagedDatabase`);
ein Hintergrundlauf sieht ein laufendes Zurückholen genauso und öffnet nichts.
`LocalDatabaseEncryption.open` legt in diesem Zustand keine Datenbank an. „Neu
einrichten“ nimmt auch `.damaged-` mit beiseite, sonst holte der nächste Start
sie als Haushalt zurück. Wer Dateien so ersetzt, nimmt `durable_files.dart`:
`flushFile` und `renameOver`, das unter Windows wartet, solange ein
Virenscanner die Datei offen hat.

**Die Tageskopie wird stündlich gefragt, nicht einmal je Start** (#544).
`DatabaseSnapshotScheduler` fragte eine halbe Minute nach dem Start und
verschluckte jeden Fehler; ein offener Rechner hatte nach einer Woche eine
Kopie, ein voller Datenträger keine, und beides kam erst heraus, wenn die
Datenbank beschädigt war. Jetzt fragt er stündlich und nach dem Zurückkommen,
wenn die letzte Frage über eine Stunde her ist (Timer stehen, solange ein
Telefon die App anhält). Ob eine Kopie fällig ist, entscheidet weiter
`takeIfDue`. Den Stand hält `dailyCopyProvider`; gewarnt wird nur nach einem
**gescheiterten** Versuch und erst, wenn die neueste Kopie drei Kalendertage
alt ist: Ein Gerät aus der Schublade hat auch eine alte Kopie, und ihm fehlt
nichts. Derselbe Fehler steht einmal im Fehlerprotokoll, nicht stündlich.

**Kopien „aus der Zukunft“ altern heraus, sie fallen nicht auf einmal weg**
(#547). Ein Stempel mehr als einen Tag voraus (#474) heißt: Damals ging die
Uhr falsch, oder sie tut es jetzt. Fällt die Uhr nach einer leeren
Pufferbatterie um Jahre zurück, sind gerade die „zukünftigen“ die guten.
`takeIfDue` verglich sie als `File`-Objekte, die nie gleich sind, und löschte
alle sieben und die neue dazu. Jetzt stehen sie in `list()` hinter allen
anderen und machen einzeln Platz, eine je neuer Kopie; für „ist eine fällig“
zählen sie weiter nicht. `File` nie mit `contains` oder `==` suchen, sondern
den Namen.

**„Sicherung prüfen“ misst das Alter der Sicherung, nicht den Zeitpunkt der
Prüfung** (#406). Eine Sicherung von vor einem Jahr gab die Umstellung für
24 Stunden frei. `LocalEncryptionReadinessStore` speichert jetzt, wann die
geprüfte Sicherung geschrieben wurde (`localEncryptionBackupWrittenAt.v1`);
eine ältere als 24 Stunden wird mit ihrem Datum abgewiesen.

**Und sie liest die Sicherung bis zum Ende** (#543). Bis 3.3.1 öffnete die
Prüfung die Zeilen und zählte die Dateien aus ihrer Liste; eine in der Mitte
abgeschnittene Sicherung oder ein gekipptes Bit in einem Foto galt als
geprüft und gab die Verschlüsselung frei. `BackupService.check` liest jeden
Eintrag gegen seinen Anhang (Länge und SHA-256), ohne etwas zu schreiben
(`checkBackupFiles`, gleicher Weg wie `restoreBackupFiles`), und unterscheidet
**beschädigt** (Inhalt passt nicht, oder die Datei bricht vorher ab) von
**nie enthalten** (gelistet ohne Inhalt: war schon beim Schreiben nicht
lesbar, wurde da gemeldet und spricht nicht gegen die Sicherung).
Seit #552 kostet eine Stelle, die der Datenträger nicht mehr hergibt, nur die
Datei, in der sie liegt, beim Prüfen und beim Wiederherstellen: `readEntry`
behandelt den Lesefehler wie einen beschädigten Block und springt weiter. Die
Längen zwischen den Blöcken braucht es dagegen; scheitert schon deren Lesen,
ist der Datenträger weg, und der Lauf bricht mit dem Fehler ab. Inhalte unter
einer Nummer, die nicht oder schon einmal in der Liste steht, machen aus
„nie enthalten“ ein „beschädigt“ (`BackupFilesCheck.unlisted`). Nummern, die
gelistet sind, deren Art diese Fassung aber nicht kennt, zählen nicht dazu
(`OpenedBackup.otherFiles`).
`OpenedBackup.fileListUnreadable` trennt eine beschädigte Liste von einer
leeren; auch das Wiederherstellen sagt es. Nur `BackupCheck.isSound` darf
`recordIfRecent` aufrufen. Wer dem Umschlag einen Abschnitt hinzufügt, prüft
ihn in `check` mit.

**„Haushalt löschen“ nimmt die beiseitegelegte beschädigte Datenbank und die
Foto-Prüfsummen mit** (#406). `preppsuite.sqlite.damaged-<Stempel>` aus
`DatabaseSnapshots.restore` ist der ganze alte Haushalt,
`photoContentHashes.v1` nennt jedes Foto; beides überlebte das Löschen.
`DatabaseSnapshots.clear()` löscht die beschädigten Kopien samt Journalen
(was „Neu einrichten“ als `.locked-` beiseitelegt, bleibt), und
`PhotoContentIndex.clear()` leert Speicher und Eintrag. `takeIfDue` lässt
nach einer gescheiterten Kopie keine `.part` zurück.

#### Gemeinsamer Ordner und Übergabe

**Wer einen Haushalt verlässt, vergisst, dass er dessen Ordnerdatei
geschrieben hat** (#397). Die Marke
`sharedFolderVersion2:<Haushalt>:<Gerät>` in `sync_state`, mit der ein Lauf
die eigene Datei überspringt, überlebte einen Umzug. Kam ein Gerät, das
allein mit Haushalt B in einem Ordner war, nach einem Umzug zu A dorthin
zurück, übersprang es seine Datei und schrieb den fast leeren Stand über die
einzige Kopie von B. Jetzt löscht `adoptHouseholdId` die Marken von `from`
und `to` und `deleteHouseholdData` alle `sharedFolderVersion2:%`. Ohne Marke
liest der nächste Lauf die eigene Datei zuerst.

**Die eingebauten Checklisten werden nie neben einem Umzug geschrieben**
(#397). Bei der Ersteinrichtung schrieb `HouseholdGate` die Listen, ohne zu
warten, und „Ordner beitreten“ zog das Profil währenddessen um. Was danach
geschrieben wurde, blieb unter der alten Kennung, unsichtbar für Abgleich,
Zählung und „Haushalt löschen“, und der Seeder übersprang die Liste fortan.
Jetzt kommen `moveInto`, `forHousehold` und `forget` der Reihe nach dran
(`HouseholdTurns`, ein eigener Provider, weil der Controller bei jedem
Neuaufbau neu entsteht). Der `ChecklistController` schreibt jede Zeile unter
seinem eigenen Haushalt, nicht unter dem der Zeile: Eingebaute Zeilen werden
nur nach ihrer Liste gefunden, eine unter alter Kennung sah aus wie jede
andere.

**Ein bei der Einrichtung vergessenes Profil nimmt seine unberührten Listen
mit** (#397). Scheiterte der Beitritt, vergaß `forget()` das Profil und ließ
seine eingebauten Listen liegen, die der nächste Seeder übersprang. Jetzt
löscht `forget()` die eingebauten Zeilen der Kennung, die noch auf
`ChecklistSeeder.seededAt` stehen (`deleteUntouchedChecklistRows`). Eine
geänderte Zeile bleibt mit ihrer ganzen Liste: Der Seeder schreibt die
Zeilen einer Liste nur, wenn die Liste fehlt.

**Eingebaute Zeilen unter einer fremden Kennung werden die des aktuellen
Haushalts, mit ihrem Stand** (#397). Eingebaute Listen und Zeilen haben in
jedem Haushalt dieselbe Kennung, eine Datenbank hält sie also einmal. Der
Seeder übernimmt zuerst jede solche Zeile unter einer anderen Kennung
(`adoptChecklistRows`) und schreibt dabei nur `household_id` und `dirty`,
nie `updatedAt`: Eine unberührte Kopie verliert gegen jede Änderung
anderswo, ein Haken darauf reist als Änderung. Zeilen eines anderen
Haushalts gibt es sonst nur zwischen dem Merge einer QR-Kette oder Übergabe
und dem Umzug danach, und dann läuft der Seeder nicht, weil er über
`forHousehold` läuft.

**Ein Vorratseintrag, der nicht reisen kann, sagt, welcher er ist** (#397).
`readHouseholdSnapshot` lehnt einen Haushalt mit einem lebenden ungültigen
Eintrag ab. Der Ordnerabgleich meldete das alle zwei Minuten als Fehler, der
sich von allein erledige, und die Ordnerwahl warf ungefangen. Jetzt wirft es
`InventoryNeedsCorrection` mit den Namen (eine `InvalidInventoryNumbers`),
der Ordnerlauf meldet `SharedFolderSyncError.invalidRows`, und die Karte
sagt, dass dieses Gerät bis zur Korrektur nichts schreibt, aber weiter
empfängt.

**Eine beschädigte Gerätedatei kostet nur sich, auch ohne Schlüssel**
(#399). Eine Ganzzahl `1e400`, eine Datei über 64 MiB oder ein Lesen über
eine Minute ließ jeden Lauf auf jedem Gerät scheitern, Größe und Zeit schon
vor der Siegelprüfung. `_int` nimmt nur endliche Zahlen, und
`readDeviceFile` beantwortet `InputTooLarge` und `TimeoutException` mit
„fehlt“. Eine Zeile mit `updatedAt` außerhalb von 1970 bis 9999 wird
verworfen (`rowVersion`), weil sie am Ende des `DateTime`-Bereichs
unbearbeitbar wäre: Jedes Schreiben stempelt die gespeicherte Sekunde plus
eins. Die Grenze ist fest, damit alle Geräte gleich entscheiden.

**Eine versiegelte Gerätedatei wird gepackt, aber nur, wenn alle anderen das
lesen** (#500). Jede Änderung schreibt die ganze Datei, 507 KB bei 300
Artikeln; ohne Einrückung sind es 383, mit gzip vor dem Versiegeln 35.
`encryptForFolder(…, packed: true)` setzt `zip: gzip` in den Umschlag und
bindet es über die AAD, damit niemand ohne Schlüssel das Feld setzt oder
wegnimmt. `v` und `alg` bleiben: Einen Umschlag, den eine Fassung bis 3.1.0
nicht erkennt, hielte sie für Klartext und böte ihn zum Löschen an. So
scheitert dort nur das Siegel, und sie überspringt die Datei. Ein unbekanntes
`zip` ist aus demselben Grund versiegelt und unlesbar, nicht Klartext.
Entpackt wird mit `gunzipBounded` bis `maxSnapshotBytes`, und mehr wird auch
nicht gepackt. Packen ist ein Schalter nur für Gerätedateien: Übergabe,
Sicherung und Einstellungsspeicher nehmen dieselbe Funktion ungepackt.

**Wer Gepacktes liest, sagt es in seiner Gerätedatei** (#500), mit
`DeviceSnapshot.reads` im versiegelten Inhalt; `version` bleibt 1, weil eine
höhere jede ältere Fassung aussperrte. `_PackedReaders` sammelt je Lauf drei
Antworten: ja, nein, unbekannt. Gepackt wird nur, wenn mindestens ein anderes
Gerät da ist und alle ja sagen. Ein Nein schreibt die eigene gepackte Datei
sofort ungepackt neu; ein Unbekannt (nie geöffnet, Klartext) verhindert nur
das nächste Packen, sonst schriebe ein halber Download die Datei hin und her.
Dafür merkt sich `_applied` die letzte Antwort jeder Datei. Nur um zu packen,
wird nie geschrieben. Die eigene Datei einer Fassung bis 3.1.0 wird dagegen
einmal neu geschrieben (`_hidesThatItReadsPacked`), sonst hielte ein
aktualisiertes Gerät, an dem sich nichts ändert, alle anderen auf.
`test/features/sharing/version_3_1_0.dart` ist die Leselogik jener Fassung und
wird nicht nachgezogen. Wer das Format noch einmal ändert, braucht einen
neuen Wert in `reads`, nicht ein neues `v`.

**Jede Seite einer Übergabe spricht nur für sich** (#399). Keine Seite weiß,
was die andere aufgenommen hat; „schon auf demselben Stand“ hieß nur, dass
hier nichts ankam. Beide nehmen jetzt `handoverResultText`, der nur sagt,
was auf diesem Gerät ankam.

**Die Frage nach zwei Haushalten zählt Einträge, keine Zeilen** (#399).
`DeviceSnapshot.rowCount` zählte eingebaute Checklistenzeilen und
Löschmarken mit, rund 230 für einen leeren Haushalt. `countOwnEntries` zählt
lebende Zeilen ohne eingebaute Listen und ohne Zeilen auf
`ChecklistSeeder.seededAt`, direkt aus den Tabellen, damit ein Eintrag, der
nicht reisen kann, die Frage nicht verhindert.

**Ein gescanntes Nachbarschaftsangebot hat auf jedem Gerät des Haushalts
dieselbe Kennung** (#399). Zwei Telefone, die denselben Aushang filmten,
machten mit zufälligen Kennungen zwei Zeilen daraus. Die Kennung ist jetzt
eine UUIDv5 aus Haushalt, Art, Text, Kontakt und Tag
(`NeighbourOfferController.receivedOfferClientId`); ihr Namensraum darf sich
nie ändern. Wird ein gelöschtes Angebot wieder gefilmt, setzt der Empfang
`deletedAt` ausdrücklich auf null, weil ein Update ungenannte Spalten stehen
lässt.

**„Ersetzen“ nimmt die Fassung des anderen Haushalts, auch bei geteilten
Kennungen** (#341). Eingebaute Checklistenzeilen haben in jedem Haushalt
dieselbe `clientId`, und QR-Kette und Übergabe führten beim Ersetzen erst
zusammen und verwarfen danach die eigenen Zeilen: Gewann die eigene Fassung,
fehlte die Zeile danach ganz. Jetzt löscht
`applyHouseholdSnapshot(…, replacing: true)` in derselben Transaktion vor
dem Merge die Zeilen anderer Haushalte, deren Kennung der Snapshot bringt
(`deleteRowsGivingWay`). Der Ordnerweg verwirft vor dem Zusammenführen,
aber erst, wenn sich der Ordner hier öffnen und ein Stand des anderen
Haushalts lesen ließ (#313).

#### Vorrat

**Eine Packung, die nicht länger reicht als die Vorlaufzeit, erinnert am
Morgen nach der Zählung** (#401). Lag der Tag für das neue Rezept vor dem
Zähltag (20 Tabletten, 2 am Tag, 14 Tage Vorlauf), war er beim Planen immer
vorbei, und es kam nie eine Erinnerung. Geplant wird jetzt frühestens für
den Tag nach der Zählung (`countedOn` + 1, 9 Uhr), gerechnet von der Zählung
aus, nicht von „jetzt“, damit jedes Neuplanen denselben Zeitpunkt ergibt und
die Erinnerung genau einmal kommt.

**Nährwerte, die 100 g nicht fassen können, werden abgewiesen** (#402). Die
Grenzen stehen unter „Nutrition figures are stored exactly as the label
prints them“; ohne sie hoben Packungswerte im 100-g-Feld Reichweite,
Vorratslampe und Autarkie. Scheitern nur die vier Nährstoffe zusammen, lässt
ein Scan alle vier leer. `validInventoryNumbers` prüft die Grenze bewusst
nicht, sonst fielen gespeicherte Zeilen und die anderer Geräte als
fehlerhaft aus dem Vorrat.

**Schreiben im Vorrat geht von der gespeicherten Zeile aus** (#403).
`deleteItem`, `consumeQuantity`, `markCharged` und `countInMeasure`
schrieben die Kopie, mit der Formular oder Dialog geöffnet wurde, über eine
inzwischen abgeglichene Änderung, und nach „Rückgängig“ war die fremde
Änderung überall weg. Sie lesen die Zeile jetzt in der Transaktion
(`_stored`), wie `bookPurchases` und `restoreItem`; die übergebene Zeile
nennt nur die Kennung. `countInMeasure` lässt eine Zeile in Ruhe, die nicht
mehr in der gefragten Packung zählt, sonst nähme es Gramm mal Dosengröße.
Nur `updateItem` schreibt, was das Formular zeigt -- auch Strichcode und
Produkt-ID: null heißt dort „entfernt“, nicht „wie gespeichert“ (#473).
Sonst kam ein im Formular gelöschter Fehlscan beim Speichern zurück, und
„Per Scan abbuchen“ fand weiter den falschen Artikel.

**Der Rest in Packungen ist der Rest** (#472). Der Abbuchen-Dialog
schreibt Packungen mit drei Stellen, also auch seinen Vorschlag für den
Rest: 260 g in Gläsern à 370 g sind „0,703“, zurückgelesen 260,11 g, und
das lehnte er als mehr als den Bestand ab; abgerundet („0,333“ von 100 g
in 300-g-Packungen) blieb ein Krümel, der die Zeile nicht aufgebraucht
sein ließ. Eine Menge, die höchstens eine halbe letzte Stelle einer
Packung (`size * 5e-4`) vom Bestand abweicht, ist der Bestand; der
Wechsel auf die Einheit zeigt dann ihn.

**Die Akku-Prüfung des Haushalts ist am Ortstag fällig** (#403).
`ChargeCheck.dueAt` baute das Datum aus den UTC-Feldern, und eine Prüfung um
00:30 MEZ war einen Tag zu früh fällig. Gerechnet wird jetzt von
`lastChecked.toLocal()` aus.

**Eine Tabellenzelle im PDF hält höchstens 200 Zeichen** (#403). pdf 3.13
teilt keine Tabellenzeile, und die Prüfung, mit der `MultiPage` bei einem
nie passenden Widget aufhört, steht in einem `assert`: Eine lange
Hausrat-Notiz ließ im Release-Build dieselbe Seite endlos neu setzen, und
die App hing; nur in Tests wirft es. `pdfCell` (`pdf_blocks.dart`) setzt
eine Zelle einzeilig und kürzt nach `pdfCellCharacters`; die Hausratliste
druckt das Gekürzte unter der Tabelle des Raums. Jede neue
`TableHelper`-Tabelle mit Freitext nimmt `pdfCell`.

**Der Verbrauchsdialog nimmt nur endliche Mengen** (#403). `double.tryParse`
liest „NaN“, und NaN besteht jede Prüfung, weil kein Vergleich wahr ist.
Gelesen wird mit `readNonNegativeNumber`.

#### iOS und macOS nativ

**Der Schlüsselbund ist unter iOS ab der ersten Entsperrung lesbar** (#388).
Mit der Vorgabe des Plugins (nur bei entsperrtem Gerät) hatte die
Hintergrundaufgabe auf dem gesperrten Telefon keinen Datenschlüssel und
damit keine Warnung. `appSecureStorage` schreibt unter iOS mit
`first_unlock`, nicht `_this_device`, damit eine verschlüsselte Sicherung
den Schlüssel auf ein neues Telefon mitnimmt; macOS bleibt bei der Vorgabe.
flutter_secure_storage_darwin 0.3 ändert die Zugänglichkeit eines
vorhandenen Eintrags nicht (sie filtert jede Abfrage, ein zweiter Eintrag
scheitert mit -25299). Deshalb verschiebt `moveKeychainToFirstUnlock` jeden
Eintrag einmal über eine zurückgelesene Kopie
(`preppsuite.keychainMove.copy.<Schlüssel>`) und setzt zuletzt
`preppsuite.keychainMove.done.v1`. Dabei gilt:

- Die Verschiebung läuft nur unter iOS in `main()`, vor allem, was den
  Schlüsselspeicher liest, nie bei gesperrtem Gerät
  (`isCupertinoProtectedDataAvailable`) oder im Hintergrund-Isolate, und
  jeder Start versucht es, bis sie fertig ist.
- Ein Lesen ohne eigene Optionen findet den Eintrag in jeder Zugänglichkeit
  und, wo er fehlt, seine Kopie; der Datenschlüssel ist in jedem Augenblick
  lesbar, auch nach einem Abbruch. Ein Löschen nimmt die Kopie zuerst mit.
- Nach einem Abbruch wird ein alter Eintrag neben der Kopie neu verschoben
  und ein fehlender aus der Kopie geschrieben; neben einem schon
  verschobenen ist die Kopie überzählig.
- Vor einem Update auf flutter_secure_storage_darwin 0.4 muss das neu
  geprüft werden: 0.4 sucht über alle Zugänglichkeiten und schreibt durch
  Löschen und Neuanlegen. Ein Test hält 0.3 fest.

**Die Ordnerbrücke unter iOS und macOS schreibt nicht auf dem Hauptthread**
(#410). Eine Gerätedatei bis 64 MB, atomar in iCloud Drive oder Nextcloud
geschrieben, hielt die App an. `write`, `list`, `delete` und
`ensureWritable` laufen jetzt wie `read` auf der seriellen Queue `fileReads`
(`onFileQueue`) und antworten auf dem Hauptthread. Den Lesezeichenspeicher
ändern eine Auswahl auf dem Hauptthread und ein Ordneraufruf auf der Queue,
deshalb hält jede Änderung `bookmarksLock`. `readRange` teilt sich die
Queue: Während ein Abgleich schreibt, warten die Kacheln.

**Ein Laufwerk verbindet die Mac-App nur, wenn jemand danach fragt** (#523).
Ein Lesezeichen ohne weitere Angaben aufzulösen verbindet die Freigabe, auf
der die Datei liegt, und das geschah auf dem Hauptthread und bei jedem Start,
weil Karte und Archiv dort geöffnet werden. Gemessen mit einer eigenen
WebDAV-Freigabe: Antwortet der Server nicht, dauert es länger als 80
Sekunden, und bei abgeschaltetem Server steht der Anmeldedialog von macOS da.
Mit `.withoutMounting` und `.withoutUI` kommt der Fehler nach wenigen
Millisekunden; `.withoutUI` allein reicht nicht. Deshalb gilt:

- `resolve` in `StorageBridge.swift` verbindet nie, außer in `mount`.
  `resolvePath`, `openFile` und `mount` laufen auf der nebenläufigen Queue
  `opening`: nicht auf dem Hauptthread und nicht auf `fileReads`, wo ein
  einziges Laufwerk die Kacheln aufhielte. `openFiles` und `heldScopes`
  ändert nur, wer `stateLock` hält, und niemand berührt dabei eine Datei.
- Fehlt nur das Laufwerk, antwortet `openFile` `volume-away`, in Dart
  `StorageAwayException`. Das heißt „gerade nicht da“ und nie „weg“: Karte
  und Bibliothek melden `away` und behalten ihr Lesezeichen, und
  `FileRelinker` sucht dafür keinen Ersatz. Vorher konnte er die Karte vom
  Netzlaufwerk durch die einzige Kartendatei im Ladeordner ersetzen.
- `connectStorage` ist der einzige Weg, ein Laufwerk zu verbinden, und gehört
  hinter eine Handlung: „Laufwerk verbinden“ (`StorageAwayNotice`), ein
  Archiv wählen, ein Dokument öffnen, einen Download oder eine Sicherung
  beginnen, „Jetzt abgleichen“ (`syncAsked`). Start, Hintergrundlauf und der
  Abgleich von selbst rufen es nicht auf; ein gemeinsamer Ordner auf einer
  nicht verbundenen Freigabe ruht so lange. Gewartet wird höchstens 30
  Sekunden.

`tool/storage_bridge_check.py` prüft die native Hälfte an einem eigenen
Festplattenabbild.

**Ein iCloud-Platzhalter wird unter dem Namen seiner Datei gemeldet**
(#398). Unter iOS und macOS bis 13 liegt eine nicht geladene Datei als
`.<Name>.icloud` im Ordner. `list` meldete diesen Namen, und die Dateien der
anderen Geräte wurden nie gelesen, ohne dass ein Lauf scheiterte. Jetzt
meldet `list` `<Name>`, ohne etwas herunterzuladen. `read` stößt den
Download an und wartet höchstens 30 Sekunden (`downloadWait`), weil die
Queue auch die Kacheln bedient; danach antwortet es `read-failed`, und der
Download läuft weiter. Begrenzt ist nur das Warten auf iCloud: Andere
Anbieter laden für das koordinierte Lesen selbst, und ein Abbruch könnte
ihren Download jedes Mal neu beginnen lassen. Ein Platzhalter zählt als
vorhanden, ein Lesefehler wird also nie `nil` (#312).

**Die Berechtigungstexte gibt es unter iOS und macOS auf Deutsch, Englisch
und Spanisch** (#411). Auf Englisch fehlten Face ID und das örtliche Netz,
Spanisch gab es nur im Widget, und macOS hatte keine `InfoPlist.strings`.
`apple_usage_strings_test` verlangt jeden `…UsageDescription`-Schlüssel der
`Info.plist` in jeder Sprache: Ein neuer Berechtigungstext gehört in alle
drei `InfoPlist.strings`.

**Die Menüleiste der Mac-App spricht die Sprache der App** (#525). Sie war
die englische Vorlage, „Preferences…“ ohne Funktion. Die Einträge stehen in
`MainMenu.xib`, jeder mit einem `identifier`, der zugleich der Schlüssel
seines Titels in den ARB-Dateien ist (`menu…`); `MacMenuTitles` schickt die
Titel über `preppsuite/menu`, `AppMenu.swift` setzt sie ein und merkt sie
sich für die Zeit, bis Dart läuft. Ein lokalisiertes XIB folgte der Sprache
des Systems, nicht der in den Einstellungen. Dabei gilt:

- Kein `PlatformMenuBar`: Es ersetzt das ganze Menü durch Einträge, die nur
  Dart melden, und Kopieren wäre in der Artikelansicht (WKWebView) und in
  Dateidialogen tot.
- Bearbeiten-Befehle gehen an Dart, wenn Flutter den Fokus hat, und lösen
  dort den Intent des Tastenkürzels aus, sonst an den First Responder. Nicht
  beides an den First Responder: Unter Flutter ist das eine versteckte
  `NSTextView` mit einer Kopie des Feldtextes, auch dem eines verdeckten
  Kennworts.
- „Einstellungen…“ (⌘,) ist nur aktiv, solange `ProtectedSurface.isOpen`
  wahr ist, also kein Tor geschlossen ist. Was von außerhalb des Fensters
  ausgelöst wird und im geschützten Teil etwas öffnet, fragt diese Stelle.
- Diktat, Emoji, Fensteranordnung und den Inhalt von „Dienste“ fügt macOS
  selbst in der Sprache des Systems hinzu.

**„Geräte im lokalen Netz“ gibt es unter iOS nicht** (#462). Die Suche
sendet und hört UDP-Broadcasts an 255.255.255.255:46381. Seit iOS 14 darf
eine App das über eigene Sockets nur mit dem Entitlement
`com.apple.developer.networking.multicast`, und ohne es scheitert `sendto`
ohne Meldung. `supportsLocalDiscovery` blendet deshalb unter iOS den Knopf
in der Übergabe-Karte und das Suchziel `transfer-nearby` aus, und der
Sendebildschirm startet dort kein Bereitschaftssignal. Die Übergabe per QR
und TCP ist davon nicht betroffen. Soll die Suche auf iPhone und iPad
zurückkommen, braucht es entweder das Entitlement (Antrag bei Apple mit
Begründung) oder Bonjour (`NSBonjourServices`, ohne Entitlement).

#### Android und Windows nativ

**compileSdk steht auf 37, nicht auf dem Wert von Flutter** (#482).
`flutter_local_notifications` 23 und sein `androidx.core` verlangen es,
dazu AGP 9.1.1 und Gradle 9.3.1. `maxOf(37, flutter.compileSdkVersion)`
in `android/app/build.gradle.kts` fällt weg, sobald Flutter selbst so weit
ist; `minSdk` und `targetSdk` bleiben bei Flutters Werten.

**Windows liest fremde Schrift nur mit ihrem Sprachpaket** (#409).
`EngineFor` (`windows/runner/text_recognition.cpp`) nahm ohne installierte
Sprache die Profilsprachen des Kontos und las ein russisches Schild mit der
deutschen Erkennung. Die Profilsprache gilt jetzt nur, wenn jede verlangte
Sprache und die des Profils lateinisch geschrieben werden (`Language.Script`
ist `Latn`, ohne Angabe zählt lateinisch). Sonst antwortet `support`
`needsLanguagePack`.

**Die Windows-App läuft mit UTF-8 als Codepage** (#409). Die mit mingw
gebaute Übersetzer-DLL öffnet ihre Dateien über schmale Pfade
(`std::filebuf::open` → `fopen`), die Windows in der ANSI-Codepage liest;
mit einem Umlaut im Konto oder im Datenordner nannte der UTF-8-Pfad aus Dart
eine andere Datei. `runner.exe.manifest` setzt
`<activeCodePage>UTF-8</activeCodePage>`, wirksam ab Windows 10 1903, und
`test/windows_runner_test.dart` hält den Eintrag fest. Runner und Plugins
arbeiten mit breiten Zeichenketten oder `CP_UTF8`, und `Process.run`, dessen
`systemEncoding` der ANSI-Codepage folgt, läuft nur unter Linux. Wer unter
Windows Code hinzufügt, der schmale Zeichenketten als ANSI liest oder
schreibt, muss das wissen.

**Eine Windows-Erkennung überlebt das Fenster nicht als Zugriff auf ein
totes Objekt** (#409). Die abgekoppelten Erkennungs-Threads hielten `this`
und sperrten nach dem Schließen des Fensters einen freigegebenen Mutex.
Threads und Objekt teilen jetzt einen `shared_ptr<State>`, der Destruktor
löscht darin unter der Sperre das Fenster, und ein Thread ohne Fenster
verwirft seine Antwort. Auf die Threads wird nicht gewartet.

**Android fragt keinen Anbieter auf dem Hauptthread** (#410). `openFile` und
`ensureWritable` liefen dort noch nach #376, und ein Cloud-Anbieter kann die
ganze Datei laden, bevor er einen Deskriptor herausgibt. Beide laufen jetzt
auf `fileReads` und antworten genau einmal über `runOnUiThread`; der
Deskriptor kommt vor der Antwort in `openFiles`, damit der erste `readRange`
ihn findet. `readRange` hat einen eigenen Thread (`rangeReads`), damit
Kacheln nicht hinter einem Fotoabgleich warten, und `closeFile` schließt
dort nach den eingereihten Lesungen.

**Eine Datei im gemeinsamen Ordner kostet eine Abfrage je Verzeichnis, nicht
eine je Datei** (#410). `DocumentFile.findFile` fragt jeden Eintrag einzeln;
ein Durchlauf durch N Bilder kostete rund N² Binder-Aufrufe. `children()` in
`MainActivity.kt` liest Name, Kennung und Typ aller Einträge eines
Verzeichnisses in einer Abfrage; `findFile` und `listFiles` kommen in der
Brücke nicht mehr vor. Ein Cursor `null` ist ein Fehler, kein leerer Ordner:
`read` antwortet `read-failed` (#312), und `write` legt keine zweite Datei
an.

**Android behält dauerhafte Freigaben nur für Dateien, die die App sich
merkt** (#410). Jede Dateiwahl nahm eine dauerhafte Freigabe für immer, und
Android entfernt über 128 (ab Android 11: 512) still die älteste, oft die
des gemeinsamen Ordners. Eine Sicherung zum Wiederherstellen oder Prüfen
gilt nur für diesen Lauf (`pickBackup`). Eine Karte, ein Archiv oder ein
Dokument, das entfernt, ersetzt oder abgelehnt wird, gibt seine Freigabe
zurück (`releaseUnkeptFiles` in `downloads/application/kept_files.dart`),
aber nur, wenn keine Liste in `keptFileLocations` die Datei noch nennt und
sich alle lesen lassen. Wer eine weitere Stelle einführt, die sich eine
gewählte Datei merkt, nimmt sie dort auf. Ordnerfreigaben gibt die native
Seite nie zurück. `takePersistableUriPermission` steht in `try`: Ein
Anbieter ohne dauerhafte Freigabe bringt die App nicht mehr zum Absturz.

### Aus der Store-Vorbereitung vom 1. Dezember (#172, #313, #315, #341, #342, #354, #424–#428)

#### Karte (#424, #427)

**Die Onlinekarte kommt von OpenFreeMap, nie von den Kachelservern der
OSMF** (#424). Deren Nutzungsregeln zählen eine öffentlich verteilte App als
starke Nutzung, erlauben eine Sperre ohne Vorwarnung und verbieten das
Vorabladen. OpenFreeMap erlaubt Apps ohne Schlüssel und Grenze und verlangt
die Nennung in `mapAttributionOnline`. Die Onlinekarte ist deshalb derselbe
`VectorTileLayer` wie die Offlinekarte, über `OpenFreeMapTileProvider`
(`maps/application/online_map_tiles.dart`) und im selben Stil;
`online_map_tiles_test` sucht in `lib/` nach `tile.openstreetmap.org` und
`tile.osm.org`. Eine Kachelquelle, die die App von sich aus fragt, muss
öffentlich verteilte Apps ausdrücklich erlauben, und ein Schlüssel kommt nie
ins Repository; MapTiler bleibt Downloadquelle mit dem Schlüssel des Nutzers.

**Online und offline teilen den Renderer, aber keinen Cache** (#424). Beide
lesen die Quelle `openmaptiles`, und `vector_map_tiles` legt Kacheln nach
Quelle, Theme-Id und Koordinaten ab. Mit einem Ordner und einer Id käme eine
Kachel des Archivs online zurück und umgekehrt, die leeren jenseits des
Archivrands eingeschlossen. Die Onlinekarte hat deshalb
`onlineMapThemeProvider` (Id mit `-online`) und `<temp>/.vector_map_online`
(`onlineVectorTileCacheFolder`), sieben Tage gültig, weil OpenFreeMap etwa
wöchentlich neu baut und die Dateinamen den Bau nicht nennen.

**Gerenderte Kacheln tragen das Archiv im Schlüssel** (#427). Flutters
Bild-Cache gehört der ganzen App und überlebt die Ebene, und
`vector_map_tiles` legt dort jede gezeichnete Kachel unter Id, Version und
Quellenname des Themes ab. Nach einem Wechsel des Archivs zeigte die Karte
die Bilder des alten, bis sie verdrängt waren; der Schlüssel der Ebene
(#292) und das Leeren von `.vector_map` erreichen diesen Cache nicht. Die
Ebene nimmt jetzt `archiveMapThemeProvider`, dessen Id einen Fingerabdruck
der 127 Kopf-Bytes trägt (`PmTilesHeader.fingerprint`), für dieselbe Datei
auch nach einem Neustart derselbe. Ein weiteres Theme für Vektorkacheln
nimmt das Archiv ebenso in die Id.

**Die Onlinekarte baut ihren Renderer erst, wenn OpenFreeMaps Beschreibung
da ist** (#424). Der Kachelpfad trägt das Datum des Planetenbaus und steht
im TileJSON, das eine Stunde gilt (`descriptionLifetime`, wie `max-age` des
Servers). Bis dahin zeigt `BaseMapLayer` nichts, und
`onlineMapReadyProvider` meldet einmal an `onlineTileFailures` und fragt
alle 15 Sekunden neu (`onlineMapRetry`), damit sich eine offen gelassene
Karte füllt, wenn das Netz zurückkommt. Eine im Renderer gescheiterte Kachel
kommt erst wieder, wenn sie aus dem Bild geschoben wurde. 404 und 204 sind
leere Kacheln, keine Störung.

**Ein Widget-Test mit Onlinekarte braucht eine Beschreibung und am Ende drei
Sekunden** (#424). HTTP antwortet dort mit 400, also entsteht ohne
Beschreibung kein Renderer, und die übrigen Bildschirmtests laufen wie
bisher. Wer den Renderer prüft, überschreibt `onlineMapTilesProvider` mit
`fakeOnlineTiles()` und pumpt am Ende drei Sekunden, weil `VectorTileLayer`
beim Aufbau einen Timer für `applyConstraints` startet. `cacheFolder` geht
als `dynamic` an die Ebene, weil der Analyzer den Web-Stub der Bibliothek
liest, in dem `Directory` ein `String` ist.

**Jede Karte nennt, wer ihre Kacheln geliefert hat, mit einem einzigen „©“**
(#424, #427). MapTiler verlangt „© MapTiler © OpenStreetMap contributors“,
die Offlinekarte nannte nur OpenStreetMap und OpenMapTiles.
`OfflineMapState.credit` (`mapCreditOf`) liest die `attribution`, die der
Download aus dem TileJSON in die Metadaten übernimmt; `creditFrom` setzt die
verlangte Zeile ein, wo das TileJSON den Anbieter nicht nennt. Jede Karte
zeigt sie über `BaseMapAttribution`, auch die Vorschau in einer Warnung
(`compact`, ausgeschrieben) und die Ortswahl (unten links, rechts liegt ihr
Knopf). Die Texte tragen ihr „©“ selbst, und `TextSourceAttribution` setzt
per Vorgabe eins davor („© © OpenStreetMap contributors“, und OpenFreeMap
bekäme ein Urheberrecht, das es nicht beansprucht); deshalb
`prependCopyright: false`.

**Ein Download von OpenFreeMap hält sich an dessen Bedingungen vom
24. November 2026** (#427). Seitdem darf ein Download höchstens 3.000
Kacheln und 50 MB umfassen, mit vier gleichzeitigen Anfragen und einem
eigenen User-Agent; die App lud bis zu 100.000 Kacheln am Stück. Die Zahlen
stehen mit Datum in `OpenFreeMapTerms` (`tile_download_limits.dart`);
`MapTileProvider.downloadLimits` gibt sie OpenFreeMap, MapTiler behält
`MapAreaDownloader.tileLimit` ohne Bytegrenze, und ein `VectorTileSource`
ohne `provider` gilt als OpenFreeMap, die strengere Quelle.
`MapAreaDownloader.download` lehnt einen Plan über der Kachelgrenze vor der
ersten Anfrage ab (`MapDownloadOverLimit`), nimmt höchstens
`parallelRequests` Arbeiter und bricht ab, sobald
`PmTilesWriter.fetchedLength` die Bytegrenze übersteigt. Jede neue Quelle
und jeder neue Weg zum Kachelserver geht über diese Grenzen. Jede Anfrage
eines Downloads, auch die nach der Beschreibung der Quelle, nennt App,
Version und Zweck (`mapDownloadUserAgent`, ohne die Adresse einer Person);
die Onlinekarte fragt unter dem Namen der App (`currentAppUserAgent`,
#437).

**Gezählt wird, was über die Leitung kam, Kachel für Kachel** (#427).
`fetchedLength` summiert die gzip-Länge jeder abgelegten Kachel, auch einer
doppelten (das leere Meer), und `resume` übernimmt die Summe aus dem
Journal. `dataLength` legt gleiche Kacheln einmal ab und läge zu niedrig,
`bodyBytes` ist entpackt und das Zwei- bis Dreifache.

**An der Bytegrenze bleibt, was fertig ist, und ein alter Download über der
Kachelgrenze wird nicht fortgesetzt** (#427, #503). Bis 3.1.0 warf ein
Download, der 50 MB erreichte, alles weg. Die Kacheln kommen Stufe für
Stufe, also sind alle Stufen vor der angefangenen vollständig: Der
Downloader baut daraus die Karte (`MapDownloadPlan.to`), und der Bildschirm
sagt, bis zu welcher Stufe sie reicht (`MapDownloadProgress.shortenedTo`,
`MapDownloadState.shortened`); Name und Dateiname nennen diese Stufe.
`maxZoom` im Kopf ist die letzte vollständige Stufe, denn nur jenseits davon
vergrößert die Kartenbibliothek die letzte vorhandene; eine angefangene
Stufe im Kopf ergäbe Löcher. `PmTilesWriter.finish` lässt deren Kacheln weg.
Unter Stufe 8 (`MapAreaDownloader.leastUsefulZoom`) ist es keine brauchbare
Karte: Dann ruft der Downloader wie bisher `abandon()`, und der Controller
löscht `download.json`. Ein vor dem 24. November begonnener Download kann
über der Kachelgrenze liegen; die Karte „Unterbrochener Download“ sagt dann,
warum, und bietet nur Verwerfen an, außer mit MapTiler als Quelle.

**Der Planer rechnet für OpenFreeMap in Bytes, mit einer Größe je
Zoomstufe** (#503). Bis 3.1.0 teilte er 50 MB durch geschätzte 45 kB und
plante 1.111 Kacheln. Eine Kachel der Welt auf Stufe 2 wiegt fast das
Zehnfache: Köln war auf 41 MB geschätzt, wog 58 und brach ab, Niedersachsen
ebenso. `estimatedTileBytes` nennt jetzt gemessene Größen je Stufe
(23. Dezember 2026, OpenFreeMap, rund ein Zehntel aufgeschlagen), eigene für
die Welt, für Land und für Stadt; `MapArea` rechnet das erste Viertel eines
Quadratgrads als Stadt und den Rest als Land. Köln ist auf 40,8 MB geschätzt
und wiegt 37,0; Wolfsburg mit Niedersachsen 41,5 und 29,0. Eine kleine Stadt
liegt also deutlich unter der Schätzung, und das ist die richtige Seite.
`TileDownloadLimits.fits` prüft Kacheln und Bytes. Unter dieser Grenze bringt
für Berlin kein Plan den innersten Ring auf Stufe 14, deshalb gibt er Stufen
ab (siehe „A map download is a plan of rings“). Der Bildschirm sagt, was seit
wann erlaubt ist, und, wo ein eigener MapTiler-Schlüssel dem gewählten Ort
mehr brächte, wie viele Kacheln es damit wären.

**Unter einer Karte von OpenFreeMap reicht die Welt bis Stufe 2, und
fehlende Kacheln zeichnet die App aus bis zu drei Stufen darüber** (#503).
Bis Stufe 4 wiegt die Welt rund 29 MB, mehr als die Hälfte dessen, was ein
Download darf; bis Stufe 2 sind es 7,5 (`TileDownloadLimits.worldBase`, mit
MapTiler weiter 4). `vector_map_tiles` füllt eine Lücke nur jenseits von
`maxZoom`; darunter zeichnet es in der Betriebsart, die die App nutzt
(Rasterbilder), eine fehlende Kachel als leeren Hintergrund, und
`maximumTileSubstitutionDifference` wirkt dort nicht. Deshalb schneidet
`PmTilesVectorTileProvider` die Kachel aus der nächsten vorhandenen Stufe
darüber (`overzoomedTile`: Geometrie verschoben, Raster verkleinert, nichts
neu gezeichnet). Das hilft auch neben den Ringen und bei alten Archiven:
Neben dem gewählten Gebiet steht eine gröbere Karte statt Grau. Fertig
gezeichnete Kacheln liegen einen Monat auf der Platte, auch die leeren;
deshalb steht `levelsAbove` in der Kennung von `archiveMapThemeProvider`, und
wer die Zahl ändert, verwirft damit die alten Bilder. Bis Stufe 4 fragt
`offlineMapCoverage` nach der Weltbasis, sonst käme beim Herauszoomen jedes
Mal der Hinweis, die Karte decke den Ausschnitt nur teilweise ab.

#### Erste Hilfe (#172)

**Die Anleitungen zeigen fremde Bilder unter freien Lizenzen, und eine
Anleitung ohne passendes freies Bild bleibt ohne** (#172). Die Regel steht
unter „A first aid picture repeats one step of its guide“. `chart:` ist kein
gültiges Feld mehr; der Generator lehnt es ab, statt ein Bild still
wegzulassen. Ohne Bild bleiben Schock (das einzige freie Bild zeigt die
Oberschenkel senkrecht ohne Unterlage statt die Beine etwa 30 cm hoch),
Wiederbelebung bei Kindern (kein freies Bild mit Zwei-Daumen-Griff) und
starke Blutung (kein freies Tourniquet-Bild); `first_aid_images_test` hält
diese Entscheidungen fest.

**Fremde Bilder werden gezeigt, wie sie veröffentlicht sind** (#172). Unter
CC BY-SA ist Verkleinern und Umwandeln nach WebP eine technische Anpassung,
Beschneiden, Umfärben oder Beschriften eine Bearbeitung. Ein Handlungsbild
steht deshalb auch im dunklen Erscheinungsbild auf Weiß, und nur ein
einfarbiges CC0-Piktogramm (`FirstAidImage.tintable`) wird in der Farbe der
App gezeichnet. Die Lizenzseite nennt jede Datei unter „Abbildungen Erste
Hilfe“ (`assets/licenses/first-aid-images.txt`, dazu CC BY-SA 3.0 und 4.0),
die Großansicht Urheber und Lizenz, und `firstAidImageLabel` beschreibt
jedes Bild in drei Sprachen, als `switch`, damit ein Bild ohne Beschreibung
nicht kompiliert. Kein Bild zeigt ein rotes Kreuz oder einen roten Halbmond.

**Drei CC0-Bilder zur Wiederbelebung sind unter Vorbehalt in der App**
(#172). `CPR 10`, `CPR 5` und `AED 1` stehen auf Commons als CC0, eingestellt
aber von einem anderen Konto als dem der Zeichnerin und ohne VRT-Ticket. Vor
dem App Store muss die Freigabe bestätigt sein; sonst gehen die drei
heraus, und `cpr-adult` zeigt wieder die Zeichnung der App.

**Bei Kohlenmonoxid kommt das Hinausgehen zuerst, und Lüften ist kein
Schritt** (#483). Die Quellen nennen Lüften, Hinausgehen und Notruf in
verschiedener Reihenfolge; der Vergleich steht als Kommentar in
`content/first_aid/de.md`. Das Fenster steht nur im Zusatz zu Schritt 1,
„wenn es auf dem Weg liegt“: Als eigener Schritt schickte es jemanden, der
draußen weiterliest, wieder hinein. `callFirst` fehlt, weil der Anruf von
draußen kommt. `first_aid_guides_test` hält beides fest.

#### Datenschutz und Gesundheitsdaten (#425, #428, #342)

**Die Datenschutzhinweise liegen als Asset in der App, und
`docs/datenschutz.md` ist eine Kopie** (#425). App Review verlangt sie in
der App, und eine App, die ohne Netz funktionieren soll, kann nicht auf eine
Webseite verweisen. Der Text steht in `assets/privacy/{de,en,es}.md` und
erscheint unter Über PreppSuite → Datenschutz (`PrivacyPolicyCard`, in jedem
Build) und in der Suche, in jeder anderen Sprache englisch. `ArticleBlockView`
zeichnet ihn; `parsePrivacyPolicy` kennt nur Überschriften, Absätze,
`- `-Listen, `**fett**` und `` `code` ``, keine Links. Geändert wird zuerst
die deutsche Asset-Datei, dann die Kopie unter der Pflege-Notiz in `docs/`,
Englisch und Spanisch im selben Commit; `privacy_policy_text_test.dart` hält
alle vier gleich gebaut. Gelesen wird mit `loadString(…, cache: false)`: Ein
gecachtes Future aus einer früheren Testzone meldet sich in einem späteren
Widget-Test nie, und `pumpAndSettle` läuft ab.

**Jeder Host, den `lib/` nennt, steht in den Hinweisen, und keiner, den es
nicht mehr nennt** (#425, #426). Bis 3.0.3 trug der Text „Stand 2.3.4“,
während die App längst BKG, BfG, drei Landesdienste, Mozilla, GitHub und
den Kiwix-Downloadserver fragte. Der Test liest die Hosts aus `lib/` (URLs,
`Uri.https`, `host:`/`_host =`, Strings, die nur ein Hostname sind) und
verlangt jeden in allen drei Texten in Backticks. Was der Code nennt, aber
nie fragt, steht mit Grund in `notAsked`, und ein veralteter Eintrag dort
lässt ihn scheitern; nennt der Text einen Host, den `lib/` nicht hat, muss
er in `askedElsewhere` stehen. Ein neuer Netzabruf gehört deshalb im selben
Commit in die drei Texte, in die Tabelle „Die Datenflüsse“ in
`docs/app-store.md` und in den Hinweis auf dem Bildschirm, der ihn auslöst.
Kommt er aus dem SDK des Dienstes statt aus eigenem Code, ist der Dienst
nach Apples Definition Drittpartner, und die Datenschutzangabe im App Store
ändert sich mit, wie bei `openfoodfacts`. Eine Adresse, die nur als Text
erscheint (Quelle und Lizenz eines Erste-Hilfe-Bilds), steht in `notAsked`.

**Der Verantwortliche steht nie im Repository** (#425). Es wird öffentlich
gespiegelt, und `tool/repo_privacy_check.sh` weist jede E-Mail-Adresse ab.
Der Abschnitt „Verantwortlicher“ sagt deshalb, verantwortlich sei, wer diese
Fassung veröffentlicht, und wo Name und Anschrift stehen; die veröffentlichte
Kopie außerhalb des Repositorys ersetzt ihn. Ihre Adresse kommt beim Bauen als
`PREPPSUITE_PRIVACY_URL`, und nur wenn `privacyPolicyOnlineUri` sie annimmt
(https mit Host), zeigt die Seite „Fassung im Netz“. `release.sh` gibt sie
nicht mit, `tool/ios_testflight.sh` schon.

**Gesundheitsdaten gehen nur durch einen versiegelten Ordner** (#428). Ein
offener Ordner liegt auf einem iPhone meist in iCloud Drive, und die
Gerätedateien trugen jede Notfallkarte und jedes Medikament im Klartext
dorthin; Richtlinie 5.1.3(ii) erlaubt keine persönlichen Gesundheitsdaten in
iCloud. Die Regel gilt auf allen Plattformen. Gesundheitsdaten sind
(`sharing/application/health_data.dart`) jede Zeile von `household_members`,
auch eine Löschmarke und die Karte eines Tiers, und eine Vorratszeile der
Kategorie `medical` mit Tagesmenge, Karte (`memberId`) oder
Rezept-Erinnerung (`refillLeadDays`). Die Schmerztabletten für irgendwann
sind Vorrat und reisen, Tierfutter mit Tagesmenge ebenso. Entschieden wird
an diesen Feldern, nie an Name oder Notiz, in Datenbank und Datei mit
derselben Funktion (`medicineIsTaken`), mit Absicht weiter als
`MedicationRange.inDailyUse`: Nach der Tagesmenge fragt das Formular nur bei
täglicher Einnahme, und eine Karte nennt die Person. Übergabe, QR-Kette und
Sicherung tragen weiter alles; sie sind verschlüsselt oder werden nirgends
abgelegt.

**Eine Klartextdatei lässt die Gesundheitsdaten weg, und Weglassen ist kein
Löschen** (#428). `_publishIfNeeded` nimmt sie mit
`DeviceSnapshot.withoutHealthData` heraus. Die zurückgehaltenen Zeilen
bleiben `dirty`, und `_hasUnpublishedRows(healthData: false)` zählt sie nicht
mit, sonst schriebe jeder Lauf dieselbe Datei neu und weckte alle zwei
Minuten jedes Gerät. Eine Datei ohne Karten nimmt keinem Gerät seine, und
eine gelöschte Karte reist so ebenso wenig. Versiegeln trägt alles nach: Der
erste Lauf danach schreibt mit `republish`, jedes andere Gerät wegen seiner
Klartextdatei im versiegelten Ordner.

**Aus einer Klartextdatei kommen keine Gesundheitsdaten, auch keine Zeile,
die hier welche ist** (#428). Der Ordnerlauf ruft
`applyHouseholdSnapshot(…, healthData: false)` für jede Datei, die nicht
versiegelt ist, entschieden an der Datei (`looksEncrypted`), weil eine
Fassung vor #428 weiter alles hineinschreibt. Dazu fällt jede Vorratszeile
weg, deren Kennung hier ein Medikament in Gebrauch ist
(`_withoutMedicineTakenHere`, vor `mergeIncomingRows` in derselben
Transaktion): Die Kopie des anderen Geräts ist dort Vorrat, nach einer
Buchung aber neuer, und schaltete hier Tagesmenge, Karte und Erinnerung ab.
Der Preis: Stellt das andere Gerät eine solche Zeile auf Vorrat zurück,
kommt das erst mit dem Versiegeln an.

**Die eigene Klartextdatei einer Fassung vor #428 wird einmal neu
geschrieben** (#428). Alle ihre Zeilen waren sauber, nichts hätte das Gerät
zum Schreiben gebracht, und die Karten lagen weiter in iCloud Drive.
`_holdsSealedOnly` dekodiert die eigene Klartextdatei einmal je Länge und
Hash (`_nothingHeldBack`) und erzwingt das Schreiben, solange sie
Gesundheitsdaten hält. Dateien nicht aktualisierter Geräte bleiben; Abhilfe
ist Versiegeln und „Klartextdateien löschen“. Versionsverläufe der Cloud
löscht beides nicht.

**Genaue Orte gehen nur durch einen versiegelten Ordner** (#498). Das
Ergebnis der Starkregen- und Hochwasserprüfung trägt Koordinaten und
eingegebene Adresse, unterwegs den Aufenthaltsort, und ging mit den
Einstellungen in jeden Ordner, während App und Datenschutzhinweis sagten, es
bleibe auf dem Gerät. `exactPlaceSettings` (`carried_settings.dart`) nennt es
und den Tageslicht-Ort. `_publishIfNeeded` nimmt sie in einem offenen Ordner
mit `withoutExactPlaces` heraus, *vor* dem Fingerabdruck der Einstellungen,
sonst schriebe jede neue Prüfung dieselbe Datei noch einmal. Der Eintrag
fehlt dann ganz, auch als Löschung, und `mergeSettings` sieht nur, was da
ist. Gelesen werden sie nur aus einer versiegelten Datei, und `_holdsSealedOnly`
(vorher `_holdsHealthData`) schreibt die eigene Klartextdatei einer früheren
Fassung einmal neu. Eine neue Einstellung mit `CarriedWhen.always` reist auch
offen, wenn niemand anders entscheidet; `exact_places_folder_test.dart`
verlangt für jede die Entscheidung. Die Lebenszeichen-Kontakte reisen
bewusst weiter in jeden Ordner: Namen und Nummern, kein Ort, und kein Text
sagt etwas anderes zu.

**Ein offener Ordner ist für Gesundheitsdaten keine Kopie mehr** (#428).
„Neu einrichten“ mit dem Ordner als einziger Kopie (#311) bringt aus ihm
keine Karten zurück, und „Ersetzen“ beim Beitritt (#313) verwirft die
eigenen, ohne dass die des anderen Haushalts kommen; die kommen mit dem
Versiegeln oder über eine Übergabe. Ordnerkarte, Notfallkarten und
Einrichtung (`folderSetupIntro`) sagen das.

**Ein versiegelter Ordner sagt, was darin noch im Klartext liegt** (#342).
Die Karte sagte „nur versiegelte Dateien“, während die Klartextdatei eines
Geräts, das nicht mehr mitmacht oder das Kennwort noch nicht hat, samt
Notfallkarten lesbar im Ordner lag. Der Lauf nennt diese Geräte
(`SharedFolderSyncResult.plainDevices`), und nach Rückfrage löscht
`deletePlainDeviceFiles` ihre Dateien: erst nach erneuter Prüfung, dass der
Ordner versiegelt ist, und nur, was beim zweiten Lesen noch Klartext ist.
Ein Gerät, das noch dabei ist, verliert nichts: Seine Zeilen liegen in
seiner Datenbank und kommen versiegelt, sobald es das Kennwort hat. Das ist
die einzige Stelle, an der ein Gerät die Datei eines anderen anfasst.

**Der Name des Haushalts steht im versiegelten Ordner versiegelt** (#342).
`household.json` trägt dort `sealedName`, und `name` ist leer, damit eine
ältere Fassung weiter eine Zeichenkette liest. `enable` und `found`
schreiben ihn so; ein Gerät mit Schlüssel versiegelt den Namen eines älteren
versiegelten Ordners einmal, mit demselben Salz und `check` und nur über die
Datei, wie es sie gelesen hat. Gelesen wird beides
(`HouseholdFile.nameWith(key)`). Beim Beitritt übernimmt ein Gerät den Namen
nur, wenn es den Schlüssel schon hält. Das Land bleibt offen.

**Nahe Notfallkontakte, Tageslicht-Ort und Schutzraum-Zwischenspeicher
liegen versiegelt** (#342). Alle drei lagen im Klartext neben der
Datenbank, der Zwischenspeicher als ein Schlüssel `shelterCache.v2.<Box>` je
Gebiet, der auf den Meter sagte, wo jemand gesucht hatte. Die Kontakte gehen
über `NearbyEmergencyContactStore` durch `PrivatePreferences`. Einen
Schlüssel kann man nicht versiegeln, deshalb liegen alle Gebiete in einem
Wert `shelterCache.v3`; `v2` wird bei der ersten Benutzung übernommen und
gelöscht.

**Eine Zahl in `PrivatePreferences` hat drei Formen, und nur `getDouble`
liest alle** (#342). Versiegelt liegt sie als Dezimaltext im Umschlag
(`getDouble`/`setDouble`/`compareAndSetDouble`), ohne Schlüssel und im
mitgeführten Ordner als Double, und was eine frühere Fassung dort versiegelt
hat, wird als Text zurückgeschrieben. Die Tageslicht-Koordinaten reisen
weiter als JSON-Zahlen, ältere Geräte merken nichts. Wer eine solche Zahl
roh liest, liest sie falsch.

**Eine Karte, die die App gebaut hat, liegt verschlüsselt in der Sicherung**
(#342). Sie ist das Land grob und der gewählte Ort in voller Auflösung, und
ihr Kopf nennt die Box. Ob ein Eintrag versiegelt ist, steht in der
verschlüsselten Dateiliste (`BackupFileEntry.encrypted`); ohne die Angabe
gilt seine Art, wie bis 3.0.3. Versiegelt wird eine Karte, deren Metadaten
als `name` `PreppSuite` (`builtMapName`, damit ein veröffentlichter Name)
oder nichts nennen oder die sich nicht lesen lässt (`mapIsPrivate`); ein
Ausschnitt eines anderen Herstellers bleibt Klartext wie die Archive.
Ältere Fassungen finden bei einer versiegelten Karte den Hash falsch und
lassen nur sie aus.

**Ein Dokument ist ein PDF, ein EPUB oder eine Markdown-Datei, auf jedem Weg
hinein und auf dem einen hinaus** (#342). Die Endungen prüfte nur der
Dateiwähler, eine Sicherung kann aber von jedem kommen: Eine präparierte
legte `Notfallplan.bat` als Dokument ab, und „Extern öffnen“ gab es dem
System, das es unter Windows ausführt. `personalDocumentExtensions` gilt
jetzt überall: `_restoreToFile` schreibt ein anderes Dokument nicht,
`PersonalDocumentStore.add` wirft `UnsupportedDocumentType`, und
`openPersonalDocument` gibt nur weiter, was nach Namen *und* aufgelöstem
Pfad passt. Die Endung gilt, wie sie dasteht: `Plan.pdf.` ist kein PDF.
Karten und Archive gibt die App nie nach außen und prüft sie nicht nach
Endung; eine fremde Sicherung kann dort weiter eine Datei ablegen, die beim
Übernehmen scheitert und liegen bleibt.

#### Sicherung und Haushaltswege (#313, #315, #341)

**„Ersetzen“ mit einem Ordner löscht erst, wenn der Ordner hier aufgeht und
ein Stand des anderen Haushalts gelesen ist** (#313). `joinFolder` zog mit
`discardOwnRows` um, ohne den versiegelten Ordner entsperrt zu haben; der
erste Lauf endete mit `locked`, und wer das Kennwort nicht kannte, hatte
keinen der beiden Haushalte mehr. Jetzt verlangt „Ersetzen“ einen Schlüssel,
der die Prüfung des Ordners besteht (`needsUnlock`, `wrongPassphrase`), und
mindestens eine Gerätedatei, die sich öffnen lässt und diesen Haushalt nennt
(`folderHouseholdReadable`; Klartext im versiegelten Ordner zählt nicht),
sonst `nothingReadable`. Ein Ordner, in den noch kein Gerät geschrieben hat,
ist ein lesbarer leerer Stand. „Zusammenführen“ wartet nicht, es verliert
nichts.

**Ein Umzug lässt die Einstellungen des verlassenen Haushalts nicht über die
des anderen siegen** (#313). `moveInto` ließ Werte und Vergleichsstand
stehen, und der spätere Stempel gewann: Energieplan, Lebenszeichen-Kontakte
oder eine gestoppte Stromausfall-Uhr des verlassenen Haushalts ersetzten die
des anderen auf allen seinen Geräten. Jetzt regelt `_settleSettings` sie
nach den Zeilen mit; ein Fehler kostet die Einstellungen, nie den Umzug.
„Ersetzen“ ruft `forgetHouseholdSettings`. „Zusammenführen“ ruft
`yieldHouseholdSettings`: Die Werte bleiben, gestempelt mit
`settingsBroughtAlong`, und füllen nur Lücken, die der andere Haushalt nie
gesetzt hat; seine Werte und Löschungen gewinnen. Jeder Weg wendet die
Einstellungen des anderen Haushalts nach dem Umzug an, sonst vergäße der
Umzug sie gleich wieder: `joinFolder` vor `syncNow`, die QR-Kette zwischen
Zeilen und Einstellungen, `joinLocalHandover(replacing: true)` in
`whenRowsAreIn`, ohne eigene Einstellungen zu schicken. Grenze: Füllen zwei
nacheinander zusammengeführte Geräte dieselbe Lücke verschieden, behält jede
Seite ihren Wert, bis jemand ihn ändert.

**Zeilen aus Übergabe, QR-Kette und Sicherung gehen in den Ordner weiter**
(#341). Sie blieben `dirty: false`: Teilten A und B einen Ordner und
übergab C an B, erfuhr A von Cs Zeilen erst, wenn B etwas änderte.
`applyHouseholdSnapshot` markiert jetzt jede übernommene Zeile (`passOn`);
nur der Ordnerlauf übergibt `false`, denn was er liest, haben die anderen.

**Fotos gelöschter Zeilen reisen nicht mehr, und der Start räumt sie weg**
(#341). `_photoPaths` las auch Löschmarken, ihr Foto ging in jede Übergabe
und Sicherung, und die Datei blieb für immer. Einmal je Start, wenn kein
„Rückgängig“ mehr wartet, leert `deletePhotosOfDeletedRows` die Plätze
gelöschter Zeilen, ohne `updatedAt` oder `dirty` zu berühren, und löscht die
Dateien, die keine lebende Zeile irgendeines Haushalts mehr nennt. Die
Aufräumung ist
`PhotoFileWork.alone`, Übernahme und Fotoaustausch des Ordners sind
`PhotoFileWork.share`; sie wartet, hält aber nur zurück, was während ihres
eigenen Laufs beginnt, weil ein Ordnerlauf bei langsamer Cloud Minuten
dauern kann und keine Übergabe dahinter warten darf.

**Ein Foto, das sich hier nicht öffnen lässt, gilt nicht als vorhanden**
(#315). Nach Schlüsselverlust und „Neu einrichten“ liegen die Fotos unter
dem alten Schlüssel. Das Wiederherstellen übersprang die vorhandene Datei
und zählte sie als wiederhergestellt, und `localPhotoNames` meldete sie
einer Übergabe als vorhanden. Beide fragen jetzt `PhotoVault.opens`:
Klartext ja, versiegelt ja, wenn der erste AES-GCM-Block mit dem Schlüssel
dieser Installation wie ein Bild beginnt, sonst wird die ganze Datei
versucht. Alles zu lesen kostete in reinem Dart Sekunden, und `GET /photos`
hat acht. Eine Beschädigung hinter dem ersten Block weist erst `read` ab.
Eine gleichnamige Datei, die sich nicht öffnen lässt, wird überschrieben.

**Ein wiederhergestelltes Dokument verdrängt nur, was sich nicht öffnen
lässt** (#315). Unter macOS bekommt jede gemerkte Datei, auch dieselbe, ein
neues Lesezeichen; `addDocument` sah deshalb immer einen anderen Ort, ersetzte
den Eintrag, und Gültigkeit, Erinnerung und Texterkennung fielen auf den
Stand der Sicherung zurück. `takeRestoredDocument` geht vom Namen aus: Ein
gleichnamiges Dokument, das sich öffnen lässt, bleibt allein; eines, das
sich nicht öffnen lässt, wird umgestellt (`relocate`) und behält Fristen,
Index und Lesestelle. Fristen der Sicherung kommen nur auf einen Eintrag
ohne eigene (#257).

**Nahe Notfallkontakte kommen mit der eigenen Sicherung zurück und
verlassen das Gerät sonst nicht** (#315). Sie standen in keiner Sicherung.
In `carriedSettings` sind sie jetzt `deviceOnly` und privat: Wo jemand in
der Nähe des Haushalts wohnt, erfahren die anderen Geräte so wenig wie die
Treffpunkte (#204). Die Sicherung spielt sie zurück, über einen bestehenden
Haushalt nur, wenn hier keine stehen (#257), und „Haushalt löschen“ nimmt sie
mit.

#### Lizenzen (#354)

**Was Flutter nicht sieht, trägt die App selbst in die Lizenzübersicht ein**
(#354). Flutters Lizenzseite kennt nur die Dart-Pakete und die Engine. Was
ein Build-Hook lädt (SQLite3 Multiple Ciphers, PDFium), was
`native/translate` statisch bindet, was Gradle ins APK legt, was neben der
Windows-`exe` liegt und die Datenquellen trägt
`lib/core/third_party_licenses.dart` beim Start ein, jeweils nur auf den
Plattformen, deren Paket es enthält. Bis 3.0.3 stand nichts davon da, obwohl
BSD und Apache den Hinweis bei binärer Weitergabe verlangen. Die Texte
liegen wörtlich unter `assets/licenses/`, aus den Quellen der gebauten
Fassung, und werden erst gelesen, wenn die Seite aufgeht;
`THIRD_PARTY_NOTICES.md` nennt dieselben Dateien, und
`third_party_licenses_test` hält beide gegeneinander. Wer eine native
Bibliothek, ein Maven-Paket, eine DLL, eine Schrift oder eine Datenquelle
hinzufügt oder anhebt (PDFium-Zweig, `sqlite3`-Paket, Commit in
`translate_source.sh`, PCRE2, Tesseract4Android), legt den Text der neuen
Fassung dort ab und trägt ihn an beiden Stellen ein.
`tool/repo_privacy_check.sh` lässt `assets/licenses/*.txt` aus, weil fremde
Copyright-Zeilen Adressen tragen; anderes gehört nicht in diesen Ordner.

#### Store-Bau und Prüfrichtlinien (#426)

**Die `Info.plist` beantwortet die Exportkontrolle mit NO, solange der App
Store Frankreich auslässt** (#426). Ohne den Schlüssel hielt App Store
Connect jeden Bau an, auch für TestFlight. PreppSuite verschlüsselt nur mit
veröffentlichten Standardverfahren, nur für die eigene Person und kostenlos:
Massenmarkt, ohne Unterlagen. Dazu zählt HTTPS, denn `package:http` nimmt
unter iOS `dart:io`, das TLS mit dem BoringSSL der Flutter-Engine macht; iOS
prüft nur die Zertifikate. „HTTPS über das System, also ausgenommen“ gilt
nur für `URLSession`. Frankreich verlangt für jede Verschlüsselung außerhalb
des Betriebssystems eine Erklärung und kommt erst in die Verfügbarkeit, wenn
sie genehmigt ist und ein Bau mit YES und
`ITSEncryptionExportComplianceCode` bereitsteht. Mit NO fragt App Store
Connect nicht nach, ein Fehler fiele also nicht auf.
`ios_privacy_manifest_test` hält den Wert, `--upload-store` lädt kein
Archiv ohne ihn hoch, und wer ein nicht genormtes Verfahren einbaut, ändert
`docs/app-store.md` (Abschnitt 1) mit.

**Unter iOS steht in `UIBackgroundModes` nur `fetch`** (#426). Der
Warnungsabruf ist ein `BGAppRefreshTask`; `processing` gehört zu
`BGProcessingTask`, den die App nie einreichte, und App Review verlangt,
dass jede genannte Hintergrundart ihrem Zweck dient (2.5.4).
`ios_background_poll_test` verlangt genau `fetch` und schlägt an, sobald
`lib/` oder `AppDelegate.swift` einen Processing-Task anmeldet; wer das
einführt, nimmt `processing` wieder auf.

**Jedes Archiv aus `tool/ios_testflight.sh` ist eine Store-Fassung, und
`--upload-store` lädt eines hoch, das App Review annehmen kann** (#426).
Bauten mit `testFlightInternalTestingOnly` lassen sich nie zur Prüfung
einreichen, und ohne `PREPPSUITE_STORE` zeigte der Bau den Ko-fi-Link, den
Richtlinie 3.1.1 ablehnt. Das Skript liest die Defines vor dem Archivieren
aus `ios/Flutter/Generated.xcconfig` zurück (`DART_DEFINES`, je Eintrag
base64). Die Adresse der Datenschutzerklärung kommt aus dem Schlüsselbund,
wird wie von `privacyPolicyOnlineUri` geprüft, statt dass die App sie still
verwirft, und nie ausgegeben, auch nicht im Probelauf
(`TESTFLIGHT_DRY_RUN=1`, mit dem `ios_testflight_test` das Skript in einem
eigenen Repository laufen lässt). App Store Connect nimmt jede Build-Nummer
nur einmal an: Eine Fassung für den App Store geht gleich mit
`--upload-store` hoch. Den Gerätetest wiederholt das Skript nicht.

**Drei Texte sind auf App Review hin geschrieben** (#426).
`store_review_texts_test` hält sie in allen drei Sprachen fest.
`firstAidDisclaimer` sagt, dass die Anleitungen keinen ärztlichen Rat
ersetzen (1.4.1). `heavyRainPrivacy` nennt die BfG und jedes Land mit
eigenem Hochwasserdienst; der Test nimmt sie aus `RiverFloodClient`, ein
neuer Landesdienst gehört also auch in den Hinweis und in
`assets/privacy/*.md`. `sharingErrorUnwritable` nennt keine Plattform mehr
(2.3.10).

### Nach 3.0.5 (#433)

**Ein Regionalschlüssel wird so genommen, wie man ihn findet, und
gespeichert wird der Kreis** (#433). Einrichtung und „Meine Region“ nahmen
genau 5 oder 12 Ziffern, „Weitere Orte“ nur 5; abgewiesen wurden gerade die
Formen, die man im Netz findet: der achtstellige Gemeindeschlüssel
(`02000000`) und Schreibweisen mit Leerzeichen (`02 0 00 000`). Die drei
Felder sind jetzt ein Widget (`RegionKeyField`) und lesen über
`readRegionKey`: Leerzeichen, Punkte, Striche und andere Trenner fallen weg,
5, 8 oder 12 Ziffern gelten, und gespeichert wird der Kreis, die ersten fünf
Ziffern, geprüft gegen `germanDistrictKeys`. Das Format bleibt: Fünf Ziffern
waren immer erlaubt, gespeicherte zwölfstellige Schlüssel gelten weiter, und
„Meine Region“ lässt einen gespeicherten Schlüssel desselben Kreises, wie er
ist. Falsche Länge, ein Name ohne gewählten Ort und ein Schlüssel, den kein
Kreis hat, bekommen je eine eigene Meldung; die letzte nennt weiter die
Postleitzahl.

**Ein Ortsname sucht in der Warnzellentabelle, und die Bezirke der
Stadtstaaten führen auf die Stadt** (#433). Hamburg-Harburg ist ein Bezirk
der kreisfreien Stadt Hamburg ohne eigenen Schlüssel; der Kreis Harburg in
Niedersachsen (03353) ist ein anderer Ort, und wer ihn wählt, bekommt die
Warnungen des falschen Kreises. Buchstaben im Feld suchen in
`DwdAreas.rows` (`RegionPlaceSearch`, einmal je Tabelle gebaut): Groß- und
Kleinschreibung, Umlaute und Akzente zählen nicht, verglichen wird mit
Wortanfängen, der Name selbst steht vorn. Jeder Vorschlag nennt Kreis, Land
und Schlüssel; Antippen trägt den Schlüssel ein, in „Weitere Orte“ auch die
Bezeichnung, wenn sie leer ist. Die Tabelle lässt Hamburgs Bezirke und
Berlins Ortsteile ohne Kreisschlüssel; `cityStateDistrictKey` setzt 02000
und 11000, in Bremen nur, wo der Name den Kreis sagt (Bremen-Nord 04011,
Bremerhaven 04012). Alles andere ohne Schlüssel -- die Alster, Seen, Berge,
Küsten, Regionen und die Stadtteile anderer Städte wie
„München-Schwabing-West“ -- wird nicht angeboten, weil kein Kreis dahinter
steht oder der Name ihn nicht sicher nennt; wer das ändert, ändert
`region_place_search_test` mit.

**Region Hannover heißt Region Hannover** (#433). `_districtNameFrom` nahm
für einen Kreis ohne „Kreis“-Zeile den kürzesten „Stadt“-Namen. Für die drei
Regionen war das eine Stadt darin: 03241 hieß in „Meine Region“ „Stadt
Lehrte“, 10041 „Stadt Püttlingen“. Ein Name, der mit „Region“,
„StädteRegion“ oder „Regionalverband“ beginnt, kommt jetzt vor den Städten;
`dwd_area_placement_test` hält die drei fest.

**Unter jedem Schlüsselfeld verlinkt ein Infofeld das amtliche
Gemeindeverzeichnis** (#433). Aufgeklappt sagt es, was der Schlüssel ist,
dass die Warnungen nach dem Kreis gehen und welchen Schlüssel Hamburg und
Berlin haben. Der Knopf darunter öffnet
`www.statistikportal.de/de/gemeindeverzeichnis` im Browser, nur auf
Tippen und mit der Adresse als Beschriftung. Dort sucht man eine Gemeinde
nach Namen und sieht ihren achtstelligen Gemeindeschlüssel; die Seite des
Statistischen Bundesamts zum Gemeindeverzeichnis verweist für einzelne
Gemeinden dorthin. Wie die anderen amtlichen Seiten, die die App öffnet,
steht der Host im Absatz „Links“ der Datenschutzhinweise und nicht in
`notAsked`. Tests ersetzen `registerLauncherProvider`.
