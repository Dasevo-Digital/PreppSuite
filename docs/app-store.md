# PreppSuite im App Store

Was App Store Connect für PreppSuite wissen will, welche Antworten zum
Code passen und was vor der ersten Einreichung noch fehlt (#426).
Stand: 1. Dezember 2026, Code auf `main` nach 3.0.3. Grundlage sind der
Code und Apples Hilfeseiten in ihrer Fassung von diesem Tag; die Links
stehen bei jedem Abschnitt und gesammelt am Ende.

TestFlight für die eigenen Geräte steht in [`testflight.md`](testflight.md).
Diese Datei ist der Schritt danach: die App öffentlich im App Store.

> **Keine Rechtsberatung.** Die Antworten zu Exportkontrolle,
> Händlerstatus, Medizinprodukt und Datenschutz gibt, wer das
> Entwicklerkonto führt, und trägt dafür die Verantwortung. Hier steht,
> was der Code tut und was Apple, die US-Exportbehörde BIS und die
> französische ANSSI dazu schreiben. Wo das nicht ausreicht, hilft nur
> fachkundiger Rat.

## Auf einen Blick

Entscheiden muss, wer das Konto führt:

1. Einzelperson oder Organisation als Anbieter (Abschnitt 5).
2. Händler im Sinne des Digital Services Act oder nicht (Abschnitt 5).
3. In welchen Ländern die App erscheint. Empfehlung: zunächst ohne
   Frankreich (Abschnitt 1). Am 1. Dezember 2026 so entschieden.
4. Die Antworten zur Verschlüsselung (Abschnitt 1). Folgen aus 3; die
   `Info.plist` sagt `NO`.
5. Die Datenschutzangaben, vor allem zu Open Food Facts (Abschnitt 2).
6. Wie häufig medizinische Inhalte sind; davon hängt die Altersfreigabe
   ab (Abschnitt 3).
7. Die Erklärung, dass die App kein Medizinprodukt ist (Abschnitt 3).
8. Wer auf der Support-Seite und in der Datenschutzerklärung als Kontakt
   steht (Abschnitte 4 und 5).

Was vor der ersten Einreichung im Repository fehlte und was davon
erledigt ist, steht in Abschnitt 7.

## 1. Exportkontrolle und Verschlüsselung

### Was die App verschlüsselt

| Was | Verfahren | Woher |
|---|---|---|
| Haushaltsdatenbank, Dokumentindex, Wissensindizes | ChaCha20-Poly1305; Dateien bis 3.0.3 mit AES-256-CBC, die beim Start umgestellt werden (#419) | SQLite3 Multiple Ciphers, in die App kompiliert (`hooks: user_defines: sqlite3: source: sqlite3mc`), `core/local_database_encryption.dart` |
| Fotos von Vorrat und Besitz, private Einstellungen | AES-256-GCM, Schlüssel per HKDF-SHA256 aus dem Datenschlüssel | Dart-Paket `cryptography` (reines Dart), `core/photo_vault.dart`, `core/private_preferences.dart` |
| Datensicherung, gemeinsamer Ordner | AES-256-GCM, Schlüssel per Argon2id aus der Passphrase | `cryptography`, `features/settings/application/backup_container.dart`, `features/sharing/application/folder_crypto.dart` |
| Übertragung zwischen zwei Geräten im selben Netz | AES-256-GCM mit einem Schlüssel, der nur für diese eine Übergabe im QR-Code steht | `cryptography`, `features/transfer/application/local_handover.dart` |
| App-Sperre | Argon2id (64 MiB, 3 Durchläufe) und AES-256-GCM für den Prüfwert | `cryptography`, `core/app_lock.dart` |
| Prüfsummen, Fingerabdrücke | SHA-256, HMAC-SHA256 | `cryptography` |
| Alle HTTPS-Abrufe aus Dart | TLS | **BoringSSL im Flutter-Engine**, nicht iOS: `package:http` nimmt `dart:io`, und `dart:io` bringt seine eigene TLS-Bibliothek mit. iOS prüft nur die Zertifikate. |
| Schlüsselablage, Face ID, Dateischutz | Schlüsselbund, LocalAuthentication, Data Protection | iOS |

Der Artikelleser (WebKit) lädt nur von `127.0.0.1`, ohne TLS. Links in
den Browser öffnen Safari, also außerhalb der App.

Alle Verfahren sind veröffentlichte Standards (RFC 8439, FIPS 197 mit
NIST SP 800-38D, RFC 9106, RFC 5869, TLS). Proprietäre oder
unveröffentlichte Kryptografie enthält die App nicht. Die
Verschlüsselung schützt die Daten der nutzenden Person; die App bietet
sie nicht als Dienst für Dritte an.

Die Einschätzung „HTTPS über das Betriebssystem, also ausgenommen“ trifft
auf PreppSuite **nicht** zu. Apples Beispiel für ausgenommene
Verschlüsselung ist HTTPS über `URLSession`. PreppSuite geht über
`dart:io`. Schon deshalb verwendet die App Standardverfahren außerhalb
des Betriebssystems, auch ohne die eigene Verschlüsselung.

### Was App Store Connect fragt

App Store Connect fragt bei jedem Bau, solange die `Info.plist` nichts
dazu sagt. Ohne Antwort steht der Bau auf „Fehlende Compliance“ und
lässt sich auch in TestFlight nicht installieren. Die Fragen entsprechen
den Feldern einer Verschlüsselungserklärung in der App Store Connect
API:

1. **Proprietäre Verfahren?** Verwendet die App Verfahren, die proprietär
   sind oder von keinem internationalen Normungsgremium (IEEE, IETF,
   ITU …) anerkannt sind? (`containsProprietaryCryptography`)
2. **Standardverfahren außerhalb des Betriebssystems?** Verwendet die App
   Standardverfahren statt oder zusätzlich zur Verschlüsselung in Apples
   Betriebssystemen? (`containsThirdPartyCryptography`)
3. **Frankreich?** Soll die App im französischen App Store erscheinen?
   (`availableOnFrenchStore`)
4. Bei einer Erklärung mit Unterlagen kommt eine **Beschreibung der App**
   dazu (`appDescription`).

Im Dialog stehen die Fragen 1 und 2 als eine Auswahl: proprietär,
Standard, beides oder keins davon. Ob die App ohne Unterlagen
auskommt, leitet App Store Connect daraus und aus der Verfügbarkeit ab
(Feld `exempt`).

Apples Tabelle, welche Unterlagen daraus folgen:

| Verschlüsselung | Unterlagen in App Store Connect |
|---|---|
| nur die des Betriebssystems | keine |
| Standardverfahren, die nicht vom Betriebssystem kommen | französische Verschlüsselungserklärung, nur wenn die App in Frankreich erscheint |
| proprietäre Verfahren | US-Klassifizierung (CCATS) und französische Erklärung |

### Welche Antworten passen

| Frage | Antwort | Grund |
|---|---|---|
| Proprietäre Verfahren | **Nein** | nur veröffentlichte Standards, siehe oben |
| Standardverfahren außerhalb des Betriebssystems | **Ja** | SQLite3 Multiple Ciphers, `cryptography`, BoringSSL |
| Frankreich | **Nein** (Empfehlung, siehe unten) oder Ja | Entscheidung über die Verfügbarkeit |

Passt eine der Ausnahmen für eng begrenzte Zwecke? Gemeint sind
Verschlüsselung nur zur Authentifizierung oder Signatur, für Kopierschutz,
für Bankgeschäfte oder für medizinische Zwecke. **Nein.** PreppSuite
verschlüsselt Inhalte, damit sie vertraulich bleiben. Auch Apples
Hinweis, dass Frankreich Banking- und Medizin-Apps ausnimmt, gilt nicht.
Die Erste Hilfe macht PreppSuite nicht zu einer Medizin-App in diesem
Sinn, und verschlüsselt wird der Haushalt.

### Was daraus folgt

**Ohne Frankreich.** Standardverfahren und keine Verfügbarkeit in
Frankreich heißt: keine Unterlagen in App Store Connect. So ist es am
1. Dezember 2026 entschieden, und in der `ios/Runner/Info.plist` steht
deshalb (#426), mit einem Kommentar, der auf diesen Abschnitt verweist:

```xml
<key>ITSAppUsesNonExemptEncryption</key>
<false/>
```

`NO` heißt laut Apple: Die App, samt der Bibliotheken, die sie einbindet,
verschlüsselt nicht oder nur in einer Form, die von den
Dokumentationspflichten ausgenommen ist. Danach fragt App Store Connect
nicht mehr, auch nicht bei TestFlight-Bauten. Das Widget braucht den
Schlüssel nicht.

**Mit Frankreich.** Die App braucht eine französische
Verschlüsselungserklärung, siehe unten. Sie wird in App Store Connect
unter *App-Informationen → App Encryption Documentation* hochgeladen,
zusammen mit der Beschreibung der App. Vorher sollten App-Beschreibung
und Verfügbarkeit eingetragen sein, sonst kann Apple die Unterlagen
nicht beurteilen. Apple prüft nach eigener Angabe in etwa zwei
Arbeitstagen und gibt dann einen Code heraus. Damit lautet die
`Info.plist`:

```xml
<key>ITSAppUsesNonExemptEncryption</key>
<true/>
<key>ITSEncryptionExportComplianceCode</key>
<string>CODE-AUS-APP-STORE-CONNECT</string>
```

Vorschlag für die Beschreibung der App, auf Englisch wie die Prüfung:

> PreppSuite is a free household emergency-preparedness app. It encrypts
> the user's own data on the device and in files the user exports: the
> local database (SQLite3 Multiple Ciphers, ChaCha20-Poly1305; files from
> earlier versions use AES-256-CBC and are converted on start), photos,
> backups, a user-chosen shared folder and a one-time transfer between two
> of the user's devices (AES-256-GCM; keys from Argon2id or HKDF-SHA256).
> Network requests use TLS through the Dart runtime. Only published
> standard algorithms are used. Encryption is not offered as a service.

**USA.** Wer die App in den App Store lädt, exportiert sie aus den USA,
egal wo der Anbieter sitzt. Für PreppSuite folgt daraus nach heutigem
Stand der Export Administration Regulations (EAR) **kein Dokument**:

- Eine CCATS-Klassifizierung verlangt Apple nur bei proprietären
  Verfahren.
- Eine App, die jeder kostenlos laden kann und deren Verschlüsselung die
  nutzende Person nicht verändern kann, erfüllt nach der Lesart dieser
  Prüfung die Massenmarkt-Kriterien (Note 3 zu Kategorie 5 Teil 2). Sie
  ist damit 5D992.c. Seit der BIS-Regel vom 29. März 2021 braucht ein
  solches Massenmarkt-Endprodukt unter § 740.17(b)(1) **weder eine
  jährliche Selbstklassifizierung noch eine Klassifizierung**. Unter den
  Massenmarkt-Gütern bleibt der Jahresbericht (bis 1. Februar) nur für
  Komponenten und deren ausführbare Software.
- Apples Satz, man müsse „möglicherweise“ einen Jahresbericht einreichen,
  beschreibt die allgemeine Regel. Für ein Endprodukt wie PreppSuite
  greift die Ausnahme von 2021.
- Möglich ist auch, dass die App gar nicht unter Kategorie 5 Teil 2
  fällt: Erfasst ist dort nur, was Informationssicherheit,
  Kommunikation, Netzwerk oder Datenspeicherung als Hauptfunktion hat.
  Ob ein Vorsorgeplaner mit Datenbank „Datenspeicherung als
  Hauptfunktion“ hat, ist Auslegung. Am Ergebnis ändert es nichts.
- Der öffentliche Quelltext im GitHub-Spiegel braucht seit derselben
  Regel keine E-Mail-Mitteilung an die BIS mehr, solange er keine
  nicht standardisierte Kryptografie enthält.

Die Ausfuhr aus Deutschland, also die EU-Dual-Use-Verordnung mit ihrer
Kryptografie-Anmerkung für Massenmarkt-Software, ist hier nicht geprüft.

**Frankreich.** Wer ein Kryptomittel in Frankreich liefert, muss das,
von Ausnahmen abgesehen, bei der ANSSI anmelden. Zuständig ist der
Lieferant oder Erstimporteur. Die Nutzung selbst ist frei. Angemeldet
wird über die staatliche Plattform *démarches numériques*. Nach Apple
kontrolliert Frankreich vor allem sichere Speicherung, sichere
Kommunikation und Virenschutz. PreppSuite tut die ersten beiden. Ob
eine der Ausnahmen des Dekrets 2007-663 greift, ist hier nicht geprüft.
Die ANSSI-Seiten sperren automatische Abrufe und waren für diese Prüfung
nur über die Suche einsehbar. Formular, Fristen und Ausnahmen also vor
einer Erklärung dort selbst lesen.

### Empfehlung: zunächst ohne Frankreich

PreppSuite ist für Haushalte in Deutschland gebaut: Die Warnungen kommen
von deutschen Stellen, Starkregen- und Hochwasserkarten gibt es nur für
Deutschland, die Erste Hilfe ist auf das deutsche Notrufsystem
ausgerichtet. Eine französische Erklärung kostet ein Verfahren auf
Französisch bei der ANSSI, danach Apples Prüfung und einen neuen Bau mit
dem Code. Für einen Markt, den die App nicht bedient, lohnt das nicht.

Was es ändert:

- Unter *Preise und Verfügbarkeit* **bestimmte Länder** wählen, nicht
  „Alle Länder oder Regionen“. Die Auswahl „alle“ schließt Frankreich und
  jedes künftig hinzukommende Land ein, und das Häkchen für künftige
  Länder bleibt aus.
- Wer ein französisches Apple-Konto hat, kann die App nicht laden.
- `ITSAppUsesNonExemptEncryption` = `NO` bleibt richtig, solange Frankreich
  fehlt. **Frankreich erst freischalten, wenn die Erklärung genehmigt ist
  und ein Bau mit `YES` und Code bereitsteht.** Steht in der `Info.plist`
  `NO`, fragt App Store Connect nicht nach, und der Fehler fiele nicht
  auf.
- Nebenbei: Apps mit der alten Freigabe 17+ zeigen in Frankreich auf
  Geräten vor iOS 26 zusätzlich „18+“ (siehe Abschnitt 3).

## 2. Datenschutzangaben

### Was Apple als „erhoben“ zählt

- **Erheben** heißt: Daten verlassen das Gerät so, dass der Anbieter
  oder seine **Drittpartner** länger darauf zugreifen können, als die
  Beantwortung der Anfrage braucht. Was nur auf dem Gerät verarbeitet
  wird, gilt nicht als erhoben.
- **Drittpartner** sind Analysewerkzeuge, Werbenetzwerke, SDKs von
  Drittanbietern und andere externe Anbieter, deren Code in die App
  eingebaut ist.
- Daten, die zum Beantworten einer Anfrage gesendet und nicht behalten
  werden, muss man nicht angeben. Apples Beispiel ist eine IP-Adresse.
- Genauer Standort heißt drei oder mehr Nachkommastellen; alles Gröbere
  ist ungefährer Standort.
- Was Apple selbst erhebt, etwa Absturzberichte über TestFlight und den
  App Store oder iCloud-Backups, gibt der Anbieter nicht an.

PreppSuite hat keinen eigenen Server. Wer das Konto führt, sieht keine
der unten genannten Anfragen. Die angefragten Dienste sind öffentliche
Angebote, die der Code der App direkt aufruft. Bis auf eine Ausnahme ist
kein Code dieser Anbieter in der App, sie sind also keine Drittpartner im
Sinne Apples. Die Ausnahme ist Open Food Facts mit dem Dart-Paket
`openfoodfacts`.

### Die Datenflüsse

| Funktion | Was hinausgeht | Apples Datentyp | Erhoben? |
|---|---|---|---|
| Warnungen BBK (`warnung.bund.de`), regelmäßig, auch im Hintergrund | Kreisschlüssel der gespeicherten Regionen | ungefährer Standort | nein, öffentlicher Dienst, kein Partner |
| MeteoAlarm | das gewählte Land | – | nein |
| Krisinformation.se (`api.krisinformation.se`), nur in Schweden | nichts; immer das ganze Land | – | nein |
| DWD (Warnausblick) | Name des Bundeslands der gespeicherten Region | ungefährer Standort | nein |
| DWD (Waldbrand), PEGELONLINE, BfS-Messnetz, Umweltbundesamt, Autobahn GmbH | gewählte Station oder Strecke; Stationslisten werden ganz geladen | ungefährer Standort | nein |
| Bundesland bestimmen (Nominatim) | Position auf zwei Nachkommastellen | ungefährer Standort | nein |
| Ortssuche (Nominatim) | Suchtext | Suchverlauf | nein |
| Schutzräume, Defibrillatoren, Notfallpunkte (Overpass, QLever, WWBOTA) | Suchgebiet um einen Rasterpunkt im Kilometerabstand | ungefährer Standort | nein |
| Punkte zur Offline-Karte (QLever, Overpass) | Rahmen der Kartendatei, nicht der eigene Standort | – | nein |
| **Starkregen und Hochwasser** (BKG; BfG; Landesämter in Bayern, Nordrhein-Westfalen, Niedersachsen), nur auf Knopfdruck | **genauer Punkt** (eigene Position oder gesuchte Adresse) und 16 Punkte im Umkreis | genauer Standort | nein; steht in der Datenschutzerklärung (#425). Das Ergebnis bleibt auf den Geräten und geht nur verschlüsselt in einen gemeinsamen Ordner (#498) |
| Online-Karte (OpenStreetMap, OpenFreeMap) | Kachelkoordinaten des Ausschnitts | – | nein |
| Kartendownload (OpenFreeMap, MapTiler) | Gebiet; bei MapTiler der selbst eingetragene Schlüssel | – | nein |
| Barcode-Suche (**Open Food Facts über das SDK `openfoodfacts`**) | Barcode, Sprache, App-Name; keine Kennung | Suchverlauf | **ja, angeben (Empfehlung)** |
| Kiwix-Katalog und Archiv-Downloads | Sprache, Suchtext, gewählte Datei | Suchverlauf | nein |
| Übersetzer-Modelle (Mozilla) | Sprachpaar | – | nein |
| Erste-Hilfe-Videopaket | selbst eingetragene Adresse | – | nein |
| Gemeinsamer Ordner (iCloud Drive, Nextcloud …) | Haushalt, verschlüsselt oder offen, in den eigenen Speicher der nutzenden Person; Notfallkarten und Medikamente in Gebrauch nur verschlüsselt (#428), ebenso das Ergebnis der Starkregenprüfung und der Ort für das Tageslicht (#498) | – | nein, weder Anbieter noch Partner haben Zugriff |
| Übertragung zwischen Geräten | Haushalt, verschlüsselt, nur im örtlichen Netz | – | nein |
| Lebenszeichen per SMS | Text, auf Wunsch mit Position, über die Nachrichten-App | – | nein, die Person sendet selbst |
| Fehlerprotokoll | bleibt auf dem Gerät; weitergeben nur von Hand über Teilen | – | nein |

### Empfohlene Antworten

1. **„Ja, wir erheben Daten von dieser App.“**
2. Datentyp: **Suchverlauf**, nur für die Barcode-Abfrage.
3. Verwendung: **App-Funktionalität**.
4. Mit der Identität verknüpft: **nein**. Die App sendet keine Kennung,
   und `OpenFoodAPIConfiguration.uuid` bleibt leer.
5. Tracking: **nein**.

Ergebnis auf der Produktseite: „Nicht mit dir verknüpfte Daten:
Suchverlauf“.

**Warum Open Food Facts angeben?** Der Code des Anbieters steckt als SDK
in der App, damit ist Open Food Facts Drittpartner im Sinne Apples. Die
App kann außerdem nicht ausschließen, dass der Dienst Anfragen in seinen
Protokollen behält. Der Barcode beschreibt ein Produkt, keine Person.
Wer ihn deshalb nicht als Nutzerdaten sieht, kann auch „Nein, wir
erheben keine Daten“ wählen. Die Begründung dafür ist aber schwächer.

Alle anderen Flüsse sind nach Apples Wortlaut nicht erhoben. Sie gehören
trotzdem vollständig in die Datenschutzerklärung, denn Richtlinie 5.1.1
verlangt, jede Verarbeitung zu nennen.

**Tracking:** keines. Die Privacy-Manifeste von App und Widget sagen
`NSPrivacyTracking` = false, und eine Abfrage nach App Tracking
Transparency braucht es nicht. Entschieden am 01.12.: angegeben wird der
Suchverlauf. Das Manifest der App sagt dasselbe
(`NSPrivacyCollectedDataTypeSearchHistory`, nicht verknüpft, kein
Tracking, für die Funktion der App); das Widget erhebt nichts.
`test/ios_privacy_manifest_test.dart` hält beides fest.

**Datenschutzerklärung.** Pflicht ist eine öffentlich erreichbare URL in
App Store Connect **und ein leicht erreichbarer Link in der App**
(Richtlinie 5.1.1(i)). Den Eintrag in der App gibt es seit #425; er
zeigt den Text offline und verlinkt die öffentliche Fassung, wenn der Bau
`PREPPSUITE_PRIVACY_URL` kennt. Als Text dient [`datenschutz.md`](datenschutz.md),
eine Kopie von `preppsuite_flutter/assets/privacy/de.md`. Vor der
Veröffentlichung kommt der Verantwortliche mit Kontakt in die Fassung
außerhalb des Repositorys.

## 3. Altersfreigabe

Apples Fragebogen hat seit iOS 26 die Stufen 4+, 9+, 13+, 16+ und 18+.
Die Antworten und ihr Grund:

| Frage | Antwort | Grund |
|---|---|---|
| Kindersicherung, Altersprüfung | nein | gibt es in der App nicht |
| Uneingeschränkter Webzugriff | **nein** | Der Artikelleser zeigt nur Seiten aus dem geladenen Archiv über `127.0.0.1`. Jede Navigation aus dem Archiv heraus lehnt `article_screen.dart` ab, die Content-Security-Policy des Servers sperrt das Nachladen, und eine Brücke zu JavaScript gibt es nicht. Links in den Browser öffnen Safari außerhalb der App. |
| Nutzererzeugte Inhalte, soziale Medien | nein | Geteilt wird nur zwischen den eigenen Geräten. Angebote an die Nachbarschaft sind ein QR-Code auf dem eigenen Bildschirm, nichts wird verbreitet. |
| Nachrichten und Chat | nein | Das Lebenszeichen geht über die Nachrichten-App des Systems. |
| Geteilter Standort | **ja** | Das Lebenszeichen kann die Position enthalten. Das hebt die Freigabe nicht an. |
| Werbung | nein | |
| Vulgäre Sprache, Dating, Glücksspiel, Lootboxen | nein | |
| Horror- und Angstthemen | selten | Sirenen, Brand, Hochwasser, Strahlung und Krieg kommen sachlich vor, auch im Comic („Wenn die Großen von Krieg reden“). |
| Alkohol, Tabak, Drogen | selten | Erwähnungen in der Ersten Hilfe („kein Alkohol“). |
| **Medizinische Informationen und Behandlung** | **häufig** | 47 Anleitungen zur Ersten Hilfe als eigener Hauptbereich, ein Taktgeber für die Herzdruckmassage, dazu Medikamente im Vorrat. |
| Gesundheit und Wohlbefinden | ja | Kalorien- und Trinkmengenbedarf, Nährwerte. |
| Reife oder anzügliche Themen | selten | Apple zählt Krieg und reale Krisen dazu, siehe oben. |
| Sexuelle Inhalte, Nacktheit | nein | Die Zeichnungen der Ersten Hilfe sind schematisch. |
| Gewalt jeder Art, Waffen | nein | Verletzungen in der Ersten Hilfe sind keine dargestellte Gewalt. |
| Wettbewerbe | selten | Die Wissensprüfung zur Ersten Hilfe ist ein Quiz für sich selbst. |

**Ergebnis: 16+** auf Geräten ab iOS 26 und iPadOS 26. Den Ausschlag
gibt „häufig“ bei den medizinischen Informationen. Auf älteren Systemen
zeigt der App Store dafür **17+**. Mit „selten“ wären es 13+ bzw. 12+.
„Häufig“ ist aber die ehrliche Antwort: Erste Hilfe ist ein Hauptbereich
und über das App-Symbol direkt erreichbar. Eine zu niedrige Freigabe
verstößt gegen Richtlinie 2.3.6.

**Kinder-Kategorie:** unter *Alterskategorien und Überschreiben*
„Nicht zutreffend“. Der Comic „Mila und Nuss“ macht PreppSuite nicht zu
einer App für Kinder, und die Kinder-Kategorie ist mit 16+ ohnehin
ausgeschlossen (nur 4+ und 9+). Was das für die Texte heißt, steht in
Abschnitt 4.

**Medizinprodukt.** Wer „häufig“ medizinische Informationen angibt oder
die Kategorie *Gesundheit und Fitness* bzw. *Medizin* wählt, muss für
EU/EWR, Großbritannien und die USA erklären, ob die App ein reguliertes
Medizinprodukt ist (*App-Konformität → Regulierte Medizinprodukte*).
Passende Antwort: **Nein**. Die App gibt veröffentlichte Leitlinien für
Laien wieder. Sie stellt keine Diagnose, misst nichts und gibt keine auf
eine Person zugeschnittene Behandlung vor. Der Taktgeber schlägt einen
festen Takt (100 bis 120 in der Minute) und wertet nichts aus. Die
Entscheidung trifft, wer das Konto führt.

## 4. Metadaten

Grenzen laut Apple: Name 2 bis 30 Zeichen, Untertitel 30 Zeichen,
Werbetext 170 Zeichen, Beschreibung 4000 Zeichen, Schlüsselwörter
100 Byte (Umlaute zählen doppelt), Notizen für die Prüfung 4000 Byte.

### Name, Untertitel, Schlüsselwörter

| | Deutsch (Hauptsprache) | Englisch | Spanisch |
|---|---|---|---|
| Name | PreppSuite | PreppSuite | PreppSuite |
| Untertitel | Vorsorge für den Haushalt | Emergency prep for households | Preparación para emergencias |
| Schlüsselwörter | `Notvorrat,Erste Hilfe,Warnung,Unwetter,Hochwasser,Stromausfall,Notfall,Checkliste,Katastrophenschutz` (100 Byte) | `emergency,preparedness,first aid,supplies,stockpile,warning,flood,blackout,checklist,offline` (92 Byte) | `emergencia,primeros auxilios,reservas,alerta,inundación,apagón,lista,sin conexión,catástrofe` (96 Byte) |

Mit dem App-Eintrag aus `testflight.md` (Schritt 1) ist der Name
reserviert. Die
Schlüsselwörter enthalten keine fremden Marken und keine App-Namen,
also kein NINA, Wikipedia, Kiwix, OpenStreetMap, BBK oder DWD
(Richtlinie 2.3.7). Den Namen der App wiederholen sie nicht, er ist
ohnehin durchsuchbar.

### Beschreibung: was drinstehen muss und was nicht

1. **Keine Warnung in Echtzeit versprechen.** Die App fragt Warnungen ab,
   wenn sie offen ist, und im Hintergrund über `BGAppRefreshTask`. Wann
   das läuft, entscheidet iOS, und es kann Stunden dauern. Nach dem
   Beenden über den App-Umschalter läuft es gar nicht. Also kein
   „sofort“, „in Echtzeit“ oder „rechtzeitig gewarnt“. Die Beschreibung
   sagt ausdrücklich, dass die App Sirenen, Cell Broadcast und amtliche
   Warn-Apps nicht ersetzt; der Warnbildschirm sagt das schon heute.
2. **Keine kritischen Hinweise versprechen.** Die App hat nur die
   Berechtigung für zeitkritische Mitteilungen
   (`com.apple.developer.usernotifications.time-sensitive`), keine für
   kritische Hinweise. Zeitkritisch kommen schwere und extreme Warnungen
   durch einen Fokus, und nur, wenn Mitteilungen erlaubt sind. Ein Ton
   bei stummgeschaltetem Gerät ist nicht vorgesehen.
3. **Erste Hilfe mit Quelle und Grenze.** Leitlinien 2025 des European
   Resuscitation Council (deutsche Fassung des German Resuscitation
   Council) und der IFRC, jede Anleitung mit ihrer Quelle. Dazu der Satz,
   dass die Anleitungen keinen Kurs, keinen Notruf und keinen ärztlichen
   Rat ersetzen. Kein „rettet Leben“.
4. **Kein Eindruck eines amtlichen Angebots.** Behörden nur als Quelle
   nennen, ohne Logos und ohne „offiziell“. Das BBK hat die Nutzung seiner
   Comics abgelehnt; erlaubt ist nur der Hinweis auf das BBK als Quelle.
   Ein Satz wie „PreppSuite ist kein Angebot einer Behörde“ gehört hinein.
5. **Nicht auf Kinder ausrichten.** „Für Kinder“ und „For Kids“ sind der
   Kinder-Kategorie vorbehalten. Name, Untertitel, Symbol, Bildschirmfotos
   und Beschreibung dürfen nicht nahelegen, dass sich die App vor allem an
   Kinder richtet (Richtlinien 2.3.8, 5.1.4). Den Comic als
   Bildergeschichte für Familien beschreiben und nicht als erstes
   Bildschirmfoto zeigen.
6. **Nur Apple-Plattformen.** Kein Android, Windows, Linux, keine anderen
   Stores (2.3.10), kein Ko-fi, keine Preise.
7. **Offline genau sagen.** Ohne Netz gehen Erste Hilfe, Vorrat,
   Checklisten, Notfallkarten sowie geladene Karten und Archive.
   Warnungen, Suche und Downloads brauchen Netz.
8. **Datenschutz genau sagen.** „Kein Konto, kein Server des Projekts,
   keine Werbung, kein Tracking“ stimmt. „Keine Daten verlassen das
   Gerät“ stimmt nicht, denn öffentliche Dienste sehen IP-Adresse und
   Anfrage.

Bausteine für die deutsche Fassung:

> PreppSuite hilft einem Haushalt, sich auf Stromausfall, Unwetter und
> andere Notlagen vorzubereiten: Vorräte mit Haltbarkeit und Bedarf,
> Checklisten, Notfallplan und Notfallkarten, Erste Hilfe ohne Netz,
> Karten und Nachschlagewerke zum Herunterladen.
>
> Warnungen und Messwerte öffentlicher Stellen ruft die App ab, wenn sie
> geöffnet ist, und im Hintergrund, wenn iOS es zulässt. Wann das ist,
> entscheidet iOS; es kann Stunden dauern. PreppSuite ersetzt keine
> Sirene, keine Warnung per Cell Broadcast und keine amtliche Warn-App
> und ist kein Angebot einer Behörde.
>
> Die 47 Anleitungen zur Ersten Hilfe folgen den Leitlinien 2025 des
> European Resuscitation Council und der IFRC, die zu Kohlenmonoxid den
> Feuerwehren; jede nennt ihre Quelle.
> Sie ersetzen keinen Erste-Hilfe-Kurs, keinen Notruf und keinen
> ärztlichen Rat.
>
> Kein Konto, keine Werbung, kein Tracking. Die Daten liegen
> verschlüsselt auf dem Gerät. Für Warnungen, Suche, Karten und Downloads
> fragt die App öffentliche Dienste direkt an; welche Angaben dabei
> übertragen werden, steht in der Datenschutzerklärung.

Werbetext (freiwillig, änderbar ohne neue Fassung): „Vorräte,
Checklisten, Erste Hilfe und Warnungen an einem Ort. Ohne Konto; die
Daten bleiben auf dem Gerät.“

### Adressen

- **Support-URL (Pflicht).** Laut Apple muss sie zu echten
  Kontaktangaben führen, also ladungsfähiger Anschrift, E-Mail und
  Telefon, soweit örtliches Recht das verlangt. Das Repository nennt
  absichtlich keine. Die Seite muss außerhalb davon liegen, und wer das
  Konto führt, entscheidet, welche Angaben dort stehen.
- **Datenschutz-URL (Pflicht).** Eine öffentliche Seite mit der
  ergänzten `datenschutz.md` und einem Verantwortlichen samt Kontakt. Die
  Datei sagt selbst, dass dieser vor einer Store-Veröffentlichung
  einzutragen ist. Dieselbe Adresse kommt in den Schlüsselbund
  (`de.dasevo.preppsuite.privacy-url`, siehe `testflight.md`); der Bau
  für den App Store gibt sie der App mit, und ohne sie bricht er ab.
- **Marketing-URL:** freiwillig.

### Bildschirmfotos

Pflicht ist mindestens eines je Gerätegröße, höchstens zehn, als PNG
oder JPEG ohne Transparenz. Kleinere Größen rechnet App Store Connect
selbst herunter.

| Gerät | Pflicht | Größe hochkant |
|---|---|---|
| iPhone mit Dynamic Island, mittleres Display (iPhone 17, 17 Pro, 16 Pro u. a.) | ja | 1206 × 2622 oder 1179 × 2556 |
| iPad 13 Zoll (iPad Pro M4/M5, iPad Air M2 und neuer) | ja, die App läuft auf dem iPad (`TARGETED_DEVICE_FAMILY = "1,2"`) | 2064 × 2752 oder 2048 × 2732 |

- Die Bilder zeigen die App im Gebrauch (2.3.3) und die iPad-Bilder das
  iPad-Layout mit mehreren Spalten, kein vergrößertes Telefon.
- Sie müssen für 4+ taugen, auch wenn die App 16+ hat (2.3.8): keine
  Zeichnungen von Wunden oder Blutungen.
- Daten sind erfunden (2.3.9): die Test-App mit dem Beispielhaushalt,
  wie bei den Bildern im README.
- Ab April 2027 verlangt Apple für Bauten mit dem SDK von iOS 27.1 auch
  Bilder für das iPhone Duo.

### Kategorie, Copyright, Rechte, Preis

- **Kategorie:** primär **Dienstprogramme**, sekundär
  **Nachschlagewerke**. Nicht *Medizin* oder *Gesundheit und Fitness*:
  Das bringt die Erklärung zum Medizinprodukt und eine strengere Prüfung
  nach 1.4.1 mit sich, und es trifft den Zweck der App nicht.
  *Wetter* (mit Unwetterwarnungen in Apples Beschreibung) ginge als
  zweite Kategorie.
- **Copyright:** `2026 Dasevo Digital`, wie in `LICENSE`. Das Zeichen ©
  setzt Apple selbst davor. Die Zeile nennt, wem die Rechte gehören; das
  bestätigt, wer das Konto führt.
- **Inhaltsrechte:** „Ja, die App enthält oder zeigt Inhalte Dritter“, und
  die Rechte dafür liegen vor:
  - OpenStreetMap (ODbL, Namensnennung auf der Karte) und Open Food Facts
    (ODbL).
  - Warnungen und Messwerte öffentlicher Stellen.
  - Gefahrenkarten (dl-de/by-2-0, Quelle auf dem Bildschirm).
  - Leitlinien von ERC/GRC und IFRC. Die IFRC erlaubt Kopien nur für
    nicht kommerzielle Zwecke mit Quellenangabe. Solange IFRC-Inhalte in
    der App stehen, bleibt sie deshalb kostenlos, ohne Werbung und ohne
    In-App-Käufe; siehe [`erste-hilfe.md`](erste-hilfe.md) und
    [`anfrage-ifrc.md`](anfrage-ifrc.md).
  - Archive, Karten und Videopakete lädt die nutzende Person selbst; sie
    behalten ihre eigenen Lizenzen. Der Comic ist eigenes Material.
- **Digitale Waren und Dienste:** „Nein“. Die App ist kostenlos und hat
  keine In-App-Käufe. In der Store-Fassung fehlt auch der Ko-fi-Link
  (Richtlinie 3.1.1).
- **Preis:** kostenlos.
- **Apple-Silicon-Macs und Vision Pro:** App Store Connect bietet
  iPad-Apps dort standardmäßig an. Für den Mac gibt es die eigene
  Fassung (Abschnitt 8), und die iPad-Fassung ist dort nicht geprüft.
  Beides abwählen, solange niemand es getestet hat.
- **Barrierefreiheit:** Apples Angaben dazu sind noch freiwillig.

### Notizen für die Prüfung

Auf Englisch, weil die Prüfer Englisch lesen. Rund 2300 Byte:

```text
PreppSuite is a household emergency-preparedness app for Germany. There is
no account and no login. All household data stays on the device; we run no
server.

Getting started: on first launch tap "Start a new household", enter a
household name and the number of people, keep the country "Germany". The
regional key is optional (example: 110000000000 for Berlin). Tap
"Get started".

Warnings: tab "Warnings". They come from public German services
(warnung.bund.de, MeteoAlarm). If none are active for the chosen region,
turn off the filter "My regions" to see all current warnings in Germany.
Background updates use BGAppRefreshTask (background mode "fetch"); iOS
decides when it runs, so the app does not promise timely delivery and says
so on screen. Severe and extreme warnings are sent as time-sensitive
notifications if the user allows notifications. No critical alerts.

First aid: "Emergency" > "First aid". 47 guides, built in and readable
offline. 17 follow the European Resuscitation Council Guidelines 2025
(German Resuscitation Council edition), 29 the IFRC International first
aid, resuscitation and education guidelines 2025. Each guide names its
source chapter on screen. A bar on every page dials 112. The app does not
diagnose, measure or give individual treatment advice; the compression
pacer plays a fixed beat of 100-120 per minute.

Downloads: offline maps, Kiwix ZIM archives, translation models and a
first aid video pack are optional data downloads; the size is shown
before each download. The article reader shows only pages of the
downloaded archive, served from 127.0.0.1; links leaving the archive are
blocked. There is no web browsing inside the app; source links open
Safari.

Location: the app shows the user's own coordinates so they can read them
to an emergency dispatcher. Calls go through the Phone app; the app does
not contact emergency services itself.

Permissions: location (when in use) for the federal state, nearby
shelters and defibrillators and the user's coordinates; camera for
barcodes, QR codes and photos; photo library to attach a picture to an
item; local network to move a household between two devices on the same
Wi-Fi (needs a second device); Face ID only for the optional app lock.

No in-app purchases, no ads, no tracking, no analytics.
```

## 5. Konto

### Einzelperson oder Organisation

| | Einzelperson | Organisation |
|---|---|---|
| Verkäufername im App Store | der **persönliche, amtliche Name** | der Name der juristischen Person |
| Voraussetzungen | Apple-Konto mit Zwei-Faktor-Anmeldung, Volljährigkeit, Anschrift (kein Postfach) | juristische Person (keine Handels- oder Fantasienamen, keine Zweigstellen), **D-U-N-S-Nummer**, eigene Website und E-Mail unter deren Domain, Zeichnungsbefugnis |
| Händlerangaben nach DSA (falls Händler) | Anschrift oder Postfach, Telefon, E-Mail, selbst eingetragen | die Anschrift der D-U-N-S-Nummer, dazu Telefon und E-Mail |

Eine bestehende Mitgliedschaft als Einzelperson lässt sich auf Anfrage
bei Apple in eine Organisation umwandeln. Verlangt wird, dass man die
Organisation gegründet hat, dazu die D-U-N-S-Nummer. Richtlinie
5.1.1(ix) will Apps aus stark regulierten Bereichen, Gesundheit
eingeschlossen, von einer juristischen Person. PreppSuite erbringt keine
Gesundheitsleistung und verlangt keine Gesundheitsdaten; die
Notfallkarten sind freiwillig. Ein Prüfer könnte das aber anders sehen,
und dann wäre ein Organisationskonto die Antwort.

### Händler nach dem Digital Services Act

Jedes Konto muss erklären, ob es Händler ist, auch ohne Verfügbarkeit in
der EU. Apple prüft das nicht selbst. Anhaltspunkte nach Apple und der
EU-Kommission:

- Einnahmen aus der App, etwa durch Verkauf, In-App-Käufe oder Werbung
- geschäftliche Werbung gegenüber Verbrauchern
- eine Umsatzsteuer-Registrierung
- Entwicklung im Rahmen eines Gewerbes oder Berufs

Wer als Hobby ohne Absicht auf Einnahmen entwickelt, ist eher kein
Händler. Eine Rechtsform mit Geschäftstätigkeit spricht eher dafür.

- **Händler:** Auf der Produktseite stehen in allen 27 EU-Ländern
  Anschrift, Telefon und E-Mail. E-Mail und Telefon werden mit Code
  bestätigt. Dazu kommt ein Nachweis für Name und Anschrift des Geschäfts
  und, falls noch nicht hinterlegt, eine Bankverbindung. Außerdem bestätigt
  man, dass das Angebot EU-Recht einhält. Optional ist eine URL für
  Kennzeichnungen. Der Status lässt sich je App abschalten.
- **Kein Händler:** Es wird nichts veröffentlicht. Kunden in der EU
  erfahren, dass die Verbraucherrechte gegenüber dem Anbieter nicht
  gelten.

### Was zu entscheiden ist

1. Einzelperson (Klarname als Verkäufer) oder Organisation (D-U-N-S,
   Website, Umwandlung).
2. Händler oder nicht, und damit welche Kontaktdaten öffentlich werden.
3. Welche Kontaktangaben auf die Support-Seite und als Verantwortlicher
   in die Datenschutzerklärung kommen. Ob deutsches Recht für die
   Produktseite oder die Support-Seite ein Impressum verlangt, ist hier
   nicht geprüft.
4. Ob die Erklärungen zu Händlerstatus und Nicht-kommerzialität gegenüber
   der IFRC zusammenpassen (Abschnitt 4, Inhaltsrechte).

## 6. Risiken nach den Prüfrichtlinien

| Richtlinie | Was Apple verlangt | Wie PreppSuite es erfüllt | Was fehlt |
|---|---|---|---|
| 1.4.1 Medizin | strengere Prüfung für Medizin-Apps; Messungen belegen; an ärztlichen Rat erinnern | Leitlinien ERC/GRC und IFRC 2025 mit Quelle je Anleitung. Ein Hinweis, dass Anleitungen keinen Kurs, keinen Notruf und keinen ärztlichen Rat ersetzen und dass für alles Weitere eine Ärztin oder ein Arzt zu fragen ist (`firstAidDisclaimer`, seit #426), dazu auf jeder Seite der Streifen zum Notruf 112. Die App misst und diagnostiziert nichts. Bei Jodtabletten nennt die App keine Dosis und verweist auf die Behörden. | – |
| 1.4.2 Dosierungsrechner | nur von zugelassenen Stellen | Die Reichweite eines Medikaments rechnet Bestand durch die selbst eingetragene Tagesmenge; sie bestimmt keine Dosis. Die einzige Dosis im Text (Erfrierung, Schmerzmittel) zitiert die Leitlinie. | – |
| 2.3 Metadaten | genaue Angaben, keine fremden Plattformen | siehe Abschnitt 4. `sharingErrorUnwritable`, das unter iOS erscheint, wenn ein Ordner nicht beschreibbar ist, nennt seit #426 keine Plattform mehr (2.3.10). | – |
| 2.3.6 Altersfreigabe | ehrlich beantworten | Abschnitt 3 | – |
| 2.5.2 Code nachladen | kein Code, der Funktionen ändert | Archive, Karten, Übersetzermodelle und Videopakete sind Daten. Der Übersetzer selbst ist im Bündel (`preppsuite_translate.framework`). Skripte aus ZIM-Archiven laufen nur in WebKit, ohne Netz und ohne JavaScript-Brücke. | – |
| 4.7 HTML5-Inhalte | Index, Filter, Altersgrenze für nachgeladene Mini-Apps | ZIM-Archive sind Dokumente wie ein E-Book. Vorgeschlagen wird aber auch PhET mit interaktiven Versuchen in HTML5 (`recommended_archives.dart`). | geringes Risiko; falls ein Prüfer es beanstandet, PhET aus den Vorschlägen der Store-Fassung nehmen |
| 2.5.4 Hintergrund | Hintergrunddienste nur für ihren Zweck | `fetch` für den Warnungsabruf über `BGAppRefreshTask`, und nur `fetch`: `processing` ist gestrichen (#426), denn die App reicht nur `BGAppRefreshTaskRequest` ein (`registerPeriodicTask` in `AppDelegate.swift` und Dart). Kein Audio, kein Standort im Hintergrund. | – |
| 2.5.5 IPv6 | muss in reinen IPv6-Netzen funktionieren | Alle Abrufe gehen über Hostnamen, das trägt NAT64. | Die Übertragung zwischen Geräten bindet nur IPv4 (`HttpServer.bind(InternetAddress.anyIPv4, 0)`) und geht in einem reinen IPv6-Netz nicht. Ein Prüfer testet sie kaum (zwei Geräte nötig); in den Notizen erwähnt. |
| 2.5.6 WebKit | Webinhalte nur mit WebKit | `webview_flutter` nimmt WKWebView. | – |
| 3.1.1 Zahlungen | Trinkgeld nur per In-App-Kauf, außer im US-Store | `SupportCard` fehlt, wenn mit `--dart-define=PREPPSUITE_STORE=true` gebaut wird (#197). `tool/ios_testflight.sh` baut jedes Archiv so und prüft das in `Generated.xcconfig` nach (#426). | – |
| 4.0 Design, 2.4.1 iPad | brauchbar auf jedem unterstützten Gerät | iPhone und iPad, alle Ausrichtungen auf dem iPad, ab etwa 1140 px Breite mehrspaltig (`AdaptiveColumns`). `UIRequiresFullScreen` fehlt, also muss die App mit geteiltem Bildschirm und frei skalierbaren Fenstern unter iPadOS 26 umgehen. | Am 1. Dezember 2026 im Simulator auf dem iPad Pro 13″ (M5, iPadOS 26.5) im Hochformat durchgegangen: Navigationsleiste links, Inhalte über die volle Breite, Einrichtung, Vorrat, Erste Hilfe und Checklisten ohne Befund. Dabei gefunden und behoben: Wer den CSV-Import mit „Zurück“ verließ, während die Zeilen noch geschrieben wurden, verlor die Startseite, und das Fenster blieb schwarz (`test/widget/csv_import_leave_test.dart`). Offen: iPad 11″, Querformat und geteilter Bildschirm |
| 4.2.3 Downloads | Größe nennen, vorher fragen | Nichts muss beim ersten Start geladen werden. Jeder Download nennt seine Größe vorher. | – |
| 5.1.1 Datenschutz | Datenschutzerklärung als URL und in der App; Zweck jeder Berechtigung; Datensparsamkeit | Berechtigungstexte auf Deutsch, Englisch und Spanisch (#411). Kein Konto, also keine Kontolöschung nötig. Standort wird gerundet, wo die genaue Position nicht gebraucht wird. | Erledigt (#425): Eintrag „Datenschutz“ in der App, Text auf dem Stand des Codes. Offen: veröffentlichte Fassung mit dem Verantwortlichen (Abschnitt 7, Punkt 11). |
| 5.1.2 Weitergabe | Weitergabe an Dritte offenlegen, vorher zustimmen lassen | Die App gibt Daten nur weiter, um eine Anfrage zu beantworten. Kein Tracking, keine Analyse. Die Starkregenprüfung läuft nur auf Knopfdruck und nennt dabei das BKG, für die Hochwasserkarten die Länder Niedersachsen, Bayern und Nordrhein-Westfalen und die BfG, dazu OpenStreetMap (`heavyRainPrivacy`, seit #426 mit den Hochwasserdiensten). | – |
| 5.1.3(ii) Gesundheitsdaten | keine persönlichen Gesundheitsdaten in iCloud | Datenbank und Datensicherung sind verschlüsselt, die Datenbank ist von der iCloud-Sicherung des Geräts ausgenommen. **Notfallkarten und Medikamente in Gebrauch** (mit Tagesmenge, Karte oder Rezept-Erinnerung) gehen nur in einen **verschlüsselten** gemeinsamen Ordner, auf allen Plattformen (#428). Ein offener Ordner, etwa in iCloud Drive, erhält sie nicht; ein Gerät schreibt seine eigene Datei dort einmal neu, wenn eine frühere Fassung sie noch hineingeschrieben hat, und übernimmt sie aus keiner Klartextdatei. Ordnerkarte, Notfallkarten und Beitritt sagen das. Übergabe und Sicherung sind verschlüsselt, die QR-Kette wird nirgends abgelegt. | Geräte, die nicht aktualisiert werden, schreiben weiter alles in einen offenen Ordner, und ältere Fassungen der Dateien bleiben in Cloud-Verläufen. Entfernen lässt sich das nur durch Versiegeln des Ordners und „Klartextdateien löschen“ (#342). |
| 5.1.4, 1.3 Kinder | Kinder-Kategorie nur mit ihren Regeln; Metadaten nicht auf Kinder ausrichten | nicht in der Kinder-Kategorie; der Comic ist Teil der App; keine Daten von Kindern | Texte nach Abschnitt 4 |
| 5.1.5 Standort | Ortungsdienste nicht zum Erbringen von Notdiensten | Die App zeigt die eigene Position zum Vorlesen am Telefon. Der Anruf geht über die Telefon-App, und die App meldet nichts an eine Leitstelle. | in den Notizen erklärt |
| 5.2 Rechte Dritter | keine fremden Marken und Inhalte ohne Recht | Behörden und Quellen nur als Quelle, ohne Logos; Lizenzen in `THIRD_PARTY_NOTICES.md` | Erledigt (#354): Lizenzseite in der App, `THIRD_PARTY_NOTICES.md` nennt dieselben Texte. |

## 7. Was vor der ersten Einreichung im Repository fehlt

Jeder Punkt ist eine eigene Aufgabe. Wo einer erledigt ist, steht es
beim Punkt.

1. **Ein Bau für den App Store.** `tool/ios_testflight.sh` lud nur mit
   `testFlightInternalTestingOnly` hoch; solche Bauten lassen sich nicht
   zur Prüfung einreichen. Außerdem fehlte dort
   `--dart-define=PREPPSUITE_STORE=true`. Erledigt (#426): Jeder Bau des
   Skripts ist eine Store-Fassung, und
   `tool/ios_testflight.sh <version> --upload-store` lädt ohne
   `testFlightInternalTestingOnly` hoch, mit der Adresse der
   Datenschutzerklärung aus dem Schlüsselbund
   (`de.dasevo.preppsuite.privacy-url`); ohne sie bricht es ab.
   `--upload` bleibt für interne Tester. Siehe
   [`testflight.md`](testflight.md#je-release).
2. **`ITSAppUsesNonExemptEncryption`** in `ios/Runner/Info.plist` nach
   der Entscheidung aus Abschnitt 1, ohne Frankreich `false`. Erledigt
   (#426); `test/ios_privacy_manifest_test.dart` hält den Wert fest.
3. **`processing` aus `UIBackgroundModes` streichen**, solange nichts einen
   `BGProcessingTask` einreicht. Erledigt (#426):
   `test/ios_background_poll_test.dart` verlangt genau `fetch` und
   schlägt an, sobald der Code einen Task der Processing-Art einreicht.
4. **Datenschutzerklärung in der App:** ein Eintrag unter *Einstellungen →
   Über PreppSuite*, der die öffentliche Seite öffnet. Offline sollte er
   die Kurzfassung zeigen. Erledigt (#425): Der Eintrag „Datenschutz“
   zeigt den ganzen Text offline auf Deutsch, Englisch und Spanisch und
   verlinkt die öffentliche Fassung, wenn der Bau sie mit
   `PREPPSUITE_PRIVACY_URL` kennt.
5. **`datenschutz.md` ergänzen:**
   - Stand und Fassung aktualisieren.
   - Den Absatz zur Mac-Signatur streichen; seit 3.0.3 sind die Mac-Pakete
     signiert.
   - Starkregen und Hochwasser nachtragen: BKG, BfG, LfU Bayern, Land
     NRW, NLWKN, mit genauem Punkt und Umkreis.
   - Die Übersetzermodelle von Mozilla und das Videopaket von einer
     selbst gewählten Adresse nachtragen.
   - Den Verantwortlichen mit Kontakt eintragen.
   - Sagen, dass die angefragten Dienste eigenständige Anbieter mit
     eigenen Bedingungen sind (5.1.1(i)).

   Erledigt (#425) bis auf den Verantwortlichen: Der steht als Platzhalter
   im Repository und kommt erst in die veröffentlichte Fassung außerhalb.
   `test/features/settings/privacy_policy_text_test.dart` verlangt, dass
   jeder Dienst, den der Code anfragt, in allen drei Sprachen genannt ist.
6. **`heavyRainPrivacy`** um die Hochwasserdienste erweitern. Erledigt
   (#426): Der Hinweis nennt die Länder mit eigenem Dienst und die BfG,
   wie die Datenschutzerklärung; `test/l10n/store_review_texts_test.dart`
   leitet die Länder aus `RiverFloodClient` ab.
7. **`firstAidDisclaimer`** um den ärztlichen Rat ergänzen. Erledigt
   (#426); `test/l10n/store_review_texts_test.dart` hält es in allen drei
   Sprachen fest.
8. **`sharingErrorUnwritable`** unter iOS ohne den Satz über Android.
   Erledigt (#426): Der Text nennt auf allen Systemen keine Plattform
   mehr, nur noch den verlorenen Zugriff, etwa nach einer Neuinstallation.
9. **Notfallkarten und offene Ordner:** erledigt mit #428. Notfallkarten
   und Medikamente in Gebrauch gehen nur in einen verschlüsselten Ordner,
   siehe 5.1.3(ii) in Abschnitt 6.
10. **Lizenzhinweise in der App**, etwa über Flutters `showLicensePage`
    unter *Über PreppSuite*. Erledigt (#354): Eintrag „Lizenzen“ mit den
    nativen Bibliotheken, der Schrift und den Datenquellen je Plattform.
11. **Support-Seite und Datenschutzseite** außerhalb des Repositorys,
    mit den Kontaktangaben aus Abschnitt 5.
12. **Die Mac-Fassung:** Kategorie und Verschlüsselungsangabe in
    `macos/Runner/Info.plist`, ein eigenes Privacy-Manifest und ein Bau
    für den Mac App Store. Erledigt (#457), siehe Abschnitt 8.

Danach, in App Store Connect:

- Verfügbarkeit ohne Frankreich
- Exportangaben
- Datenschutzangaben
- Altersfreigabe
- Erklärung zum Medizinprodukt
- Inhaltsrechte und Fragebogen zu digitalen Waren
- Händlerstatus
- Metadaten und Bildschirmfotos
- Notizen für die Prüfung

Die Abgabe selbst ist ein eigener Bau aus
`tool/ios_testflight.sh <version> --upload-store`, siehe Punkt 1.

## 8. Der Mac im App Store

Die Mac-Fassung ist kein eigener Eintrag, sondern eine zweite Plattform
des vorhandenen: Die Bundle-ID `de.dasevo.preppsuite` gilt für alle
Plattformen, also teilen iPhone, iPad und Mac Namen, Kategorie,
Altersfreigabe, Datenschutzangaben, Preis und Verfügbarkeit (Universal
Purchase). Je Plattform eigen sind die Version mit Beschreibung,
Schlüsselwörtern, Bildschirmfotos, Neuigkeiten und Notizen für die
Prüfung, und der Bau.

### Was im Repository dafür steht

- **Sandbox:** seit 0.14.0 an (`macos/Runner/Release.entitlements`),
  ohne vorübergehende Ausnahmen (Richtlinie 2.4.5).
- **Kategorie:** `LSApplicationCategoryType` in
  `macos/Runner/Info.plist`, Dienstprogramme wie in Abschnitt 4. Ohne
  sie nimmt App Store Connect das Paket nicht an.
- **Verschlüsselung:** `ITSAppUsesNonExemptEncryption` = `NO` wie auf
  dem iPhone, mit derselben Bedingung: ohne Frankreich (Abschnitt 1).
- **Privacy-Manifest:** `macos/Runner/PrivacyInfo.xcprivacy`, das des
  iPhones ohne den Grund für das Widget (1C8F.1).
- **Bau:** `tool/macos_appstore.sh <version>` baut den Tag als
  Xcode-Archiv, signiert für den Store, und exportiert ein `.pkg`. Es
  prüft Version, Kategorie, Manifest, Sandbox, Übersetzer, beide
  Architekturen und die Signaturen und lässt Apple das Paket prüfen.
  `--upload` lädt es zu App Store Connect hoch. Eingereicht wird nichts.

`test/macos_appstore_test.dart` hält das fest.

Die Zertifikate (Apple Distribution, Mac Installer Distribution) und das
Profil für den Store legt Xcode beim ersten Lauf mit dem API-Schlüssel
selbst an. Der Schlüssel braucht dafür die Rolle *Admin*, wie für
TestFlight ([`testflight.md`](testflight.md)).

Die heruntergeladene Fassung aus `tool/release.sh` (Developer ID,
notarisiert) bleibt daneben bestehen. Beide sind dieselbe App mit
demselben Datencontainer.

### In App Store Connect, einmal

1. Die App öffnen, in der Seitenleiste **Plattform hinzufügen** →
   **macOS**, Versionsnummer wie der Tag (etwa `3.0.9`). Erst danach
   nimmt App Store Connect einen Mac-Bau an; vorher scheitert schon die
   Prüfung im Skript.
2. **Verfügbarkeit:** unter *Preise und Verfügbarkeit* gilt die
   Länderauswahl ohne Frankreich auch für den Mac. Prüfen, dass sie noch
   so steht.
3. **Datenschutzangaben** (Abschnitt 2) gelten für beide Plattformen.
   Nichts Neues: Der Mac-Bau fragt dieselben Dienste an.

### Je Mac-Version

1. **Texte:** Beschreibung, Schlüsselwörter, Werbetext, Support-URL.
   Die des iPhones taugen, wenn sie nichts nennen, was es auf dem Mac
   nicht gibt: kein Widget, keine Hintergrundabfrage der Warnungen.
   Unter macOS fragt die App Warnungen ab, solange sie läuft, alle
   15 Minuten und beim Zurückholen in den Vordergrund.
2. **Bildschirmfotos:** mindestens eines, höchstens zehn, im
   Seitenverhältnis 16:10: 1280 × 800, 1440 × 900, 2560 × 1600 oder
   2880 × 1800. Aus der Test-App mit dem Beispielhaushalt, wie in
   Abschnitt 4.
3. **Bau:** `tool/macos_appstore.sh <version> --upload`. Nach Apples
   Verarbeitung unter *Build* auswählen.
4. **Notizen für die Prüfung:** die des iPhones, mit diesen Änderungen:

   ```text
   This is the Mac version of the same app (Universal Purchase). It runs
   in the App Sandbox. Warnings are fetched while the app is open, every
   15 minutes and when it comes to the front; there is no background
   task on the Mac. Notifications for severe warnings are shown only
   while the app runs. No widget on the Mac. Folders the user picks for
   sharing the household (for example a Nextcloud or Syncthing folder)
   are kept with security-scoped bookmarks. Touch ID only for the
   optional app lock.
   ```

   Die Sätze zu `BGAppRefreshTask`, zum Widget und zu Face ID entfallen.
5. **Freigabe:** manuell, wie auf dem iPhone.
6. **Einreichen:** *Zur Prüfung hinzufügen*. Mac und iPhone lassen sich
   gemeinsam oder getrennt einreichen.

## Quellen

Apple, abgerufen am 1. Dezember 2026:

- Overview of export compliance:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/overview-of-export-compliance>
- Determine and upload app encryption documentation:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/determine-and-upload-app-encryption-documentation>
- Export compliance documentation for encryption:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption>
- Provide export compliance information for beta builds:
  <https://developer.apple.com/help/app-store-connect/test-a-beta-version/provide-export-compliance-information-for-beta-builds>
- Complying with Encryption Export Regulations:
  <https://developer.apple.com/documentation/security/complying-with-encryption-export-regulations>
- ITSAppUsesNonExemptEncryption:
  <https://developer.apple.com/documentation/bundleresources/information-property-list/itsappusesnonexemptencryption>
- ITSEncryptionExportComplianceCode:
  <https://developer.apple.com/documentation/bundleresources/information-property-list/itsencryptionexportcompliancecode>
- App Store Connect API, AppEncryptionDeclaration.Attributes:
  <https://developer.apple.com/documentation/appstoreconnectapi/appencryptiondeclaration/attributes-data.dictionary>
- App privacy details on the App Store:
  <https://developer.apple.com/app-store/app-privacy-details/>
- Manage app privacy:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy>
- Set an app age rating:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/set-an-app-age-rating>
- Age ratings values and definitions:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions>
- Declare regulated medical device status:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/declare-regulated-medical-device-status>
- Complete the Digital Goods and Services questionnaire:
  <https://developer.apple.com/help/app-store-connect/manage-app-information/complete-the-digital-goods-and-services-questionnaire>
- Screenshot specifications:
  <https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications>
- Platform version information (Beschreibung, Schlüsselwörter, Support-URL,
  Copyright, Notizen):
  <https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information>
- App information (Name, Untertitel, Kategorie, Inhaltsrechte):
  <https://developer.apple.com/help/app-store-connect/reference/app-information/app-and-compliance-information>
- Manage availability for your app on the App Store:
  <https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-for-your-app-on-the-app-store>
- Manage European Union Digital Services Act trader requirements:
  <https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements>
- Overview of Accessibility Nutrition Labels:
  <https://developer.apple.com/help/app-store-connect/manage-app-accessibility/overview-of-accessibility-nutrition-labels>
- App Review Guidelines:
  <https://developer.apple.com/app-store/review/guidelines/>
- App Store categories:
  <https://developer.apple.com/app-store/categories/>
- Enrollment:
  <https://developer.apple.com/programs/enroll/>
- Updating your account information (Einzelperson zu Organisation):
  <https://developer.apple.com/help/account/membership/updating-your-account-information/>

U.S. Bureau of Industry and Security:

- Mass market (Section 740.17):
  <https://www.bis.gov/learn-support/encryption-controls/mass-market>
- Annual self-classification report:
  <https://www.bis.gov/learn-support/encryption-controls/annual-self-classification>
- Elimination of Reporting Requirements for Certain Encryption Items,
  86 FR 16482 (29. März 2021), Übersicht der BIS:
  <https://media.bis.gov/media/documents/table-changes-enc-wa2019-rule-final-version.pdf>
- Encryption FAQs (Note 4 und 5A002.a, Frage 15):
  <https://www.bis.gov/media/documents/encryption-faqs.pdf>

ANSSI (nur über die Suche einsehbar, siehe Abschnitt 1):

- Contrôle relatif à un moyen de cryptologie:
  <https://cyber.gouv.fr/reglementation/reglementation-identite-confiance-numerique/controles-reglementaires-cryptographie/controle-moyen-de-cryptologie/>
- Démarches à accomplir:
  <https://cyber.gouv.fr/reglementation/reglementation-identite-confiance-numerique/controles-reglementaires-cryptographie/controle-moyen-de-cryptologie/controle-rglementaire-cryptographie-demarches/>
- Formulaires:
  <https://cyber.gouv.fr/reglementation/reglementation-identite-confiance-numerique/controles-reglementaires-cryptographie/controle-moyen-de-cryptologie/controle-reglementaire-cryptographie-formulaires/>
