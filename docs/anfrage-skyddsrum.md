# Anfrage zum schwedischen Schutzraumverzeichnis

Entwurf eines Briefes, mit dem die schwedische Behörde für Zivilschutz
gefragt wird, ob die App ihr Schutzraumverzeichnis zeigen darf (#530).
Geschrieben, nicht abgeschickt. Absenden ist deine Sache.

## Warum fragen

Für die Schweiz und Norwegen zeigt die App seit #530 die amtlichen
Verzeichnisse: Dort nennen die Behörden die Bedingungen. Schweden hat das
größte der drei, rund 63.000 Schutzräume (Abruf vom 27.12.2026), und
OpenStreetMap kennt davon fast nichts.

Eine Lizenz steht nirgends. Die Beschreibung des Dienstes führt unter
Gebühren und Zugangsbeschränkungen „NONE", aber das ist die Voreinstellung
der Kartensoftware und keine Aussage über die Nutzung. Ohne Lizenz baut
die App das Verzeichnis nicht ein. Also wird gefragt.

## An wen

| | |
|---|---|
| **Myndigheten för civilt försvar (MCF)**, bis Ende 2025 MSB | [Kontaktadresse aus der Dienstbeschreibung von inspire.msb.se/skyddsrum, dort als Adresse der Registratur] |

Die Adresse steht hier nicht: `tool/repo_privacy_check.sh` weist jede
E-Mail-Adresse im Repository ab.

## Was du vor dem Abschicken entscheiden musst

1. **Absender.** Unten stehen Platzhalter, und die bleiben hier stehen.
   Name, Anschrift und E-Mail gehören nicht in dieses Repository; die
   absendefertige Fassung liegt außerhalb.
2. **Veröffentlichung.** Der Brief sagt, die App stehe in den App-Läden.
   Stimmt das beim Abschicken nicht, pass den Satz an.
3. **Öffentlichkeit.** Was bei einer schwedischen Behörde eingeht, ist in
   der Regel eine öffentliche Akte und wird auf Anfrage herausgegeben.

## Der Brief

Auf Englisch.

---

**Subject:** Use of the shelter register (skyddsrum) in a free emergency
preparedness app

Dear Sir or Madam,

I am writing to ask under which terms your register of civil defence
shelters, published at inspire.msb.se/skyddsrum, may be used in an app.

**Who we are.** PreppSuite is a free app for household emergency
preparedness: supplies, emergency plans, official warnings, first aid and
a map that works without a network. It has no advertising, no accounts and
no tracking. It runs on Android, iOS, macOS, Windows and Linux in German,
English and Spanish and is available in the app stores; its source code is
public at https://github.com/Dasevo-Digital/PreppSuite.

**What we would like to do.** Let households in Sweden, and people looking
at a place there, load the register once and keep it on their device, so
that they can see the shelters near them when the network is down. The app
would load the whole register on a tap and never by itself, so the request
would not say where the person is. It would not pass the data on to
anybody and would not run a server that holds a copy.

**How it would be shown.** With your authority as the source and the date
of the data. The app would say that a shelter is not open at all times,
has to be made ready first and is used when the authorities say so. We are
glad to use your own wording for this.

We already do the same with the public shelters of Norway (DSB, under
NLOD) and the emergency meeting points of Switzerland (BABS).

**My questions.**

1. May the app load and show the register as described? Under which
   licence or terms, and which attribution do you want?
2. We found no licence with the service; its description says "NONE" for
   fees and access constraints. Is there a page that states the terms?
3. Is the WFS the right way to load the whole register, about 63,000
   entries in pages of 10,000, or do you offer a file for download that
   costs your servers less?
4. Which fields should not be shown, if any?

If the answer is no, that is clear as well, and we will leave the register
out as we do today.

Thank you for your time and kind regards,

\<Name\>
\<Anschrift\>
\<E-Mail\>

---

## Was danach passiert

Kommt eine Erlaubnis, wird Schweden ein dritter Eintrag in
`OfficialRegister`
(`preppsuite_flutter/lib/features/emergency_points/application/official_registers.dart`):
Adresse, Umriss, ein Leser für die Antwort in Seiten. Dazu kommen
Quellenangabe und Datenschutzhinweise mit dem neuen Dienst, und die
Höchstzahl der Einträge steigt.

Kommt keine, bleibt Schweden draußen, und die Schutzraumkarte zeigt dort
weiter nur, was in OpenStreetMap steht.
