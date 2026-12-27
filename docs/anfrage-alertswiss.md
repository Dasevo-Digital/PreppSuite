# Anfrage an Alertswiss

Entwurf eines Briefes, mit dem das Schweizer Bundesamt für
Bevölkerungsschutz (BABS) gebeten wird, die Meldungen von Alertswiss in der
App zeigen zu dürfen (#531). Geschrieben, nicht abgeschickt. Absenden ist
deine Sache.

## Warum fragen

Für Haushalte in der Schweiz fragt die App nur das Wetter ab (MeteoAlarm).
Die Alarme, Warnungen und Informationen der Behörden stehen auf alert.swiss,
und die Seite lädt sie als JSON-Datei. Technisch ließe sich das wie die
anderen Quellen einbauen.

Zwei Dinge stehen dagegen, gelesen am 27.12.2026 unter
alert.swiss, „Rechtliches“, Ziffer 5:

- Für die Wiedergabe „jeglicher Elemente“ ist vorher die schriftliche
  Zustimmung einzuholen.
- Die Inhalte stehen unter CC BY-NC-SA 2.5 Schweiz. Ob „nicht kommerziell“
  und „Weitergabe unter gleichen Bedingungen“ auf eine kostenlose App mit
  eigener Lizenz (PolyForm Strict) passen, kann nur das BABS sagen.

Dazu ist die Adresse der Datei nirgends beschrieben und kann sich jederzeit
ändern. Ohne Antwort wird deshalb nichts eingebaut.

## An wen

| | |
|---|---|
| **[Kontaktadresse aus alert.swiss, Impressum]** | Das BABS ist Herausgeber und verantwortet den Betrieb. |

Die Adresse steht hier nicht, aus demselben Grund wie der Absender unten:
`tool/repo_privacy_check.sh` weist jede E-Mail-Adresse im Repository ab.

## Was du vor dem Abschicken entscheiden musst

1. **Absender.** Unten stehen Platzhalter, und die bleiben hier stehen. Die
   absendefertige Fassung liegt außerhalb des Repositorys.
2. **Kommerziell oder nicht.** Der Brief sagt, die App sei kostenlos, ohne
   Werbung und ohne Käufe. Soll sich das ändern, gehört es hinein.
3. **Bedingungen noch einmal lesen.** Sie können sich seit dem 27.12.2026
   geändert haben.

## Der Brief

---

**Betreff:** Meldungen von Alertswiss in der kostenlosen Vorsorge-App
PreppSuite – Bitte um Zustimmung

Guten Tag

PreppSuite ist eine kostenlose App für die Notfallvorsorge im Haushalt:
Vorräte, Notfallplan, amtliche Warnungen, Erste Hilfe und Karte. Sie hat
keine Werbung, keine Konten, keine Käufe und keine Auswertung der Nutzung;
die Daten des Haushalts bleiben auf seinen Geräten. Sie läuft auf Android,
iOS, macOS, Windows und Linux, auf Deutsch, Englisch und Spanisch. Der
Quelltext ist einsehbar: https://github.com/Dasevo-Digital/PreppSuite

In Deutschland zeigt die App die Warnungen des Bundesamts für
Bevölkerungsschutz und Katastrophenhilfe, in Schweden die von
Krisinformation.se. In der Schweiz zeigt sie bisher nur Wetterwarnungen,
sagt das ausdrücklich und verlinkt auf alert.swiss.

**Unsere Bitte.** Dürfen wir die Alarme, Warnungen und Informationen von
Alertswiss in der App anzeigen und dafür Ihre Daten abrufen?

So würden wir es tun:

- **Abruf vom Gerät.** Jede App fragt selbst, höchstens alle 15 Minuten und
  nur in Haushalten, die die Schweiz als Land gewählt haben. Es gibt keinen
  Server von uns dazwischen. Seltener oder nach Ihren Vorgaben geht auch.
- **Keine Standortdaten.** Abgerufen wird immer die ganze Liste. Welcher
  Kanton den Haushalt betrifft, entscheidet die App auf dem Gerät.
- **Unverändert und mit Quelle.** Der Text der Meldung bleibt, wie er ist,
  mit der herausgebenden Stelle, der Zeit, „Quelle: www.alert.swiss“ und
  einem Link zur Meldung.
- **Tests und Entwarnungen.** Testmeldungen zeigen wir nicht als Warnung.
  Eine Entwarnung beendet die Meldung.
- **Ausfall.** Ist die Quelle nicht erreichbar, sagt die App das und
  behauptet nicht, es gebe keine Meldung.
- **Kein Ersatz.** Die App nennt Alertswiss als den amtlichen Weg und
  empfiehlt, sich nicht auf sie allein zu verlassen.

**Unsere Fragen**

1. Stimmen Sie dieser Nutzung schriftlich zu, und unter welchen
   Bedingungen?
2. Gilt die App für Sie als nicht kommerziell im Sinn der Lizenz? Und
   betrifft die Weitergabe unter gleichen Bedingungen nur die Meldungen
   selbst oder auch die App, die sie zeigt?
3. Gibt es eine beschriebene Schnittstelle für die Meldungen, oder dürfen
   wir die Datei verwenden, die Ihre Webseite lädt? Wie erfahren wir von
   Änderungen?
4. Woran erkennen wir Testmeldungen, Aktualisierungen und Entwarnungen
   sicher?
5. Dürfen wir die Gebiete der Meldungen auf der Karte zeigen?

Bis zu Ihrer Antwort bauen wir nichts davon ein. Gern schicken wir Ihnen
vorab Bilder der Anzeige.

Freundliche Grüsse

\<Name\>
\<Anschrift\>
\<E-Mail\>

---

## Was danach passiert

Kommt die Zustimmung, wird die Quelle nach dem Muster von
`krisinformation_client.dart` gebaut, mit der Antwort des BABS in
`docs/warning-feeds.md`, dem Kanton als Region und eigenen Worten in
`warning_coverage.dart`. Kommt keine, bleibt es bei der Wetterwarnung und dem
Link auf alert.swiss.
