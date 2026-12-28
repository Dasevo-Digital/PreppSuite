> **Hinweis für die Pflege.** Dieser Text ist eine wörtliche Kopie von
> `preppsuite_flutter/assets/privacy/de.md`. Die App zeigt die Fassung aus
> `assets/privacy/` (de, en, es) unter Einstellungen → Über PreppSuite →
> Datenschutz, auch ohne Netz. Geändert wird zuerst dort, dann hier;
> `test/features/settings/privacy_policy_text_test.dart` hält beide gleich
> und prüft, dass jeder Dienst, den der Code anfragt, im Text steht.
>
> **Der Abschnitt „Verantwortlicher“ ist ein Platzhalter.** Im Repository
> stehen keine Namen, Anschriften oder E-Mail-Adressen
> (`tool/repo_privacy_check.sh`). Die veröffentlichte Fassung außerhalb des
> Repositorys, die im App-Store-Eintrag verlinkt und der App über
> `--dart-define=PREPPSUITE_PRIVACY_URL=<Adresse>` mitgegeben wird, ersetzt
> den ersten Absatz dieses Abschnitts durch Name, Anschrift und
> E-Mail-Adresse des Verantwortlichen. Die Abschnitte zu Rechtsgrundlagen
> und Rechten vor der Veröffentlichung prüfen lassen.

---

# Datenschutzhinweise für PreppSuite

Stand: 28. Dezember 2026

Diese Hinweise gelten für PreppSuite auf iPhone und iPad, Android, macOS, Windows und Linux. Sie beschreiben, was die App auf dem Gerät speichert, welche Dienste sie wann fragt und was diese dabei erfahren.

## Kurzfassung

- PreppSuite braucht kein Konto, und es gibt keinen Server des Projekts. Die App schickt dem Anbieter der App keine Daten.
- Haushalt, Vorräte, Dokumente, Notfallkarten, eigene Orte und Einstellungen liegen auf dem Gerät, verschlüsselt, wo das System einen Schlüsselspeicher bietet. Anderswohin gelangen sie nur über eine Sicherung, einen gemeinsamen Ordner, eine Übertragung oder ein Teilen, das man selbst anstößt.
- Keine Werbung, keine Nutzungsmessung, keine Analyse- oder Tracking-Dienste, keine automatische Absturzmeldung und keine Push-Dienste.
- Für Warnungen, Messwerte, Karten, Suchen und Downloads fragt die App öffentliche Dienste direkt vom Gerät aus. Jeder dieser Anbieter erfährt dabei die IP-Adresse, den Zeitpunkt und die angefragten Angaben. Welche das sind, steht unten.
- Der eigene Standort geht nur gerundet hinaus, auf etwa einen Kilometer. Ausnahme ist die Prüfung auf Starkregen und Hochwasser: Sie fragt für genau den Punkt, den man prüfen lässt.

## Verantwortlicher

Verantwortlich ist, wer diese Fassung der App veröffentlicht. Name, Anschrift und E-Mail-Adresse stehen in der Datenschutzerklärung zum Eintrag im App Store oder bei Google Play und, bei den Paketen zum Herunterladen, auf der Seite, von der das Paket stammt. Kennt diese Fassung der App die Adresse dieser Erklärung, führt „Fassung im Netz“ in der App dorthin.

Der Verantwortliche erhält über die App keine personenbezogenen Daten. Die unten genannten Dienste fragt das Gerät direkt. Was ihre Betreiber mit den Anfragen tun, etwa wie lange sie Protokolle aufbewahren, regeln sie in eigener Verantwortung und in ihren eigenen Datenschutzerklärungen.

## Daten auf dem Gerät

Die App speichert, was man in ihr einträgt: Haushalt und Personen, Notfallkarten mit Gesundheitsangaben wie Blutgruppe, Allergien und Medikamenten, Vorräte und Hausrat mit Fotos und Preisen, Dokumente und Fristen, Checklisten, Krisenplan, Kontakte für das Lebenszeichen, eigene Geräte bei Stromausfall mit Laufzeit und vereinbartem nächsten Schritt, eigene Orte und Treffpunkte sowie die Einstellungen. Dazu kommen heruntergeladene Karten, Wissensarchive, Sprachpakete und Videos sowie Zwischenspeicher öffentlicher Daten: Warnungen, Messwerte und Suchergebnisse.

**Verschlüsselung.** Die Datenbanken der App sind mit ChaCha20-Poly1305 verschlüsselt. Datenbanken älterer Fassungen, die noch AES-256-CBC verwenden, stellt die App beim Start einmal um. Fotos von Vorrat und Hausrat und die privaten Einstellungen (Haushaltsprofil, Warnregionen, eigene Orte, Krisenplan, Kontakte, eigene Geräte bei Stromausfall, Schlüssel des gemeinsamen Ordners) liegen mit AES-256-GCM versiegelt. Der Schlüssel liegt im Schlüsselspeicher des Betriebssystems. Neue Installationen verschlüsseln von Anfang an; ältere stellen nach einer Sicherung in der Karte „Lokale Verschlüsselung“ in den Einstellungen um. Das schützt die Dateien im Ruhezustand, nicht vor jemandem, der das entsperrte Gerät in der Hand hat. Dafür gibt es die App-Sperre.

**Was unverschlüsselt bleibt.** Ohne Schlüssel liegen Datenbank, Fotos und private Einstellungen im Klartext: in der mitgeführten Fassung auf einem USB-Stick, weil ein Schlüssel im Schlüsselbund eines einzelnen Rechners nicht mitreisen würde, auf Geräten ohne nutzbaren Schlüsselspeicher und in einer Installation, die auf ihre Wiederherstellung wartet. Immer unverschlüsselt sind Sprache, Farbschema und Benachrichtigungsschalter, die Zwischenspeicher öffentlicher Daten sowie Karten, Wissensarchive und die Notfallpunkte zur Offline-Karte, weil es öffentliche Daten sind. Unter macOS legen erst die signierten Pakete ab Version 3.0.3 einen Schlüssel im Schlüsselbund ab. Eine ältere Installation, die noch unverschlüsselt ist, zeigt das in der Karte „Lokale Verschlüsselung“ und stellt dort um.

**Kopien auf dem Gerät.** Einmal am Tag legt die App eine Kopie der Haushaltsdatenbank im eigenen Ordner an, verschlüsselt wie die Datenbank selbst; die letzten sieben bleiben. Das Widget auf dem Startbildschirm erhält nur die beiden Ampeln der Übersicht und die Zeit des letzten Abrufs. Das Fehlerprotokoll (höchstens 64 KB, die ältesten Einträge fallen heraus) enthält Fehler und die Stelle im Programm, aber keine Haushaltsdaten. Es verlässt das Gerät nur, wenn man es selbst kopiert oder teilt.

**Sicherungen.** Eine Sicherung ist eine Datei, die man selbst anlegt und ablegt. Haushalt, Einstellungen, Fotos und eigene Dokumente sind darin mit einer selbst gewählten Passphrase verschlüsselt. Karten und Wissensarchive liegen im Klartext darin, weil es öffentliche Daten sind; welche es sind, steht nur im verschlüsselten Teil. Die Cloud-Sicherung von Android ist für die App ausgeschaltet. Unter iOS sind Datenbanken, Fotos und große Downloads von der Gerätesicherung ausgenommen.

**Gemeinsamer Ordner.** Wer Geräte über einen gemeinsamen Ordner verbindet, etwa über Nextcloud, Syncthing, iCloud Drive oder Dropbox, lässt jedes Gerät seine Daten als Datei in diesen Ordner schreiben. Ein verschlüsselter Ordner versiegelt diese Dateien mit einem Schlüssel aus einer gemeinsamen Passphrase (Argon2id, AES-256-GCM); ein Haushalt mit lokaler Verschlüsselung legt einen neuen Ordner verschlüsselt an. Nur in einen verschlüsselten Ordner kommen auch die Fotos aus Vorrat und Hausrat, jedes einzeln versiegelt und unter einem Namen, der nicht verrät, welches Bild es ist. Ebenso nur dorthin kommen die Gesundheitsangaben: die Notfallkarten und Medikamente, die jemand nimmt (mit Tagesmenge, zugeordneter Person oder Rezept-Erinnerung). Dasselbe gilt für zwei genaue Orte: das Ergebnis der Prüfung auf Starkregen und Hochwasser mit Koordinaten und Adresse und den Ort für die Tageslicht-Anzeige. Ein unverschlüsselter Ordner erhält das alles nicht; es bleibt auf den Geräten, bis der Ordner verschlüsselt ist, und was eine ältere Fassung der App dort noch hineinschreibt, übernimmt die App nicht. Ein unverschlüsselter Ordner ist für den Anbieter des Ordners lesbar. Den Dienst hinter dem Ordner betreibt nicht PreppSuite; er kann Verbindungsdaten und die Dateien speichern, und an Zahl und Größe der Fotodateien lässt sich ungefähr ablesen, wie viele Fotos ein Haushalt hat. Die Passphrase muss allen Geräten auf einem getrennten, sicheren Weg mitgeteilt werden. Eigene Orte, die Koordinaten von Treffpunkten und die Liste eigener Geräte bei Stromausfall gehen nicht über den Ordner.

**Ohne Netz übertragen.** Diese Übertragung verbindet zwei Geräte im selben lokalen Netz oder über eine Folge von QR-Codes. Im lokalen Netz kündigt sich das sendende Gerät mit einer kurzen, anonymen Meldung an; der angezeigte QR-Code enthält Adresse und Schlüssel, und der Haushalt geht verschlüsselt direkt von Gerät zu Gerät. In einem fremden oder gemeinsam genutzten Netz sollte der Code vor fremden Blicken geschützt und die Übertragung danach beendet werden.

**Teilen, Drucken, Nachrichten.** PDFs, Notfallkarten, Angebote an die Nachbarschaft und das Fehlerprotokoll entstehen auf dem Gerät. Sie gehen nur dorthin, wohin man sie über den Teilen-Dialog, den Druckdialog oder die Zwischenablage selbst gibt. Ein Lebenszeichen wird in der SMS-App des Telefons vorbereitet und erst mit dem eigenen Tippen auf Senden verschickt; die Position steht nur darin, wenn man sie hinzufügt. Notrufe wählt die Telefon-App. Anschrift und Geburtsdatum für die Karten in Geldbeutel und Jacke fragt die App nur beim Drucken ab; sie stehen auf dem Ausdruck und werden nicht gespeichert.

## Netzwerkverbindungen

Alle Abfragen gehen über HTTPS direkt vom Gerät an den jeweiligen Dienst. Jeder Anbieter erfährt die IP-Adresse, den Zeitpunkt und die angefragten Angaben, dazu im User-Agent Name und Version der App mit der Adresse ihres Quelltexts (`PreppSuite/<Version> (+https://github.com/Dasevo-Digital/PreppSuite)`). Diese Kennung ist auf allen Geräten mit derselben Version gleich und sagt nichts über Gerät oder Person. Was über die IP-Adresse hinaus übertragen wird, steht bei jedem Dienst.

### Ohne eigenes Zutun

**Warnungen.** Beim Start, alle 15 Minuten, solange die App geöffnet ist, und auf Wunsch über den Knopf zum Aktualisieren fragt die App das Bundesamt für Bevölkerungsschutz und Katastrophenhilfe (`warnung.bund.de`) und MeteoAlarm (`feeds.meteoalarm.org`). Unter Android geschieht das zusätzlich im Hintergrund über WorkManager, höchstens alle 15 Minuten; unter iOS in der Hintergrundaktualisierung, wann das System sie zulässt. Die Rechner unter macOS, Windows und Linux fragen nur, solange die App läuft. Das BBK erhält die Abfragen der bundesweiten Warnlisten, die Kreisschlüssel der eigenen und der zusätzlich gewählten Regionen sowie die Kennungen von Warnungen, deren Text die App nachlädt. Die Kreisschlüssel lassen erkennen, für welche Landkreise sich jemand interessiert. MeteoAlarm erhält nur das Land. In Schweden fragt die App dazu Krisinformation.se (`api.krisinformation.se`) nach den Warnmeldungen an die Bevölkerung (VMA), immer für das ganze Land; welches Län gewählt ist, erfährt der Dienst nicht.

**Punkte zur Offline-Karte.** Wird eine Offline-Karte übernommen, lädt die App einmal alle Defibrillatoren und Notfallpunkte ihres Gebiets, danach alle 60 Tage neu. Dafür geht der Rahmen der Karte an QLever an der Universität Freiburg (`qlever.dev`) und ersatzweise an Overpass (siehe unten), also das Kartengebiet und nicht der eigene Standort. Die Punkte werden gelöscht, wenn keine Offline-Karte mehr gewählt ist oder eine andere an ihre Stelle tritt.

### Beim Öffnen eines Bildschirms

**Online-Karte.** Ohne Offline-Karte, oder wenn die Online-Karte gewählt ist, lädt die Karte die angezeigten Ausschnitte als Kacheln von OpenFreeMap (`tiles.openfreemap.org`). Der Anbieter sieht, welche Gebiete in welcher Vergrößerung angesehen werden.

**Ausblick des Wetterdienstes.** Ist eine deutsche Region eingetragen, lädt der Tab „Warnungen“ beim Öffnen, höchstens einmal je Stunde, den Textausblick für das Bundesland beim Deutschen Wetterdienst (`opendata.dwd.de`). Übertragen wird der Name des Bundeslands, in Bayern Nord- oder Südbayern. Der letzte Text bleibt verschlüsselt auf dem Gerät, für den Tag ohne Netz.

**Messwerte.** Die Seiten für Pegel, Waldbrandgefahr, Luftqualität, Radioaktivität und Autobahn fragen beim Öffnen den Wert der gewählten Station oder Strecke ab, beim Auswählen auch die Liste der Stationen: die Wasserstraßen- und Schifffahrtsverwaltung des Bundes (`www.pegelonline.wsv.de`), den Deutschen Wetterdienst (`opendata.dwd.de`), das Umweltbundesamt (`luftdaten.umweltbundesamt.de`), das Bundesamt für Strahlenschutz (`www.imis.bfs.de`) und die Autobahn GmbH (`verkehr.autobahn.de`). Übertragen wird die Kennung der Station oder die Nummer der Autobahn, nicht der Standort. Die Station wählt man selbst aus der Liste.

**Wissensbibliothek.** Die Liste der Kiwix-Archive und ihre Titelbilder kommen von `opds.library.kiwix.org`; übertragen werden Sprache und Suchbegriff.

**Übersetzer.** Fehlen Sprachpakete, fragt die App die Liste der Übersetzungsmodelle bei Mozilla ab (`firefox.settings.services.mozilla.com`). Übertragen wird nichts außer der Anfrage selbst.

### Auf ausdrückliche Aktion

**Ortssuche.** Ein eingegebener Ort oder eine Postleitzahl geht an Nominatim von OpenStreetMap (`nominatim.openstreetmap.org`). Soll die App das Bundesland zur eigenen Position oder zu einem geprüften Punkt bestimmen, sendet sie Nominatim die Koordinaten auf zwei Nachkommastellen gerundet, also auf etwa einen Kilometer.

**Schutzräume.** Die Suche nach Schutzräumen fragt Overpass (`overpass-api.de`, `overpass.private.coffee`, `overpass.kumi.systems`) und WWBOTA (`api.wwbota.org`) nach einem Suchgebiet. Dessen Mitte wird vorher auf ein Raster von 0,01 Grad gelegt, etwa 1,1 auf 0,7 Kilometer; die Anfrage verrät also das Planquadrat, nicht die Position. Die Ergebnisse von bis zu zehn Suchgebieten bleiben eine Woche auf dem Gerät.

**Defibrillatoren und Notfallpunkte.** Die Suche nach Defibrillatoren, Notbrunnen, Anlaufstellen und Sirenen fragt zuerst `overpass-api.de`, dann QLever (`qlever.dev`), dann die beiden anderen Overpass-Server, jeweils mit einem Kreis um denselben Rasterpunkt. Die letzte Suche bleibt verschlüsselt auf dem Gerät, für den Tag ohne Netz. Mit Offline-Karte fragt die Suche trotzdem nach dem aktuellen Stand und zeigt die gespeicherten Punkte, solange keine Antwort da ist.

**Amtliche Verzeichnisse.** Die Notfalltreffpunkte der Schweiz (`data.geo.admin.ch`, Geodatenportal des Bundes) und die öffentlichen Schutzräume Norwegens (`data-api.dsb.no`, norwegische Zivilschutzbehörde DSB) lädt die App nur, wenn man bei den Notfallpunkten oder den Schutzräumen auf „Verzeichnis laden“ oder „Neu laden“ tippt. Angefragt wird immer das ganze Land, nie ein Ort. Das Verzeichnis bleibt unverschlüsselt auf dem Gerät, bis man es dort entfernt: Es ist eine öffentliche Liste und sagt nichts darüber, wonach man sucht.

**Starkregen und Hochwasser.** Diese Prüfung sendet die genauen Koordinaten des geprüften Punkts, der eigenen Position oder einer eingegebenen Adresse, denn die Gefahrenkarten gelten für einzelne Grundstücke. Sie gehen an das Bundesamt für Kartographie und Geodäsie (`sgx.geodatenzentrum.de`, der Punkt und 16 Punkte im Umkreis von 25 Metern), in Niedersachsen, Bayern und Nordrhein-Westfalen an das Land (`www.umweltkarten-niedersachsen.de`, `www.lfu.bayern.de`, `www.wms.nrw.de`), in den übrigen Ländern und ersatzweise an die Bundesanstalt für Gewässerkunde (`geoportal.bafg.de`). Das Ergebnis speichert die App auf dem Gerät. Zu anderen Geräten des Haushalts kommt es nur über einen verschlüsselten gemeinsamen Ordner, über „Ohne Netz übertragen“ oder mit einer Sicherung.

**Kartendownload.** Eine Offline-Karte wird von OpenFreeMap (`tiles.openfreemap.org`) geladen oder, wenn man einen eigenen Zugangsschlüssel einträgt, von MapTiler (`api.maptiler.com`). Der Anbieter sieht das gewählte Gebiet und im User-Agent Name und Version der App mit der Adresse ihres Quelltexts, wie OpenFreeMaps Bedingungen es verlangen; MapTiler erhält außerdem den Schlüssel.

**Wissensarchive.** Ein ZIM-Archiv kommt vom Downloadserver von Kiwix (`download.kiwix.org`), der an einen Spiegelserver in der Nähe weiterleitet. Beide sehen, welche Datei geladen wird. Gelesene Artikel zeigt die App danach über einen Hilfsserver, der nur auf dem Gerät selbst erreichbar ist (`127.0.0.1`). Inhalte und Skripte aus dem Netz lädt sie dabei nicht nach; ein Link aus einem Archiv hinaus öffnet sich erst auf Tippen im Browser. Welche Artikel jemand gelesen hat, soll nicht auf dem Gerät liegen bleiben: Die Browser-Komponente des Systems, die einen Artikel anzeigt, darf ihn nicht ablegen. Unter Windows führt sie trotzdem einen eigenen Verlauf; diesen Ordner löscht die App bei jedem Start. Was frühere Fassungen dort hinterlassen haben, löscht sie einmal nach dem Update, und mit „Haushalt und lokale Daten löschen“ geht es ebenfalls. Unter Linux zeichnet die App Artikel seit Version 3.0.4 selbst und legt nichts davon ab; was die Browser-Komponente dort vorher abgelegt hat, löscht sie nicht.

**Sprachpakete.** Die Modelle für den Übersetzer kommen von Mozilla (`firefox-settings-attachments.cdn.mozilla.net` oder dem Server, den Mozillas Liste nennt). Übersetzt wird danach auf dem Gerät. Unter Android lädt die App für das Lesen von Text auf Fotos in weiteren Sprachen deren Erkennungsdaten von GitHub (`raw.githubusercontent.com`).

**Produktsuche.** Ein gescannter oder eingegebener Barcode geht an Open Food Facts (`world.openfoodfacts.org`). Mengen und andere Haushaltsdaten gehen nicht mit.

**Videos zur Ersten Hilfe.** Ein Videopaket kommt von der Adresse, die man selbst einträgt, oder von einer Datei. Der Betreiber dieser Adresse sieht, welche Dateien geladen werden.

**Links.** Einige Knöpfe öffnen eine Webseite im Browser oder einen Ort in der Karten-App des Systems: die Quelle einer Warnung (`warnung.bund.de`, `meteoalarm.org`, `krisinformation.se`), außerhalb Deutschlands der amtliche Warndienst des Landes (`warnungen.at-alert.at`, `be-alert.be`, `alert.swiss`, `brs.dk`, `proteccioncivil.es`, `112.fi`, `fr-alert.gouv.fr`, `gov.uk`, `it-alert.gov.it`, `lu-alert.lu`, `nl-alert.nl`, `nodvarsel.no`, `prociv.gov.pt`, `krisinformation.se`), OpenStreetMap (`www.openstreetmap.org`), Apple Karten (`maps.apple.com`), die Rundfunkanstalten (`ndr.de`, `wdr.de`, `br.de`, `swr.de`, `hr.de`, `mdr.de`, `rbb-online.de`, `sr.de`, `radiobremen.de`, `deutschlandfunk.de`), die Bundesnetzagentur (`bundesnetzagentur.de`), der DARC (`darc.de`), der European Resuscitation Council (`erc.edu`), das Ernährungsvorsorge-Portal des Bundes (`ernaehrungsvorsorge.de`) und das Gemeindeverzeichnis der Statistischen Ämter des Bundes und der Länder (`statistikportal.de`). Bei einem Defibrillator oder Notfallpunkt geht dabei dessen Position mit, nicht die eigene. Ab dem Öffnen gelten die Bedingungen von Browser, Karten-App und Webseite.

### Dienste außerhalb der EU

Die Dienste der deutschen Behörden stehen in Deutschland, die der beiden amtlichen Verzeichnisse in der Schweiz und in Norwegen. Mozilla und GitHub sind Unternehmen in den USA, MapTiler sitzt in der Schweiz, und die Spiegelserver von Kiwix stehen in verschiedenen Ländern. Auch andere Anbieter können Auslieferungsnetze außerhalb der EU nutzen. Diese Dienste erhalten nur, was für den jeweiligen Abruf nötig ist.

## Berechtigungen

- **Standort**, nur während der Nutzung: Bundesland bestimmen, Schutzräume, Defibrillatoren und Notfallpunkte finden, die Position für einen Notruf oder ein Lebenszeichen anzeigen, den Weg zum Treffpunkt zeigen und Starkregen prüfen. Die App fragt den Ortungsdienst des Systems, unter Android dessen eigenen Standortdienst und nicht die Google Play-Dienste.
- **Kamera**: Barcodes und QR-Codes lesen und Vorräte oder Text fotografieren. Erkannt wird auf dem Gerät, unter Android ohne Google ML Kit.
- **Fotos**: einem Vorratsartikel oder dem Hausrat ein Bild zuordnen oder den Text auf einem Foto übersetzen.
- **Lokales Netzwerk**: „Ohne Netz übertragen“.
- **Mitteilungen**: Warnungen und Erinnerungen, etwa an Ablaufdaten, Fristen und Sicherungen. Alle Mitteilungen entstehen auf dem Gerät; es gibt keine Push-Nachrichten über einen Server.
- **Wecker**, nur auf Wunsch: Die Stromausfall-Uhr kann für ein eigenes Gerät einen Wecker stellen. Auf iPhone und iPad (ab iOS 26) stellt ihn das System und fragt vorher um Erlaubnis. Unter Android erhält die Wecker-App des Geräts nur die Uhrzeit und einen Text ohne Gerätename.
- **Face ID, Touch ID oder Fingerabdruck**: die App-Sperre entsperren, wenn man das einschaltet. Die App sieht dabei nur, ob das System die Person erkannt hat.
- **Hintergrundaktualisierung** unter iOS und **Start nach dem Neustart** unter Android: Warnungen im Hintergrund abrufen und Erinnerungen nach einem Neustart wieder einplanen.

Jede Berechtigung lässt sich in den Einstellungen des Systems wieder entziehen. Die übrigen Teile der App funktionieren dann weiter.

## Rechtsgrundlagen

Was in der App eingetragen wird, verarbeitet die App auf dem Gerät, um die gewünschten Funktionen bereitzustellen. Speichern und Lesen auf dem Gerät sind dafür unbedingt erforderlich (§ 25 Abs. 2 Nr. 2 TDDDG). Die Abfragen bei den genannten Diensten erfolgen, um eine Funktion zu erbringen, die man in der App aufruft oder eingerichtet hat (Art. 6 Abs. 1 lit. b DSGVO). Wo die App ohne eigenes Zutun fragt, bei Warnungen und den Punkten zur Offline-Karte, ist es zusätzlich das berechtigte Interesse, rechtzeitig vor Gefahren zu warnen und auch ohne Netz Hilfe zu finden (Art. 6 Abs. 1 lit. f DSGVO). Gesundheitsangaben und andere Haushaltsdaten gehen an keinen dieser Dienste.

## Speicherdauer und Löschen

Daten auf dem Gerät bleiben, bis man sie in der App löscht oder „Haushalt und lokale Daten löschen“ wählt. Nach „Haushalt und lokale Daten löschen“ bleiben heruntergeladene Karten, Archive und andere Pakete, die Dokumentdateien selbst und die Einrichtung der App, etwa Sprache, Darstellung und App-Sperre. Abgelaufene Warnungen löscht die App 30 Tage nach ihrem Ende, Suchergebnisse für Schutzräume nach einer Woche, die täglichen Kopien nach sieben Tagen. Kopien in Sicherungen, gemeinsamen Ordnern und deren Cloud-Verläufen entfernt man selbst. Wie lange die genannten Dienste ihre Protokolle aufbewahren, bestimmen sie selbst.

**App entfernen.** Entfernt man die App, verschwinden auf iPhone, iPad und Android auch Haushalt, Downloads und Einstellungen; Dateien in selbst gewählten Ordnern bleiben. Auf Mac, Windows und Linux bleiben die Daten liegen. Dort wählt man vorher „Haushalt und lokale Daten löschen“ und löscht nach der App ihre Ordner: auf dem Mac `~/Library/Containers/de.dasevo.preppsuite`, unter Windows `%APPDATA%\de.dasevo\preppsuite`, unter Linux `~/.local/share/de.dasevo.preppsuite` und `~/.cache/de.dasevo.preppsuite`. Heruntergeladene Karten und Archive liegen dort, wenn nichts anderes gewählt ist, im Ordner „PreppSuite“ unter Downloads. Bei der mitgeführten Fassung liegen die Daten im Ordner „PreppSuite-Daten“ auf dem Datenträger, auch angesehene Kartenausschnitte und Dateien, die man teilt. Fassungen bis 3.3.0 legten diese auf dem Rechner ab, an dem sie liefen; die App entfernt sie, wenn sie dort wieder startet.

## Rechte

Gegenüber dem Verantwortlichen bestehen die Rechte auf Auskunft, Berichtigung, Löschung, Einschränkung der Verarbeitung, Datenübertragbarkeit und Widerspruch (Art. 15 bis 21 DSGVO). Da er über die App keine Daten erhält, kann er dazu in der Regel nur mitteilen, dass er keine hat; die Daten auf dem Gerät hat man selbst in der Hand. Für Anfragen bei den genannten Diensten sind deren Betreiber zuständig. Außerdem besteht das Recht, sich bei einer Datenschutz-Aufsichtsbehörde zu beschweren (Art. 77 DSGVO), etwa bei der des eigenen Bundeslands.

Niemand ist verpflichtet, Daten anzugeben: Die App funktioniert ohne Konto, und was ohne Netz geht, geht auch ohne die genannten Dienste. Eine automatisierte Entscheidung im Sinne von Art. 22 DSGVO findet nicht statt.

## Änderungen

Ändert sich, was die App speichert oder welche Dienste sie fragt, werden diese Hinweise mit der App angepasst. Die App zeigt immer die Fassung, die zu ihr gehört.
