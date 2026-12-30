# PreppSuite

Vorrats- und Notfallplanung für den eigenen Haushalt – vollständig auf dem
eigenen Gerät.

Kein Konto, kein Server, keine Anmeldung. Die App speichert alles lokal und
ruft für ausdrücklich netzabhängige Funktionen öffentliche Quellen ab:
amtliche Warnungen und Messwerte, Produktdaten von Open Food Facts, Karten,
Ortssuche, Schutzräume und den Kiwix-Katalog. Welche Anfrage welche Daten
überträgt, steht in den [Datenschutzinformationen](docs/datenschutz.md). Mit
vorher geladenen Karten und Wissensarchiven bleiben die Kernfunktionen auch
offline benutzbar.

PreppSuite ist kostenlos und ohne Werbung. Wer die Entwicklung unterstützen
möchte, kann das über [Ko-fi](https://ko-fi.com/superkuh86) tun. In der App
steht der Link unter Einstellungen → Über PreppSuite. Builds für App-Stores
lassen ihn mit `--dart-define=PREPPSUITE_STORE=true` weg, weil Apple und
Google Trinkgeld nur über die eigene Bezahlung erlauben.

## Aus der App

| | |
|---|---|
| ![Übersicht der PreppSuite-Test-App](docs/bilder/app-uebersicht.jpeg) | ![Vorräte in der PreppSuite-Test-App](docs/bilder/app-vorrat.jpeg) |
| **Übersicht** – Versorgungslage, Warnungen und die nächsten Schritte auf einen Blick. | **Vorrat** – Bedarf für den Beispielhaushalt und der Einstieg zur Erfassung. |
| ![Wissensbereich der PreppSuite-Test-App](docs/bilder/app-wissen.jpeg) | ![Einrichtung eines Haushalts in der PreppSuite-Test-App](docs/bilder/app-einrichtung.jpeg) |
| **Wissen** – Offline-Archive und Lerninhalte auswählen. | **Einrichtung** – ein neutraler Beispielhaushalt ohne persönliche Angaben. |

Alle Aufnahmen stammen aus der installierten PreppSuite-Test-App mit
neutralen Beispieldaten. Es wurden keine Produktiv-, Kontakt- oder
Standortdaten verwendet.

## Was sie kann

**Dokumentenfristen.** Eigene Dokumente können ein Gültigkeitsdatum, einen
Erinnerungstermin, die letzte Prüfung und einen Hinweis zum Aufbewahrungsort
des Originals bekommen. Die Dokumentaktionen öffnen „Fristen und Original“;
ein Filter zeigt fällige Termine. Optionale Benachrichtigungen nennen keine
Dokumenttitel oder Lagerorte. Die Angaben bleiben auf dem Gerät und werden
mit dem Dokument in die verschlüsselte Dateisicherung aufgenommen.

**Offline-Probelauf.** Die Bereitschaftsübersicht liest auf Wunsch Stichproben
aus gespeicherten Karten, Wissensarchiven, eigenen Dokumenten und verfügbaren
Sprachpaketen. Fehler, Abbruch und nicht prüfbare Inhalte werden getrennt
angezeigt. Für einen echten Offline-Test vorher die Netzverbindung trennen:
Dateianbieter können eine Cloud-Datei sonst unbemerkt nachladen. Die Prüfung
lädt selbst nichts herunter und ersetzt keine vollständige Inhaltsprüfung.

**Vorräte.** Artikel mit Menge, Einheit, Lagerort, Mindestbestand und
Ablaufdatum. Erfassung per Barcode über Open Food Facts, wahlweise mit
Foto. Bestehende Listen lassen sich als CSV einlesen, samt Behandlung
fehlerhafter Zeilen. Kategorien: Wasser, Lebensmittel, Medizin, Werkzeug,
Dokumente, Energie, Hygiene, Sonstiges. Vor dem Ablaufdatum erinnert die
App mit einstellbarem Vorlauf – für den ganzen Haushalt, und wo nötig für
einen einzelnen Artikel abweichend davon, bis hin zu „für diesen nie".
Verbrauchtes lässt sich direkt aus der Liste abbuchen. Wer zu einem
Artikel die Packung angibt, etwa „Glas“ mit 370 g, bucht in ganzen
Gläsern ab. Die App rechnet das in Gramm um, und die Kalorien im
Vorrats-Rechner sinken entsprechend. Die Liste zeigt dann neben der
Menge, wie viele Gläser das sind.

Geräte mit Akku – Powerbank, Kurbelradio, Stirnlampe, Funkgerät –
bekommen auf Wunsch eine eigene Prüffrist: alle so und so viele Tage
aufladen und testen. Die Liste zeigt bei jedem, wann die nächste Prüfung
fällig ist, und ein fälliges Gerät wird mit „Geprüft“ direkt dort
abgehakt; die Übersicht nennt das dringendste, der Filter „Akku fällig“
zeigt alle. Wo die Plattform es kann, erinnert die App am Morgen des
Tages, und der Kalender-Export enthält die Prüfungen mit.


**Einbruch.** Was die Polizei sagt — und in der Reihenfolge, in der sie es
sagt. Oben die Regel, mit der alles andere anfängt: sich und andere nicht
in Gefahr bringen, jede Konfrontation vermeiden. Dann, was auf frischer
Tat zu tun ist, dann was danach kommt: Anzeige auch bei gescheitertem
Versuch, **nicht aufräumen**, bis die Spuren gesichert sind, Schließzylinder
tauschen, Karten und Telefone über den Sperrnotruf 116 116 sperren. Die
Vorbeugung steht unten, weil sie die Hälfte ist, die man an einem ruhigen
Nachmittag liest: Widerstandsklasse RC 2 nach DIN EN 1627 ff., Nachrüsten
nach DIN 18104. Quelle ist die polizeiliche Kriminalprävention der Länder
und des Bundes mit ihrer Initiative K-EINBRUCH.

Die Seite verweist auf das Hausratverzeichnis, das die App ohnehin hat —
die Polizei nennt es „Wertgegenstandsliste" und rät, sie zu haben, bevor
etwas passiert.

**Fahrzeug-Checkliste.** Einundzwanzig Punkte, und die ersten drei sind
die einzigen im ganzen Programm, die aus einer Verordnung stammen statt
aus einer Empfehlung: Warndreieck und Warnweste nach § 53a Abs. 2 StVZO,
Verbandkasten nach § 35h Abs. 3. Jeder nennt seinen Paragraphen, alles
danach ausdrücklich nicht.

Zwei Stellen, an denen die üblichen Listen danebenliegen und die deshalb
wörtlich nach dem Gesetzestext stehen: die StVZO verlangt im PKW **eine**
Warnweste, nicht eine je Insasse — eine je Sitzplatz steht unten bei den
guten Ideen. Und der Verbandkasten richtet sich nach DIN 13164 „Ausgabe
Januar 1998 oder Ausgabe Januar 2014"; die Fassung von 2022 mit den zwei
Masken ist damit **nicht** vorgeschrieben. Vier Tests halten beides fest.

**Prepper-Rezepte, die den Vorrat kennen.** Neun deutsche und sechs
englische Gerichte aus dem Vorratsschrank, jedes mit dem Hinweis, was es
an Hitze kostet — ein Topf, eine Pfanne oder gar nichts. Jedes Rezept
nennt jetzt seine Zutaten, und die Seite zeigt je Zutat, ob im Vorrat ein
Artikel steht, dessen Name sie enthält, samt diesem Namen. Ein Schalter
blendet auf das ein, wozu der Vorrat die Wörter hat.

Was dabei ausdrücklich dabeisteht: **verglichen werden Namen, nicht
Inhalte.** Die App sieht, dass „Kichererbsen" im Vorrat steht — nicht, ob
die Dose noch voll ist und ob die Menge reicht. Der Satz steht direkt am
Schalter und nicht in einer Legende, weil dort entschieden wird, ob man
der Liste glaubt.

**Vorratsgruppen.** Zehn Tage Kalorien können zehn Tage Nudeln sein. Der
Vorratskalkulator der Bundesanstalt für Landwirtschaft und Ernährung nennt
je Lebensmittelgruppe eine Menge pro Person und Tag — Getreide 0,33 kg,
Gemüse 0,40 kg, Obst 0,25 kg, Getränke 2 l, Milch 0,25 kg, Eier/Fleisch/
Fisch 0,12 kg, Fette 33 g. Ein eigener Bildschirm stellt den eigenen
Bestand daneben.

Die Gruppe steht am Artikel und wird **nicht geraten**. „Nudeln" ist fast
immer Getreide, und fast immer ist keine Regel, die diese App auf einen
fremden Vorrat anwendet. Was keiner Gruppe zugeordnet ist oder dessen
Einheit sich nicht in Gramm umrechnen lässt, wird namentlich aufgeführt
statt stillschweigend weggelassen — eine Zahl, die den halben Schrank
unterschlägt, ist schlechter als keine.

Warum Gruppen und nicht Nährstoffe: Mikronährstoffe stehen auf deutschen
Etiketten nur, wenn damit geworben wird, und fehlen bei Open Food Facts
für fast alles. Eine Nährstoffansicht würde bei einem Vorrat voller
Vitamin C „kein Vitamin C" anzeigen. Die Gruppen der BLE sind dagegen eine
veröffentlichte Tabelle mit veröffentlichten Mengen — und sie decken die
Nährstoffe ab, dafür sind sie gemacht.

**Wasser trinkbar machen.** Was Abkochen, Filtern und Entkeimungsmittel
leisten — und was nicht. Zuerst steht da, wogegen keines der drei hilft:
Treibstoff, Chemie und radioaktives Material bleiben drin. Danach das
Verfahren, nach WHO und CDC, mit den Grenzen dazu; Chlortabletten töten
Cryptosporidium nicht.

**Vorrats-Rechner.** Rechnet den Bestand gegen die Empfehlung des BBK –
2 Liter Trinkwasser und 2200 kcal pro Person und Tag – für eine
einstellbare Zahl an Tagen und Personen. Kinder bis zwölf zählen mit
1 Liter Getränken, wie es die Fußnote der Vorratstabelle der Bundesanstalt
für Landwirtschaft und Ernährung angibt; Hunde und Katzen mit der
tierärztlichen Faustregel von rund 60 ml je Kilogramm.

Die Nährwerte stehen **je 100 g** – oder je 100 ml bei Getränken –, genau
so, wie sie auf dem Etikett gedruckt sind. Alle fünf: Kalorien, Eiweiß,
Kohlenhydrate, Fett, Ballaststoffe. Hochgerechnet wird beim Rechnen, nicht
beim Eintragen.

Dafür wird bei **Lebensmitteln und Wasser** ein Maß als Einheit verlangt –
g, kg, ml oder l. „6 Dosen" hat kein Gewicht, bis jemand die Dose liest,
und eine Angabe je 100 g lässt sich darauf nicht anwenden. Bei
Medikamenten, Werkzeug und Dokumenten bleibt die Einheit frei: Tabletten
werden gezählt, nicht gewogen.

Vorhandene Posten in Dosen oder Gläsern bleiben stehen. Sie zählen nicht
in den Vorrats-Rechner, und die Krisenübersicht nennt sie, statt sie still
zu übergehen – geraten wird nichts. Die Vorratskarte sagt, wie viele das
sind, und beantwortet auf einen Tipp die Frage, die man dabei wirklich
hat: Nein, dein Vorrat wird nicht umgeschrieben. Die vier Einheiten im
Hinweis sind zum Antippen, nicht zum Abschreiben.

**Checklisten.** 28 mitgelieferte Listen nach dem BBK-Ratgeber – von
Wasser, Lebensmitteln und Erster Hilfe über Strom- und Heizungsausfall,
Hochwasser, Hitze und Sturm bis zu Haustieren, Säuglingen und
Falschmeldungen; eine davon, das Verhalten während eines Stromausfalls,
folgt FEMA – dazu beliebig viele eigene. Einzelne Punkte lassen sich
mit einem Vorratsartikel verknüpfen.

Getrennt nach **Vorsorge** und **Im Ereignis**: was da sein muss, bevor
etwas passiert, und was zu tun ist, während es passiert. Beides wird zu
verschiedenen Zeitpunkten gefragt, und die Antwort auf das eine sollte
nichts sein, an dem man vorbeiscrollt. „Strom- und Heizungsausfall" und
„Wenn der Strom ausfällt" stehen deshalb auf verschiedenen Seiten –
einmal, was zu kaufen ist, einmal, was zu tun ist. Dasselbe gilt seit
2.1.2 für Hochwasser und für Sturm: die alten Listen fragten nach
Rückstauklappe, Dach und Versicherung und lagen unter „Im Ereignis" –
wer mit steigendem Wasser nachsah, las als Erstes, er möge seine Police
prüfen. Die akuten Schritte stehen jetzt in „Hochwasser: wenn es soweit
ist" und „Sturm und Unwetter: wenn es soweit ist", und „Heizung aus im
Winter" sagt, was zu tun ist, während die Wohnung auskühlt. „Abkochgebot"
trennt, was nur mit abgekochtem Wasser geht und was weitergeht; eine Warnung
führt nur dorthin, wenn die Behörde das Abkochen anordnet. Dazu kommen „Es
brennt“ für Feuer im eigenen Haus, „Explosion oder Luftangriff“ mit dem
sichersten Raum und „Notruf geht nicht“. Eigene Listen wählen selbst, wohin
sie gehören.

**Fehlende Ausrüstung.** Aus den Checklisten heraus ein PDF-Bericht der
Bestände, die unter ihrem Mindestbestand liegen. Die Einkaufsliste lässt
sich kopieren oder als JSON-Datei an eine Einkaufs-App weitergeben
([Format](docs/einkaufsliste-format.md)). Im Krisen-Hub rechnet ein
Szenario durch, was für 72 Stunden oder 10 Tage ohne Strom, Wasser und
Heizung fehlt: Wasser, Kalorien, Medikamente und Energie, aus den eigenen
Einträgen, und gibt die Lücken ebenso als Datei weiter. Ein Budget für die
Ausgaben gibt es seit 1.1.0 nicht mehr: Im Ernstfall zählt, was da ist,
nicht was es gekostet hat. Früher eingetragene Posten bleiben gespeichert
und reisen mit Sicherung und gemeinsamem Ordner.

**Mila und Nuss.** Ein Notfall-Comic für Kinder in sechs Kapiteln:
Vorräte, Stromausfall, Sirene, Sturm, Hochwasser und Hitze, Feuer und –
bewusst ruhig erzählt – was man tut, wenn die Großen von Krieg reden. Jedes
Kapitel hat vier Bilder und einen Merksatz; dazu ein Merkzettel mit allen
Regeln und Hinweise für Eltern. Mila ist ein Mädchen, Nuss ein
Eichhörnchen, das Vorräte anlegt. Die Regeln sind mit den Empfehlungen des
BBK abgeglichen; Figuren und Bilder sind eigene. Der Comic ist in der App
enthalten, auf Deutsch, Englisch und Spanisch, und braucht kein Internet; zu
finden im Reiter „Notfall“ direkt unter „Erste Hilfe“ und über die Suche.

**Erste Hilfe.** Siebenundvierzig Anleitungen in Dringlichkeitsreihenfolge.
Siebzehn davon nach den Reanimations- und Erste-Hilfe-Leitlinien 2025 des
European Resuscitation Council, deutsche Fassung des German Resuscitation
Council: Notruf, bewusstlose Person, Wiederbelebung für Erwachsene, Kinder
und Säuglinge, Defibrillator, stabile Seitenlage, Ersticken, starke
Blutung, Schock, Verbrennung, Schlaganfall, Herzinfarkt, Krampfanfall,
allergischer Schock, Unterkühlung, Hitzschlag und Vergiftung – letztere
mit den Nummern der Giftinformationszentren.

Neunundzwanzig weitere folgen den *International first aid,
resuscitation and education guidelines 2025* der IFRC. Fünf davon sind
**seelische Not** — psychische Erste Hilfe nach Look – Listen – Link,
Suizidgedanken, Angst und Panikattacke, nach einem schweren Erlebnis,
akute Trauer — und tragen die Nummern der TelefonSeelsorge und der Nummer
gegen Kummer, jede zum Antippen. Dazu Ertrinken, Knochenbruch,
Wirbelsäulenverletzung, Kopfverletzung, abgetrenntes Körperteil,
Verletzung an Brust oder Bauch, Wunden, Nasenbluten, Tierbiss,
Zeckenstich, Insektenstich, Schlangenbiss, Quallenkontakt, Blasen,
ausgeschlagener Zahn, verblitzte Augen, Asthmaanfall, Pseudokrupp,
Unterzuckerung, drohende Ohnmacht, Fieber, Geburt ohne Hilfe,
Erfrierungen und Austrocknung. Neun Themen der Leitlinien sind bewusst
nicht dabei; welche und warum, steht in
[`docs/erste-hilfe.md`](docs/erste-hilfe.md). Die Anleitung zu
**Kohlenmonoxid** folgt den Feuerwehren und dem Bundesinstitut für
Risikobewertung. Dazu
Strichzeichnungen, die die App selbst zeichnet, und ein **Taktgeber für
die Herzdruckmassage** mit Ton, Blinken und Vibration, der den Bildschirm
anlässt. Alles davon ist beim ersten Start da, ohne Netz und ohne
Download. Videos sind ein eigenes, nachladbares Paket – siehe
[`docs/erste-hilfe.md`](docs/erste-hilfe.md). Die Anleitungen ersetzen
keinen Kurs und keinen Notruf, und jede nennt ihre Quelle.

Dazu **neunundzwanzig Fragen**, jede auf einen Irrtum gezielt, den
Menschen wirklich haben: etwas zwischen die Zähne schieben, kalte
Gliedmaßen warm reiben, Eis auf eine Verbrennung, Erbrechen auslösen, eine
Tüte vor den Mund bei einer Panikattacke, erfrorene Finger an den
Heizlüfter, ein Light-Getränk bei Unterzuckerung, den Kopf in den Nacken
beim Nasenbluten, die Zecke mit Öl, das Gift aussaugen, den abgetrennten
Finger auf Eis, und die Sorge, das Fragen nach Suizidgedanken bringe
jemanden erst auf den Gedanken. Das Quiz darf nichts
wissen, was die Anleitungen nicht sagen – jede Begründung ist eine Warnung
oder ein Schritt daraus, wörtlich, und ein Test hält beide Sprachen
daran fest.

**Die Schritte vorlesen lassen.** Bei einer Wiederbelebung sind beide
Hände belegt und der Blick auch. Die Anleitungen lassen sich vorlesen, mit
demselben Gedanken wie der Taktgeber. Die Schaltfläche erscheint nur, wo
das Gerät wirklich sprechen kann: unter Linux gibt es dafür keine
Umsetzung, und ein Telefon ohne deutsche Stimme meldet das selbst.

**Warnungen.** Amtliche Meldungen für die eigene Region, im Banner über
allen Ansichten und als Verlauf. Quellen sind das BBK über
warnung.bund.de – alle sechs Kanäle, von MoWaS und DWD über Katwarn und
Biwapp bis Hochwasser und Polizei – sowie MeteoAlarm für 18 europäische
Länder und Krisinformation.se für die amtlichen Warnmeldungen in Schweden
(VMA). Abgefragt wird alle 15 Minuten; BBK-Warnungen werden bis auf
Kreisebene gefiltert, sodass ein Haushalt nicht die Meldungen des halben
Landes sieht. Was davon sich als Benachrichtigung meldet, ist je Gerät
einstellbar: nur die eigene Stadt oder auch das Bundesland, mit oder ohne
weitere Orte, und ab welcher Stufe.

Der Abruf läuft in der App selbst, nicht über einen Server – alle Quellen
sind öffentlich und ohne Schlüssel. Auf Android und iOS läuft er zusätzlich
im Hintergrund weiter, sodass Warnungen auch bei geschlossener App
ankommen. Android hält dabei ein Mindestintervall von 15 Minuten ein; auf
iOS entscheidet das System selbst, wann es den Abruf zulässt, was auch
Stunden dauern kann.

Bewusst ein Überblick, kein Alarm: NINA vom BBK stellt dieselben Meldungen
in rund 30 Sekunden zu. Wer sofort gewarnt werden will, nutzt dafür NINA –
die App sagt das an Ort und Stelle auch selbst.

**Von der Warnung zur Handlung.** Eine Warnung nennt ihr Ereignis — und
seit 2.1.2 führt sie von dort zu der Liste, die dazu gehört: „Hochwasser"
auf „Hochwasser: wenn es soweit ist", „Orkanartige Böen" auf „Sturm und
Unwetter". Der Weg nach draußen zur amtlichen Seite braucht einen Browser;
dieser braucht nichts. Wo keine Liste passt — Glatteis, Nebel, ein
Gefahrstoff —, bietet die App nichts an, statt das Nächstbeste
vorzuschlagen.

**Schutzräume.** Karte mit Schutzräumen und Bunkern aus OpenStreetMap und
der WWBOTA-Datenbank, nach Entfernung und nach Belastbarkeit der Angabe
filterbar. Für Norwegen lässt sich das amtliche Verzeichnis der
öffentlichen Schutzräume dazuladen.

**Notfalltreffpunkte der Schweiz** (bei Notbrunnen, Infopunkten und
Sirenen): das amtliche Verzeichnis mit Liechtenstein. Beide Verzeichnisse
lädt die App auf einen Tipp als ganzes Land, ohne den Standort zu nennen,
und behält sie für die Zeit ohne Netz. Angeboten werden sie Haushalten in
dem Land und bei der Suche nach einem Ort dort.

**Ausblick des Wetterdienstes** (im Tab „Warnungen“ unter der Liste): was
der Deutsche Wetterdienst für das eigene Bundesland in den nächsten vier
Tagen erwartet, im Wortlaut und mit Ausgabezeit. Eine Vorhersage und keine
Warnung: ohne Farbe, Stufe und Mitteilung, mit dem Weg zu den
Handlungskarten. Der letzte Text bleibt für die Zeit ohne Netz und wird als
veraltet gekennzeichnet.

**Messwerte und Gefahrenkarten** (im Tab „Warnungen“, oben rechts und am
Ende der Liste). Messwerte, die alt nichts mehr wert sind, und
jeder mit der Deutung der Stelle, die ihn veröffentlicht — nie mit einer
selbst erfundenen Skala:

- **Pegelstände** von PEGELONLINE, mit den Richtwerten des jeweiligen Pegels.
- **Gammastrahlung** aus dem ODL-Messnetz des Bundesamts für
  Strahlenschutz, gemessen gegen die eigene Jahres-Grundlinie der Station
  statt gegen einen bundesweiten Wert; eine Erhöhung, die einen Tag
  anhält, wird als solche benannt.
- **Luftqualität** nach dem Index des Umweltbundesamts, stündlich je
  Station.
- **Waldbrandgefahr** nach dem Index des Deutschen Wetterdienstes, heute
  und sechs Tage voraus.
- **Autobahnsperrungen** von der Autobahn GmbH, für die Strecken, die
  zählen. Baustellen ohne Sperrung bleiben draußen.

**Im Notfall-Tab** stehen unter „Verständigen ohne Netz“ Notsignal,
Morsecode, Sprachführer, Übersetzer und Notfunk, unter „Orientierung ohne
Netz“ der eigene Standort, „In der Nähe“ und „Tageslicht und Mond“.
„Notruf, Kontakte & Funk“ enthält Nummern, Giftnotruf, Sirenensignale,
Radiofrequenzen und die eigenen Kontakte.

**In der Nähe.** Apotheke, Arzt, Trinkwasser, Supermarkt, Tankstelle,
Feuerwehr, Baumarkt — gesucht in der **heruntergeladenen Karte**, ohne
jedes Netz. Die einzige Suche in dieser App, die an dem Tag noch
antwortet, an dem die Schutzraumsuche, die Warnungen und die Pegel es
nicht mehr tun. Tankstelle und Ladesäule werden dabei streng
auseinandergehalten: In einer Stichprobe echter Kacheln kamen auf
18 Tankstellen 126 Ladesäulen, und wenn der Strom weg ist, sind das zwei
sehr verschiedene Antworten. Geht kein Notruf durch, zeigt dieselbe Suche
nur das nächste Krankenhaus, die Polizei und die Feuerwehr; dorthin führen
die Stromausfall-Uhr und die Liste „Notruf geht nicht“.

**Tageslicht und Mond.** Sonnenaufgang, Dämmerung, Höchststand,
Untergang, Mondauf- und -untergang und der beleuchtete Anteil — auf dem
Gerät gerechnet, nichts abgefragt, also auch am zehnten Tag ohne Netz
richtig.

Ohne Lichtschalter ist die Sonne der Arbeitstag, und ob der Mond scheint,
entscheidet über Bewegung bei Nacht.

Zweimal geprüft. Gegen die Tabellen der US Naval Observatory: bei 112
verglichenen Zeiten höchstens eine Minute daneben. Und seit 1.9.4 gegen
eine zweite Mondtheorie mit sechzig Termen, die mit der Reihe der App
keinen einzigen Term teilt – über ein ganzes Jahr an vier deutschen Orten
liegt der Median bei null Minuten und der schlechteste Fall bei drei. Die
Sonne trifft die Zeitgleichung an ihren beiden Extrema und an allen vier
Nulldurchgängen, und Berlins Sonnenwenden auf die Minute.

**Energie und Brennstoff.** Die zweite Hälfte des Vorrats-Rechners: wie
lange Strom, Gas, Brennstoff und Kerzenlicht reichen — und welcher Vorrat
zuerst leer ist, was die eigentliche Reichweite des Haushalts ist.
Geschätzt wird hier nichts: Was ein Kocher verbraucht, steht auf dem
Kocher. Die App teilt.

**Notfunk.** Frequenzen und Regeln für PMR446, Freenet, CB- und
Amateurfunk, jeweils mit der Verfügung darunter, aus der die Zahlen
stammen. Für PMR446 und Freenet gibt es **keinen amtlichen Anrufkanal**;
die verbreitete „Kanal 3"-Absprache steht als das da, was sie ist — eine
private Initiative.

**Wo man ist.** Die Karte konnte auf den blauen Punkt zentrieren; am
Telefon half das nichts. Vier Schreibweisen desselben Punktes, sortiert
danach, wer zuhört: **Grad, Minuten, Sekunden** für eine Leitstelle, die
zurückliest; **UTM** als Meter auf dem Gitter, wie Rettungsdienst,
Feuerwehr und THW arbeiten; **MGRS** als kurze Kennung desselben Gitters;
und ein **Plus Code**, zehn Zeichen, die jemand ohne jede Karte
weitergeben kann. Alles rechnet das Gerät selbst – kein Schlüssel, kein
Abruf, kein Netz. Die Genauigkeit steht dabei: zehn Meter sind eine
Haustür, achthundert das falsche Dorfende, und beide drucken gleich viele
Ziffern.

**Eigene Orte.** Treffpunkte, Brunnen, der Weg zu den Großeltern – als
GPX oder KML herein und wieder hinaus. Ein Plan, der die App nicht
verlassen kann, ist ein Plan, der mit der App endet. Dieselbe Datei
zweimal einzulesen fügt nichts doppelt hinzu.

Die beiden **Treffpunkte des Notfallplans** lassen sich auf die Karte
setzen: durch Antippen oder mit „Mein Standort“, wenn man gerade dort
steht. Dann sagt der Notfall-Tab ohne Netz, wie weit es ist und in welche
Richtung („1,1 km nördlich“), zeigt den Punkt auf der Karte, und der
ausgedruckte Plan trägt die Koordinaten. Der Punkt bleibt wie alle
eigenen Orte auf diesem Gerät; der Text des Treffpunkts geht wie bisher
mit dem Plan an den ganzen Haushalt. Ein anderes Gerät setzt den Punkt
selbst oder liest ihn per GPX ein.

**Pfeil zum Ziel.** Auf iPhone und Android steht bei Entfernung und
Himmelsrichtung ein Pfeil, der auf den Treffpunkt zeigt und sich mit dem
Telefon dreht, ohne Netz. Dasselbe gibt es in den Listen der
Defibrillatoren, Notbrunnen, Infopunkte und Schutzräume. Er zeigt
Luftlinie, keinen Weg, und sagt, auf wie viel Grad er genau ist. Ist der
Kompass im Auto oder neben Stahl zu ungenau, bleibt es bei den Worten.

**Umgebungskarte auf Papier.** Ein Blatt mit der Karte rund um einen
Treffpunkt, einen eigenen Ort oder die Kartenmitte, in 1:10.000, 1:25.000
oder 1:50.000: die gewählten Orte mit Nummer und Legende, Maßstabsleiste,
Nordpfeil und Datum, lesbar auch ohne Farbe. Es entsteht auf dem Gerät aus
der Offlinekarte und geht über den Druckdialog auf A4 oder Letter oder als
PDF in eine Datei. Vor dem Drucken steht da, dass jeder, der das Blatt in
die Hand bekommt, die Orte darauf sieht.

**Um Hilfe blinken.** Der Bildschirm als Signallampe, in drei Rhythmen:
**SOS** in Morse – als *ein* Zeichen gesendet, nicht als drei Buchstaben –,
das **alpine Notsignal** mit sechs Zeichen in einer Minute und einer
Minute Pause, und die **Antwort** darauf, drei Zeichen in die Pause des
anderen hinein. Die Pause gehört zum Signal und steht auch so auf dem
Bildschirm: sie unterscheidet es von jemandem, der mit einer Lampe
herumläuft. Auf Wunsch auch als Ton („Auch als Ton“), denn das alpine
Notsignal gilt gesehen *oder gehört*, und ein Ton reicht durch Trümmer und
um Ecken. Der Ton wird aus demselben Rhythmus berechnet wie das Licht und
läuft im Takt mit; wo ein Gerät keinen Ton abspielen kann, blinkt die Lampe
allein weiter.

**Morsecode.** Ein Übersetzer in beide Richtungen: Text wird zu Punkten
und Strichen, und was jemand zurückblinkt, lässt sich als Morsezeichen
eintippen und als Text lesen – mit Punkt und Strich in beliebiger
Schreibweise – oder auf einer großen **Morsetaste** im Takt des Lichts
mitdrücken (am Rechner auch mit der Leertaste): kurz ist Punkt, lang ist
Strich, und die App lernt das Tempo aus den Drücken und den Pausen selbst. Unbekannte Zeichen werden benannt statt still ausgelassen.
Eine getippte Nachricht sendet der Bildschirm als Lichtsignal, in drei
Tempi und mit dem gerade gesendeten Zeichen darauf, auf Wunsch zugleich als
Ton (800 Hz, der übliche Hörton für Morse). Dazu die Tafel aller
Zeichen nach der Empfehlung ITU-R M.1677-1; Ä, Ö, Ü, ß, CH und Ñ stehen
gesondert, weil sie nicht zum internationalen Standard gehören.

**Sprachführer.** 44 kurze Sätze für den Notfall – Hilfe rufen, sagen, wo
es wehtut, nach Wasser, Unterkunft oder einem Kind fragen, dazu Antworten
zum Zeigen – auf Deutsch, Englisch, Spanisch, Französisch, Polnisch,
Türkisch, Russisch, Ukrainisch, Arabisch und Persisch. Ohne Netz und ohne
Download; ein Satz lässt sich groß anzeigen und dem Gegenüber hinhalten,
Arabisch und Persisch von rechts nach links. Wo das Gerät eine Stimme für
die Sprache hat, liest es den Satz vor (ohne Netz, mit den Stimmen des
Systems; auf dem Mac für alle Sprachen außer Persisch). Findet die Suche
keinen Satz, geht der getippte Text mit einem Tipp an den Übersetzer.
**Die Übersetzungen sind nicht von Muttersprachlern geprüft**, und das
steht auch so auf dem Bildschirm.

**Übersetzer.** Freier Text, übersetzt auf dem Gerät und ohne Netz, für
alles, was der Sprachführer nicht hat – zwischen denselben zehn Sprachen.
Dafür wird je Richtung einmal ein Sprachpaket von Mozilla geladen (die
Modelle, mit denen Firefox übersetzt, MPL 2.0; 21 bis 47 MB je
Richtung), danach geht es offline; zwischen zwei Sprachen ohne Englisch
übersetzt er über Englisch und braucht zwei Pakete. Kein Text verlässt
das Gerät. Unter jeder Übersetzung steht, dass sie maschinell ist; sie
lässt sich wie ein Satz des Sprachführers groß zeigen und vorlesen. Auf
macOS, Linux, Windows, iPhone und iPad sowie Android ab Version 9
(64-Bit); im armeabi-v7a-Paket fehlt er
([Stand](docs/uebersetzer-offline-plan.md)).

Im **Gespräch** teilen sich zwei Personen den Bildschirm: unten schreibt,
wer das Gerät hält, oben das Gegenüber, auf dem Telefon auf den Kopf
gestellt, damit es von der anderen Seite des Tisches richtig herum steht.
Jede Hälfte zeigt das ganze Gespräch in ihrer Sprache; die Aufforderung im
Eingabefeld ist der feste Satz des Sprachführers. Dafür braucht es die
Pakete für beide Richtungen.

**Text aus Foto** liest ein Schild, einen Aushang oder ein Merkblatt mit
der Texterkennung des Geräts (dieselbe wie für gescannte Dokumente, ohne
Netz) und setzt den Text ins Eingabefeld, zum Prüfen vor dem Übersetzen.
Auf dem Mac und unter Windows liest die Systemerkennung auch Kyrillisch
und Arabisch, soweit sie die Sprache kennt. Unter Android bietet die App
für jede Sprache außer Deutsch und Englisch einmal deren Daten für die
Texterkennung an (0,4 bis 4,8 MB, aus Tesseracts `tessdata_fast`), danach
geht es ohne Netz; unter „Offline und Speicher“ lassen sie sich wieder
entfernen. Unter Linux nennt sie das Systempaket, etwa
`tesseract-ocr-rus`. Ohne die Daten liest sie lateinische Schrift mit
Deutsch und Englisch, Kyrillisch und Arabisch gar nicht.

**Karte offline.** Im dunklen Erscheinungsbild ist auch die Karte dunkel –
der Stil wird umgedreht statt das fertige Bild, sodass ein Park grün bleibt.
Die Karte lässt sich in der App herunterladen: Ort
suchen – Stadt, Kreis, Bundesland oder Land – oder den Ausschnitt auf der
Karte einstellen, Detailstufe wählen, laden. Fertig ist ein
PMTiles-Archiv auf dem Gerät, und die Karte braucht kein Netz mehr. Die
Kacheln kommen von OpenFreeMap, frei und ohne Schlüssel, bis 3.000 Kacheln
und 50 MB je Download, für größere Gebiete von MapTiler mit eigenem Konto.
Eine selbst gebaute Datei geht weiterhin. Ohne Archiv kommen dieselben
Kacheln online von OpenFreeMap, im selben Stil gezeichnet. Einzelheiten in
[`docs/karte-offline.md`](docs/karte-offline.md).

**Wissen offline.** Eine ZIM-Datei – Wikipedia von Kiwix, eine
Themensammlung oder eigene Lernmaterialien – macht das Nachschlagen
unabhängig vom Netz. Der Kiwix-Katalog wird in der App durchsucht, nach
Sprache gefiltert und von dort geladen. Gesucht wird nach Titeln oder im
Text der Artikel; gelesen wird mit Bildern und Formatierung. Einzelheiten
in [`docs/wissen-offline.md`](docs/wissen-offline.md).

**Teilen.** Mehrere Geräte teilen sich Bestände und Listen über
einen Ordner, den sie alle sehen – Nextcloud, Syncthing, iCloud Drive,
Dropbox. PreppSuite legt dort nur Dateien ab; wer sie transportiert,
entscheidest du. Kein Konto, kein Einladungscode, kein Dienst dazwischen.

Mitgeteilt werden nicht nur die Zeilen, sondern auch **die Einstellungen des
Haushalts** – welcher Pegel gelesen wird, der Energieplan, die Kontakte für
das Lebenszeichen, wie weit im Voraus gewarnt wird. Nicht nur einmal bei der
Einrichtung, sondern laufend: Wer ändert, hat recht, und der spätere Wert
gewinnt. Die eigenen Orte der Karte bleiben auf dem Gerät. Das Ergebnis der
Starkregenprüfung und der Ort für das Tageslicht gehen nur in einen
verschlüsselten Ordner, wie Notfallkarten und Fotos. Was *dieses Gerät* betrifft – helles oder dunkles Bild, Sprache,
Benachrichtigungen – reist weiterhin nur einmal mit. Sonst würde der Rechner
dunkel, weil jemand im Zug das Telefon umgestellt hat.

Jedes Gerät schreibt genau eine Datei und liest alle anderen, sodass zwei
Personen nie dieselbe Datei beschreiben. Bei gleichzeitiger Änderung
derselben Zeile entscheidet eine feste Versionsreihenfolge. Einzelheiten samt Grenzen in
[`docs/gemeinsamer-ordner.md`](docs/gemeinsamer-ordner.md).

**Beitreten kommt vor dem Anlegen.** Die Ersteinrichtung fragt zuerst, ob
es den Haushalt schon auf einem anderen Gerät gibt, und bietet drei Wege:
neu anlegen, einen gemeinsamen Ordner öffnen oder den QR-Code des anderen
Geräts abfilmen. Das ist kein bequemerer Ort für dieselbe Sache, sondern
der einzige ungefährliche: Beitreten heißt, die fremde Haushaltskennung zu
übernehmen und **jede eigene Zeile darauf umzustempeln**. Auf einem Gerät,
das gerade erst eingerichtet wird, gibt es nichts umzustempeln. Später
muss die App fragen, was mit zwei verschiedenen Beständen geschehen soll –
und Zusammenführen lässt sich nicht rückgängig machen.

**Ohne Netz übertragen.** Zwei Wege für den Fall, dass es keinen
gemeinsamen Ordner gibt. Im selben Netz – WLAN, Hotspot, Campingplatz –
zeigt ein Gerät **einen** QR-Code mit Adresse und frischem Schlüssel; das
andere filmt ihn ab, und der Haushalt geht in einem Zug hinüber, in beide
Richtungen. Der Code ist dabei der Türschlüssel, nicht die Straße: Wer den
Bildschirm sieht, kommt herein, sonst niemand.

Und wenn auch das nicht da ist, zeigt ein Gerät eine **Folge** von
QR-Bildern in einer Schleife, das andere filmt sie ab. Das braucht nichts
außer einem Bildschirm und einer Kamera. Ein Haushalt mit zweihundert
Vorratszeilen sind etwa vier Bilder. Einzelheiten in
[`docs/ohne-netz-uebertragen.md`](docs/ohne-netz-uebertragen.md).

Beide Wege bringen seit 1.9.2 mehr mit als die Zeilen: **die Einstellungen
des Haushalts** – Profil, Region, Energieplan, Messstationen, Erinnerungs-
fristen. Übernommen werden sie nur von einem Gerät in der Ersteinrichtung;
ein Gerät, das schon in Benutzung ist, behält seine eigenen. Die
Geräteeinstellungen bleiben, wo sie sind: die Gerätekennung, alle lokalen
Dateipfade und der Karten-Schlüssel aus dem Schlüsselbund reisen nicht mit.

**Die Fotos gehen über die Direktübergabe** – den Weg über das örtliche
Netz – und durch einen **verschlüsselten** gemeinsamen Ordner, nicht über
die Bilderfolge: Dort wären es je Foto rund zweihundert zusätzliche
Einzelbilder zum Abfilmen. Die Gegenseite nennt, was sie schon hat, also
trägt eine zweite Übergabe nichts doppelt.

**Stromausfall.** Eine Uhr für das, was im Dunkeln wirklich gefragt wird:
wie lange Kühlschrank und Gefriergerät noch halten. Vier Stunden, 48 bei
vollem und 24 bei halbvollem Gefriergerät, dazu die Zwei-Stunden-Regel ab
4 °C. Die Zahlen stammen von FEMA und der USDA und stehen mit ihrer
Quelle auf dem Bildschirm – eine deutsche Behörde veröffentlicht dazu
keine. Die Uhr läuft über einen Neustart hinweg weiter, und wenn eine
Zeit um ist, kommt eine Mitteilung, auch ohne Netz und bei geschlossener
App (nicht unter Linux, das keine Mitteilungen vorausplanen kann).
Darunter lassen sich eigene Geräte mit Akku eintragen: Laufzeit laut
Anleitung, Ersatzakkus, was dann und wen man anruft. Die App rechnet nur
die Uhrzeit aus und überwacht nichts; die Liste bleibt auf dem Gerät und
in seiner Sicherung. Auf iPhone und iPad ab iOS 26 stellt ein Knopf dafür
einen Wecker, der auch bei Stummschaltung klingelt; unter Android übergibt
er die Uhrzeit an die Wecker-App.

**Medikamente.** Dieselbe Reichweitenrechnung wie bei Vorräten und
Brennstoff: Bestand geteilt durch Tagesverbrauch, mit dem, was zuerst
leer ist, ganz oben. Die Dosis kommt von der Packung; Medikamente ohne
Tagesverbrauch werden genannt statt stillschweigend übergangen. Ein
Medikament lässt sich einer Person zuordnen und steht dann mit seiner
Reichweite auf ihrer Notfallkarte. Für eine Packung, aus der täglich
genommen wird, erinnert die App auf Wunsch 7 bis 28 Tage vor dem Ende an
ein neues Rezept; sie zählt dann ab dem Tag, an dem der Bestand zuletzt
eingetragen oder abgebucht wurde. Ein Notvorrat, aus dem nichts genommen
wird, zählt weiter ab heute.

**Hausratverzeichnis.** Was der Haushalt besitzt – Gegenstand, Raum,
Seriennummer, Kaufdatum, Preis, Foto –, gruppiert nach Raum und mit
Summen je Währung. Nicht der Vorrat, sondern was eine Versicherung nach
einem Brand wissen will. Die PDF-Ausgabe ist dafür gedacht, außerhalb der
Wohnung aufbewahrt zu werden.

**Nachbarschaft.** Überschuss oder Hilfe anbieten – „20 l Trinkwasser“,
„kann Erste Hilfe“ – als QR-Code mit genau dem Text, den man schreibt,
und optional einer Kontaktangabe. Kein Server, kein Standort, nichts aus
dem Vorrat. Jede Kamera-App liest den Code als Text; PreppSuite übernimmt
ihn per Kamera oder eingefügtem Text in eine Liste der Angebote aus der
Nachbarschaft, die mit den anderen Geräten des Haushalts abgeglichen wird.

Was die US-Behörden darüber hinaus aufführen und warum das meiste davon
schon abgedeckt war, steht in
[`docs/us-behoerden-abgleich.md`](docs/us-behoerden-abgleich.md).

Ein Funkchat über LoRa an Menschen außerhalb des Haushalts ist **geplant,
aber nicht gebaut**. Der Entwurf samt der Rechnung, warum darüber kein
Haushaltsabgleich läuft, steht in
[`docs/lora-funkchat-plan.md`](docs/lora-funkchat-plan.md).

**Notfallkarten.** Für jede Person im Haushalt das, was ein Rettungsdienst
wissen will: Geburtsjahr, Blutgruppe, Allergien, Dauermedikation,
Vorerkrankungen, Versicherung. Dazu **mehrere Ärztinnen und Ärzte** und
**mehrere Personen, die man wegen dieser Person anruft** – je mit Namen,
Verhältnis oder Fachrichtung und Rufnummer, die sich direkt wählen lässt.
Nötig ist nur der Name: eine Karte, auf der nichts steht außer „Lena,
Penicillinallergie", ist es wert. Das sind Gesundheitsdaten, und der
Bildschirm sagt vor dem ersten Buchstaben, ob der gemeinsame Ordner, über
den sie wandern, verschlüsselt ist.

**Karten für Geldbeutel und Jacke.** Aus den Notfallkarten druckt die App
einen A4-Bogen mit Karten in Scheckkartengröße (85,6 × 54 mm) und
Schnittlinien. Auf einer Kinderkarte steht, wen man wegen des Kindes
anruft; auf einer für Erwachsene stehen auch der auswärtige Kontakt und die
Treffpunkte. Anschrift und Geburtsdatum fragt die App beim Drucken ab und
speichert sie nicht, Gesundheitsangaben sind aus, bis man sie einschaltet.
Reicht eine Seite nicht, wird die Karte zum Falten; was auch dann keinen
Platz hat, nennt die App vor dem Druck und die Karte selbst.

**Haustiere.** Ein Tier bekommt eine eigene Notfallkarte: Hund, Katze oder
anderes Tier, mit Chip- oder Tätowierungsnummer, Tierärztin oder Tierarzt
und wer es im Notfall aufnimmt. Tierfutter ist eine eigene
Vorratskategorie, die nicht in die Kalorien des Haushalts zählt; mit Futter
am Tag und dem Tier, für das es ist, steht es mit seiner Reichweite auf
dessen Karte, ebenso seine Medikamente. Den Impfpass legt man als PDF unter
den eigenen Dokumenten ab. Das Trinkwasser rechnet weiter mit der Zahl der
Tiere im Haushaltsprofil.

**Stimmt das noch?** Einmal im Jahr, oder so oft man will, geht die App die
eigenen Angaben Karte für Karte durch: Personen und Tiere, auswärtiger
Kontakt, Treffpunkte, Warnregion, Notgepäck und das Alter des Ausdrucks.
„Stimmt noch" oder „Ändern"; aufhören geht jederzeit. Die Erinnerung nennt
keine Namen.

**Übersicht mit zwei Ampeln.** Oben auf dem ersten Bildschirm: *Vorrat* gegen
die Werte des BBK – zehn Tage, 2 l und 2200 kcal je Person und Tag –, und
*Lage* mit der höchsten amtlichen Warnstufe, die gerade für eure Bereiche
gilt. Verrechnet werden die beiden nicht: „Vorrat reicht, aber Unwetter" hat
keine gemeinsame Farbe. Grau heißt „zu wenig eingetragen, um etwas zu sagen",
nicht rot – eine leere Datenbank ist kein leerer Keller. Und auf der
Lage-Ampel gibt es kein Grün: Behörden veröffentlichen Warnungen, keine
Entwarnungen.

Beide Ampeln gibt es auch als **Widget für den Homescreen**, auf Android
und iPhone. Es zeigt denselben Stand wie die Übersicht, mit der Uhrzeit,
zu der die App ihn zuletzt geschrieben hat, und öffnet beim Antippen die
App.

**Suchen.** Eine Lupe über die ganze App: Bildschirme, Vorräte,
Checklistenpunkte, Hausrat und die Anleitungen der Ersten Hilfe. Jeder Treffer sagt, wo er liegt – „Pegel ·
Warnungen", „Basmatireis · Keller" –, denn beim nächsten Mal soll man es
selbst finden. Wer „Hochwasser" tippt, bekommt den Pegel, auch wenn das
Wort nirgends im Titel steht; wer die Umlaute weglässt, bekommt trotzdem
das Notgepäck. Die Notfallkarten sind absichtlich nicht dabei: eine
Diagnose gehört nicht zwei Zeilen unter eine Dose Bohnen. Am Rechner mit
Strg+F oder Strg+K, auf dem Telefon im Mehr-Menü.

**Verschlüsselte lokale Daten.** Der Haushalt, die Warnungen, der
Dokumentindex — die Datenbanken auf dem Gerät liegen verschlüsselt, mit
einem Schlüssel aus dem Schlüsselbund des Systems. Eine neue Installation
fängt so an. Eine bestehende stellt **niemand außer dir** um: die Karte
„Lokale Verschlüsselung" in den Einstellungen lässt den Schritt erst zu,
wenn die App eine Sicherung vor deinen Augen wieder aufgemacht hat. Die
Fotos von Vorräten und Besitz sind mitverschlüsselt; ältere werden beim
nächsten Start nachträglich versiegelt. Nicht verschlüsselt sind die
Dateien, die du selbst hineingelegt hast — PDFs, Karten, ZIM-Archive — und
alles, was du exportierst; das steht auch so auf der Karte.

> **Auf macOS greift die Verschlüsselung seit 3.0.3.** Erst seither sind
> die Mac-Pakete mit einer Developer-ID signiert, und ohne Signatur nimmt
> der Schlüsselbund keinen Schlüssel an. Eine Installation aus der Zeit
> davor liegt noch im Klartext im Container der App, bis man sie in der
> Karte „Lokale Verschlüsselung" umstellt.

Findet ein Gerät seinen Schlüssel nicht mehr, sagt die App das, statt in
einem Fehler zu enden, und benennt beim Neuanfang die unlesbaren Dateien
um, statt sie zu löschen.

Mitverschlüsselt sind seit 2.0.1 auch die persönlichen Werte, die neben der
Datenbank liegen: Profil, beobachtete Regionen, eigene Kartenpunkte, der
Krisenplan, die Liste eigener Dokumente und der Schlüssel zum gemeinsamen
Ordner. Sprache, Farbschema und die Zwischenspeicher öffentlicher Daten
bleiben lesbar — die App muss einen Bildschirm zeichnen können, bevor sie
etwas geöffnet hat. Ein **mitgeführter Datenordner** wird nicht
verschlüsselt: sein Schlüssel könnte nicht mitreisen, und ein Ordner, der
sich am nächsten Rechner nicht öffnen lässt, ist das Gegenteil von dem,
wofür es ihn gibt.

Die Sicherung nimmt seit 2.0.1 Profil und Einstellungen mit. Das ist
zugleich der Weg zurück, wenn ein Gerät seinen Schlüssel verliert: beim
Einrichten steht „Aus einer Sicherung wiederherstellen", und der Haushalt
kommt mit seiner bisherigen Kennung zurück statt als fremder abgewiesen zu
werden.

**Rundgang.** Die Übersicht bietet einen kurzen Rundgang an: acht
Stationen von Notfall und Warnungen bis zu den Einstellungen, auf
Deutsch, Englisch und Spanisch. Das Angebot kommt einmal nach der
Einrichtung eines neuen Haushalts und einmal nach dem Update für jeden,
der die App schon benutzt. Jede Station öffnet den echten Bereich und
erklärt in einem Band am unteren Rand, was dort zu finden ist und mit
welchem Knopf man was einrichtet; der Bereich bleibt dabei bedienbar. Das
Angebot ist eine Karte, kein Fenster, und bleibt im Krisenmodus und bei
einer schweren Warnung für den Haushalt weg. Später führen das
Fragezeichen in der Übersicht und ein Eintrag in den Einstellungen wieder
hinein.

Oberfläche auf Deutsch, Englisch und Spanisch, helles und dunkles
Erscheinungsbild. Auf Spanisch gibt es außer der Bedienoberfläche auch
den Comic, die mitgelieferten Checklisten, die Vorratstabellen der BLE und
eine eigene Rezeptliste. Die Erste-Hilfe-Anleitungen
erscheinen dort auf Deutsch und das Quiz auf Englisch, bis eine fachlich
geprüfte spanische Fassung vorliegt.
Auf einem breiten Fenster legen sich die Bildschirme in Spalten lesbarer
Breite nebeneinander, statt eine einzelne Spalte über die ganze Breite zu
ziehen; auf dem Telefon bleibt alles wie es war.

## Installieren

Für **iPhone und iPad** (ab iOS 15) gibt es die App im
[App Store](https://apps.apple.com/de/app/id6841422021), für den **Mac**
(ab macOS 12) dort ebenfalls.

Fertige Pakete für **macOS, Windows, Linux und Android** liegen unter
*Releases*. Die Mac-Pakete sind mit einer Developer-ID signiert und von
Apple notarisiert, die Android-Pakete tragen den eigenen Schlüssel der App.
Die Pakete für Windows und Linux sind nicht signiert; Windows fragt deshalb
beim ersten Start nach. Wie die Pakete entstehen, steht in
[`docs/desktop-bauen.md`](docs/desktop-bauen.md).

### Von einem Datenträger betreiben

Die App kann ihre Daten in einem Ordner neben dem Programm halten statt
dort, wo das Betriebssystem sie sonst ablegt. Damit läuft dieselbe
Installation von einer externen Platte oder einem Stick — auch an einem
fremden Rechner.

Unter **Windows und Linux** genügt ein Ordner namens `PreppSuite-Daten`
neben dem Programm; der nächste Start benutzt ihn. Für beide liegt unter
*Releases* auch eine Fassung, die den Ordner schon mitbringt
(`…-portabel.zip` beziehungsweise `…-portabel.tar.gz`). Unter **macOS**
wird er einmal je Mac ausgewählt, weil die App in der Sandbox läuft und
dort keinen Ordner neben dem eigenen Bündel lesen darf.

Nichts wird von allein angelegt — eine installierte Fassung verhält sich
genau wie bisher. Karten, Archive und Dokumente auf demselben Datenträger
werden relativ gemerkt und deshalb auch dann wiedergefunden, wenn er am
nächsten Rechner unter einem anderen Buchstaben erscheint. Einzelheiten in
[`docs/mitgefuehrte-fassung.md`](docs/mitgefuehrte-fassung.md).

Selbst bauen:

```bash
flutter pub get
cd preppsuite_flutter
flutter build macos --release      # oder apk, ios, ...
```

### Android weitergeben

Die Release-APK wird mit dem Debug-Schlüssel signiert, solange kein eigener
vorliegt. Zum Ausprobieren reicht das; zum Weitergeben nicht, denn das
Passwort dieses Schlüssels ist der öffentlich bekannte Wert `android` – jeder
könnte damit eine gefälschte Aktualisierung signieren.

Einen eigenen Schlüssel erzeugen (einmalig, außerhalb des Repositorys):

```bash
keytool -genkeypair -v -keystore ~/.android-keystores/preppsuite-release.jks \
  -keyalg RSA -keysize 4096 -validity 10000 -alias preppsuite
```

Dazu `preppsuite_flutter/android/key.properties` mit `storeFile`,
`storePassword`, `keyPassword` und `keyAlias` anlegen – die Datei ist
ignoriert und bleibt lokal. Fehlt sie, warnt der Build und fällt auf den
Debug-Schlüssel zurück.

**Der Schlüssel ist unersetzlich.** Geht er verloren, lässt sich für alle, die
die App installiert haben, nie wieder eine Aktualisierung veröffentlichen.
Keystore und Passwörter gehören an zwei getrennte gesicherte Orte.

Es entstehen **zwei Pakete, eines je Architektur**, und jedes enthält nur
seine eigene. Ein Paket mit beiden war 64,7 MB, davon 60,2 MB nativer Code
für zwei Architekturen – jedes Telefon lud und installierte also knapp
29 MB, die es nie ausführen kann. Getrennt und gemessen: `arm64-v8a`
35,9 MB, `armeabi-v7a` 32,9 MB.

Weitergegeben wird im Normalfall **arm64-v8a**; das ist jedes Telefon der
letzten Jahre. `armeabi-v7a` ist für die Handvoll älterer Geräte, die
minSdk 24 noch zulässt.

x86 und x86_64 sind der Emulator und landen auf keinem Gerät, an das diese
App weitergegeben wird. `tool/android_release.sh` baut mit
`--target-platform` und prüft jedes Paket einzeln darauf, genau eine
Architektur zu enthalten – ein Paket, das beide trägt, hätte die 29 MB
zurück, und eines mit der falschen installiert sich und startet dann
nicht.

**Die Aufteilung ist eine Einbahnstraße.** `--split-per-abi` rechnet je
Architektur 1000 auf den `versionCode`: aus `+22` in der pubspec wird 1022
für `armeabi-v7a` und 2022 für `arm64-v8a`. Über die bestehenden
Installationen mit 22 lässt sich damit aktualisieren – zurück aber nicht.
Ein späteres Paket mit beiden Architekturen trüge wieder eine schlichte
23, und die weist jedes Telefon, das inzwischen auf 2022 steht, als
Rückschritt ab; der einzige Ausweg wäre Deinstallieren samt Daten. Das
Skript prüft den Offset deshalb ausdrücklich und bricht ab, wenn er fehlt.

#### Schlüsselwechsel: warum `flutter build apk` allein nicht reicht

Bis 0.10.0 trug die APK den Debug-Schlüssel. Android verweigert eine
Aktualisierung, deren Zertifikat von dem der Installation abweicht – ein
schlichter Wechsel hätte alle Bestandsinstallationen zum Deinstallieren
gezwungen, mitsamt ihrer Daten.

Der Ausweg heißt *Signaturschema v3*: `android/signing-lineage.bin` ist ein
vom Debug-Schlüssel unterschriebener Nachweis, dass er den heutigen Schlüssel
als Nachfolger anerkennt. Steckt der im Paket, nimmt Android die
Aktualisierung an.

Das Android-Gradle-Plugin kann diesen Nachweis **nicht** anhängen. Deshalb
wird die weiterzugebende APK nicht von `flutter build apk --release` gebaut,
sondern von:

```bash
./tool/android_release.sh
```

Das Skript baut, signiert mit der Lineage nach und weist nach, welches
Zertifikat in welcher Spanne gilt, bevor es etwas ablegt:

| Android | Schema | Zertifikat |
|---|---|---|
| 7 bis 12 (API 24–32) | v2 | `CN=Android Debug` |
| 13 und neuer (API 33+) | v3.1 | `CN=PreppSuite` |

**Die Grenze liegt bei 13, nicht bei 9.** apksigner legt eine Rotation
standardmäßig in einen *v3.1*-Block, und den liest erst Android 13. Android 9
bis 12 ließen sich mit `--rotation-min-sdk-version 28` erreichen – aber deren
Rotationsbehandlung ist gerade der Grund, aus dem es v3.1 gibt, und eine
fehlgeschlagene Installation hat bei einer selbst verteilten App keinen
Rückweg. Bewusst auf der sicheren Vorgabe belassen.

Beides zusammen heißt: solange `minSdk` bei 24 liegt, ist der Debug-Keystore
(`~/.android/debug.keystore`) **kein Überbleibsel, sondern Teil der
Signatur.** Er gehört gesichert wie der eigentliche Schlüssel; geht er
verloren, ist für Android 7 bis 12 keine Aktualisierung mehr möglich. Erst ein
`minSdk` von 33 macht ihn entbehrlich.

Die App trägt die Kennung `de.dasevo.preppsuite` (die Testfassung
`de.dasevo.preppsuite.test`). Bis 2.x hieß sie `de.status403.preppsuite`; unter
Linux und Windows holt der erste Start unter der neuen Kennung den Haushalt von
dort (`lib/core/former_identity.dart`). Unter macOS ging das bis 3.0.3; wer dort
noch eine 2.x-Fassung hat, installiert zuerst 3.0.3 und startet sie einmal. Auf
Android und iOS ist eine neue Kennung
eine neue App: Der Haushalt kommt dort über eine Sicherung hinüber. Wer eine
eigene Fassung über einen Store verteilen will, braucht eine eigene Kennung
unter einer Domain, die er selbst kontrolliert.

## Aufbau

Ein Paket, `preppsuite_flutter`. Darin liegt der Code nach Funktion
getrennt: `lib/local_db` die Datenbank, `lib/model` die einfachen Typen,
`lib/features/<name>/application` die Logik und `presentation` die
Oberfläche.

Daneben `third_party/`. Was dort liegt, gehört nicht diesem Projekt: es
liegt dort, weil die veröffentlichte Fassung einen Fehler hat, den wir
nicht umgehen können, und weil es keine neuere gibt. Derzeit betrifft das
`flutter_tts`, dessen Windows-Teil die App beim Start mitnahm. Was geändert
wurde und was beim Nachziehen zu tun ist, steht in
[`third_party/LIESMICH.md`](third_party/LIESMICH.md).

Die Anwendung liest ausschliesslich aus einer lokalen Datenbank auf dem
Gerät. Änderungen bekommen dort eine Kennung und werden als offen
markiert; gelöscht wird nur als Merker, damit die Löschung auch auf den
anderen Geräten ankommt. Der Abgleich über den gemeinsamen Ordner läuft
daneben und schreibt in dieselbe Datenbank.

Die Annahmen, die dahinterstehen, sind in
[`ARCHITEKTUR.md`](ARCHITEKTUR.md)
aufgeschrieben, die Warnquellen in
[`docs/warning-feeds.md`](docs/warning-feeds.md), das Ordnerformat in
[`docs/gemeinsamer-ordner.md`](docs/gemeinsamer-ordner.md), die
Offline-Karte in [`docs/karte-offline.md`](docs/karte-offline.md), die
Wissensdatei in [`docs/wissen-offline.md`](docs/wissen-offline.md), die
Erste Hilfe samt Videopaket in
[`docs/erste-hilfe.md`](docs/erste-hilfe.md) und der
Betrieb von einem Datenträger in
[`docs/mitgefuehrte-fassung.md`](docs/mitgefuehrte-fassung.md).

## Entwicklung

Gebaut und getestet wird mit Flutter 3.47.9 (Dart 3.13.7). Ältere Versionen
lösen die Abhängigkeiten nicht mehr auf; die pubspec verlangt mindestens
Flutter 3.47 und Dart 3.13.

```bash
flutter pub get                                   # im Wurzelverzeichnis
flutter analyze
dart format --output=none --set-exit-if-changed .

cd preppsuite_flutter && flutter test
```

Vor einem Release läuft lokal dieselbe vollständige Sperre in einem Schritt:

```bash
./tool/pre_release_check.sh
```

Sie prüft die erreichbare Git-Historie auf personenbezogene Kennungen,
Formatierung, statische Analyse und die Testsuite. Sie benötigt keinen
externen CI-Runner.

Die mobile CI (`.github/workflows/test-mobile.yml`) führt die nativen
Speicher- und Webview-Tests auf einem Android-Emulator und einem iOS-Simulator
aus. Lokal startet `python3 tool/run_ios_integration.py` einen verfügbaren
iPhone-Simulator und beendet ihn danach wieder, sofern das Skript ihn
selbst gestartet hat. Es führt jede Testdatei einzeln aus; bleibt der
Simulator nach dem Bauen fünf Minuten stumm, startet es ihn neu (wieder
nur, wenn es ihn selbst gestartet hat) und wiederholt die Datei einmal.
Echte Hintergrundzustellung und der interaktive
Ordner-Picker benötigen weiterhin Tests auf physischen Geräten.

Vor jedem Release läuft dasselbe als Release-Schranke mit Nachweis:
`tool/release_device_check.py <Upload-Ordner>` führt die Gerätetests im
iPhone-Simulator aus und legt `GERAETETEST-v<Version>.txt` in den
Release-Ordner. Das Protokoll wird mit veröffentlicht und nennt Stand,
Simulator, Flutter-Version und jedes Testergebnis.

Nach jeder Änderung an einer Tabelle:

```bash
cd preppsuite_flutter && dart run build_runner build
```

## Lizenz

Der Projektcode steht unter der [PolyForm Strict License 1.0.0](LICENSE) (© 2026 Dasevo Digital
und superkuh). Erlaubt sind die nichtkommerzielle Nutzung der App und das
Prüfen des Quellcodes; Kopieren, Ändern, Weitergeben und jede kommerzielle
Nutzung sind ohne gesonderte schriftliche Genehmigung nicht gestattet.

Das gilt ab Version 2.3.5. Bis einschließlich 2.3.4 stand der Code unter
der MIT-Lizenz; für diese Fassungen bleibt es dabei.

Die Daten stammen aus fremden Quellen und stehen unter deren eigenen
Bedingungen: Kartendaten und Schutzraum-Einträge von OpenStreetMap
(ODbL-1.0, Namensnennung in der Karte), Produktdaten von Open Food Facts
(ODbL-1.0), Warnungen vom BBK, von MeteoAlarm und von Krisinformation.se,
Ortssuche über Nominatim, Notfalltreffpunkte der Schweiz vom BABS
(opendata.swiss), öffentliche Schutzräume Norwegens vom DSB (NLOD).
Die Kartenkacheln kommen von OpenFreeMap, das Kartenbild stammt von
OpenMapTiles (CC-BY-4.0), abgeleitet von OSM Liberty. Eine Karte, die mit
eigenem Schlüssel von MapTiler geladen wurde, nennt MapTiler.
Die mitgelieferte Schrift Noto Sans steht unter OFL-1.1
(`preppsuite_flutter/assets/fonts/OFL.txt`).
Weitere Quellen und mitgelieferte Komponenten sind in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) zusammengefasst. In der
App stehen alle Lizenztexte unter „Einstellungen“ → „Über PreppSuite“ →
„Lizenzen“.

## Stand

Die App ist im Alltag benutzbar, einige Kanten sind aber bekannt:

- Auf Android geht die Freigabe eines Ordners bei einer Neuinstallation
  verloren und lässt sich in den Systemeinstellungen entziehen. Die App
  merkt das beim nächsten Abgleich und sagt es; der Ordner wird dann
  einmal neu gewählt.
- Der Abgleich ist kein Echtzeit-Abgleich: alle zwei Minuten, beim Start und
  beim Zurückkehren in die App – dazu die Laufzeit des Dienstes, der die
  Dateien transportiert.
- Die Ordner-Verschlüsselung ist optional und schützt die geteilten
  Gerätedateien. Beim Aktivieren müssen alle Geräte ihre bisherigen
  Klartextdateien neu veröffentlichen; alte Cloud-Versionen verschwinden
  dadurch nicht.
- Die **lokale** Datenbank lässt sich seit 2.1.2 verschlüsseln, unter
  Einstellungen → Daten und Sicherheit. Eine neue Installation ist von
  Anfang an verschlüsselt, eine ältere nicht von allein: die Umstellung
  wird ausdrücklich gestartet und verlangt vorher einen Sicherungstest.
  Auf macOS geht das seit 3.0.3, dem ersten signierten Mac-Paket. Ein
  selbst gebautes Paket ohne Signatur bekommt vom Schlüsselbund nichts
  (Fehler `-34018`, fehlende Berechtigung), und die App sagt das an Ort
  und Stelle, statt eine Umstellung anzubieten, die scheitern würde.
- Deutsche MeteoAlarm-Gebiete werden über die DWD-Gebietsliste auf Kreise
  abgebildet. Nicht zuordenbare Gebiete und Meldungen anderer Länder gelten
  für das ganze Land. BBK-Warnungen werden bis auf Kreisebene gefiltert,
  schwedische VMA bis auf das Län.
- BBK-Warnungen haben kein Ablaufdatum und werden beendet, wenn sie aus
  einem vollständigen BBK-Abruf verschwinden. MeteoAlarm liefert dagegen
  `cap:expires`, das die App übernimmt. Einzelheiten in
  [`docs/warning-feeds.md`](docs/warning-feeds.md).
- Der Hintergrundabruf ist auf Android verlässlich (15 Minuten Mindestabstand,
  eine Vorgabe der Plattform) und auf iOS nur gelegentlich – dort entscheidet
  das System. Für sofortige Warnungen ist NINA vom BBK die richtige Antwort,
  die App sagt das auch selbst.
- Die Offline-Karte kennt ein Kartenbild, hell und im dunklen
  Erscheinungsbild dunkel, ohne Piktogramme an Punkten und ohne
  Höhenrelief. Sie braucht ein Archiv im OpenMapTiles-Schema; die
  fertigen `.pmtiles` aus dem Netz sind meist Protomaps-Schema und werden
  beim Auswählen abgelehnt. Deshalb baut die App sich das Archiv selbst –
  aus einem Ort, den man beim Namen sucht, oder aus dem Ausschnitt auf der
  Karte, von OpenFreeMap (frei und ohne Schlüssel) oder von MapTiler (mit
  eigenem Schlüssel). OpenFreeMap erlaubt seit dem 24.11.2026 je Download
  höchstens 3.000 Kacheln und 50 MB; die App plant darin, mit gröberen
  äußeren Ringen. Erreicht ein Download die 50 MB trotzdem, bleiben die
  fertigen Zoomstufen als Karte. Mit
  eigenem MapTiler-Schlüssel geht ein ganzes Land gestaffelt – außen
  gröber, um den gewählten Ort herum voll –, flach dagegen nicht: über
  100 000 Kacheln lehnt die App ab, aus Rücksicht auf einen öffentlichen
  Server. Speicherplatz ist nie die Grenze. Ein unterbrochener Download
  wird beim nächsten Start fortgesetzt statt neu begonnen. Einzelheiten in
  [`docs/karte-offline.md`](docs/karte-offline.md).
- Für die Volltextsuche baut die App je Archiv einmal einen eigenen
  Index auf. Für eine Themensammlung sind das Minuten, für die
  vollständige deutsche Wikipedia einige Stunden (gemessen: rund drei an
  einem Mac) und mehrere Gigabyte. Anhalten
  geht jederzeit; das Angefangene bleibt durchsuchbar.
- Gesucht wird nach Wortstämmen, in deutschen, englischen, spanischen und
  französischen Archiven: „Notvorräte" findet „Notvorrat", „repairs"
  findet „repair". Die Stemmer sind die Snowball-Algorithmen, in Dart
  übertragen und an Snowballs eigenen Testlisten geprüft.
- Den Index, den Kiwix-Archive selbst mitbringen, liest die App seit 2.5.8
  nicht mehr: Er ist eine Xapian-Datenbank, und Xapian steht unter der
  GPL, die mit der Lizenz der App nicht zusammengeht. Bis 2.5.7 nutzten
  ihn die Desktop-Pakete; seither braucht auch dort ein großes Archiv
  einen Indexlauf.
- Artikel öffnen unter Linux und Windows ein eigenes Fenster statt eines
  Bereichs in der App, weil dort keine eingebettete Browser-Komponente
  erreichbar ist. **Fehlt die Komponente des Systems** — WebView2 unter
  Windows, `libwebkit2gtk-4.1-0` unter Linux —, **zeichnet die App den
  Artikel seit 1.8.0 selbst**: Text, Überschriften, Listen, Tabellen,
  Links und Bilder, ohne Skripte und ohne Formelsatz. Beides ist unter
  Einstellungen wählbar. Warum die Bibliothek nicht einfach beiliegt,
  steht in [`docs/wissen-offline.md`](docs/wissen-offline.md).
- Der Schlüssel für die lokale Verschlüsselung liegt im Schlüsselspeicher
  des Systems. Unter Linux ist das `libsecret-1-0`; die Bibliothek liegt
  dem Paket nicht bei, weil sie zum Sitzungsdienst gehört und nicht zur
  Anwendung. **Fehlt sie**, startet die App trotzdem und arbeitet
  unverschlüsselt weiter — das steht dann auch so auf der Karte „Lokale
  Verschlüsselung". Eine bereits verschlüsselte Installation sagt
  stattdessen, dass sie ihren Schlüssel nicht findet, und rührt nichts an.

- Fotos aus Vorrat und Hausratverzeichnis liegen nur in einem
  **verschlüsselten** gemeinsamen Ordner, jedes als eigene versiegelte
  Datei, die einmal geschrieben wird (#376). In einem offenen Ordner
  stehen nur die Daten. Auf einem mitgeführten Datenträger wandern die
  Fotos mit, und seit 1.9.2 gehen sie auch über die Direktübergabe im
  örtlichen Netz auf ein zweites Gerät. Über die QR-Bilderfolge gehen sie
  nicht.
- Veröffentlicht werden **macOS, Windows, Linux und Android** als Pakete,
  jeweils aus einem Bau auf der echten Maschine, und **iPhone, iPad und
  Mac** über den App Store. Die Android-Pakete tragen seit 0.11.0 den
  eigenen Schlüssel mit der Signaturkette, die Mac-Pakete seit 3.0.3 eine
  Developer-ID samt Notarisierung; Windows und Linux sind nicht signiert.
  iOS verlangt mindestens iOS 15. Was Linux und Windows zum Bauen
  brauchen, steht in [`docs/desktop-bauen.md`](docs/desktop-bauen.md). Web
  bräuchte Umbau: der Foto-Teil verwendet `dart:io`.
