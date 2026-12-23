# Karte offline

Ohne eigene Karte holt die App ihre Kacheln von OpenFreeMap – dieselben
Vektorkacheln, aus denen sie auch Karten zum Herunterladen baut, im selben
Stil gezeichnet, aber nur mit Verbindung. Eine PMTiles-Datei auf dem Gerät
ersetzt das vollständig: kein Netz, kein Kachelserver, kein Schlüssel.

Bis einschließlich 3.0.3 kamen die Kacheln ohne Archiv von den Servern der OpenStreetMap
Foundation. Deren Nutzungsregeln zählen eine öffentlich verteilte App als
starke Nutzung, die ohne Vorwarnung gesperrt werden kann. OpenFreeMap
erlaubt die Nutzung in Apps, auch kommerziell, ohne Schlüssel und ohne
Grenze für Kartenaufrufe.

## Was die App braucht

Drei Dinge, und sie prüft alle drei beim Auswählen, statt später eine leere
Karte zu zeigen:

1. **PMTiles, Version 3.** Ein Archivformat für Kacheln – eine einzige
   Datei mit einem Verzeichnis vorn drin.
2. **Vektorkacheln, keine Bilder.** PreppSuite zeichnet die Karte selbst.
   Ein Archiv mit fertigen PNGs wird abgelehnt.
3. **OpenMapTiles-Schema.** Also Ebenen, die `water`, `transportation`,
   `building` und so weiter heißen. Das mitgelieferte Kartenbild liest
   genau diese Namen; ein Archiv im Protomaps-Schema hat dieselben Daten
   unter anderen Namen und käme leer heraus.

Der dritte Punkt ist der, an dem die meisten Downloads scheitern: die
fertigen `.pmtiles`, die man im Netz findet, sind überwiegend
Protomaps-Schema.

## In der App laden

Deshalb baut die App sich die Datei selbst. **Einstellungen → Offline-Karte
→ Karte herunterladen.**

Das Gebiet lässt sich auf zwei Arten bestimmen:

- **Nach Namen suchen** – Ort, Kreis, Bundesland oder Land. Die Suche geht
  an Nominatim, den Geokodierer von OpenStreetMap, und was zurückkommt,
  ist die Umgrenzung des Ortes. „Niedersachsen" ist damit ein Gebiet, das
  man meinen kann, statt eines Rechtecks, das man mit der Hand darum legen
  müsste.
- **Die Karte verschieben** – dann ist das Gebiet der sichtbare
  Ausschnitt. Ein Griff an die Karte schaltet von einem gesuchten Ort
  wieder hierher zurück.

### Wie weit hinaus

Ist ein Ort gesucht, bietet die App Ringe an: **nur der Ort**, **mit
Bundesland**, **ganzes Land**, **ganzer Kontinent**. Sie werden gestaffelt
geladen — der äußerste Ring grob, der innerste in voller Tiefe, mit
lückenlos aneinandergrenzenden Zoomstufen. Für Hannover mit Europa
ergibt das mit einem eigenen MapTiler-Schlüssel:

| Ring | Stufen | Kacheln |
|---|---|---|
| Welt | 0–4 | 341 |
| Europa | 5–9 | 13.184 |
| Deutschland | 10–12 | 20.132 |
| Niedersachsen | 13–14 | 64.560 |

Von OpenFreeMap ist seit dem 24.11.2026 je Download nur ein Bruchteil
davon zu haben (siehe „Grenzen, und warum es sie gibt"). Dieselbe Wahl
ergibt dort:

| Ring | Stufen | Kacheln |
|---|---|---|
| Welt | 0–2 | 21 |
| Europa | 3 | 9 |
| Deutschland | 4–7 | 31 |
| Niedersachsen | 8–9 | 76 |
| Hannover | 10–14 | 252 |

Bundesland und Land kommen vom Geokodierer. **Der Kontinent nicht** — er
steht als Rechteck in `continents.dart`. „Europa" ist nichts, worauf
Nominatim brauchbar antwortet, und der Umriss eines Erdteils ändert sich
nicht; das Netz nach einer Konstanten zu fragen hieße, einer Funktion, die
gerade ohne Netz arbeiten soll, eine Anfrage einzubauen, die scheitern
kann.

**Die Welt ist immer dabei: mit eigenem MapTiler-Schlüssel Stufe 0 bis 4,
von OpenFreeMap Stufe 0 bis 2.** Ohne sie hält ein Archiv nur die Kacheln,
die sein eigener Kasten berührt — und bei Stufe 3 deckt eine einzige Kachel
schon Barcelona bis Warschau ab. Herausgezoomt stand dann ein Quadrat im
leeren Grau, ohne Nachbarn zum Zeichnen.

Bis Stufe 4 sind das 341 Kacheln und rund 29 MB, mehr als die Hälfte
dessen, was OpenFreeMap je Download erlaubt. Bis Stufe 2 sind es 21 Kacheln
und 7,5 MB. Was dazwischen fehlt, zeichnet die App aus der gröberen Stufe:
Eine Kachel, die das Archiv nicht hat, schneidet sie aus der nächsten
vorhandenen bis zu drei Stufen darüber. Die Welt sieht dadurch überall
vollständig aus, außerhalb des gewählten Gebiets etwas gröber. Dasselbe
gilt am Rand jedes Rings.

Ein Schieberegler bestimmt, wie tief: Stufe 12 zeigt Ortschaften und
Hauptstraßen, Stufe 14 einzelne Straßen und Gebäude. Solange er nicht
angefasst wurde, wählt die App **die tiefste Stufe, die für dieses Gebiet
noch geht** – und sagt, wenn das nicht 14 ist, wie viele Kacheln 14 wären.
Die Kachelzahl steht ohnehin daneben, bevor irgendetwas passiert.

Was die Suche liefert, ist ein umschließendes Rechteck, nicht die
Landesgrenze. Wer Niedersachsen lädt, bekommt die Ecken der Nachbarn mit.
Gegen die echte Kontur zu schneiden hieße, das Polygon mitzuführen und
jede Kachel dagegen zu prüfen – bei einem Rechteck, das dem Land ungefähr
entspricht, für wenig Ersparnis.

Was dabei entsteht, ist ein echtes PMTiles-v3-Archiv, geschrieben von
`pmtiles_writer.dart` – dem Gegenstück zum Leser, und aus demselben Grund
von Hand: das `pmtiles`-Paket braucht eine Protobuf-Fassung, die
`vector_tile_renderer` nicht haben kann. Gleiche Kacheln werden nur einmal
abgelegt, was bei leerem Wasser den Unterschied macht.

### Zwei Quellen

- **OpenFreeMap** – frei, ohne Konto, ohne Schlüssel, im
  OpenMapTiles-Schema aus OpenStreetMap-Daten. Die Voreinstellung. Seit
  dem 24.11.2026 höchstens 3.000 Kacheln und 50 MB je Download, siehe
  unten.
- **MapTiler** – braucht ein Konto; der Schlüssel wird in den
  Einstellungen eingetragen und bleibt auf dem Gerät. Der Kachelsatz
  `tiles/v3` ist ebenfalls OpenMapTiles-Schema. Für alles, was größer ist
  als OpenFreeMap erlaubt.

Beide beschreiben sich selbst in TileJSON, weshalb es nur einen Client
gibt. Die Kachel-Adresse wird von dort gelesen und nicht einkompiliert:
OpenFreeMap datiert seine Pfade und verschiebt sie mit jedem Planetenbau.

### Gestaffelt: ein ganzes Land

Ein Land flach bis Stufe 14 ist nicht zu haben – aber fast keine dieser
Kacheln sieht je jemand an. Deshalb kennt der Bildschirm drei Umfänge, und
die beiden größeren staffeln:

| Umfang | was geladen wird |
|---|---|
| **Nur der Ort** | der gesuchte Ort, so tief wie er passt |
| **Mit Bundesland** | das Bundesland außen herum, gröber; der Ort voll |
| **Ganzes Land** | das Land außen herum, gröber; darin das Bundesland voll |

Die Ringe teilen sich die Stufen auf: der äußerste Ring deckt Stufe 0 bis
zu einem Schnitt, der nächste von dort bis zum nächsten Schnitt, und der
innerste bis 14. Wo die Schnitte liegen, sucht die App selbst – so tief
wie das Budget hergibt, und von innen nach außen bevorzugt, weil
Detailtiefe dort, wo man steht, mehr wert ist als zwei Bundesländer weiter.

Für „Hannover", Umfang *Ganzes Land*, mit einem eigenen
MapTiler-Schlüssel:

| Ring | Stufen | Kacheln |
|---|---|---:|
| Welt | 0–4 | 341 |
| Deutschland | 5–12 | 20 498 |
| Niedersachsen | 13–14 | 64 560 |
| **Summe** | | **85 399** |

Das sind geschätzt 2,2 GB statt 7 GB, und der Unterschied ist kein Verlust:
ganz Deutschland ist drin, mit jeder Straße in Niedersachsen. Wer weiter
weg fährt, hat dort Stufe 12 – Ortschaften und Hauptstraßen.

Von OpenFreeMap wird daraus Deutschland bis Stufe 7, Niedersachsen bis 9
und Hannover bis 14, zusammen 381 Kacheln und geschätzt 45 MB. Der
Bildschirm nennt beide Zahlen: was der Plan mit OpenFreeMap ist und wie
viele Kacheln es mit einem eigenen MapTiler-Schlüssel wären. Bekäme der
gewählte Ort damit nicht mehr Stufen, steht die zweite Zahl nicht da.

Reicht der Rahmen nicht einmal dafür, dass der innerste Ring Stufe 14
erreicht – Berlin ist auf Stufe 14 allein 832 Kacheln und rund 50 MB –,
gibt auch der innerste Ring Stufen ab, statt dass es gar keinen Plan
gibt. Berlin geht so bis Stufe 13.

Ein Ring, den sein Nachbar schon vollständig abdeckt, fällt weg. Wer ein
Bundesland und einen Ort darin wählt und genug Budget für das ganze Land
auf Stufe 14 hat, bekommt das ganze Bundesland – und nicht eine Stufe
weniger, damit für den Ort noch eine übrig bleibt.

**Speicherplatz ist dabei nie die Grenze.** Die Grenze ist, was ein
fremder Server erlaubt: die Zahl der Anfragen, und bei OpenFreeMap auch die
Menge, die ein Download holen darf. Wie groß die Datei auf dem Gerät wird,
fragt die App nicht. Für eine App, die offline funktionieren muss, ist das
die richtige Reihenfolge.

### Fortsetzbar über den Programmstart hinweg

Ein Land sind zehntausende Kacheln und über eine Stunde. So lange lässt
niemand eine App offen – der Normalfall ist deshalb nicht, dass ein
Download fertig wird, sondern dass er unterbrochen wird.

Neben der Arbeitsdatei liegt ein **Journal**: eine Zeile je Kachel mit
`Kachelnummer Offset Länge`. Geschrieben wird sie erst, nachdem die Bytes
auf der Platte sind – nie andersherum, denn eine Journalzeile über Bytes,
die es nicht gibt, ergäbe ein kaputtes Archiv, während der umgekehrte Fall
nur eine Kachel kostet.

Beim nächsten Start bietet der Bildschirm oben an, den Download
fortzusetzen, und sagt dazu, wie viel schon da ist. Dabei passiert
zweierlei:

- Die Arbeitsdatei wird auf das gekürzt, was das Journal kennt. Ein Lauf,
  der mitten in einer Kachel abgebrochen wurde, hinterlässt mehr Bytes,
  als das Journal verantwortet; die überzähligen fliegen raus.
- Eine halb geschriebene letzte Journalzeile wird verworfen. Die Kachel
  wird noch einmal geholt.

Was **nicht** übernommen wird: welche Kacheln gleichen Inhalt hatten. Das
neu aufzubauen hieße, alles bereits Gespeicherte noch einmal zu lesen; der
Preis dafür, es zu lassen, sind ein paar doppelt abgelegte Kacheln – keine
falsche Karte.

Abbrechen ist damit dasselbe wie Pausieren. Weggeworfen wird nur, was man
ausdrücklich verwirft, was ein neuer Download ersetzt – und ein Download
von OpenFreeMap, der 50 MB erreicht, bevor er eine brauchbare Karte ist
(siehe unten).

Ein Download, der vor dem 24.11.2026 begonnen wurde, kann größer sein,
als OpenFreeMap jetzt erlaubt. Der Bildschirm bietet ihn dann nicht zum
Fortsetzen von OpenFreeMap an, sagt warum und lässt ihn verwerfen; mit
einem eigenen MapTiler-Schlüssel lässt er sich fortsetzen.

### Grenzen, und warum es sie gibt

**OpenFreeMap** hat seine Bedingungen am 24.11.2026 geändert. Ein
Download für die Offline-Nutzung darf seitdem

- höchstens **3.000 Kacheln** und höchstens **50 MB** umfassen,
- höchstens **4 Anfragen gleichzeitig** stellen und
- muss die App mit einem **eigenen User-Agent** nennen.

Größere Gebiete erlauben die Bedingungen nur als mehrere Downloads, die
jeweils der Nutzer startet, oder nach Absprache mit OpenFreeMap. Die App
hält ein Archiv je Gerät und setzt keine Downloads zusammen; die Absprache
ist erbeten ([`anfrage-openfreemap.md`](anfrage-openfreemap.md)). Bis
eine Antwort da ist, hält sich die App an die Zahlen, und größere Gebiete
gibt es nur mit einem eigenen MapTiler-Schlüssel.

Die Zahlen stehen an einer Stelle, in `tile_download_limits.dart`
(`OpenFreeMapTerms`), und gelten so:

- **Geplant** wird mit OpenFreeMap, was höchstens 3.000 Kacheln hat und
  nach der Schätzung höchstens 50 MB wiegt, die Welt mitgezählt. Meist
  sind die 50 MB die engere Grenze. Geschätzt wird je Zoomstufe, siehe
  unten.
- **Abgelehnt** wird vor der ersten Anfrage jeder Download über 3.000
  Kacheln, auch ein unterbrochener aus der Zeit davor.
- **Abgebrochen** wird ein Download, sobald das, was er geholt hat, mehr
  als 50 MB wiegt. Gezählt wird jede Kachel so, wie sie komprimiert
  abgelegt wird – so groß ist sie auf dem Weg von einem Server, der
  komprimiert liefert –, gleiche Kacheln jede für sich, und ein
  fortgesetzter Download zählt mit, was seine früheren Läufe geholt
  haben. Geladen wird Stufe für Stufe; **was bis dahin vollständig ist,
  bleibt als fertige Karte**, und der Bildschirm sagt, bis zu welcher
  Stufe sie reicht. Die angefangene Stufe fällt weg, sie hätte Löcher.
  Reicht es nicht bis Stufe 8, ist es keine brauchbare Karte, und nichts
  bleibt übrig. Fortsetzen lässt sich beides nicht: Das hieße, noch mehr
  von dem zu holen, was nicht erlaubt ist.
- **Vier Anfragen** gleichzeitig, nie mehr, und jede Anfrage, die
  Beschreibung der Quelle eingeschlossen, trägt den User-Agent
  `PreppSuite/<Version> (offline map download;
  +https://github.com/Dasevo-Digital/PreppSuite)`.

Der Bildschirm sagt beim Auswählen, was OpenFreeMap erlaubt und seit wann,
was der Plan wiegt und, wo es etwas bringt, wie viele Kacheln dieselbe Wahl
mit einem eigenen MapTiler-Schlüssel wären. Ein abgelehnter oder abgebrochener
Download sagt, an welcher Grenze er gescheitert ist, und nennt MapTiler.

**Mit eigenem MapTiler-Schlüssel** lehnt die App über 100 000 Kacheln
ab. Das ist keine technische Grenze, sondern eine Anstandsgrenze: auch
diese Kacheln kommen von einem Server, den andere mitbenutzen.

Die Zahl ist so gewählt, dass **jedes deutsche Bundesland auf der tiefsten
Stufe hineinpasst** und **ein ganzes Land nicht**. Gemessen an den
Umgrenzungen, die Nominatim liefert:

| Gebiet | Kacheln bis Stufe 14 | tiefste mögliche Stufe |
|---|---:|---:|
| Hannover (Stadt) | 264 | 14 |
| Bayern | 68 028 | 14 |
| Niedersachsen | 68 913 | 14 |
| Deutschland | 319 812 | **13** (80 563 Kacheln) |

Ein ganzes Land auf Stufe 14 wären rund sieben Gigabyte und ebenso viele
Anfragen wie Kacheln. Das ist nichts, was man einem Kachelserver zumutet,
der für andere Leute läuft – und es wäre auch nicht zu Ende gebracht,
bevor die App geschlossen wird. Gestaffelt (siehe oben) ist ein ganzes
Land dagegen zu haben, und Stufe 13 flach ebenfalls.

Die Größenangabe vorab ist geschätzt, mit einer Größe je Zoomstufe
(`estimatedTileBytes`). Die Größen sind am 23.12.2026 an OpenFreeMap
gemessen, mit rund einem Zehntel Aufschlag:

| Stufe | Welt | Land | Stadt |
|---|---:|---:|---:|
| 2 | 485 kB | 800 kB | 800 kB |
| 4 | 55 kB | 450 kB | 450 kB |
| 6 | – | 230 kB | 295 kB |
| 8 | – | 195 kB | 280 kB |
| 10 | – | 95 kB | 165 kB |
| 12 | – | 30 kB | 56 kB |
| 14 | – | 20 kB | 61 kB |

Bis 3.1.0 galten 45 kB für jede Kachel. Eine Karte von Köln war damit auf
41 MB geschätzt und brach bei 50 ab. Eine Kachel Innenstadt ist ein
Vielfaches einer Kachel Feld, und keine der beiden ist bekannt, bevor sie
geladen ist; die Schätzung nimmt deshalb für einen Ort die Größen einer
dichten Stadt. Zwei echte Downloads zum Vergleich:

| Wahl | Kacheln | geschätzt | geladen | Stufe |
|---|---:|---:|---:|---:|
| Köln, nur der Ort | 526 | 40,8 MB | 37,0 MB | 14 |
| Wolfsburg mit Niedersachsen | 382 | 41,5 MB | 29,0 MB | 14 (Land 9) |

Für MapTiler gelten dieselben Größen, ohne dass sie dort gemessen wären.

## Eine Datei selbst herstellen

[Planetiler](https://github.com/onthegomap/planetiler) erzeugt aus
OpenStreetMap-Daten ein Archiv im richtigen Schema und schreibt PMTiles
direkt:

```bash
java -Xmx8g -jar planetiler.jar --download --area=germany \
  --output=germany.pmtiles
```

`--area` nimmt jeden Namen, den Geofabrik führt – ein Bundesland oder eine
Region ist deutlich kleiner und für den Zweck meist genug. Ein ganzes Land
liegt bei mehreren Gigabyte.

Wer schon eine `.mbtiles` im OpenMapTiles-Schema hat, wandelt sie mit dem
[PMTiles-Werkzeug](https://github.com/protomaps/PMTiles) um:

```bash
pmtiles convert germany.mbtiles germany.pmtiles
```

## Wohin damit

Die Datei bleibt, wo sie ist. PreppSuite kopiert sie nicht – bei mehreren
Gigabyte wäre eine zweite Kopie auf einem Telefon der Unterschied zwischen
„passt" und „passt nicht". Gemerkt wird nur, wo sie liegt.

Gelesen wird in Stücken von wenigen Kilobyte, eines pro Kachel. Die ganze
Datei wird nie geladen.

Unter Android geht das über die Storage Access Framework, wie beim
gemeinsamen Ordner: die Freigabe wird dauerhaft genommen und überlebt den
Neustart. Verloren geht sie bei einer Neuinstallation; dann wird die Datei
einmal neu gewählt.

## Grenzen

**Ein Kartenbild, hell und dunkel.** Mitgeliefert wird der
OpenMapTiles-Stil des Renderers (abgeleitet von OSM Liberty). Im dunklen
Erscheinungsbild der App ist die Karte dunkel: `dark_map_style.dart` dreht
jede Farbe des Stils um, statt das fertige Bild umzukehren, sodass ein
Park grün bleibt. Die Karte ohne Archiv nimmt denselben Stil und ist
ebenso dunkel.

**Keine Symbole.** Der Stil verweist für Piktogramme auf eine Bilddatei im
Netz, die nicht mitgeliefert wird. Beschriftungen werden gezeichnet,
Piktogramme an Punkten nicht.

**Kein Höhenrelief.** Der Stil bringt eine Reliefschicht mit, die von einem
Webserver kommt. Sie ist ausgebaut: eine Karte, die offline funktionieren
soll, hat keine Ebene zu enthalten, die ins Netz greift.

**Nur so weit wie das Archiv reicht.** Außerhalb des heruntergeladenen
Ausschnitts zeichnet die Karte die gröbere Stufe, die das Archiv dort noch
hat, höchstens drei Stufen darüber. Weiter hineingezoomt bleibt sie leer –
die App fragt dort nicht ersatzweise das Netz. Die Zoomstufen, die ein Archiv hergibt, stehen in den
Einstellungen.

**iOS ist ungeprüft.** Die Dateiauswahl legt dort wie unter Android eine
Kopie an; ob der Weg trägt, ist nicht ausprobiert. Ausgeliefert wird die
App für iOS ohnehin nicht.

## Lizenzen

Die Kartendaten stammen von OpenStreetMap (ODbL). Das Kartenbild stammt von
OpenMapTiles (CC-BY 4.0) über den Renderer. Beide werden auf der Karte
genannt. Ohne Archiv steht dort der Satz, den OpenFreeMap verlangt:
„OpenFreeMap © OpenMapTiles Data from OpenStreetMap“.

Wer die Kacheln eines Archivs geliefert hat, steht in dessen Metadaten
(`attribution`, aus der Beschreibung der Quelle übernommen) und wird
ebenfalls genannt: bei MapTiler „© MapTiler © OpenStreetMap
contributors“, wie MapTilers Bedingungen es verlangen, bei OpenFreeMap
derselbe Satz wie ohne Archiv. Das gilt auf jeder Karte der App, auch in
der Vorschau einer Warnung, wo die Zeile ausgeschrieben in der Ecke steht.
