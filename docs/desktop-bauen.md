# Desktop bauen

macOS baut hier direkt. Linux und Windows sind die beiden, die unbemerkt
kaputtgehen, weil hier niemand auf ihnen entwickelt — und beide brauchen
etwas, das nicht mitkommt.


## Wie das Linux-Paket aussehen muss

```
PreppSuite-x64/
  bundle/
    PreppSuite
    lib/
    data/
```

Also **mit** der Ebene `PreppSuite-x64` darüber, nicht mit `bundle/` an der
Wurzel. Das Paket 2.0.1 hatte sie nicht, und das ist keine Kosmetik: die
mitgeführte Fassung sucht den Ordner `PreppSuite-Daten` neben dem Programm
und geht dafür vier Ebenen nach oben (siehe
[`mitgefuehrte-fassung.md`](mitgefuehrte-fassung.md)). Wer das Archiv
auspackt, bekommt bei der flachen Form einen Ordner namens `bundle` in sein
Downloads-Verzeichnis geschüttet und legt seinen Datenordner irgendwo
daneben, wo die Suche ihn je nach Tiefe noch findet oder eben nicht.

Gepackt wird deshalb aus dem Elternverzeichnis:

```bash
mv build/linux/x64/release/bundle PreppSuite-x64/bundle
tar czf PreppSuite-<version>-linux-x64.tar.gz PreppSuite-x64
```

Gegenprobe vor dem Hochladen: `tar tzf ... | head -3` muss mit
`PreppSuite-x64/` anfangen.


## macOS

Das Mac-Paket baut `tool/release.sh` mit (#387). Es signiert mit dem
Zertifikat „Developer ID Application“ aus dem Anmelde-Schlüsselbund und legt
das Developer-ID-Profil der App ins Bündel; erst das Profil erlaubt der App den
Schlüsselbund und damit einen Datenschlüssel. Danach notarisiert
`tool/macos_notarize.sh` die App mit dem API-Schlüssel aus
`docs/testflight.md`, heftet das Ticket an und prüft, dass Gatekeeper sie als
„Notarized Developer ID“ annimmt. Erst dann entsteht das ZIP.

Zertifikat, Profile und Schlüssel stehen nicht im Repository.
`tool/macos_developer_id.py` findet sie auf dem Mac und legt fehlende Profile
über App Store Connect an:

```bash
python3 tool/macos_developer_id.py create-profile de.dasevo.preppsuite de.dasevo.preppsuite.test
```

Ein Developer-ID-Profil braucht keine eingetragenen Geräte. Das zweite ist für
„PreppSuite Test“, das `tool/macos_install.sh` aus demselben Paket macht.
Profile gelten so lange wie das Zertifikat; danach den Befehl wiederholen.
Zertifikate seit 2021 führt App Store Connect als
`DEVELOPER_ID_APPLICATION_G2`; der Helfer sucht beide Typen.

Ein ad hoc signiertes Paket wie vor #387 gibt es nur noch mit
`RELEASE_MAC_AD_HOC=1`: ohne Notarisierung und ohne Datenschlüssel.

## Windows

Ein Paket fuer andere Rechner wird **vor dem Verpacken** Authenticode-signiert.
`tool/windows_release.ps1` akzeptiert ausschliesslich einen Zertifikat-Thumbprint
aus dem lokalen Zertifikatsspeicher und eine Zeitstempel-URL; weder PFX noch
Passwort gehoeren in das Repository. Es signiert die EXE und alle geladenen DLLs,
prueft jede Signatur und schreibt danach ZIP und SHA-256-Datei.

Die C++-Laufzeit wird seit `556df7f` mit ins Paket gelegt
(`windows/CMakeLists.txt`). Ohne sie startet die App auf einem Rechner,
der sie nicht schon hat, gar nicht — und zwar lautlos.

Den Startnachweis führt `tool/windows-startcheck/` in einem Windows
Sandbox, also in einem Windows, auf dem nichts installiert ist. Auf dem
Baurechner zu starten beweist nichts. Einzelheiten in
[`tool/windows-startcheck/LIESMICH.md`](../tool/windows-startcheck/LIESMICH.md).

## Linux

```bash
sudo apt install clang cmake ninja-build pkg-config \
  libgtk-3-dev liblzma-dev \
  libwebkit2gtk-4.1-dev libsoup-3.0-dev \
  zlib1g-dev uuid-dev \
  libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
  libsecret-1-dev
```

Diese Liste ist am 20.09.2026 gegen ein frisches Ubuntu 26.04 geprüft
worden, und die letzten drei Zeilen fehlten darin. CMake meldet jedes
fehlende Modul **einzeln und erst beim Bau**, also kostet jede Lücke einen
weiteren Durchlauf. Was welches Paket verlangt:

| Modul | Paket | wofür |
|---|---|---|
| `gstreamer-1.0`, `-app-`, `-audio-` | `libgstreamer1.0-dev`, `libgstreamer-plugins-base1.0-dev` | `audioplayers_linux`, der Ton des Erste-Hilfe-Taktgebers |
| `libsecret-1` | `libsecret-1-dev` | `flutter_secure_storage_linux`, der Schlüssel der Ordner-Verschlüsselung |
| `webkit2gtk-4.1`, `libsoup-3.0` | `libwebkit2gtk-4.1-dev`, `libsoup-3.0-dev` | das Artikelfenster |

`webkit2gtk-4.0` und `libsoup-2.4` fehlen auf so einem System ebenfalls,
und das ist in Ordnung: das Plugin probiert erst 4.1 und meldet nur das
zweite — siehe unten.

Die letzten beiden sind für das Artikelfenster. Ohne sie bricht CMake ab —
mit einer irreführenden Meldung: das Plugin probiert erst `webkit2gtk-4.1`
und fällt dann auf `webkit2gtk-4.0` zurück, beschwert sich aber nur über
das zweite.

**Auf einem KDE-Desktop ist WebKitGTK nicht selbstverständlich.** Ein
frisch aufgesetztes Kubuntu 26.04 hatte weder 4.1 noch 4.0 und weder
libsoup-3.0 noch 2.4 — KDE benutzt Qt und braucht es nirgends. Unter GNOME
liegt es meist ohnehin da. Das betrifft nicht nur den Bau: zum **Lesen**
von Artikeln braucht die fertige App `libwebkit2gtk-4.1-0` auf dem
Zielrechner.

**Der Ton des Erste-Hilfe-Taktgebers läuft über GStreamer.** Zum Bauen
braucht es die Entwicklungspakete oben — hier stand einmal das Gegenteil.
Ohne sie bricht CMake in `audioplayers_linux` ab:

```
A required package was not found
  - gstreamer-1.0
```

Zum Abspielen auf dem Zielrechner braucht es dann noch
`gstreamer1.0-plugins-base` und `gstreamer1.0-plugins-good`, die ein
Desktop meist schon hat. Fehlen sie, läuft der Taktgeber weiter und sagt
auf dem Bildschirm, dass kein Ton kommt — er blinkt dann nur.

Der Übersetzer ohne Netz ist eine eigene Bibliothek, die vor dem Bau der
App entsteht (eine Viertelstunde beim ersten Mal, danach nur, was sich
geändert hat):

```bash
preppsuite_flutter/native/translate/build_linux.sh
```

Das baut `libpreppsuite_translate.so`; CMake legt sie dann nach
`bundle/lib/`. Ohne sie läuft alles weiter, nur fehlt der Übersetzer —
siehe [Freier Übersetzer ohne Netz](uebersetzer-offline-plan.md).

Ohne Linux-Maschine geht es auch im Container, siehe
[`tool/docker/`](../tool/docker/). Auf Apple-Silicon kommt dabei arm64
heraus.

## Windows

Visual Studio Build Tools 2022 mit „Desktopentwicklung mit C++" **und
zusätzlich der ATL-Komponente**:

```
Microsoft.VisualStudio.Component.VC.ATL
```

Dazu **`nuget.exe`**, seit `flutter_tts` dabei ist. Das Plugin holt sich
das Windows-Runtime-Paket über NuGet und bricht die CMake-Erzeugung sonst ab,
bevor irgendetwas übersetzt wird:

```
CMake Error at flutter/ephemeral/.plugin_symlinks/flutter_tts/windows/CMakeLists.txt:12 (message):
  nuget.exe not found.  Please install it.
```

Es ist eine einzelne Datei und braucht keine Installation — auf der
Testmaschine liegt sie in `C:\src\tools`, und der Bau bekommt sie über
`set PATH=C:\src\tools;%PATH%`:

```
powershell -Command "Invoke-WebRequest -Uri https://dist.nuget.org/win-x86-commandline/latest/nuget.exe -OutFile C:\src\tools\nuget.exe"
```

**Ein Bau, der an dieser Stelle abgebrochen ist, muss anschliessend
`flutter clean` bekommen.** Der abgebrochene Lauf hinterlaesst einen
CMake-Zwischenstand, dessen Install-Praefix auf `C:/Program Files/...`
zeigt statt in den Release-Ordner. Der naechste Lauf meldet dann Erfolg und
legt **nur `PreppSuite.exe`** ab — ohne `flutter_windows.dll`, ohne `data\`
und ohne die Plugin-DLLs. Das faellt erst auf, wenn jemand das Paket
startet. `install_manifest.txt` im Bauverzeichnis verraet es vorher.

Die ist in der Standardauswahl nicht dabei. Ohne sie bricht der Bau ab mit

```
plugin.cpp(5,10): error C1083: "atlbase.h": No such file or directory
```

und zwar in `flutter_local_notifications_windows` — dem Plugin für die
Ablauferinnerungen. Alles andere, das Artikelfenster eingeschlossen, ist
zu diesem Zeitpunkt schon übersetzt.

Nachrüsten ohne die Oberfläche:

```
"C:\Program Files (x86)\Microsoft Visual Studio\Installer\vs_installer.exe" ^
  modify --installPath "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools" ^
  --add Microsoft.VisualStudio.Component.VC.ATL --quiet --norestart
```

Die Übersetzer-Bibliothek entsteht dagegen **nicht** hier, sondern auf
einer Linux-Maschine, mit mingw-w64:

```bash
sudo apt install mingw-w64 cmake ninja-build
preppsuite_flutter/native/translate/build_windows.sh
```

Die entstandene `preppsuite_translate.dll` gehört vor dem Bau nach
`preppsuite_flutter/native/translate/build/`; CMake legt sie dann neben
die `.exe`.

## Ein Release in einem Lauf

`tool/release.sh <version>` baut alle sechs Pakete eines Releases und prüft
sie (#125). Vorher wird die Version in `pubspec.yaml` angehoben, committet,
als `v<version>` getaggt und gepusht; das Skript baut, was der Tag sagt, und
bricht ab, wenn das Arbeitsverzeichnis davon abweicht.

Reihenfolge, damit die langsamen Maschinen nicht warten: Der Linux-Build
(`tool/linux_release.sh`) startet zuerst und läuft im Hintergrund, während
der Mac das macOS- und die Android-Pakete baut und den Gerätetest im
iPhone-Simulator laufen lässt. Danach holt das Skript das Linux-Paket und
die quergebaute `preppsuite_translate.dll` und baut Windows
(`tool/windows_build.ps1`).
Linux und Windows lassen nach ihrem Build den Starttest
(`integration_test/app_start_test.dart`) laufen, der SQLite mit
Verschlüsselung, PDFium, Zstandard und den Übersetzer wirklich lädt und die
Notfallhilfe zeichnet; ohne „STARTTEST: BESTANDEN“ von beiden bricht das
Skript ab. Unter Linux braucht das eine angemeldete Desktop-Sitzung des
Build-Benutzers. Außerdem startet dort das gepackte Archiv selbst, an einem
anderen Ort ausgepackt und ohne Zugriff auf die Quellen
(`tool/linux_package_check.py`, #515); ohne „PAKET-START: BESTANDEN“ geht es
nicht weiter. Dieselbe Prüfung lehnt jede Datei ab, die eine neuere glibc als
2.38 verlangt (#534). Zum Schluss prüft das Skript PDFium in allen Paketen
gegen die Attestation, durchsucht jedes Paket nach Pfaden aus einem
Benutzerordner (`tool/package_path_check.py`, #518) und schreibt
`SHA256SUMS.txt`.

Die Maschinen und das Ziel zum Hochladen stehen nicht im Skript, sondern in
der Umgebung: `RELEASE_LINUX_HOST`, `RELEASE_WINDOWS_HOST` (ssh-Namen),
`RELEASE_DIR` (Upload-Ordner), und für `--publish` `RELEASE_API` und
`RELEASE_TOKEN`. Den Release-Text schreibt man von Hand als
`RELEASE-TEXT-v<version>.md` in den Upload-Ordner; `--publish` legt damit
das Release als Entwurf an, lädt genau die Dateien aus `SHA256SUMS.txt` und
diese selbst hoch, liest jede zurück und vergleicht die Prüfsumme. Erst dann
wird der Entwurf veröffentlicht (#353). Bricht das Hochladen ab, setzt ein
neuer Aufruf mit `--publish-only` denselben Entwurf fort; ein schon
veröffentlichtes Release ändert das Skript nicht.

Das Arbeitsverzeichnis muss im ganzen Repository dem Tag entsprechen, nicht
nur unter `preppsuite_flutter/`: Die Wurzel-`pubspec.yaml`, `pubspec.lock`,
`third_party/` und `tool/` gehen ebenso in die Pakete ein. Die Skripte für
Linux und Windows nimmt `release.sh` aus dem Tag, nicht aus dem
Arbeitsverzeichnis. Bricht ein Lauf ab, entfernt er die `.app`-Bündel unter
`build/` trotzdem (#353).

Weil der Release-Text das Ergebnis des Gerätetests nennt, das erst nach dem
Bauen feststeht, ist der übliche Ablauf dreiteilig: `tool/release.sh
<version>` baut, dann wird der Text geschrieben, dann veröffentlicht
`tool/release.sh <version> --publish-only` den Ordner, ohne noch einmal zu
bauen. Vorher prüft es die Dateien gegen `SHA256SUMS.txt`.

GitHub ist von den Build-Rechnern aus nicht immer erreichbar, und dort
liegen die Quellen des Übersetzers und die sqlite3-Bibliotheken. Am
4. November 2026 fiel es zweimal für fünf bis zehn Minuten aus. Deshalb
versucht `tool/linux_release.sh` jeden Download-Schritt fünfmal, mit
Pausen von einer, zwei, vier und acht Minuten. Kommt der Übersetzer
trotzdem nicht zustande, bricht der Linux-Lauf sofort ab, statt ohne ihn
weiterzubauen und erst im Starttest zu scheitern (#280). Danach genügt
`tool/release.sh <version> --resume`: Mac-, Android-Pakete und Gerätetest
bleiben, ein gescheiterter Linux-Lauf startet auf frischen Quellen neu,
ein laufender oder bestandener wird abgewartet.

Unter Linux und Windows lädt zusätzlich CMake das PDFium für das
printing-Plugin von GitHub (siehe „Woher PDFium kommt“). Scheitert das unter
Windows, bleibt CMake vor der Stelle stehen, an der Flutter das
Installationsziel auf den Release-Ordner setzt, und der Cache
behält den Standard `C:\Program Files\preppsuite_flutter`. Ein zweiter
Versuch im selben Ordner meldete bei 2.9.1 Erfolg und legte nur die
`PreppSuite.exe` ab. `tool/windows_build.ps1` löscht deshalb vor jedem
neuen Versuch `build\windows` (#285). Die Prüfung auf die Übersetzer-DLL
im Paket hat den Fehler bemerkt, bevor ein unvollständiges Paket
entstand.

Bei 2.9.1 war GitHub von TestKubuntu aus zweimal länger weg, als die
fünf Versuche abdecken. Die Übersetzer-Quellen auf dem festen Commit
liegen aber auch auf dem Mac, in `native/translate/build/translations`,
samt `pcre2-10.39.tar.gz` und der Marke `.source-ready-<commit>`. Ins
Build-Verzeichnis des Linux-Laufs kopiert, übernimmt `translate_source.sh`
sie ohne Netz. Wie das dauerhaft ohne GitHub geht, steht in #232.

## Woher PDFium kommt

PDFium ist die einzige fremde Binärdatei, die in ein PreppSuite-Paket
gelangt, ohne hier gebaut zu werden. Sie wird **beim Übersetzen aus dem
Netz geladen** — früher vom CMake des Plugins, seit pdfrx 2.4.8 vom
Build-Hook in `pdfium_dart` — und keiner der beiden prüft, was ankommt.
Das SQLite-Gegenstück daneben ist signiert, und die Wurzel-`pubspec.yaml`
hält das ausdrücklich fest; beim PDF-Motor galt das nicht.

`tool/pdfium_provenance.sh` schließt das für die ausgelieferten Pakete:

```bash
tool/pdfium_provenance.sh ~/Desktop/PreppSuite-Release-v<Fassung>-Upload/*
```

Verglichen wird gegen `tool/pdfium_provenance.txt`, und was dort steht,
stammt aus der **SLSA-Provenance-Attestation**, die GitHub für jede
Veröffentlichung von `bblanchon/pdfium-binaries` signiert — nicht aus
einem Download, den zufällig jemand gemacht hat.

Auf Linux, Windows und Android wird die Bibliothek Byte für Byte kopiert,
dort genügt der SHA-256. **macOS ist die Ausnahme und keine Lücke:** die
dylib wandert in ein Framework und wird beim Bauen ad-hoc signiert, ihre
Bytes müssen sich also unterscheiden. Eine Mach-O-UUID überlebt das
Signieren, deshalb wird dort sie verglichen — je eine pro Architektur,
denn das Framework ist universell.

Geprüft wird jedes PDFium im Paket, auch eines unter anderem Namen (#513).
`printing` bringt unter Linux und Windows ein eigenes mit, damit es sich
keinen globalen Zustand mit dem von `pdfrx` teilt: Stand 5200 von 2022, und
3.2.0 hat es so ausgeliefert. `preppsuite_flutter/native/printing_pdfium.cmake`
gibt dem Plugin stattdessen das Archiv aus derselben Tabelle, geprüft gegen
dessen SHA-256. Windows druckt darüber und trägt es deshalb ein zweites Mal,
als `pdfium_printing.dll`. Unter Linux bräuchte es nur `Printing.raster`,
das die App nicht benutzt; dort liegt keines im Paket.

Nach einem Wechsel von `pdfium_dart` gehört die Tabelle neu erzeugt, die
Zeile `linux-arm64` für den Bau im Container eingeschlossen;
`tool/pdfium_provenance.sh --help` sagt, wie.

## Stand

| | baut | gestartet |
|---|---|---|
| macOS | ja | ja |
| Linux | ja, x64 auf `TestKubuntu` | ja, aus dem ausgepackten Paket |
| Windows | ja, x64 auf `TestWindows` | ja, seit dem Patch an flutter_tts |

Der Startnachweis auf Windows braucht einen Umweg: über ssh gibt es keine
Fensterstation, eine GUI-App beendet sich dort sofort. Die Aufgabenplanung
startet in der angemeldeten Sitzung — `schtasks /ru <benutzer> /it`, wie in
[`../tool/windows-startcheck/LIESMICH.md`](../tool/windows-startcheck/LIESMICH.md).
Dasselbe auf Linux mit `XAUTHORITY` und `WAYLAND_DISPLAY` der laufenden
Sitzung; ohne sie meldet GTK „Could not open X display".

**Dass Windows überhaupt wieder startet, kostet eine mitgeführte
Bibliothek.** `flutter_tts` 4.2.5 nahm die App beim Start mit; warum und
was daran geändert ist, steht in
[`../third_party/LIESMICH.md`](../third_party/LIESMICH.md).

Auf Linux gebaut und gestartet: die Rail-Navigation steht, das Warnbanner
läuft mit echten BBK-Meldungen. Auf Windows liegen im Release-Ordner
`desktop_webview_window_plugin.dll` samt `Webview2Loader.dll`,
`zstandard_windows.dll`, `sqlite3.dll`, `geolocator`, `file_selector`,
`printing` und `pdfium` — also alles, worauf Karte, Wissen und Ordner
stehen. 44,6 MB, gegen 41 MB unter Linux.

## Was das Ausführen gefunden hat

Zwei Dinge, die kein Test gezeigt hätte:

1. `FlutterLocalNotificationsPlugin.initialize` bekam nie Linux- oder
   Windows-Einstellungen und warf.
2. Dahinter: **Linux kann gar keine geplanten Benachrichtigungen.** Der
   Desktop-Standard kennt nur sofortige, also implementiert das Plugin
   weder `zonedSchedule` noch `pendingNotificationRequests`.
   Ablauferinnerungen gibt es dort nicht; Warnmeldungen schon, die werden
   gezeigt und nicht geplant.
