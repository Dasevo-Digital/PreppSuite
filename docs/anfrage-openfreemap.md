# Anfrage an OpenFreeMap

Entwurf eines Briefes, mit dem OpenFreeMap um eine Absprache für die
Offline-Karte gebeten wird (#427). Geschrieben, nicht abgeschickt.
Absenden ist deine Sache.

## Warum fragen

OpenFreeMap hat seine Nutzungsbedingungen am 24.11.2026 geändert
(openfreemap.org/tos, „Last Updated: November 24, 2026"). Eine App darf
ihre Nutzer Gebiete für die Offline-Nutzung laden lassen, wenn jeder
Download höchstens 3.000 Kacheln und 50 MB umfasst, mit höchstens vier
gleichzeitigen Anfragen geholt wird und einen eigenen User-Agent trägt.
Größere Gebiete nur als mehrere Downloads, die jeweils der Nutzer startet,
oder nach Absprache.

Bis dahin lud die App bis zu 100.000 Kacheln am Stück: ein Bundesland in
voller Tiefe, ein ganzes Land gestaffelt. Seit #427 hält sie sich an die
neuen Zahlen. Mit OpenFreeMap plant sie höchstens 1.111 Kacheln (50 MB bei
geschätzt 45 kB je Kachel), bricht bei 50 MB ab und behält dann nichts;
größere Gebiete gibt es nur mit eigenem MapTiler-Schlüssel. Für einen
Haushalt heißt das: die eigene Stadt in voller Tiefe, das Bundesland nur
bis Stufe 10.

Mehrere Downloads helfen nicht: Die App hält ein Kartenarchiv je Gerät
und setzt keine zusammen. Und ein Bundesland in voller Tiefe wären rund
dreiundzwanzig Downloads zu 3.000 Kacheln – kaum, was die Bedingungen
meinen. Also wird gefragt.

## An wen

| | |
|---|---|
| **[Kontaktadresse aus openfreemap.org/tos]** | Die Adresse, die die Nutzungsbedingungen für „anything else" nennen. |

Die Adresse steht hier nicht, aus demselben Grund wie der Absender unten:
`tool/repo_privacy_check.sh` weist jede E-Mail-Adresse im Repository ab.

## Was du vor dem Abschicken entscheiden musst

1. **Absender.** Unten stehen Platzhalter, und die bleiben hier stehen.
   Name, Anschrift und E-Mail gehören nicht in dieses Repository; die
   absendefertige Fassung liegt außerhalb.
2. **Spende.** Der Brief bietet eine Spende an, ohne Betrag. Ob und wie
   viel, entscheidest du; wird nichts gespendet, streich den Satz.
3. **Die Größen.** Die Megabyte im Brief sind die Schätzung der App (45 kB
   je Kachel, komprimiert), keine Messung, und der Brief sagt das. Wer
   echte Zahlen mitschicken will: `test/live/openfreemap_download_test.dart`
   lädt mit `PREPPSUITE_TEST_NETWORK=1` ein kleines Stück Hannover und
   nennt die Größe, innerhalb der neuen Grenzen.
4. **Wie viele Nutzer.** Die App hat keine Telemetrie, die Zahl ist also
   unbekannt, und der Brief sagt auch das. Über den User-Agent kann
   OpenFreeMap selbst sehen, was von der App kommt.
5. **Veröffentlichung.** Der Brief sagt, die App werde für die App-Läden
   vorbereitet, ohne Datum. Stimmt das beim Abschicken nicht mehr, pass
   den Satz an.

## Der Brief

Auf Englisch, weil OpenFreeMap seine Seiten und Bedingungen auf Englisch
führt.

---

**Subject:** Offline map downloads in PreppSuite, a free emergency
preparedness app — request for an arrangement

Dear OpenFreeMap team,

Thank you for OpenFreeMap. I am writing because of your terms of service
of 24 November 2026, to tell you how our app uses your tiles and to ask
whether an arrangement for larger offline downloads is possible.

**Who we are.** PreppSuite is a free, open-source app for household
emergency preparedness in Germany: supplies, emergency plans, official
warnings, first aid, and a map. It has no advertising, no accounts, no
tracking and nothing to buy; the household's data stays on its own
devices. It runs on Android, iOS, macOS, Windows and Linux, in German,
English and Spanish, and its source code is public at
https://github.com/Dasevo-Digital/PreppSuite.

**Why offline matters.** The app is meant for the situations in which the
network is gone: a regional power cut, a flood, a storm. A map that loads
from the internet is of no use then. So the app lets the household
download its map in advance: the user picks a place, the app fetches the
tiles once and stores them in a single PMTiles archive on the device, and
from then on the map, the household's meeting points on it and the search
for what is nearby work with no network at all.

**How we use OpenFreeMap.** The app reads the TileJSON at
tiles.openfreemap.org/planet and fetches vector tiles in the OpenMapTiles
schema, which it draws on the device with a style derived from OSM
Liberty. It does so in two ways. As an ordinary online map, when no
archive has been downloaded: the tiles on screen, as any map client
fetches them, with the User-Agent `PreppSuite/1.0`. And for the offline
downloads this letter is about, which identify themselves separately (see
below).

**A typical download.** The user searches for a place and chooses how far
out the map should reach. The download is staggered: the whole world at
zoom 0–4 so that the map is never empty when zoomed out, the outer rings
coarse, the chosen place at full detail. These are the app's own plans;
the sizes are its rough estimate of 45 kB per compressed tile, not
measurements:

| Choice | Zoom levels | Tiles | Estimated size |
|---|---|---:|---:|
| Hannover (city) | world 0–4, city 5–14 | 600 | 27 MB |
| Berlin (city) | world 0–4, city 5–14 | 1,511 | 68 MB |
| Lower Saxony (state), around Hannover | world 0–4, state 5–14 | 69,249 | 3.1 GB |
| Bavaria (state) | world 0–4, state 5–14 | 68,364 | 3.1 GB |
| Germany, around Hannover | world 0–4, Germany 5–12, Lower Saxony 13–14 | 85,399 | 3.8 GB |

Until your change, the app allowed up to 100,000 tiles in one download, so
that every German state fits at zoom 14 and a whole country only
staggered. Since your change it keeps to your figures. It plans at most
1,111 tiles with OpenFreeMap (your 50 MB at our size estimate, so that a
download does not stop half-way), refuses anything over 3,000 tiles and
stops a download at 50 MB, keeping nothing of it. For the same choices
that gives:

| Choice | What the household gets | Tiles |
|---|---|---:|
| Hannover (city) | the city at zoom 14 | 600 |
| Berlin (city) | the city to zoom 13 | 679 |
| Lower Saxony, around Hannover | the state to zoom 10, the city 11–14 | 889 |
| Germany, around Hannover | Germany to zoom 8, the state 9–10, the city 11–14 | 957 |

Your terms allow larger areas as several downloads. That does not fit
how the app works: it keeps one map archive per device, and a state at
full detail would be some two dozen downloads of 3,000 tiles each, which
I doubt is what you had in mind either. For anything larger the app now
points to MapTiler with the user's own key.

**How often.** Every download is started by the user; the app never
downloads on its own and never refreshes a map by itself. We expect a
household to download its map once per device and to renew it every few
months. We have no telemetry, so I cannot tell you how many households
there will be. The app is free and is being prepared for publication in
the app stores; your logs will show its traffic under its User-Agent.

**What the app does to keep the load down.** Today, for every download
from OpenFreeMap:

- at most four requests at a time;
- the User-Agent `PreppSuite/<version> (offline map download;
  +https://github.com/Dasevo-Digital/PreppSuite)` on the TileJSON and on
  every tile;
- only after the user has seen the number of tiles and pressed the
  button;
- no tile is requested twice in one download, and an interrupted download
  resumes where it stopped instead of starting over;
- the limits of your terms as described above, held in one place in the
  code, so that changing them is one change.

**What I can offer.** Any throttling you ask for: fewer parallel
requests, a fixed rate, a pause between downloads, a ceiling per device
and month. Attribution: a map downloaded from you already names
"OpenFreeMap · © OpenMapTiles · © OpenStreetMap contributors" on every
map in the app, and I am happy to name you wherever else you prefer,
including the download screen and our documentation. And a donation
towards running OpenFreeMap.

**My question.** May PreppSuite let its users download areas larger than
3,000 tiles and 50 MB in a single download — up to a German state at
zoom 14 (about 69,000 tiles) or a country staggered as above (about
85,000 tiles) — and if so, under what conditions? If that is too much,
I would be grateful to know what you would accept instead: a lower
ceiling, a rate, particular hours, a different endpoint, or another
source altogether, for example regional extracts read from your PMTiles
builds.

Two smaller questions while I have your attention. Does the User-Agent
above meet what you mean by a unique User-Agent? And do the 50 MB refer
to the bytes as transferred, that is compressed? The app counts the
compressed size of every tile it fetches, which is what it stores.

I am happy to send you more detail, or to change anything in how the app
uses your service.

With thanks and kind regards,

\<Name\>
\<Anschrift\>
\<E-Mail\>

---

## Was danach passiert

Kommt eine Erlaubnis, stehen die neuen Zahlen an einer Stelle:
`OpenFreeMapTerms` in
`preppsuite_flutter/lib/features/maps/application/tile_download_limits.dart`,
mit dem Datum der Absprache. Der Planer, der Download, der Bildschirm und
die Fehlertexte lesen sie von dort; `docs/karte-offline.md` und die Tests
in `test/features/maps/` nennen die Zahlen und gehen mit.

Kommt keine, bleibt es, wie es ist: kleine Gebiete von OpenFreeMap,
größere mit eigenem MapTiler-Schlüssel.
