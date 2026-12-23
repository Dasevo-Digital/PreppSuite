# Gemeinsamer Ordner

So teilen mehrere Geräte einen Haushalt, seit es keinen Server mehr gibt.
Die Regeln unten sind kein Vorschlag, sondern das, worauf sich die
Umsetzung verlässt.

## Die Idee in einem Satz

Jedes Gerät schreibt genau eine Datei und liest alle anderen.

Wer diese Dateien transportiert, entscheidet die Nutzerin: Nextcloud,
Syncthing, iCloud Drive, Dropbox, ein USB-Stick. PreppSuite spricht mit
keinem dieser Dienste, es legt nur Dateien in einen Ordner.

## Was im Ordner liegt

```
<gewählter Ordner>/
  preppsuite/
    household.json          # wem der Ordner gehört
    devices/
      <geräte-id>.json      # ein vollständiger Stand je Gerät
    photos/                 # nur in einem verschlüsselten Ordner (#376)
      <name>-<geräte-id>.json   # ein versiegeltes Foto, einmal geschrieben
```

`preppsuite/` ist ein eigenes Unterverzeichnis, weil der gewählte Ordner
meist noch für anderes benutzt wird.

### `household.json`

```json
{
  "version": 1,
  "householdId": "…",
  "name": "Familie",
  "countryCode": "DE",
  "createdAt": "2026-09-05T10:00:00.000Z"
}
```

Wird beim Einrichten geschrieben, beim Aktivieren der Verschlüsselung
um die Schlüsselableitung ergänzt und bei jedem Abgleich geprüft.

`name` und `countryCode` sind das Angebot an ein beitretendes Gerät, nicht
eine Vorschrift. Nach dem Beitritt gehört beides wieder dem Gerät selbst —
ebenso wie die eigene Region, die Personenzahl und alle
Benachrichtigungseinstellungen. Geteilt werden Vorräte, Checklisten und
Ausgaben; nicht, wofür sich das einzelne Gerät interessiert.

Fehlt die Datei, schreibt das nächste synchronisierende Gerät sie neu.
Ohne sie würde ein später beitretendes Gerät den Ordner für leer halten und
einen zweiten Haushalt darin anfangen, der sich nie mit dem ersten
vereinigt.

### `devices/<id>.json`

Ein vollständiger Abzug dessen, was dieses Gerät weiß — keine Liste von
Änderungen. Das kostet je Änderung eine ganze Datei, bei 300 Artikeln rund
380 KB, in einem verschlüsselten Ordner gepackt rund 35 KB (#500, siehe
[Gepackte Gerätedateien](#gepackte-gerätedateien-500)), und bringt zwei
Dinge, die deutlich mehr wert sind:

- Ein Gerät, das einen Monat aus war, muss nichts nachholen.
- Ein Haushalt, dessen erstes Gerät verloren ist, hat trotzdem noch alles,
  weil jedes andere Gerät die Zeilen die ganze Zeit mit veröffentlicht hat.

## Wie zusammengeführt wird

Jede Zeile trägt eine `clientId` und ein `updatedAt`. Die lokale Datenbank
speichert Sekunden. Jede lokale Änderung erhält mindestens die nächste
Sekunde nach der bisher gespeicherten Version, falls die Geräteuhr noch
keinen neueren Wert liefert. Dadurch bleiben schnelle Folgeänderungen und
Änderungen nach einer Uhrkorrektur unterscheidbar. `updatedAt` ist deshalb
eine logische Version und kein sekundengenaues Änderungsprotokoll.

Beim Zusammenführen gewinnt zunächst die höhere Version. Bei Gleichstand
gewinnt eine Löschung gegen einen lebenden Eintrag, danach entscheidet eine
feste Reihenfolge der geteilten Inhalte. Gleiche Dateien erneut einzulesen
ändert nichts; unterschiedliche Lesereihenfolgen führen zum selben Stand.
Fotos und der lokale Offen-Merker nehmen an dieser Entscheidung nicht teil.

**Alle Geräte müssen dieselbe neue Konfliktregel verwenden.** Das Datei-
und Datenbankformat bleibt unverändert, ältere App-Versionen können aber
bei Gleichständen noch ihren eigenen Wert behalten. Ein Gerät mit stark
vorgehender Uhr kann weiterhin noch unbekannte Änderungen anderer Geräte
überstimmen. Nach einer Übernahme lässt sich die Zeile lokal erneut ändern;
ihre Version steigt dann auch bei zurückgestellter Uhr.

Nach erfolgreichem Schreiben werden nur die tatsächlich übertragenen
Zeilenversionen als veröffentlicht markiert. Änderungen während des
Schreibens bleiben für den nächsten Durchlauf offen. Beim ersten Abgleich
nach dem Update wird der lokale Stand einmal vollständig neu veröffentlicht,
auch wenn ältere Versionen ihn irrtümlich schon als übertragen markiert hatten.

## Fotos (#376)

Fotos aus Vorrat und Hausratverzeichnis reisen nur durch einen
**verschlüsselten** Ordner. Ein offener Ordner ist für den Anbieter lesbar,
und das Hausratverzeichnis ist dafür da, Wertsachen samt Seriennummer zu
fotografieren. In einen offenen Ordner kommen deshalb weder die Fotos noch
ihre Prüfsummen: Mit einer Kopie eines Bildes ließe sich sonst bestätigen,
dass es in diesem Haushalt liegt.

In der Zeile steht weiterhin nur der Pfad auf dem eigenen Gerät; er reist
nicht. Was reist, ist **welches Bild** an welchem Platz liegt: je Platz die
SHA-256 des Bildes (drei Plätze beim Vorrat, einer beim Hausrat).

Die Bilder selbst liegen als eigene Dateien unter `photos/`, versiegelt mit
dem Schlüssel des Ordners. Sie stehen nicht in der Gerätedatei, weil die bei
jeder Änderung ganz neu geschrieben wird; ein Megabyte Fotos darin würde
alle paar Minuten wieder hochgeladen. Ein Foto wird einmal geschrieben und
dann nur noch gelesen.

- Der Dateiname ist aus der SHA-256 abgeleitet, mit einem eigenen, aus dem
  Ordnerschlüssel gewonnenen Schlüssel. Der Ordner verrät also nicht, welche
  Bilder es sind. Nach dem Entschlüsseln prüft das Gerät, dass das Bild
  wirklich die gesuchte SHA-256 hat; wer im Ordner schreiben kann, kann
  kein Bild für ein anderes ausgeben.
- Im Namen steht das Gerät, das die Datei geschrieben hat. So schreibt und
  löscht auch hier nie ein Gerät die Datei eines anderen. Ein Bild, das
  zwei Geräte haben, liegt trotzdem nur einmal im Ordner.
- Ein Gerät nimmt seine eigenen Bilder wieder heraus, sobald keine Zeile des
  Haushalts sie mehr nennt – und nur nach einem Durchgang, der jede
  Gerätedatei lesen konnte.
- Je Durchgang werden höchstens 32 MB Bilder gesendet und 32 MB geholt;
  der Rest folgt zwei Minuten später.

### Wer recht hat

Ein Gerät bearbeitet auch Zeilen, deren Bilder es nie hatte. Deshalb gibt
es zwei Arten von Liste:

- **Gesetzt** wird eine Liste, wenn jemand Fotos setzt, ersetzt oder
  entfernt; das Gerät berechnet sie sofort beim Speichern. Ein leerer Platz
  darin ist leer und leert das Bild überall. Bilder, die die Zeile hat, die
  das Gerät aber (noch) nicht zeigt, bleiben dabei hinten in der Liste
  stehen: Wer sie nicht sehen konnte, hat sie nicht entfernt.
- **Gesehen** ist eine Liste, die ein Gerät aus seinen eigenen Dateien
  ableitet – für Zeilen von vor #376. Ein leerer Platz darin sagt nur, dass
  dieses Gerät dort nichts hat. Gesehene Listen vereinigen sich Platz für
  Platz und überstimmen nie eine gesetzte.
- Eine **neuere** Version bringt ihre gesetzte Liste mit. Hat sie keine
  oder nur eine gesehene, bleibt die gespeicherte. Dieselbe Version füllt
  eine unbekannte Liste; gesetzt geht vor gesehen.
- Speichert jemand eine Zeile, ohne die Fotos zu ändern, schreibt das Gerät
  weder Liste noch Plätze. Ein- und Ausbuchen fasst die Fotos nicht an.
- Jeder Abgleich trägt zuerst ein, was das Gerät selbst sieht, und liest
  erst dann die anderen Gerätedateien.

Keiner dieser Schritte zählt als Bearbeitung: Ein ankommendes Foto setzt nur
den lokalen Pfad, und nur, solange dort noch steht, was der Durchgang zu
Beginn gelesen hat.

## Gesundheitsdaten nur versiegelt (#428)

Notfallkarten und Medikamente, die jemand nimmt, gehen nur in einen
**verschlüsselten** Ordner, auf jeder Plattform. Ein offener Ordner liegt,
wo der Haushalt ihn hingelegt hat – auf einem iPhone meist in iCloud
Drive – und ist dort für den Anbieter lesbar. Apples Prüfrichtlinie
5.1.3(ii) erlaubt keine persönlichen Gesundheitsdaten in iCloud.

Gesundheitsdaten sind (`sharing/application/health_data.dart`):

- **jede Notfallkarte**, auch eine gelöschte (die Löschmarke trägt die
  ganze Karte) und auch die eines Tiers;
- **eine Vorratszeile der Kategorie Medizin, die jemand nimmt**: mit
  Tagesmenge (das Formular fragt danach nur, „wenn es täglich genommen
  wird“), mit der Karte, zu der sie gehört, oder mit Rezept-Erinnerung.
  Eine Packung Schmerztabletten oder Pflaster für irgendwann ist Vorrat und
  reist.

Entschieden wird an diesen Feldern, nie am Namen oder an einer Notiz.

- **Schreiben.** Die Gerätedatei in einem offenen Ordner lässt diese Zeilen
  weg. Sie bleiben offen (`dirty`), weil sie nicht geschrieben wurden,
  zählen aber nicht als etwas zu sagen; sonst schriebe jeder Lauf dieselbe
  Datei neu. Hält die eigene Datei noch Gesundheitsdaten, weil eine Fassung
  vor #428 sie geschrieben hat, schreibt der nächste Lauf sie neu.
- **Fehlen ist kein Löschen.** Übernommen wird nur, was in einer Datei
  steht und neuer ist. Eine Datei ohne Karten nimmt keinem Gerät seine
  Karten weg. Umgekehrt kommt über einen offenen Ordner auch das Löschen
  einer Karte nicht an.
- **Lesen.** Aus einer Klartextdatei werden Karten und solche Medikamente
  nicht übernommen, auch wenn eine ältere Fassung sie noch hineinschreibt.
  Ebenso wenig eine Zeile, die *auf diesem Gerät* ein Medikament in
  Gebrauch ist: Die Kopie eines anderen Geräts ist dann der Vorrat von
  vorher, nach einer Buchung dort neuer, und schaltete hier Tagesmenge,
  Karte und Erinnerung ab.
- **Versiegeln.** Der erste Lauf nach dem Einschalten schreibt die ganze
  Datei neu, und jedes andere Gerät ersetzt seine Klartextdatei, sobald es
  das Kennwort hat. Dabei gehen auch die zurückgehaltenen Zeilen in den
  Ordner, und die anderen Geräte übernehmen sie. Klartextdateien von
  Geräten, die nicht mehr mitmachen, löscht danach die Karte (#342).
- **Übergabe, QR-Kette und Sicherung** tragen alles wie bisher: Übergabe
  und Sicherung sind verschlüsselt, die QR-Kette geht von einem Bildschirm
  in eine Kamera und wird nirgends abgelegt.

Ein offener Ordner ist für Gesundheitsdaten damit keine Kopie mehr. Wer
ein Gerät neu einrichtet und nur den offenen Ordner hat, bekommt sie von
dort nicht zurück, und „Ersetzen“ beim Beitritt verwirft die eigenen Karten
wie alle eigenen Zeilen, ohne dass die des anderen Haushalts kommen. Dafür
gibt es die verschlüsselte Sicherung und die Übergabe.

## Genaue Orte nur versiegelt (#498)

Mit den Zeilen reisen auch Einstellungen des Haushalts, etwa Messstationen,
Energieplan und die Kontakte für das Lebenszeichen. Zwei davon sagen genau,
wo jemand ist, und gehen deshalb nur in einen **verschlüsselten** Ordner
(`exactPlaceSettings` in `sharing/application/carried_settings.dart`):

- **das Ergebnis der Prüfung auf Starkregen und Hochwasser** mit den
  Koordinaten und der eingegebenen Adresse;
- **der Ort für das Tageslicht**, Koordinaten und Name.

Bis 3.1.0 gingen beide in jeden Ordner, während App und Datenschutzhinweise
zur Starkregenprüfung sagten, das Ergebnis bleibe auf dem Gerät.

- **Schreiben.** Die Gerätedatei in einem offenen Ordner lässt beide ganz
  weg, auch eine Löschung. Weglassen ist keine Löschung: Zusammengeführt
  wird nur, was in einer Datei steht. Ändert sich nur einer dieser Werte,
  schreibt das Gerät die Datei nicht neu.
- **Klartext von früher.** Hält die eigene Datei noch einen der beiden
  Werte, schreibt der nächste Lauf sie ohne ihn neu.
- **Lesen.** Aus einer Klartextdatei übernimmt ein Gerät sie nicht, auch
  wenn eine ältere Fassung sie noch hineinschreibt.
- **Versiegeln.** Der erste versiegelte Lauf trägt sie nach.
- **Übergabe, QR-Kette und Sicherung** tragen sie wie bisher.

## Was nicht mitreist

- **Fotos in einem offenen Ordner** (siehe oben) und der Pfad eines Fotos in
  jedem Ordner. Ein Pfad, der drüben ins Leere zeigt, wäre schlechter als
  gar keiner.
- **Notfallkarten und Medikamente in Gebrauch in einem offenen Ordner**
  (siehe oben), und mit ihnen, was in der Durchsicht „Stimmt das noch?“
  bestätigt wurde (#486).
- **Das Ergebnis der Starkregenprüfung und der Ort für das Tageslicht in
  einem offenen Ordner** (siehe oben).
- **Eigene Orte der Karte, nahe Notfallkontakte und der Krisenplan** in
  jedem Ordner; sie bleiben auf dem Gerät.
- **Eigene Geräte auf der Stromausfall-Uhr** (#488), in keinem Ordner und
  in keiner Übergabe. Worauf jemand angewiesen ist, steht nur auf dem
  Gerät, auf dem es eingetragen wurde, und in dessen Sicherung.
- **Warnungen.** Ein Zwischenspeicher, den jedes Gerät in Minuten selbst
  wieder füllt.
- **Alles, was das Gerät über sich selbst weiß:** Region, Personenzahl,
  Sprache, Benachrichtigungen.

## Beitreten

Wählt ein Gerät einen Ordner, in dem schon ein Haushalt liegt, übernimmt es
dessen `householdId` — und stempelt seine bereits vorhandenen Zeilen auf
sie um. Ohne das wären sie sofort unsichtbar, denn jede lokale Tabelle ist
nach dieser Kennung partitioniert.

Nennt der Ordner später einen *anderen* Haushalt als den, zu dem das Gerät
gehört, wird gar nichts zusammengeführt. Zwei fremde Datenbestände lassen
sich nicht wieder trennen.

### Beitreten bei der Ersteinrichtung

Seit 1.9.1 wird der Beitritt **vor** dem Anlegen angeboten, nicht erst
danach in den Einstellungen. Der erste Bildschirm fragt, ob dieser
Haushalt schon auf einem anderen Gerät existiert, und bietet drei Wege:
neu anlegen, einem gemeinsamen Ordner beitreten, oder ihn von einem
anderen Gerät abfilmen.

Das ist kein reiner Bequemlichkeitsgewinn. Wer auf dem zweiten Gerät das
alte Formular ausfüllte, legte einen **zweiten** Haushalt mit neuer
Kennung an — und weil jede Tabelle nach dieser Kennung partitioniert ist,
lassen sich die beiden danach nie wieder vereinigen. Der Weg zum Beitritt
war da, aber nur hinter einem bereits falsch angelegten Haushalt.

Umgekehrt ist die Ersteinrichtung der **sicherste** Zeitpunkt dafür.
Beitreten heisst, die fremde Haushalts-Kennung zu übernehmen und jede
eigene Zeile darauf umzustempeln; auf einem Gerät ohne eigene Zeilen ist
daran nichts zu verlieren.

Beim Ordner wird die `household.json` gelesen, **bevor** etwas gefragt
wird: liegt dort ein Haushalt, stehen Name und Land schon im Formular,
statt eingetippt und gleich darauf überschrieben zu werden. Scheitert das
Beitreten danach, wird das eben angelegte Profil wieder verworfen — sonst
liesse das Türchen jemanden in einen Haushalt, der mit nichts verbunden
ist.

Beim QR-Weg kommt das Formular zuerst und die Kamera danach. Andersherum
füllte jemand Felder aus, während im Hintergrund die Einladung des
anderen Geräts abläuft.

## Wann geschrieben wird

Gelesen wird beim Start, beim Zurückkehren in die App und alle zwei
Minuten, solange sie offen ist. Geschrieben wird nur, wenn es etwas zu
sagen gibt: eigene Änderungen, neu Gelerntes zum Weiterreichen, oder eine
fehlende eigene Datei. Jedes Schreiben weckt den Sync-Dienst und damit
jedes andere Gerät — ein stiller Durchlauf ist deshalb wirklich still.

Die Datei wird unter einem Zwischennamen geschrieben und dann umbenannt.
Sonst bekämen die Sync-Dienste, die den Ordner beobachten, halbe Dateien zu
verteilen.

Die eigene Datei wird nicht gelesen, sobald diese Datenbank sie geschrieben
hat. Vorher schon: Nach „Neu einrichten“ oder einem erneuten Beitritt ist sie
vielleicht die einzige Kopie (#311). Lässt sie sich dann nicht lesen und die
Datenbank ist noch leer, schreibt das Gerät nichts, bis es etwas zu sagen hat.

Liegen in `devices/` Dateien, lässt sich aber die `household.json` nicht lesen,
tritt kein neues Gerät bei. Eine neue Kennung würde alle anderen Geräte
aussperren (#312). Ein Gerät, das schon dazugehört, schreibt eine wirklich
fehlende Datei wieder hin.

## Was seit 0.12 mitreist

Neben Vorrat, Checklisten und Budget liegen zwei weitere Sätze im Ordner:

- **Der Notfallplan** – ein Datensatz je Haushalt. Seine `clientId` ist die
  Haushalts-Kennung, damit alle Geräte denselben Datensatz bearbeiten statt
  je einen eigenen. Wo ein Treffpunkt auf der Karte liegt, reist nicht mit:
  der Punkt ist einer der eigenen Orte des Geräts (#204), und die bleiben
  seit 2.7.6 wirklich auf dem Gerät; bis 2.7.5 gingen sie versehentlich mit
  (#231).
- **Die Notfallkarten** – eine Zeile je Person. Das sind **Gesundheitsdaten**
  und reisen seit #428 nur durch einen verschlüsselten Ordner; der
  Bildschirm sagt vor der Eingabe, ob der Ordner verschlüsselt ist.

Seit Schema 14 kommt ein dritter dazu:

- **Das Hausratverzeichnis** – eine Zeile je Gegenstand, mit Raum,
  Seriennummer, Kaufdatum und Preis. Das Foto reist wie bei
  Vorratsartikeln nur durch einen verschlüsselten Ordner (#376).

Seit Schema 33 dazu:

- **Die Bestätigungen der Durchsicht** (#486) – eine Zeile je Karte und je
  Teil des Notfallplans: was bestätigt wurde und wann. Sie ändern die Karte
  selbst nicht; eine Änderung auf einem anderen Gerät bleibt, auch wenn
  hier später der alte Stand bestätigt wurde. Nur in einem verschlüsselten
  Ordner. Personenzahl und Warnregion bestätigt jedes Gerät für sich.

Eine Datei, die vor Schema 14 geschrieben wurde, hat diesen Satz gar nicht.
Sie bleibt lesbar: ein fehlender Schlüssel wird als leere Liste gelesen,
nicht als Fehler. Ein Gerät auf einer älteren Fassung hält den Ordner
deshalb nicht auf.

## Verschlüsselung

Der Ordner liegt in fremder Hand – Nextcloud, Syncthing, iCloud. Lesen kann
ihn damit der Anbieter, jeder mit Zugang zum Konto und jeder, der das
Verzeichnis auf einer geteilten Platte findet. Genau davor schützt die
Verschlüsselung, und nur davor.

**Sie schützt ausdrücklich nicht vor einem entsperrten Gerät.** Die lokale
Datenbank ist einfaches SQLite, und der abgeleitete Schlüssel liegt daneben
im app-privaten Speicher. Ihn stärker zu bewachen als die Daten, die er
öffnet, wäre Theater.

**Es gab lange eine zweite fremde Hand, über die nie jemand entschieden
hat.** Android sichert app-private Daten standardmäßig zu Google – also
auch die Einstellungsdatei mit dem Ordnerschlüssel und die Datenbank mit
dem Haushalt darin. Seit 0.15.0 ist das ausgeschaltet
(`android:allowBackup="false"` und `data_extraction_rules.xml`). Preis:
ein neues Telefon fängt ohne den gemeinsamen Ordner leer an – und der
Ordner ist genau der Weg, den diese App dafür vorsieht. Die
Geräte-zu-Gerät-Übertragung bleibt erlaubt; das ist ein Kabel zwischen
zwei Telefonen in denselben Händen.

Unter iOS gilt dasselbe für die Archive: sie liegen im Documents-Ordner
der App, den iOS nach iCloud sichert. Jede heruntergeladene Datei wird
deshalb mit `NSURLIsExcludedFromBackupKey` markiert, sonst wanderte eine
fünfzig Gigabyte große Wikipedia in die iCloud des Nutzers.

### Wie es funktioniert

Aus einem Kennwort, das alle Geräte des Haushalts teilen, wird mit
**Argon2id** ein 256-Bit-Schlüssel abgeleitet (64 MB, drei Durchgänge – die
OWASP-Empfehlung). Damit werden die Gerätedateien mit **AES-256-GCM**
versiegelt. Das Kennwort selbst liegt nie im Ordner; dort steht nur, wie
abzuleiten ist:

```json
{
  "version": 2,
  "householdId": "…",
  "vault": { "kdf": "argon2id", "salt": "…", "memory": 65536,
             "iterations": 3, "parallelism": 1 },
  "check": "…"
}
```

Salz und Arbeitsfaktoren sind öffentlich – sie müssen es sein, sonst könnte
ein zweites Gerät denselben Schlüssel nicht ableiten. `check` ist ein
verschlüsseltes Prüfwort. Ohne das wäre die einzige Art, ein Kennwort zu
prüfen, das Öffnen einer Gerätedatei – und die scheitert bei einem falschen
Kennwort genauso wie bei einem halb heruntergeladenen Download. Jemandem zu
sagen, sein Kennwort sei falsch, obwohl die Datei kaputt ist, ist der
schlimmere der beiden Fehler.

### Version 1 bleibt Version 1

Ein unverschlüsselter Ordner wird weiter als `"version": 1` geschrieben, ein
verschlüsselter als `2`. Die Asymmetrie ist Absicht: eine ältere App
verweigert eine unbekannte Version. Bei einem verschlüsselten Ordner ist das
richtig – sie könnte die Dateien ohnehin nicht lesen, und ein lautes „geht
nicht" ist besser als stilles Überspringen. Bei einem einfachen Ordner wäre
es falsch. Würde immer `2` geschrieben, wäre jeder Haushalt an dem Tag
ausgesperrt, an dem ein Mitglied aktualisiert.

### Beim Umschalten

Während umgestellt wird, liegen beide Formen nebeneinander, aber **gelesen
werden in einem verschlüsselten Ordner nur verschlüsselte Gerätedateien**.
Die `household.json` nennt die Haushalts-ID im Klartext; wer nur in den
Ordner schreiben kann – der Cloud-Anbieter, ein Syncthing-Partner –, könnte
sonst ohne Kennwort Zeilen einschleusen oder über Löschmarker entfernen, und
jedes Gerät würde das Ergebnis verschlüsselt weiterreichen.

Verloren geht dabei nichts: Die Zeilen eines noch nicht umgestellten Geräts
liegen in dessen eigener Datenbank. Sobald es entsperrt ist, ersetzt es
seine Klartextdatei beim nächsten Lauf durch eine verschlüsselte, auch wenn
sich seither nichts geändert hat. Bis dahin sehen die anderen seine Zeilen
nicht.

Ein Gerät ohne Schlüssel meldet `locked` und **schreibt nichts** – eine
Klartextdatei in einem verschlüsselten Ordner würde die Verschlüsselung für
alle Zeilen dieses Geräts wieder aufheben.

### Gepackte Gerätedateien (#500)

Jede Änderung schreibt die ganze Gerätedatei neu, und jedes andere Gerät
lädt sie. Verschlüsseltes lässt sich nicht mehr packen, also packt die App
vorher (gzip) und vermerkt es im Umschlag:

```json
{ "preppsuite": "enc", "v": 1, "alg": "aes-gcm-256", "zip": "gzip",
  "nonce": "…", "data": "…", "mac": "…" }
```

Gemessen mit den eingebauten Checklisten, verschlüsselt:

| Artikel | bis 3.1.0 | ohne Einrückung | gepackt |
|---|---|---|---|
| 100 | 260 KB | 201 KB | 21 KB |
| 300 | 507 KB | 383 KB | 35 KB |
| 1000 | 1372 KB | 1020 KB | 87 KB |

**Eine Fassung bis 3.1.0 kann eine gepackte Datei nicht öffnen.** Sie
erkennt sie als verschlüsselt, überspringt sie und löscht sie nicht, sieht
die Zeilen darin aber nicht. Deshalb schreibt jedes Gerät in seine
versiegelte Datei, was es lesen kann (`"reads": ["gzip"]`; ältere Fassungen
übergehen das Feld), und gepackt wird nur, wenn **jede** andere Gerätedatei
im Ordner das sagt:

- **Ein Gerät allein im Ordner** packt nicht. Das nächste, das beitritt,
  kann eine ältere Fassung haben und muss etwas Lesbares vorfinden.
- **Taucht ein älteres Gerät auf**, schreibt jedes andere seine gepackte
  Datei beim nächsten Lauf ungepackt neu. Bis dahin meldet das ältere, der
  Ordner sei von einer neueren Version; es verliert nichts.
- **Eine Datei, die sich gerade nicht öffnen lässt**, zählt so, wie sie
  zuletzt gelesen wurde. Wurde sie noch nie gelesen, wird nicht gepackt.
- **Eine Klartextdatei** wird in einem verschlüsselten Ordner nicht gelesen,
  also auch nicht ihr Vermerk: Bis sie ersetzt oder mit „Klartextdateien
  löschen“ entfernt ist, bleibt es beim ungepackten Format.
- **Die Datei eines Geräts, das es nicht mehr gibt**, zählt mit, wenn eine
  Fassung bis 3.1.0 sie geschrieben hat. Der Ordner bleibt dann so groß wie
  bisher. Wer sicher ist, dass das Gerät nicht wiederkommt, kann seine Datei
  in `devices/` von Hand löschen.

Nur um zu packen, schreibt kein Gerät; das kommt mit der nächsten Änderung.
Ein offener Ordner bleibt ungepackt, verliert aber die Einrückung.

### Kein Weg zurück

Ist das Kennwort weg, ist der Ordner unlesbar. Es gibt keine Wiederherstellung
und kein Zurücksetzen – dieselbe Lage wie beim Android-Signaturschlüssel.
Vor dem Einschalten aufschreiben.

## Grenzen

**Android** kennt seit Scoped Storage keine frei wählbaren Pfade mehr. Die
Ordnerauswahl liefert einen `content://`-Baum, den nur das Storage Access
Framework lesen kann; `dart:io` kommt gar nicht daran. Die sechs
Operationen laufen dort deshalb über einen eigenen Kanal nach
`MainActivity.kt`. Die Freigabe wird als *persistable* genommen und
überlebt damit den Neustart — der Ordner wird einmal gewählt, nicht bei
jedem Start.

Verloren geht sie trotzdem bei einer Neuinstallation, und die Nutzerin kann
sie in den Systemeinstellungen entziehen. Beides fällt beim nächsten
Abgleich auf (`ensureWritable` prüft die gespeicherte Freigabe, nicht nur
den Ordner) und wird gesagt, statt still nichts zu tun.

Geschrieben wird auf Android direkt in die Zieldatei statt über Umbenennen.
Ein Leser kann also im Prinzip eine halb geschriebene Datei erwischen; das
kostet diese eine Datei für einen Durchlauf, weil sie sich nicht lesen
lässt und übersprungen wird. Die Alternative auf SAF wäre löschen und
umbenennen — ein Fenster, in dem die Datei ganz fehlt, dazu Anzeigenamen,
die der Provider umschreiben darf.

**Wolken ohne Ordnerbaum.** Die Ordnerauswahl kann nur Anbieter
erreichen, die einen *DocumentsProvider* mit Baumzugriff anmelden.
**OneDrive und Google Drive tun das nicht** — sie tauchen im Wähler also
gar nicht erst auf, und daran ist von dieser App aus nichts zu reparieren.

Für den gemeinsamen Ordner gibt es zwei Auswege, und beide laufen darauf
hinaus, dass der Ordner **lokal** liegt: entweder ein Anbieter mit
richtigem Baumzugriff (Nextcloud), oder ein lokaler Ordner, den eine
Sync-App abgleicht (Syncthing, FolderSync). Dass das gefahrlos geht, ist
kein Zufall: im Ordner liegt pro Gerät eine eigene Datei, und jedes Gerät
schreibt nur seine eigene — ein einfacher Datei-Synchronisierer kann hier
gar keinen Konflikt erzeugen.

Für die **Datensicherung** gibt es seit 1.9.1 den kürzeren Weg: sie lässt
sich an den Teilen-Dialog des Systems übergeben, und dort ist OneDrive
sehr wohl vertreten, ebenso jeder Messenger und jedes Mailprogramm. Was
dabei das Gerät verlässt, ist derselbe mit der Passphrase verschlüsselte
Umschlag; ohne sie ist die Datei Rauschen. Das ist kein Abgleich, sondern
ein Transport von Hand — aber einer, der überall ankommt. Seit Format 3
trägt die Sicherung auch Fotos, eigene Dokumente, Karte und Wissensarchive
(siehe `ARCHITEKTUR.md`); mit Archiven ist sie für Messenger und Mail zu
groß, und Karte und Archive lassen sich vor dem Schreiben abwählen.

**iOS und iPadOS** geben gar keinen Pfad heraus, der weiterarbeitet. Ein
im Dokumentenwähler gewählter Ordner kommt als *security-scoped* URL
zurück, deren Zugriff mit dem Prozess stirbt — und anders als unter macOS
lässt sich die Sandbox hier nicht abschalten.

Was überlebt, ist ein **Bookmark**: ein Datenblock, der sich beim nächsten
Start wieder in dieselbe URL auflösen lässt. Der Wähler legt einen an und
gibt Dart ein undurchsichtiges `bookmark://<id>` statt eines Pfades. Das
Schema ist zugleich das Erkennungszeichen, an dem die Dart-Seite den
richtigen Leser wählt — derselbe Kniff wie Androids `content://`.

Gelesen und geschrieben wird über `NSFileCoordinator`. Der Ordner ist ja
gerade der Sinn der Sache und liegt praktisch immer in einer Wolke —
iCloud Drive, Nextcloud. Ein unkoordinierter Lesezugriff auf eine Datei,
die ein anderes Gerät eben geschrieben hat, findet sonst einen Platzhalter,
der noch nicht heruntergeladen ist.

Ein Bookmark überlebt eine Neuinstallation nicht und wird ungültig, wenn
der Ordner verschoben oder gelöscht wird. Beides fällt bei `ensureWritable`
auf, genau wie unter Android.

**macOS** läuft mit Sandbox — seit 0.14.0. Vorher lief es ohne, weil die
Freigabe eines gewählten Ordners unter der Sandbox mit dem Prozess stirbt
und sie zu behalten nativen Swift-Code braucht; das einzige Dart-Paket
dafür ist auf Dart 2 stehengeblieben.

Genau dieser Swift-Code existiert seit der iOS-Umsetzung, und der Weg
zurück stand in dieser Datei schon als offen vermerkt. Gegangen wurde er
aus einem Grund, der mit dem gemeinsamen Ordner nur mittelbar zu tun hat:
**ohne Sandbox fragte macOS nach jeder neuen Fassung erneut nach dem
Zugriff auf Dokumente und Downloads.** Erlaubnisse hängen dort an der
Code-Signatur, und eine ad-hoc-Signatur ist bei jedem Bau eine andere. Eine
App in der Sandbox wird nach diesen Ordnern überhaupt nicht gefragt: sie
bekommt, was der Nutzer im Wähler aussucht, und das Bookmark liegt im
Container, der das Ersetzen der App überlebt.

`macos/Runner/StorageBridge.swift` ist deshalb die AppKit-Entsprechung der
iOS-Datei — dieselben Methodennamen, dasselbe `bookmark://`-Schema,
derselbe Dart-Code darüber. Der einzige Teil, der sich nicht übernehmen
ließ, ist der Wähler: **Auswahl und Bookmark müssen in einem einzigen
nativen Aufruf passieren**, weil die Freigabe am `NSURL`-Objekt hängt, das
`NSOpenPanel` zurückgibt, und nicht an dessen Pfad. Ein durch Dart
gereichter Pfad, aus dem später wieder eine URL gebaut wird, hat sie
verloren; `bookmarkData(.withSecurityScope)` scheitert dann. Deshalb geht
das nicht über `file_picker`.

Was der Wechsel einmalig kostet: Ein Archiv oder Ordner, der vor 0.14.0 als
blanker Pfad gespeichert war, liegt außerhalb der Sandbox und muss einmal
neu ausgewählt werden. Betroffen ist nur, was außerhalb von
`~/Downloads` liegt — dieser Ordner ist per Berechtigung weiter erreichbar,
und dort landen die Downloads der App von sich aus.

**Kein Echtzeit-Abgleich.** Zwischen „ich hake etwas ab" und „die andere
Person sieht es" liegen der Zwei-Minuten-Takt und die Laufzeit des
darunterliegenden Dienstes.

**Verschlüsselung ist optional.** Ohne aktivierte Verschlüsselung sind die
Gerätedateien lesbar; Gesundheitsdaten stehen seit #428 nicht mehr darin.
Nach dem Einschalten müssen auch die anderen Geräte
entsperrt werden und ihre alten Klartextdateien ersetzen. Cloud-Verläufe
und externe Sicherungskopien werden dadurch nicht gelöscht, auch nicht die
Fassungen von vor #428 mit den Notfallkarten darin.

### Schutz vor verlorenen Verschlüsselungsdaten

Sobald dieses Gerät einen verschlüsselten Haushalt kennt, merkt es sich die
Verschlüsselungspflicht für dessen ID. Auch „Schlüssel vergessen“ hebt sie nicht
auf. Fehlt danach die `household.json` oder wurde sie durch unverschlüsselte
Metadaten ersetzt, stoppt der Abgleich. Die verschlüsselte `household.json` muss
aus einer Sicherung wiederhergestellt werden. Die App erstellt für diesen
Haushalt keinen Klartext-Ersatz.

Ein gespeicherter Schlüssel wird außerdem vor dem Lesen und Veröffentlichen
gegen den Prüfwert der aktuellen Ordner-Metadaten geprüft. Ein alter oder falscher
Schlüssel sperrt den Abgleich; vorhandene Gerätedateien bleiben erhalten.
