# Wissen offline

Nachschlagen ohne Netz: eine ZIM-Datei auf dem Gerät, gelesen von der App
selbst.

ZIM ist das Format, in das [Kiwix](https://kiwix.org) Wikipedia und
Ähnliches packt – eine einzige Datei mit einem Verzeichnis vorn und
komprimierten Blöcken dahinter.

## Woher die Datei kommt

Am einfachsten aus der App selbst: **Wissen → Archiv herunterladen** zeigt
den Katalog von <https://library.kiwix.org>, gefiltert nach Sprache und
durchsuchbar. Zu jedem Eintrag stehen Größe, Artikelzahl und ob Bilder
enthalten sind – die drei Zahlen, die entscheiden, ob eine Datei auf das
Gerät passt. Was fertig geladen ist, wird sofort als Archiv übernommen.

Der Download läuft weiter, solange die App offen bleibt, und lässt sich
fortsetzen: was angekommen ist, liegt als `.part`-Datei daneben und wird
beim nächsten Versuch weitergeführt statt neu begonnen. Wohin geladen
wird, steht in den Einstellungen unter „Ordner für Downloads"; auf dem
Rechner lässt es sich dort ändern, auf dem Telefon entscheidet die
Plattform.

Eine Eigenheit des Katalogs, die man kennen sollte, wenn man die Zahlen
vergleicht: **Kiwix rundet die angegebene Dateigröße auf.** Für eine Datei
von 6 940 898 Byte nennt der Katalog 6 941 696. Die App prüft deshalb
gegen die Länge, die der Server beim Abruf selbst nennt, und behandelt die
Katalogzahl nur als Anzeige.

Die Datei selbst kommt von einem Spiegelserver. Ob es die richtige ist, prüft
die App an der SHA-256-Prüfsumme, die sie vorher vom Server von Kiwix holt.
Passt sie nicht, wird die Datei verworfen und lässt sich mit „Neu laden“ noch
einmal holen. Nennt Kiwix keine Prüfsumme, wird das Archiv übernommen und in
der Bibliothek als nicht geprüft gekennzeichnet. Gerechnet wird schon während
des Ladens; nach einer Unterbrechung liest die App den vorhandenen Teil dabei
einmal nach, was bei sehr großen Archiven am Ende noch einige Minuten dauern
kann.

Von Hand geht es weiterhin: die Sammlung steht auf
<https://library.kiwix.org> und im
[Download-Verzeichnis](https://download.kiwix.org/zim/). Für den Zweck
dieser App sind vor allem interessant:

- **Wikipedia komplett**, `wikipedia_de_all_maxi` – mehrere zehn Gigabyte,
  mit Bildern.
- **Wikipedia ohne Bilder**, `wikipedia_de_all_nopic` – ein Bruchteil davon
  und für Nachschlagen im Ernstfall meist genug.
- **Themensammlungen**, etwa `wikipedia_de_medicine` oder die
  Anleitungssammlungen von WikiHow und Appropedia. Deutlich kleiner, und
  näher an dem, wofür man diese App öffnet.

### Schule, wenn längere Zeit keine ist

Setzt das öffentliche Leben für eine Saison aus, fehlt einem Haushalt nach
Essen und Wärme als Nächstes ein Ort, an dem die Kinder weiterlernen. Die
naheliegende Antwort — Khan Academy — gibt es bei Kiwix nur auf Englisch,
Spanisch und Französisch; ein deutsches Archiv existiert nicht. Auf
Deutsch gibt es dafür:

- **`wikibooks_de_all_maxi`** – Lehrbücher, darunter *Mathe für
  Nicht-Freaks*, ein vollständiger Kurs von der Mittelstufe bis ins
  Grundstudium. Etwa 3,5 GB.
- **`klexikon_de_all`** – das Kinderlexikon, geschrieben für die
  Grundschule und ohne Hilfe lesbar.
- **`phet_de_all`** – interaktive Versuche für Physik, Chemie und
  Mathematik. Sie laufen im Archiv selbst, ohne Netz.
- **`wikiversity_de_all`** – Kurs- und Unterrichtsmaterial.
- **`ifixit_de_all`** – Reparaturanleitungen mit Bildern; keine Schule,
  aber dieselbe Lage.

Diese Liste steht auch in der App, auf der leeren Wissen-Seite: jeder
Eintrag öffnet die Bibliothek auf der passenden Suche, weil die
Dateinamen ein Datum tragen und sich alle paar Monate ändern.

### Mehrere Archive nebeneinander

Die Archive bleiben alle eingetragen. Über der Suche steht eine Reihe von
Schaltern, einer je Archiv; ein Tipp wechselt. Geöffnet ist immer genau
eines — ein ZIM offenzuhalten kostet einen Dateigriff und einen Port, und
die Bibliothek soll wachsen dürfen. Das Umschalten selbst ist ein Moment:
gelesen werden dabei nur Kopf und Mime-Liste.

Der Volltextindex, den die App selbst baut, gehört jeweils zu einem
Archiv und liegt in einer eigenen Datei, `preppsuite_knowledge_<id>`.
Umschalten wirft ihn also nicht mehr weg. Nimmt man ein Archiv aus der
Bibliothek, wird seine Indexdatei gelöscht — sie ist das Größte, was die
App überhaupt schreibt.

Das Archiv aus der Zeit vor der Bibliothek behält seinen Index unter dem
alten Namen `preppsuite_knowledge`: über einer ganzen Enzyklopädie neu zu
indizieren sind Stunden.

**Gesucht wird im geöffneten Archiv**, nicht über alle hinweg.

Es muss nicht Wikipedia sein. Jede ZIM-Datei geht, auch selbst gebaute:
[`zimwriterfs`](https://github.com/openzim/zim-tools) macht aus einem
Ordner mit HTML-Dateien eine – der Weg, eigene Lernmaterialien
mitzunehmen.

## Wie die App sie liest

Die Datei bleibt, wo sie ist, und wird nie kopiert. Gelesen wird in Stücken
von wenigen Kilobyte, und die App hält nie mehr als einen entpackten Block
im Speicher.

Unter Android geht das über die Storage Access Framework, wie beim
gemeinsamen Ordner und bei der Karte: die Freigabe wird dauerhaft genommen
und überlebt den Neustart.

Artikel werden von der Browser-Komponente des Systems gezeichnet. Dafür
stellt die App einen kleinen Server auf die Loopback-Adresse, der die
Datei ausliefert – das ist der Grund, warum Verweise zwischen Artikeln,
Bilder und Stilangaben ohne weiteres Zutun funktionieren: sie landen alle
wieder bei derselben Datei.

Auf Android, iOS, iPadOS und macOS steckt diese Komponente in der App.
Unter **Windows** gibt es dafür keine Einbettung, deshalb öffnet der
Artikel dort ein **eigenes Fenster** – gezeichnet von WebView2, also von
der Maschinerie, die auf dem Rechner ohnehin liegt. Unter **Linux**
zeichnet die App den Artikel selbst (siehe „Lesen ohne
Browser-Komponente“): Das WebKitGTK-Fenster kann eine Navigation nicht
rechtzeitig ablehnen, ein präpariertes Archiv käme damit ins Netz (#421). Der Alternativweg wäre, einen ganzen Chromium mitzuliefern:
ein paar hundert Megabyte gegen eine Desktop-Fassung, die insgesamt siebzig
wiegt.

Der Server hört nur auf 127.0.0.1 und läuft nur, solange eine Datei
gewählt ist. Andere Programme auf demselben Gerät könnten ihn in dieser
Zeit erreichen; zu finden wäre dort die öffentliche Enzyklopädie, die die
Nutzerin heruntergeladen hat.

## Suchen

Zwei Arten, und die Umschaltung steht über der Trefferliste.

**Titel.** Nutzt die Titelreihenfolge, die im Archiv schon liegt. Sofort da,
nichts vorzubereiten. Findet „Trinkwasseraufbereitung" über den Namen und
nicht den Artikel, der das Wort nur erwähnt. Die Reihenfolge geht nach
Bytes, „iPhone", „IPhone" und „iphone" stehen darin an drei Stellen. Gesucht
wird deshalb so, wie es getippt ist, mit großem Anfangsbuchstaben und mit
jedem Wort groß (#407).

**Volltext.** Die App baut je Archiv einen eigenen Index mit SQLite FTS5
auf, auf allen Plattformen.

Ein Kiwix-Archiv bringt zwar seinen eigenen Volltextindex mit, aber als
Xapian-Datenbank, und Xapian steht unter der GPL, die mit der Lizenz der
App nicht zusammengeht. Bis 2.5.7 lasen ihn die Desktop-Pakete über
`libxapian`; seit 2.5.8 nicht mehr (#186). Warum und was das kostet, steht
in [Volltextsuche ohne den Index im Archiv](volltextsuche-xapian.md).

**Der eigene Index kennt Wortstämme**, in deutschen Archiven seit 0.15.0,
in englischen, spanischen und französischen seit 2.5.8 (#194). Nicht über
eine Bibliothek, sondern über die Snowball-Algorithmen in Dart: gestemmt
wird beim Aufbau und bei der Suche, und „Notvorräte" findet „Notvorrat",
„repairs" findet „repair". Jeder der vier Stemmer ist an Snowballs eigener
Testliste geprüft – 35 033 deutsche, 29 417 englische, 28 390 spanische
und 20 805 französische Wörter, ohne eine einzige Abweichung; der deutsche
zusätzlich an einem ganzen Wörterbuch, 356 006 Wörter.

Welcher Stemmer benutzt wurde, steht **im Index selbst**. Das ist keine
Umständlichkeit: eine Anfrage, die anders gestemmt wird als der Text,
findet nichts – und das liest sich genau wie ein Artikel, den es nicht
gibt. Ein Index von vor 0.15.0 sagt „keiner" und wird weiter ungestemmt
durchsucht, statt stillschweigend weggeworfen zu werden; für eine ganze
Wikipedia wären das Stunden Neuaufbau.

Gestemmt wird nur, wenn das Archiv sich selbst als deutsch, englisch,
spanisch oder französisch ausweist. Ein Stemmer auf Text in einer anderen
Sprache zerlegt Wörter nach Regeln, die für sie nicht gelten; Archive in
anderen Sprachen werden ungestemmt indexiert. Ein englisches Archiv, das
vor 2.5.8 indexiert wurde, sagt „keiner" und wird weiter ungestemmt
durchsucht; wer die Wortstämme dort will, baut den Index neu auf.

**Die Treffer stehen nach Relevanz.** FTS5 ordnet sie mit bm25: Oben
steht, wo die gesuchten Wörter oft vorkommen, und ein seltenes Wort zählt
mehr als ein häufiges. Davor kommen die Artikel, deren Titel die Suche
ist oder alle ihre Wörter enthält (#391). Ein Index, der zwischen dem
23. September und #391 entstand, weiß nur, ob ein Wort in einem Artikel
vorkommt, nicht wie oft, und ordnet deshalb gar nicht: Die Treffer kamen
in der Reihenfolge des Archivs. Er sucht weiter, und die App bietet an,
ihn neu aufzubauen; der neue braucht mehr Platz.

Der Aufbau läuft einmal, mit Fortschrittsanzeige, und lässt sich jederzeit
anhalten – was schon drin ist, bleibt durchsuchbar, und beim nächsten Mal
geht es dort weiter. Gelesen wird dabei in Block-Reihenfolge, nicht in
Artikel-Reihenfolge: sonst würde derselbe Block für jeden Artikel darin
noch einmal entpackt.

Der Index ist **contentless** – FTS5 speichert die Begriffe, nicht den
Text. Der steht ja weiter im Archiv. Zurück kommt die Nummer des Eintrags.

Größenordnungen: eine Themensammlung mit einigen zehntausend Artikeln ist
in Minuten fertig. Die vollständige deutsche Wikipedia braucht einige
Stunden und mehrere Gigabyte; ab fünfzigtausend Artikeln sagt die App das
vorher, statt einfach loszulaufen.

Gemessen am 19.10.2026 in der Testumgebung auf einem Mac, die Archive auf
einer USB-Platte:

| Archiv | Einträge | Artikel | Verzeichnis lesen | Indexieren |
|---|---|---|---|---|
| Klexikon | 24 229 | 3 619 | 0,2 s | 18 s (197 Artikel/s) |
| Wikipedia Medizin | 85 521 | 22 905 | 0,1 s | 2¼ min (170 Artikel/s) |
| Wikipedia, vollständig | 9 713 290 | 3 205 145 | 9,5 s | 291 Artikel/s an den ersten 20 000, also rund 3 h; Index etwa 4 GB |

Bis 2.5.8 waren es 1,3 Artikel je Sekunde für die medizinischen Artikel,
also Wochen für die ganze Wikipedia, und die Angabe hier lautete „eher eine
Stunde". Zwei Ursachen, beide behoben (#198, #199): Die HTML-Umwandlung
schrieb für jedes Tag den ganzen Artikel in Kleinbuchstaben um, und das
waren 98 % der Zeit; und das Verzeichnis wurde Eintrag für Eintrag mit zwei
Lesezugriffen gelesen, 19 Millionen für die Wikipedia, unter Android jeder
ein Aufruf über den Plattformkanal. Jetzt liest die App es blockweise, und
der Plan behält, in welchem Cluster jeder Artikel steht.

**Was SQLite selbst beiträgt:** Umlaute sind egal – `remove_diacritics`
sorgt dafür, dass „Notvorrate" von einer Telefontastatur auch trifft. Einen
Stemmer bringt SQLite für keine dieser Sprachen mit; das macht die App
davor.

## Eigene Dokumente

Neben den Archiven nimmt die App Dateien auf, die dir selbst gehören: PDF,
EPUB, Markdown. Sie werden **nicht kopiert** — die Bibliothek merkt sich,
wo sie liegen, und liest sie von dort. Auf Wunsch wird ihr Text in einen
eigenen Volltextindex gelegt, der wie alles andere auf dem Gerät bleibt.

**Ganze Ordner.** Ein Ordner lässt sich auf einmal übernehmen: Was direkt
darin liegt und lesbar ist, kommt in die Bibliothek, höchstens
zweihundert Dateien auf einmal. Unterordner bleiben außen vor — ein
Dokumentenarchiv ist oft tief und breit, und aus einem Klick sollen nicht
tausende Einträge werden.

Das geht **am Computer**, nicht am Telefon. Unter Linux und Windows gibt
der Ordnerdialog einen gewöhnlichen Pfad heraus, unter macOS ein
Sicherheits-Lesezeichen, hinter dem sich der Ordner öffnen lässt und für
jede gefundene Datei ein eigenes Lesezeichen entsteht. Android und iOS
geben dagegen einen Baum heraus, den die App nur über die Plattformbrücke
erreicht, und für ein einzelnes Kind darin gibt es bisher keine Form, die
sich speichern ließe. Statt eines Knopfes, der dort nicht funktionieren
kann, steht auf diesen Geräten ein Satz, der das sagt.

**Aus dem Download-Ordner.** Am Computer schlägt die Bibliothek vor, was
direkt im Download-Ordner liegt und lesbar ist, aber noch nicht in der
Bibliothek steht: die zwölf neuesten Dateien, zuerst die jüngste (#33).
Dafür liest sie nur die Dateinamen. „Aufnehmen“ nimmt eine Datei auf und
baut gleich ihren Index, „Nicht mehr vorschlagen“ blendet sie dauerhaft
aus. Am Telefon gibt es das nicht: Android und iOS lassen eine App ihren
Download-Ordner nur über den Dateidialog sehen, und der öffnet sich
ohnehin dort.

**Wie groß.** Am Computer bis 512 MB je Datei und bis 16 Millionen
Zeichen Text je Dokument, am Telefon und Tablet bis 128 MB und 4
Millionen (#64). Die Datei wird im Ganzen gelesen; die Grenze ist also
auch der Speicher, den das Lesen höchstens braucht.

**Gescannte PDFs.** Ein PDF ohne Textebene ist für den Index ein leeres
Dokument; die App meldet das als „Kein auslesbarer Text (möglicherweise
ein Scan)". Seit #66 bietet sie dann **„Text erkennen“** an: Jede Seite
wird von PDFium mit 150 dpi gezeichnet und von der Texterkennung des
Systems gelesen, Seite für Seite, auf dem Gerät.

| | womit | Stand |
|---|---|---|
| macOS, iOS | Apple Vision, im System | iPhone-Simulator geprüft |
| Windows | `Windows.Media.Ocr`, im System, für installierte Sprachpakete | geprüft |
| Linux | Tesseract, falls installiert (`tesseract-ocr`, `tesseract-ocr-deu`) | geprüft |
| Android | Tesseract 5, in der App, mit deutschen und englischen Daten | im Emulator geprüft |

Vorher sagt ein Dialog, was das heißt: Es dauert, am Telefon deutlich
länger als an einem Rechner, es bleibt auf dem Gerät,
und **erkannter Text kann Lücken haben, ohne dass etwas sie meldet** – die
Messung fand eine Seite, auf der Vision ganze Absätze ausließ und dabei
volle Zuversicht meldete. Ein so gelesenes Dokument steht in der Liste mit
„Text per Texterkennung, kann Lücken haben“. Während des Lesens bleibt der
Bildschirm an, weil Android die Arbeit sonst mit dem dunklen Bildschirm
anhält.

Unter Android liest Tesseract, das die App mitbringt: die Bibliothek
(Tesseract4Android) und die schnellen Sprachdaten für Deutsch und Englisch
aus `tessdata_fast`. Das macht das Paket rund 10 MB größer; beim ersten
Erkennen legt die App die 5,6 MB Sprachdaten einmal in ihren eigenen
Speicher. Gemessen war vorher ML Kit, und das liest gut – aber nach Googles
eigenen Bedingungen sendet ML Kit Leistungs- und Nutzungsdaten an Google,
ohne Möglichkeit, das abzuschalten. Tesseract sendet nichts.

Die Messung dazu steht in `texterkennung-messung.md`.

## Grenzen

**Unter Windows zeigt erst die Browser-Komponente den ganzen Artikel.**
Unter Windows 11 ist WebView2 dabei, unter Windows 10 nicht immer. Fehlt
sie, zeichnet die App den Artikel selbst, mit weniger von seinem Layout.
Unter Linux ist das seit #421 immer so.

**zstd und xz.** Kiwix komprimiert seit 2020 mit zstd, davor mit xz. Beides
liest die App. Die älteren Verfahren zlib und bzip2, die das Format noch
kennt, benutzt seit Jahren niemand mehr und die App lehnt sie mit Ansage
ab.

## Lizenzen

Die Inhalte stehen unter den Bedingungen ihrer Quelle – Wikipedia unter
CC BY-SA. Sie werden mit der Datei ausgeliefert und stehen in ihr.

## Lesen ohne Browser-Komponente des Systems

Artikel gehen in die Browser-Komponente des Systems, wo es eine gibt:
unter macOS, iOS und Android ist sie Teil des Betriebssystems, unter Linux
ist es WebKitGTK und unter Windows die WebView2-Laufzeit. Die beiden
letzten **liegen der App nicht bei**, und auf einem Rechner ohne sie und
ohne Netz war das Wissensarchiv bis jetzt eine Suche, die Artikel findet,
die niemand lesen kann — also genau in der Lage, für die diese App da ist.

Deshalb zeichnet die App den Artikel notfalls selbst.
`article_document.dart` zerlegt die Seite in Blöcke und Textläufe,
`article_reader_screen.dart` macht Flutter-Widgets daraus. Das Zerlegen
übernimmt das `html`-Paket des Dart-Teams: echtes Markup steckt voller
nicht geschlossener Tags, und ein nachsichtiger Parser ist nichts, was man
nebenbei richtig hinbekommt. Gezeichnet wird selbst, weil das der Teil
ist, der zu dieser App passen muss.

Die einfache Ansicht sagt oben, was sie ist: **kein Browser.** Keine
Skripte, kein Formelsatz, keine nach rechts gesetzten Infoboxen. Text,
Überschriften, Listen, Tabellen, Links und Bilder. Dafür gilt die
Schriftgröße und das Farbschema der App auch im Artikel, was in der
Browser-Komponente nie der Fall war.

### Wählbar unter Windows

Unter Windows sind beide Wege unter Einstellungen → **Artikel anzeigen**
auswählbar. Unter Linux gibt es die Auswahl nicht mehr: Das
WebKitGTK-Fenster meldete eine Navigation nur und lud sie trotzdem, ein
Link oder Skript eines präparierten Archivs konnte also ins Netz, bevor
die App sie stoppte (#421). Bis das Plugin die Navigation in seinem
nativen Handler ablehnt, liest Linux mit der einfachen Ansicht.
Voreingestellt bleibt das eigene Fenster, weil es mehr vom Artikel zeigt:
Skripte, Formelsatz, das Layout der Seite. Die einfache Ansicht bleibt
damit das, wofür sie gebaut wurde — ein Rückfall — und wird nur dann zur
Vorgabe, wenn jemand das sagt.

Gründe, sie trotzdem zu wählen: kein zweites Fenster in der Leiste, die
Schriftgröße und das Farbschema der App gelten auch im Artikel, und es
wird nichts vom System gebraucht.

**Fehlt die Komponente des Systems, zeichnet die App den Artikel ohnehin
selbst.** Die Auswahl ändert nur, was zuerst versucht wird. Auf den
übrigen Plattformen taucht die Einstellung nicht auf: Dort ist die
eingebettete Ansicht sowohl die bessere als auch die einzige, und eine
Auswahl zwischen einer Sache ist keine.

### Warum die Bibliothek nicht einfach mitgeliefert wird

Gemessen an `libwebkit2gtk-4.1.so.0` (2.52.6):

- Die Hilfsprozesse, ohne die WebKit nichts rendert, werden über einen
  **einkompilierten absoluten Pfad** gesucht
  (`/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/WebKitWebProcess`).
- `WEBKIT_EXEC_PATH` kommt in der Bibliothek **nicht vor** — nur
  `WEBKIT_INJECTED_BUNDLE_PATH`, und das ist etwas anderes.
- Weder `dladdr` noch `dl_iterate_phdr` noch `/proc/self/*` werden benutzt,
  um den Pfad zur Laufzeit auszurechnen.

Eine kopierte `.so` sucht ihre Hilfsprozesse also an der Systemstelle und
findet nichts. Dazu kämen rund **170 MB** (WebKit 92,7 + JavaScriptCore
30,9 + ICU 37,8 + GStreamer) und die Programme `bwrap` und
`xdg-dbus-proxy`. Machbar wäre es nur mit einem selbst gebauten WebKitGTK
auf festem Präfix — und das ist installieren, nicht mitführen.

Chromium über CEF wurde ebenfalls verworfen: Die Minimalauslieferung ist
**300 MB gepackt**, gegen eine App von 31 MB.

