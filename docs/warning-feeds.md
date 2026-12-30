# Warnfeed-Integration

Referenzdokumentation für die externen Warnquellen, die
`WarningPollFutureCall` alle 15 Minuten abfragt. Felder unten sind gegen die
echten, live abgerufenen APIs verifiziert (Stand 2026-08-14) — Beispieldaten
liegen unter `preppsuite_server/test/fixtures/`.

## BBK (warnung.bund.de)

Öffentlich, kein API-Key nötig. Abgefragt werden alle sechs
veröffentlichten Quellen: `mowas` (Modulares Warnsystem, Bund), `dwd`
(Wetter), `katwarn`, `biwapp`, `lhp` (Hochwasser) und `police`. Alle
antworten mit demselben Array-Schema, ein Parser genügt.

```
GET https://warnung.bund.de/api31/{source}/mapData.json
```

Antwort: flaches JSON-Array, ganz Deutschland, keine Regions-Filterung
serverseitig möglich (siehe „Bekannte Einschränkungen" unten). Beispiel:

```json
{
  "id": "mow.DE-HE-MKK-W220-20260811-001",
  "version": 19,
  "startDate": "2026-08-11T08:30:54+02:00",
  "severity": "Minor",
  "urgency": "Immediate",
  "type": "Alert",
  "i18nTitle": { "de": "Waldbrand im Bereich ...", "en": "Forest fire", ... },
  "transKeys": { "event": "BBK-EVC-077" }
}
```

- `severity` nutzt bereits die CAP-Skala (Minor/Moderate/Severe/Extreme) —
  identisch zu MeteoAlarm, daher nur `.toLowerCase()` nötig.
- `mapData.json` hatte lange kein Ablaufdatum. Im November 2026 führte
  `dwd/mapData.json` ein Feld `expiresDate`; die App liest es nicht.
  `Warning.expires` bleibt für BBK-Warnungen `null`, bis sie in einem
  vollständigen Abruf fehlen (siehe unten).
- DWD-Kennungen tragen im Deutschlandkarten-Feed das Präfix `dwdmap.`, im
  Kreis-Dashboard `dwd.`. Jede neue Fassung einer DWD-Warnung hat eine neue
  Kennung (`…DWD.PVW.<sent-ms>.<uuid>.MUL`); die Detailseite nennt die
  ersetzte Fassung in CAP-`references` (#395).
- `id` kodiert das Bundesland, in zwei Formen: `mow.DE-HE-...` (mowas,
  dwd) und `lhp.LHP.NW.nw86768` (lhp, police). Beide werden als
  `regionKey` extrahiert, die zweite nur, wenn die zwei Buchstaben ein
  bekanntes Bundeslandkürzel sind — ein falscher `regionKey` würde die
  Warnung vor den betroffenen Haushalten verbergen, ein fehlender zeigt
  sie allen.
- Dieses Land nennt den **Absender**, nicht das Gebiet (#307). Der Warntag
  2025 trägt `mow.DE-NW-BN-SE030-20250911-30-001`, weil das BBK aus Bonn
  sendet; sein Gebiet ist „Deutschland“. Das Gebiet aus der Detailseite geht
  deshalb vor: „Deutschland“, „Bundesrepublik Deutschland“ und „(gesamtes)
  Bundesgebiet“ ergeben `regionKey = null`, also „betrifft alle“. `AreaId` 0
  wird dafür nicht benutzt: Nichts belegt, dass es nicht nur das erste Gebiet
  der Meldung ist.

## MeteoAlarm (feeds.meteoalarm.org)

Öffentlich, kein API-Key. Deckt die EUMETNET-Mitgliedschaft ab (auch
Nicht-EU-Länder wie Schweiz, Norwegen, UK).

```
GET https://feeds.meteoalarm.org/feeds/meteoalarm-legacy-atom-{country-slug}
```

`{country-slug}` ist der englische Ländername, klein geschrieben, Leerzeichen
durch Bindestriche ersetzt (`germany`, `united-kingdom`, ...). Mapping in
`meteoAlarmCountrySlugs` (server) — von Hand synchron gehalten mit
`warningFeedCountries` (Flutter-App), da beide Listen kurz sind und selten
wachsen.

Atom-Feed mit CAP-1.2-Namespace (`xmlns:cap="urn:oasis:names:tc:emergency:cap:1.2"`),
ein `<entry>` pro Warnung/Gebiet:

```xml
<entry>
  <cap:areaDesc>Stadt Frankfurt am Main</cap:areaDesc>
  <cap:event>strong heat</cap:event>
  <cap:sent>2026-08-14T07:28:00+00:00</cap:sent>
  <cap:expires>2026-08-15T17:00:00+00:00</cap:expires>
  <cap:onset>2026-08-14T09:00:00+00:00</cap:onset>
  <cap:severity>Minor</cap:severity>
  <cap:identifier>2.49.0.0.276.0.DWD.PVW.1786692480000.e1e9....MUL</cap:identifier>
  <title>Yellow High-temperature Warning issued for Germany - Stadt Frankfurt am Main</title>
</entry>
```

- `cap:identifier` → `Warning.externalId` (dedupe-Schlüssel).
- `cap:onset` → `Warning.effective`; `cap:sent`/`cap:expires` direkt übernommen.
- `cap:areaDesc` → sowohl `Warning.regionKey` als auch `Warning.description`.
- Bewusst das **Legacy-Atom-Format**, nicht RSS (seit Anfang 2026 deprecated).

Der Server komprimiert nicht, sendet weder `ETag` noch `Last-Modified` und
ignoriert `Range`. Das `<updated>` des Feeds steht in den ersten 1 000 Byte
vor dem ersten `<entry>` und ist die Bauzeit: Alle Länder werden alle
30 Minuten neu gebaut (:05 und :35), auch ohne Änderung. Derselbe Stempel
heißt also unverändert, ein neuer heißt nichts (geprüft am 2026-11-06).
Am 2026-12-23 hatten alle 18 Länder ein `<updated>` aus den letzten zehn
Minuten, und jeder ihrer 1 643 Einträge trug `cap:identifier` und
`cap:sent`.

## Krisinformation.se (Schweden)

Seit #531. Die VMA (viktigt meddelande till allmänheten) sind Schwedens
amtliche Warnmeldungen an die Bevölkerung, etwa bei Bränden oder
Gefahrstoffen. Absender ist Sveriges Radio, Krisinformation.se gibt sie über
eine offene Schnittstelle weiter. Abgefragt wird sie nur für Haushalte in
Schweden, vor MeteoAlarm.

```
GET https://api.krisinformation.se/v3/vmas?language=sv&allCounties=true
```

Öffentlich, kein API-Key. Bedingungen vom 17.12.2026
(krisinformation.se/om-krisinformation/oppen-data): für eigene Anwendungen
freigegeben, sparsam abrufen und zwischenspeichern, Quelle nennen, Bilder und
Karten nicht übernehmen. Die Koordinaten der Antwort bleiben deshalb liegen.
Es gibt weder `ETag` noch `Last-Modified`; eine leere Antwort hat zwei Byte.
Abgerufen wird immer das ganze Land, der Dienst erfährt kein Län.

Antwort: ein JSON-Array aller geltenden Meldungen. Felder nach
`VmaAlertResponse` in `www.krisinformation.se/swagger/v3/swagger.json`:

| Feld | Verwendung |
|---|---|
| `identifier` | `externalId`; auf der Webseite `SRCAP<Zeit>I`, `…E` Übung, `…T` Test |
| `headline`, `preamble`, `bodyText`, `pushMessage` | Überschrift und Text; `pushMessage` nur ohne die beiden anderen |
| `published`, `updated` | `effective` und `sent` |
| `area[].description` | „Uppsala län“, „Sverige“; daraus der `regionKey` |
| `event` | `Alert`, `Update` oder `Cancel` als `messageType`, sonst Ereignis |
| `senderName` | Absender |
| `isTest` | Testmeldung, wird übergangen |

**Womit das belegt ist.** Am 27.12.2026 war die Liste leer, und `testvmas`
gab es nicht mehr. Die Felder stehen in der Beschreibung des Betreibers; ihre
Form zeigen seine archivierten Testantworten (2023 und 2024, dieselben Namen
mit großem Anfangsbuchstaben, deshalb liest der Client sie ohne Rücksicht auf
Groß- und Kleinschreibung) und die Meldungsseiten auf krisinformation.se
(27.08.2026 Västra Götalands län, 01.06.2026 Norrbottens län, 07.12.2026
Sverige). Eine echte Meldung aus der heutigen Fassung der Schnittstelle liegt
hier noch nicht vor. Kommt eine: Felder abgleichen, vor allem `identifier`,
`area` und `isTest`.

- **Gebiet.** Jedes genannte Län wird zu `SE-<Länskod>` (SCB), mehrere mit
  Komma. Nennt nur eines der Gebiete kein Län, gilt die Meldung für alle.
- **Stufe.** Die Schnittstelle nennt keine. Sveriges Radio gibt in seiner
  eigenen jeder dieser Meldungen `Severe`; so werden sie gespeichert.
- **Ende.** Es gibt kein Ablaufdatum. Was in einer bis zum letzten Eintrag
  gelesenen Liste fehlt, ist vorbei. Eine neue Fassung trägt eine neue
  Kennung und wird gemeldet, wie beim Zivilschutz des BBK.
- **Tests.** Am ersten Montag im März, Juni, September und Dezember werden
  die Sirenen geprüft, und dazu geht eine VMA hinaus. Übergangen wird, was
  `isTest` trägt, eine Kennung auf `E` oder `T` hat oder mit dem festen Satz
  des Sirenentests beginnt, sonst nichts.
- **„Faran över“ ist kein Erkennungszeichen** für eine Entwarnung: Die Worte
  stehen auch in Meldungen, die gelten („bis die Gefahr vorüber ist“).

## Normalisierung & Dedupe

`WarningNormalizer` upserted nach `(source, externalId)`. Ein bestehender
Eintrag wird nur überschrieben, wenn das neue `sent` echt neuer ist —
unverändert erneut abgerufene Warnungen verursachen kein `updatedAt`-Update
und lösen daher auch keinen unnötigen Client-Pull-Delta aus.

`rawPayload` wird als JSON-**String** gespeichert (nicht als natives
JSON/`Map`-Feld) — Serverpods Modellsystem unterstützt keinen `dynamic`-Typ
in `.spy.yaml`-Feldern.

## Regionsfilterung und Ablauf

Zusätzlich zum bundesweiten Abruf fragt der Poller `dashboard/{ARS}.json`
für jeden Kreis ab, den ein Haushalt als eigene Region oder als
zusätzliches Abo führt. Warnungen aus diesem Abruf tragen den genauen
fünfstelligen Kreisschlüssel als `regionKey` statt des groben
Bundeslandkürzels. `WarningService.isWarningRelevant` entscheidet damit
je Haushalt, was überhaupt ausgeliefert wird. Das gilt auch für einen Kreis
in einem anderen Land als dem der Kennung (#307): Eine Warnung aus Ulm kann
Neu-Ulm betreffen, und dass das Dashboard des Kreises sie führt, ist die
stärkste Aussage, die es gibt.

Da die BBK-Endpunkte kein Ablaufdatum liefern, beendet der Poller deren
Warnungen selbst: Was in einem vollständigen **BBK-Abruf**
nicht mehr auftaucht, bekommt `expires` auf den Zeitpunkt der Feststellung.
Die Unterscheidung zwischen „Quelle sagt: nichts aktiv" und „Quelle war
nicht erreichbar" ist dafür entscheidend — deshalb liefert
`BbkClient.fetchAll` ein `complete`-Kennzeichen, und bei einem einzigen
fehlgeschlagenen Abruf unterbleibt das Beenden. Sonst würde eine einzelne
schlechte Antwort sämtliche aktiven Warnungen stillschweigend zurückziehen.
MeteoAlarm-Meldungen übernehmen hingegen `cap:expires` aus dem Feed und
laufen anhand dieses Zeitpunkts ab. Seit #395 endet außerdem eine
MeteoAlarm-Meldung, die ein bis zum Ende gelesener Länder-Feed nicht mehr
führt: Eine ersetzte Fassung verschwindet aus dem Feed, ihr altes
`expires` hätte sie sonst neben der neuen weiterlaufen lassen. Eine
MeteoAlarm-Meldung nennt oft viele Gebiete (im November 2026 bis zu 73);
sie wird je Gebiet gespeichert (`<identifier>#<EMMA_ID>`) und einmal
gemeldet. Beenden darf nur ein Feed, der einer ist, höchstens drei Stunden
alt und bis zum letzten Eintrag lesbar (#490); sonst gilt der Abruf als
unvollständig.

## Die Detailseite einer Warnung

`mapData.json` und `dashboard/{ARS}.json` sind knapp: Kennung, Zeit,
Warnstufe, Titel. Beschreibung, Handlungsempfehlungen, Gebiet und Fläche
stehen nur in `warnings/{id}.json`, dem CAP-Datensatz dahinter. Dieselben
Endpunkte nutzt die NINA-App des BBK und die NINA-Integration von Home
Assistant; „NINA-Daten“ sind also keine weitere Quelle, sondern diese.
Am 17.10.2026 live geprüft: Alle sechs Quellen haben hinter jeder Warnung
eine Detailseite mit Beschreibung, Empfehlungen und Gebiet. Eine beendete
Warnung antwortet mit einer Weiterleitung ins Archiv
(`archive/alerts/{id}?contentType=json`), der der Client folgt.

`WarningPollService` holt die Detailseite für neue und geänderte Warnungen
und für gespeicherte, die noch keine haben, höchstens
`detailRetriesPerPoll` (12) je Abruf, danach ebenso viele ohne
Übersetzungen. Das Nachholen gibt es, weil eine fehlgeschlagene
Detailabfrage sonst endgültig war: Die Warnung galt danach als unverändert
und wurde nie wieder gefragt. Gelesen wird zuerst, was den Haushalt betrifft
oder extrem ist, und gespeichert in Stapeln (#491); die Listen und
Kreis-Dashboards sind dann schon gespeichert (#373).

**Die Detailseite bringt die Übersetzungen mit** (#357). Am 10.11.2026 trugen
alle MoWaS- und DWD-Meldungen `info`-Blöcke in `de` (bei DWD `de-DE`),
`de-LS` (Leichte Sprache, nur MoWaS), `en`, `ar`, `es`, `fr`, `pl`, `ru` und
`tr`. Bei DWD ist alles übersetzt. Bei MoWaS steht in `headline` nur der
Name des Ereignisses („Power outage“ zu „Entwarnung: Stromausfall in Teilen
von Hückelhoven …“), `event` ist das deutsche „Gefahreninformation“, die
Beschreibung die deutsche; übersetzt ist die Handlungsempfehlung. Die App
speichert je Sprache nur, was sich vom Deutschen unterscheidet, setzt bei
MoWaS den übersetzten Namen vor die deutsche Überschrift und zeigt alles in
der Sprache der Oberfläche; die deutsche Fassung bleibt maßgeblich und
aufklappbar (#357).

**Ob eine Meldung eine Entwarnung ist**, sagt `type` in `mapData.json`
(`Alert`, `Update`, `Cancel`), `payload.data.msgType` im Kreis-Dashboard und
`msgType` auf der Detailseite. Die deutsche Überschrift sagt es selbst, ein
übersetzter Titel bekommt das Wort der App-Sprache davor.

**Den Ereigniscode** (#526) trägt eine MoWaS-Meldung an drei Stellen:
`transKeys.event` in `mapData.json`, `payload.data.transKeys.event` im
Kreis-Dashboard und `info[].eventCode[]` mit dem Namen
`profile:DE-BBK-EVENTCODE` auf der Detailseite. Am 27.12.2026 hatten ihn
alle vier Meldungen, im August stand auch einmal `BBK-EVC-XXX` da; die App
nimmt nur drei Ziffern. DWD und Hochwasserzentralen schicken keinen, und im
`eventCode` der DWD-Detailseite stehen deren eigene Kürzel (`II`, `GROUP`).
KATWARN, BIWAPP und Polizei hatten beim Abruf keine Meldung. Die amtliche
Liste der 98 Codes mit Namen steht in
`https://warnung.bund.de/api31/appdata/gsb/labels/de_labels.json`, eine
Kopie für die Tests in `test/fixtures/bbk_event_codes.json`. Welcher Code zu
welchen Schritten führt, steht in `hazard_response_lists.dart`.

**Ein knapper Eintrag löscht keine Details** (#177). Der Kreis-Abruf läuft
nach dem bundesweiten und schreibt die Zeile neu, um den Schlüssel vom Land
auf den Kreis zu verengen. Bis 2.5.5 schrieb er dabei seine eigenen, leeren
Felder hinein: Die Entschärfung einer Weltkriegsbombe in Braunschweig am
16.10.2026 stand mit Überschrift und „keine Handlungsempfehlungen“ in der
App, während NINA den Räumungsradius von 1000 m und die Sammelunterkunft
zeigte. Jetzt behält eine unveränderte Warnung, was sie hat, wo ein Abruf
nichts bringt. Eine *neuere* Fassung übernimmt den alten Text dagegen
nicht; die Empfehlungen der vorigen Fassung unter der Überschrift der neuen
wären schlimmer als keine, und der nächste Abruf holt die neuen.

**Die Texte sind HTML.** MoWaS-Beschreibungen tragen Zeilenumbrüche als
`<br/>` und Anführungszeichen als `&quot;`; DWD und LHP schicken Klartext.
`cap_text.dart` macht daraus Text, nimmt aber nur die Tags heraus, die
vorkommen, damit ein ungeschütztes „< 3 m“ einer anderen Quelle nicht
verschwindet. Schon gespeicherte BBK-Warnungen werden beim nächsten Abruf
einmal bereinigt.

## MeteoAlarm-Gebiete auf Kreise abbilden

`areaDesc` nennt Gebiete in Worten — „Kreis Ahrweiler", „Stadt Ulm" —,
ein Haushalt folgt fünfstelligen Kreisschlüsseln. Bis 0.14.0 wanderte der
Text unverändert in `regionKey`. Er konnte dort nur scheitern, und ein
Schlüssel, der nicht passt, liest sich nicht als „woanders", sondern als
„nirgends": `isWarningRelevant` verwarf jede dieser Warnungen.

**Gemessen an einem echten Feed:** 121 Unwetterwarnungen, von denen keine
einzige einen Haushalt erreichte, der eine Region eingestellt hatte.

Die Brücke ist die **Warnzellenliste des DWD**, die dieselben Gebiete
benennt — alle achtzig Namen des Feeds trafen sie exakt — und deren
Zellkennung den Kreisschlüssel trägt: eine Zelle, die mit `1` oder `8`
beginnt, ist `1`/`8`, dann fünf Stellen Kreis, dann drei weitere.
`tool/dwd_warncells.py` erzeugt daraus `assets/dwd_warncells.csv`
(11.728 Gebiete, 365 KB).

`DwdAreas.regionKeyFor` liefert:

1. den **Kreisschlüssel**, wo die Zelle einen trägt,
2. sonst den Basisnamen vor einem `" - "` — der Feed teilt Kreise in
   Abschnitte („Kreis Aurich - Küste"), die selbst keinen Schlüssel
   haben, deren Kreis aber schon,
3. **beide Kreise**, durch Komma getrennt, wo der DWD eine Stadt mit dem
   Umland zusammenfasst („Kreis und Stadt München", „Rhein-Neckar-Kreis und
   Stadt Heidelberg"; #548),
4. sonst das **Bundesland**,
5. sonst `null`, also „betrifft alle".

Punkt 5 ist kein Fehlschlag, sondern Absicht: Einen Namen, den die Liste
nicht kennt, zu verwerfen wäre genau der Fehler, den diese Zuordnung behebt.
See- und Küstengebiete („Elbe von Hamburg bis Cuxhaven") haben in der Liste
weder Kreis noch Land und bekommen die Länder ihrer Küste (#549).

Mit dem gemessenen Feed sieht ein Haushalt in Braunschweig **9 von 121**
Warnungen statt keiner — acht davon die nicht zuzuordnenden Seegebiete.

## Warnungen ohne Bundesland in der Kennung

Die meisten Quellen tragen das Land in der Kennung: `mow.DE-HE-KS-…`
ergibt Hessen, `lhp.LHP.NW.…` Nordrhein-Westfalen. **KATWARN nicht** —
dessen Kennungen sehen aus wie
`kat.6aa7f6b0995efd5eae12108e_public_topics` und sagen gar nichts.

Für die wird der Reihe nach versucht:

1. Die **Gebietsbeschreibung** mit allen Ländern, deren Orte sie nennt
   („Teile von LKr. Alzey-Worms, LKr. Bad Dürkheim, Rhein-Pfalz-Kreis und
   Umland" → RP; „Kreis Kassel und Kreis Göttingen" → HE und NI, #549).
2. Die **absendende Stelle** aus dem Titel. KATWARN-Titel sind maschinell
   gebaut: `<Absender> meldet: <Warnung>`.

Beide liefern nur **Bundesländer**, nie einen Kreis. Aus Prosa einen
Kreis abzuleiten hieße, ein falsch gelesenes Wort könnte eine Warnung vor
genau dem Kreis verbergen, um den es geht.

Warum es Schritt 2 überhaupt gibt: Am 14.09.2026 erreichte eine schwere
Trinkwasserwarnung des Vogelsbergkreises einen Haushalt in Braunschweig.
Ihre ganze Ortsangabe lautet „Teile von Lauterbach", und das ist nicht
auflösbar — die Warncell-Tabelle kennt ein Lauterbach in
Baden-Württemberg, eines in Thüringen, und führt das hessische unter
„Stadt Lauterbach (Hessen)". Damit blieb die Warnung unverortet, und
unverortet heißt „betrifft alle". Der Titel dagegen sagt
„Vogelsbergkreis meldet: …", und dieser Name steht genau einmal in der
Tabelle.

Der Absender ist die schwächere Aussage — er sagt, *wer* gewarnt hat,
nicht *wo* — und wird deshalb zuletzt versucht. Ist er keine Ortsangabe
(„Erdbebendienst Südwest meldet: …"), findet die Tabelle nichts und die
Warnung bleibt, wo sie war.

**Eine bereits gespeicherte, unverortete Warnung wird beim nächsten
Abruf nachträglich verortet.** Sonst hülfe eine verbesserte Zuordnung
immer erst der nächsten Warnung, während die auf dem Bildschirm ihre
alte Lesart behielte. Nachträglich verortet wird nur von „gar nichts" zu
„etwas", nie ein schon vorhandener Schlüssel überschrieben, und es löst
keine zweite Benachrichtigung aus.

## Die Lagekarte befragen

Die CAP-Flächen einer Warnung liegen als Text in `polygonsJson` und
werden von `warning_polygon_codec.dart` gelesen — einmal, für alle
Bildschirme. Bis 1.8.8 hatte die Warnungsliste eine wortgleiche private
Kopie dieser Funktion; eine Korrektur an einer der beiden hätte die
andere nicht erreicht.

Derselbe Codec beantwortet inzwischen die zweite Frage an dieselben
Daten: nicht „zeichne diese Fläche", sondern „welche dieser Flächen
liegt über diesem Punkt". `ringContains` zählt dafür, wie oft ein nach
Osten laufender Strahl die Kanten schneidet — eine ungerade Zahl heißt
innerhalb. Längengrad gilt dabei als x, Breitengrad als y. Auf einer
Kugel ist das falsch und auf der Größe eines Landkreises belanglos: der
Fehler bleibt weit unter der Auflösung der Umrisse, die der Feed liefert.

In der Warnlagekarte öffnet ein Tipp deshalb eine Auskunft für genau
diese Stelle, mit der Handlungsanweisung zuerst. Liegt dort keine der
angezeigten Flächen, sagt die Karte das, statt stumm zu bleiben.

**Das ist nicht dieselbe Frage wie „betrifft mich das".** `polygonsCover`
prüft die gezeichnete Fläche; ob eine Warnung für den eigenen Haushalt
gilt, entscheidet `isWarningRelevant` über den Regionsschlüssel. Eine
Warnung ohne Geometrie deckt keinen Punkt ab, auch wenn sie alle angeht.

## Trinkwasser

Für „das Trinkwasser ist betroffen" gibt es **keinen CAP-Code**. Die
Meldungen kommen als KATWARN-Nachrichten über den BBK-Feed, mit maschinell
gebautem Titel `<Absender> meldet: <Warnung>` — oben steht der am Live-Feed
bestätigte Fall „Vogelsbergkreis meldet: Warnung Trinkwasserunfall". Die
Art der Warnung ist Freitext dessen, der sie geschickt hat.

`drinking_water_warning.dart` erkennt sie deshalb an Wörtern, und das ist
eine Schätzung. Sie ist so gebaut, dass sie in die harmlose Richtung
irrt: **sie ergänzt, sie verbirgt nie.** Ein Treffer legt eine zusätzliche
Karte dazu — wie lange der eigene Vorrat reicht und wo die heruntergeladene
Karte Trinkwasser kennt. Ein Fehltreffer kostet eine Karte neben einer
Warnung, die ohnehin vollständig angezeigt wird; ein verpasster Treffer
kostet nur diese Karte. Nichts wird herausgefiltert und keine Warnung
umformuliert.

**Was die App dabei nicht sagt, ist, was mit dem Wasser zu tun ist.**
Abkochzeiten wurden für diese App geprüft und verworfen: CDC, WHO und UBA
nennen unterschiedliche, und eine davon auszuliefern wäre genau die
erfundene Skala, die diese App nicht ausgibt. Auf der Karte steht die
Anweisung der Behörde selbst, und daneben ein Satz, der sagt, dass die App
dazu keine eigenen Zahlen hat.

**Bei einem Abkochgebot führt die Warnung zu einer Liste, sonst nie**
(#485). Die Liste trennt, was nur mit abgekochtem Wasser geht (trinken,
Zähne putzen, Säuglingsnahrung) und was weitergeht (duschen, Wäsche ab
40 °C). Gegen Chemie wäre sie falsch und gefährlich, deshalb irrt
`isBoilWaterNotice` anders als `isDrinkingWaterWarning` zum Nein. Der Titel
allein entscheidet nicht: Am 23.12.2026 standen zwei Trinkwassermeldungen im
Live-Feed, beide ohne „abkoch“ im Titel und beide ohne Abkochgebot;
„Trinkwasserverunreinigung“ heißt die eine Meldung wie die andere. Gesucht
wird ein Satz, der das Abkochen verlangt. Ein „nicht verwenden“, eine
Chemikalie oder „Abkochen hilft nicht“ irgendwo in der Meldung und jede
Entwarnung schließen die Liste aus. Ein Rohrbruch im Titel ist oft der Grund
für ein Abkochgebot und ebenso oft nur einer für kein Wasser: Dann erscheint
die Liste nur, wenn die Meldung das Abkochen ausdrücklich verlangt.

Wie weit der eigene Vorrat reicht, steht auch in den Einzelheiten der
Warnung, aus derselben Rechnung wie auf der Karte und im Krisen-Hub
(`water_reach.dart`), und ohne Zahl mit dem Grund dafür.

## Bekannte Einschränkungen

- **Schweizer Alertswiss und niederländischer NL-Alert fehlen.** Für beide
  ist die Erlaubnis nicht geklärt; die Entwürfe der Anfragen stehen in
  `docs/anfrage-alertswiss.md` und `docs/anfrage-nl-alert.md`.
- **MeteoAlarm-Warnungen außerhalb Deutschlands werden nicht nach Region
  gefiltert.** Ihr `areaDesc` ist Freitext ohne Schlüssel. Ihr
  `regionKey` bleibt deshalb `null` — was „betrifft alle" heißt und die
  sichere Lesart ist.

  Für Deutschland gibt es seit 0.15.0 eine Zuordnung, siehe unten.
- **Kein Ablaufdatum aus den BBK-Endpunkten.** Weder `mapData.json` noch
  `dashboard/{ARS}.json` liefert eines — das `valid`-Feld des Dashboards
  ist ein Boolescher Wert, kein Zeitpunkt. Ersatzweise beendet der Poller
  Warnungen, die aus einem vollständigen Abruf verschwunden sind (siehe
  oben). Eine Warnung, die die Quelle stillschweigend zurückzieht, ohne
  dass ein Abruf gelingt, bleibt bis zum nächsten vollständigen Durchlauf
  aktiv.
- **Genauer als Kreisebene geht nicht.** Die API liefert für die letzten
  sieben ARS-Stellen immer Nullen; ein Gemeindeschlüssel brächte kein
  feineres Ergebnis.
