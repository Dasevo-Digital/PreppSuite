# iPhone und iPad über TestFlight

Bisher kam jede Fassung per Kabel auf die eigenen iPhones und iPads, aus
einem Bau, der nur für die eingetragenen Geräte signiert war. Mit
TestFlight holen sich die Geräte jede neue Fassung selbst, auch unterwegs,
und ein neues Gerät braucht keinen neuen Bau (#379).

Verteilt wird an **interne Tester**: Mitglieder des eigenen Teams in
App Store Connect, bis zu 100 Personen. Dafür prüft Apple die App nicht.
Ein Bau läuft 90 Tage. Externe Tester und die Einreichung für den App
Store gehen nur mit einem Bau aus `--upload-store` (siehe unten), und
dafür prüft Apple die App.

## Einmal einrichten

Diese Schritte erledigt selbst, wer das Entwicklerkonto führt. Nichts
davon steht im Repository.

1. **App-Eintrag.** In App Store Connect unter *Apps* eine neue App
   anlegen: Plattform iOS, Name „PreppSuite“, Bundle-ID
   `de.dasevo.preppsuite`, SKU frei wählbar. Der Name ist damit im App
   Store reserviert, die App erscheint dort aber nicht.
2. **API-Schlüssel.** Unter *Benutzer und Zugriff → Integrationen → App
   Store Connect API* einen Team-Schlüssel anlegen. Beim ersten Mal muss,
   wer das Konto führt, dort zuerst den Zugang zur API beantragen. Mit
   der Rolle *Admin* kann `xcodebuild` das Verteilungszertifikat und die
   Profile selbst anlegen. Die `.p8`-Datei lässt sich nur einmal
   herunterladen. Schlüssel-ID und Aussteller-ID stehen auf derselben
   Seite.
3. **Schlüsselbund.** Die vier Werte kommen in den Anmelde-Schlüsselbund
   des Macs, der die Releases baut, der Schlüssel selbst base64-kodiert:

   ```bash
   security add-generic-password -a preppsuite -s de.dasevo.preppsuite.team-id -w TEAM-ID
   security add-generic-password -a preppsuite -s de.dasevo.preppsuite.asc-key-id -w SCHLUESSEL-ID
   security add-generic-password -a preppsuite -s de.dasevo.preppsuite.asc-issuer -w AUSSTELLER-ID
   security add-generic-password -a preppsuite -s de.dasevo.preppsuite.asc-key -w "$(base64 -i AuthKey_SCHLUESSEL-ID.p8)"
   ```

   Base64, weil `security` einen Eintrag mit Zeilenumbrüchen, wie ihn
   jede `.p8`-Datei hat, nur als Hex-Folge wieder herausgibt. Das Skript
   kommt mit beidem zurecht und prüft, dass ein privater Schlüssel
   herauskommt. Danach die `.p8`-Datei an einem sicheren Ort ablegen oder
   löschen.

   Für den App Store kommt ein fünfter Wert dazu: die Adresse der
   veröffentlichten Datenschutzerklärung, dieselbe, die in App Store
   Connect steht (#426). Die App verlinkt sie unter *Datenschutz →
   Fassung im Netz*. Sie muss mit `https://` beginnen:

   ```bash
   security add-generic-password -a preppsuite -s de.dasevo.preppsuite.privacy-url -w https://ADRESSE
   ```
4. **Verschlüsselung.** Nichts zu tun. Ohne Antwort zur Exportkontrolle
   stünde jeder Bau auf „Fehlende Compliance“ und ließe sich auch intern
   nicht installieren. Die `Info.plist` gibt die Antwort deshalb selbst:
   `ITSAppUsesNonExemptEncryption` = NO (#426). PreppSuite verschlüsselt
   nur mit veröffentlichten Standardverfahren, und NO stimmt dafür nur,
   solange die App nicht in Frankreich erscheint. Kommt Frankreich dazu,
   braucht es YES und den Code aus der französischen Erklärung
   (`ITSEncryptionExportComplianceCode`). Warum, und was vorher zu tun
   ist, steht in
   [`app-store.md`](app-store.md#1-exportkontrolle-und-verschlüsselung).
5. **Tester.** Wer testen soll, wird unter *Benutzer und Zugriff* ins
   Team eingeladen und in TestFlight einer internen Gruppe zugeordnet.
   Ist bei der Gruppe die automatische Verteilung eingeschaltet, bekommt
   sie jeden neuen Bau ohne weiteren Klick. Auf dem Gerät die App
   *TestFlight* installieren und die Einladung annehmen.

## Je Release

Nach dem Release, vom Tag:

```bash
tool/ios_testflight.sh 3.0.1 --upload          # nur interne Tester
tool/ios_testflight.sh 3.0.1 --upload-store    # App Store und TestFlight
```

Das Skript baut aus dem Tag in einem eigenen Worktree den Übersetzer
für Geräte und ein App-Store-Archiv. Version und Build-Nummer nimmt es wie
`release.sh` aus der `pubspec.yaml` des Tags. Jeder Bau ist eine
Store-Fassung (`--dart-define=PREPPSUITE_STORE=true`), also ohne den
Ko-fi-Link (#426). Steht die Adresse der Datenschutzerklärung im
Schlüsselbund, kommt sie mit hinein
(`--dart-define=PREPPSUITE_PRIVACY_URL=…`). Danach prüft es:

- Version und Build-Nummer im Archiv
- dass Flutter mit diesen Angaben gebaut hat
- den Übersetzer
- das Widget
- die Privacy-Manifeste von App und Widget
- die Berechtigung für zeitkritische Mitteilungen
- die Antwort zur Exportkontrolle in der `Info.plist`; ohne sie lädt
  `--upload-store` nicht hoch

Erst dann lädt es hoch. Ohne Option baut und prüft es nur. Mit
`TESTFLIGHT_REF=<commit>` lässt sich ein anderer Stand zur Probe bauen;
hochgeladen wird so ein Stand nie. `TESTFLIGHT_DRY_RUN=1` prüft nur, was
vor dem Bau feststeht (Tag, Version, Schlüsselbund), zeigt, womit gebaut
und wie hochgeladen würde, und hört dann auf. Die Adresse und die Team-ID
zeigt das Skript dabei nicht an.

`release.sh` baut für iOS nur die Simulator-Fassung des Gerätetests;
der Weg in TestFlight und den App Store ist allein dieses Skript. Für
den Stand gelten dieselben Regeln wie bei `release.sh`: Gebaut wird
ein vorhandener Tag, dessen `pubspec.yaml` die verlangte Version nennt,
und die Build-Nummer kommt von dort. Der Übersetzer ist Pflicht:
`xcodebuild` läuft mit `PREPPSUITE_REQUIRE_TRANSLATOR=1` und bricht ohne
ihn ab, und das Archiv wird noch einmal darauf geprüft. Den Gerätetest im
iPhone-Simulator (`tool/release_device_check.py`) wiederholt das Skript
nicht. Es baut nach dem Release denselben Tag, dessen Gerätetest
`release.sh` schon bestanden hat; anders sind nur die beiden Angaben für
Dart.

Die beiden Arten hochzuladen:

- **`--upload`** lädt nur für interne Tester hoch
  (`testFlightInternalTestingOnly`). So ein Bau lässt sich nie zur
  Prüfung einreichen.
- **`--upload-store`** lädt einen Bau hoch, der zur Prüfung für den App
  Store eingereicht und externen Testern gegeben werden kann. Die
  internen Tester bekommen ihn genauso. Ohne die Adresse der
  Datenschutzerklärung im Schlüsselbund bricht es vor dem Bau ab.

App Store Connect nimmt jede Build-Nummer nur einmal an. Soll eine
Fassung in den App Store, deshalb gleich mit `--upload-store` hochladen;
nach `--upload` geht dieselbe Fassung nur noch mit einer neuen
Build-Nummer, also einem neuen Release.

Nach Apples Verarbeitung erscheint der Bau in TestFlight, und die Geräte
der Gruppe bekommen ihn angeboten. Was eine Einreichung außer dem Bau
braucht, steht in [`app-store.md`](app-store.md).

## Daten beim Umstieg

Die TestFlight-Fassung hat dieselbe Bundle-ID und dasselbe Team wie die
per Kabel eingespielte. Nach Apples Regeln behält iOS deshalb beim
Ersetzen den Datenordner, den Schlüsselbund und die App-Gruppe. Geprüft
wird das beim ersten Umstieg auf einem eigenen Gerät; vorher trotzdem eine
Datensicherung anlegen.
