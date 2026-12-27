# Die App von einem Datenträger aus betreiben

PreppSuite kann ihre Daten in einem Ordner neben dem Programm halten
statt dort, wo das Betriebssystem sie sonst ablegt. Damit läuft dieselbe
Installation von einer externen Platte oder einem Stick — auch an einem
fremden Rechner.

Für eine App, deren ganze Begründung „wenn nichts mehr geht" lautet, ist
das kein Komfortmerkmal: Ein Haushalt, der seine Vorräte, seine
Notfallkarten, seine Karte und seine Wikipedia mitnehmen kann, hat sie
auch dann noch, wenn der eigene Rechner nicht mehr angeht.

## Einschalten

**Windows und Linux.** Einen Ordner namens `PreppSuite-Daten` neben das
Programm legen. Der nächste Start benutzt ihn. Mehr ist es nicht.

Gesucht wird bis zu vier Ebenen oberhalb der ausführbaren Datei, weil
„neben dem Programm" nicht eine Stelle ist: Das Linux-Paket entpackt nach
`PreppSuite-x64/bundle/PreppSuite`, der Ordner gehört also neben das, was
man entpackt hat, und nicht neben die Datei, die man startet.

**macOS.** Dort wird der Ordner **einmal je Mac ausgewählt** —
Einstellungen → Datenordner → „Ordner auswählen". Der Grund ist die
Sandbox, und die ist mit Absicht an: Nur so fragt das System nach einer
Aktualisierung nicht erneut nach Ordner-Zugriff (siehe
`macos/Runner/Release.entitlements`). Eine App in der Sandbox darf einen
Ordner neben ihrem eigenen Bündel aber gar nicht erst lesen. Ausgewählt
wird er über dasselbe Lesezeichen-Verfahren wie der gemeinsame Ordner;
danach verhält sich alles gleich.

**Überall.** Die Umgebungsvariable `PREPPSUITE_DATA` überstimmt beides.

**Nichts wird von allein angelegt.** Eine installierte Fassung verhält
sich genau wie bisher. Ein portabler Modus, der sich selbst einschaltet,
ist einer, der eines Tages ungefragt den Haushalt von jemandem verschiebt.

## Was in den Ordner wandert

Alles, was die App für sich selbst schreibt:

| | |
|---|---|
| `preppsuite.sqlite` | Haushalt, Vorräte, Checkliste, Budget, Notfallkarten |
| `preppsuite-*.sqlite` | je Archiv ein Volltext-Index |
| `einstellungen.json` | die Einstellungen |
| `einstellungen.json.vorher` | ihre letzte gute Kopie |
| `einstellungen.json.defekt-…` | eine beschädigte Fassung, falls es eine gab; höchstens drei |
| `inventory_photos/` | Produktfotos |
| `Archive/` | heruntergeladene Karten und Wissensarchive |
| `webview2/` | Arbeitsdateien des Artikelfensters (nur Windows); werden bei jedem Start gelöscht |
| `zwischenspeicher/` | angesehene Kartenkacheln, Dateien zum Teilen, die Sperrbildschirm-Karte während des Teilens; darf jederzeit gelöscht werden |

Der Zwischenspeicher lag bis 3.3.0 im temporären Ordner des Rechners. Die
Kacheln heißen nach ihren Koordinaten, zusammen sind sie eine Liste der
angesehenen Orte, und an einem fremden Rechner räumte sie niemand mehr weg
(#539). Was eine frühere Fassung dort liegen ließ, löscht die App, sobald
sie an diesem Rechner wieder vom Datenträger startet. Ist auf demselben
Rechner auch eine Installation, verliert die dabei ihre Kacheln und liest
sie neu.

Die Einstellungen sind eine eigene Ablage und keine des Betriebssystems.
Das musste so sein: Unter macOS liegen Einstellungen in `NSUserDefaults`,
und das ist keine Datei in einem Ordner, sondern eine Datenbank des
Systems — sie lässt sich nirgendwohin umbiegen. Eine Umsetzung, die sich
auf allen drei Systemen gleich verhält, ist mehr wert als drei, die es
beinahe tun. Die Datei ist absichtlich lesbares JSON.

## Übernahme beim ersten Start

Beim ersten Start mit einem neuen, leeren Ordner übernimmt die App
einmalig, was auf diesem Rechner liegt: Datenbanken, Fotos und
Einstellungen. **Kopiert, nicht verschoben** — die Installation auf dem
Rechner ist weiterhin die von jemandem und wird weiter gestartet; sie
wird dabei nur gelesen. Ein Ordner, in dem schon eine Datenbank oder eine
Einstellung liegt, bekommt nichts dazu, auch bei keinem späteren Start.

Die Übernahme geschieht ganz oder gar nicht. Alles wird zuerst im
Unterordner `.preppsuite-uebernahme` zusammengestellt und erst danach an
seinen Platz gelegt. Bricht der Start dabei ab, räumt der nächste Start
fertig ein, bevor irgendetwas den Ordner öffnet. Datenbanken werden über
SQLite kopiert, als eine in sich stimmige Datei; ein Journal der
Installation kommt nie mit.

**Unverschlüsselt.** Ein mitgeführter Ordner muss an jedem Rechner
aufgehen, und der Schlüssel einer Installation bleibt in deren
Schlüsselbund. Deshalb werden die Datenbanken beim Kopieren entschlüsselt
und versiegelte Einstellungen und Fotos mit dem Schlüssel der Installation
geöffnet. Lässt sich dieser Schlüssel nicht lesen oder steckt die
Installation mitten in ihrer Umstellung, wird nichts übernommen, und die
Karte „Datenordner“ sagt das. Mitnehmen lässt sich der Haushalt dann über
eine Sicherung.

Der Schlüsselspeicher des Rechners gehört der Installation: Die
mitgeführte Fassung liest daraus nur den Schlüssel, für das, was eine
frühere Fassung im Ordner verschlüsselt oder versiegelt hat, und schreibt
nichts hinein. Neue Dateien im Ordner sind immer unverschlüsselt.

## Pfade, die sich ändern

Das ist der Teil, ohne den das Ganze nicht trägt.

Ein gemerkter Pfad ist absolut, und auf einem mitgeführten Datenträger
ist ein absoluter Pfad eine Behauptung über einen bestimmten Rechner: Der
Stick ist heute `E:` und morgen `F:`, auf einem Mac `/Volumes/PREPP` und
unter Linux `/media/prepp/PREPP`. Kartenarchiv, Wissensarchive,
persönliche Dokumente, Fotos und der Download-Ordner wären nach dem
ersten Umstecken allesamt „nicht gefunden" — ein portables Programm mit
kaputter Bibliothek, und das ist schlechter als gar keins.

Deshalb wird alles, was **innerhalb** des Datenordners liegt, relativ
gemerkt, mit dem Präfix `daten:` und immer mit Schrägstrichen, damit ein
unter Windows geschriebener Eintrag unter Linux lesbar ist. Alles
außerhalb behält seinen absoluten Pfad — eine Datei auf der Platte des
Rechners ist genauso auffindbar wie eh und je.

Fotos sucht die mitgeführte Fassung immer im eigenen Fotoordner: Wird ein
Haushalt übernommen, kamen die Bilder mit, aber ihre gespeicherten Pfade
nennen noch die Installation. Gesucht wird deshalb derselbe Dateiname im
Fotoordner dieser Fassung — dorthin hat die Übernahme sie gelegt — und nie
der alte Pfad. Auf demselben Rechner läge dort das Foto der Installation,
und „Haushalt löschen“ auf dem Datenträger hätte es mitgelöscht.

## Was auf einem fremden Rechner trotzdem klemmt

**Linux: `libwebkit2gtk-4.1-0`.** Artikel brauchen die Browser-Komponente
des Systems, und die liegt nicht bei. Auf einem Rechner, auf dem sie
fehlt, lässt sie sich ohne Netz nicht nachinstallieren — also genau in
dem Fall, für den diese App gebaut ist. Die Suche im Archiv und alles
andere laufen weiter; nur der Artikeltext bleibt zu. Die App sagt das
mit dem Paketnamen, statt einfach nichts zu tun.

**Linux: der Ton des Taktgebers.** Die Herzdruckmassage-Hilfe gibt ihren
Takt über GStreamer aus. Fehlt es, blinkt sie weiter und sagt, dass kein
Ton kommt. Auf einem Telefon ist das nie ein Thema, und dort steht auch
die Vibration zur Verfügung.

**macOS: Gatekeeper.** Die Bauten sind nicht signiert. Beim ersten Start
auf einem fremden Mac einmal Rechtsklick auf `PreppSuite.app` → „Öffnen"
und im Dialog bestätigen.

**Windows: SmartScreen.** „Weitere Informationen" → „Trotzdem ausführen".

## Dateisystem

**exFAT**, wenn der Datenträger zwischen Windows, macOS und Linux
wandern soll. Die 4-GB-Grenze je Datei gehört zu FAT32, nicht zu exFAT —
ein Wikipedia-Archiv von elf Gigabyte passt.

Drei Bauten nebeneinander sind rund 100 MB. Gegen eine Karte von zwei
Gigabyte fällt das nicht ins Gewicht.

## Beim Abziehen

Die Einstellungen werden daneben geschrieben und dann darübergelegt, nie
in die Datei selbst. Wird der Datenträger mitten im Schreiben abgezogen
— und so wird ein Stick üblicherweise abgezogen —, bleiben die vorherigen
Einstellungen stehen statt einer halben Datei.

Ist die Datei trotzdem einmal beschädigt, nimmt die App ihre letzte gute
Kopie und legt die beschädigte beiseite. Lässt sie sich gerade nicht lesen,
etwa weil ein Virenscanner sie festhält, startet die App nicht mit leeren
Einstellungen: Sie sagt, dass der Ordner nicht erreichbar ist, und ändert
darin nichts.

Für die Datenbanken gilt das nicht in derselben Schärfe: SQLite ist
robust gegen einen Absturz, aber nicht gegen einen Datenträger, der
mitten im Schreiben verschwindet. Vor dem Abziehen die App schließen.
