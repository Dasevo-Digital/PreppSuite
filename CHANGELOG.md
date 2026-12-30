# Änderungen an PreppSuite

Jede Änderung, die man in der App bemerkt, kommt hierher, sobald sie auf
`main` liegt: unter „Unveröffentlicht“, in einem Satz, der sagt, was sich
für die Nutzer ändert, mit der Issue-Nummer. Reine Werkzeug-, Test- und
Dokumentationsarbeit gehört nicht hierher.

Bei einer Veröffentlichung wird aus „Unveröffentlicht“ die Fassung mit
Datum, und darüber beginnt ein neuer, leerer Abschnitt. Aus dem Abschnitt
der Fassung entstehen der Release-Text (Ursache und Wirkung ausgeführt) und
die Neuigkeiten für den App Store (kurz). Die ausführlichen Release-Texte
stehen bei den Releases auf GitHub.

## Unveröffentlicht

## 3.4.0 – 2026-12-30

### Warnungen

- Unter „Einstellungen → Warnungen und Orte“ lässt sich jetzt wählen, welche
  Warnungen sich als Benachrichtigung melden: nur die für die eigene Stadt
  oder den eigenen Kreis, oder auch die für das ganze Bundesland, dazu auf
  Wunsch die weiteren Orte, und ab welcher Stufe. Bundesweite Warnungen
  melden sich immer, ab dieser Stufe. Alles andere steht wie bisher in der
  App. Bisher meldete sich alles aus dem Bundesland ab der Stufe „Mäßig“,
  und so bleibt es, bis man etwas anderes wählt (#546).
- In München, Heidelberg, Mainz und rund sechzig weiteren Städten und Kreisen
  gelten Wetterwarnungen, die der Wetterdienst für Stadt und Umland zusammen
  ausgibt, jetzt als Warnungen für den eigenen Ort. Bisher standen sie weiter
  unten in der Liste, als beträfen sie einen anderen Teil des Landes (#548).
- Wetterwarnungen für Orte beiderseits einer Landesgrenze melden sich nur noch
  in den genannten Bundesländern, Warnungen für Nord- und Ostsee nur an der
  Küste. Bisher galten sie für ganz Deutschland, und eine Sturmwarnung für
  Thüringen und Bayern meldete sich auch in Kiel (#549).
- Hat sich eine Warnung des Bevölkerungsschutzes gemeldet, meldet sich jetzt
  auch ihre Entwarnung, als gewöhnliche Benachrichtigung, die „Nicht stören“
  nicht durchbricht. Bisher stand sie nur in der App, weil Entwarnungen immer
  mit der Stufe „Gering“ kommen (#555).
- Gefahrenmeldungen für die eigene Stadt, zum Beispiel verunreinigtes
  Trinkwasser, melden sich jetzt auch unter der gewählten Stufe. Der
  Bevölkerungsschutz verschickt sie oft als „Gering“, und damit standen sie
  nur in der App. Wetter und Hochwasser gehören nicht dazu; ein Schalter
  unter „Welche Warnungen sich melden“ schaltet es ab (#556).
- Unter „Welche Warnungen sich melden“ steht, wie viele der laufenden
  Warnungen sich mit der Auswahl gemeldet hätten, solange die Warnungen
  aktuell sind. Wer die Auswahl erweitert, bekommt nur noch neue Warnungen
  gemeldet und nicht alle auf einmal, die schon in der App stehen (#557).
- Wird der Haushalt gelöscht, während die App im Hintergrund nach Warnungen
  fragt, kommt keine Benachrichtigung für den alten Ort mehr (#553).
- Der Hinweis unter „Bei neuen Warnungen benachrichtigen“ sagt jetzt, dass
  iPhone und Android auch im Hintergrund nachfragen. Bisher stand dort auf
  allen Geräten „solange die App läuft“ (#553).

### Haushalt teilen

- Geht ein Android-Telefon beim Schreiben in den gemeinsamen Ordner aus,
  schreibt es seine Datei beim nächsten Abgleich neu. In einem nicht
  verschlüsselten Ordner blieb sie bisher halb liegen, bis jemand etwas
  änderte, und die anderen Geräte meldeten eine „neuere Version“ (#551).
- Bricht die Datei, die den Ordner beschreibt, mitten in einem Umlaut ab,
  nehmen iPhone, Mac, Windows und Linux jetzt auch dann die zweite Fassung.
  Bisher glichen sie nicht mehr ab (#551).

### Karte

- Kommt vom amtlichen Verzeichnis der Schutzräume oder Notfalltreffpunkte nur
  ein Teil an, bleibt das geladene Verzeichnis stehen (#553).

### Datensicherung

- Geht die Uhr des Geräts um mehr als einen Tag nach, etwa nach einer leeren
  Pufferbatterie, bleiben die täglichen Kopien der Datenbank erhalten. Bisher
  löschte die App sie dann alle auf einmal, auch die gerade angelegte (#547).
- Ist auf einem alternden USB-Stick eine Stelle nicht mehr lesbar, kostet das
  nur die Datei, in der sie liegt. Bisher brachen „Sicherung prüfen“ und das
  Wiederherstellen dort ganz ab, auch wenn alles andere lesbar war (#552).
- „Sicherung prüfen“ meldet jetzt auch dann eine Beschädigung, wenn die
  Kennung einer Datei verändert ist. Bisher hieß es, die Datei sei schon beim
  Sichern nicht lesbar gewesen (#552).

## 3.3.2 – 2026-12-29

### Haushalt teilen

- Geht ein Android-Telefon genau in dem Augenblick aus, in dem es in den
  gemeinsamen Ordner schreibt, bleibt der Haushalt trotzdem lesbar. Bisher
  konnte die Datei, die den Ordner beschreibt, halb geschrieben
  zurückbleiben, und danach glich kein Gerät mehr ab. Jetzt liegt während
  des Schreibens eine zweite Fassung daneben, aus der sich jedes Gerät
  bedient (#545).
- Ein Bild, das auf diese Weise nur zur Hälfte im Ordner ankam, wird beim
  nächsten Abgleich noch einmal geschickt. Bisher galt es als angekommen und
  fehlte auf den anderen Geräten für immer (#545).

### Datensicherung

- „Sicherung prüfen“ liest die Datei jetzt bis zum Ende. Bisher öffnete die
  Prüfung nur Vorräte und Einstellungen und zählte die Fotos, Dokumente,
  Karten und Archive aus einer Liste: Eine abgeschnittene Sicherung oder ein
  beschädigtes Foto fiel nicht auf. Jetzt nennt sie, was beschädigt ist oder
  fehlt, und eine solche Sicherung gilt nicht mehr als geprüft (#543).
- Die Prüfung steht jetzt bei der Datensicherung. Bei der Verschlüsselung
  erscheint sie nur noch, solange dort etwas zu verschlüsseln ist (#543).
- Ist in einer Sicherung nur die Liste der Dateien beschädigt, sagt das auch
  das Wiederherstellen. Bisher sah es so aus, als wären keine Dateien dabei
  gewesen (#543).
- Die automatische Kopie der Datenbank, einmal am Tag, entsteht jetzt auch,
  wenn die App tagelang offen bleibt. Bisher gab es sie nur eine halbe
  Minute nach dem Start, und war da gerade kein Platz auf dem Datenträger,
  wurde es bis zum nächsten Start nicht wieder versucht (#544).
- Bei der Datensicherung steht jetzt, von wann die letzte automatische Kopie
  ist. Gelingt seit mindestens drei Tagen keine mehr, steht dort auch, warum
  (#544).

### Karte

- Das Verzeichnis der öffentlichen Schutzräume in Norwegen lässt sich wieder
  laden. Der Dienst der norwegischen Kartenbehörde, aus dem es bisher kam,
  ist seit dem 28. Dezember 2026 abgeschaltet; die App fragt jetzt die
  Zivilschutzbehörde DSB selbst (#542).

## 3.3.1 – 2026-12-28

### Warnungen

- Die Warnlage des Deutschen Wetterdienstes verschwindet am Jahreswechsel
  nicht mehr. Der DWD schreibt in diesen Tagen das alte Jahr an das Ende des
  Zeitraums, und die App hielt ihn deshalb für vorbei. Amtliche Warnungen
  waren nicht betroffen (#541).

### Haushalt

- „Haushalt und lokale Daten löschen“ entfernt jetzt auch, was bisher auf
  die Gegend schließen ließ: gespeicherte und noch angezeigte Warnungen, die
  letzten Messwerte von Pegel, Strahlung, Luft und Waldbrandgefahr und die
  Zwischenspeicher beider Karten. Ebenso gehen das Ergebnis von „Wissen
  prüfen“, die letzte Ladeprüfung, der Vermerk über die geprüfte Sicherung
  und ein eigener MapTiler-Schlüssel (#535).
- Danach öffnet sich gleich die Einrichtung, mit der Meldung „Zurücksetzen
  abgeschlossen“. Bisher blieb die Seite stehen, als wäre nichts passiert
  (#535).

### Einstellungen

- „App-Einstellungen zurücksetzen“ entfernt einen eigenen
  MapTiler-Schlüssel jetzt wirklich; bisher blieb er im Schlüsselspeicher
  des Systems (#535).
- Die Datenschutzhinweise sagen jetzt, was beim Entfernen der App bleibt: Auf
  Mac, Windows und Linux liegen Haushalt und Downloads danach noch auf dem
  Rechner. Die Hinweise nennen die Ordner, die man dort selbst löscht (#537).

### Mitgeführte Fassung

- Auf einem fremden Rechner bleibt nichts mehr zurück, was verrät, welche
  Orte man angesehen hat: Kartenausschnitte, Dateien zum Teilen und die
  Sperrbildschirm-Karte liegen jetzt auf dem eigenen Datenträger statt im
  temporären Ordner des Rechners. Reste früherer Fassungen entfernt die App
  beim nächsten Start an diesem Rechner (#539).

### Linux

- Angesehene Kartenausschnitte und die Sperrbildschirm-Karte liegen jetzt im
  Cache des eigenen Kontos statt in `/tmp`, das alle Konten des Rechners
  teilen und lesen können. Was dort noch liegt, entfernt die App nach dem
  Start (#540).

## 3.3.0 – 2026-12-27

### Warnungen

- Eine Trinkwasser-Warnung führt nur noch zur Liste „Abkochgebot“, wenn sie
  das Abkochen wirklich verlangt – nicht mehr, wenn Abkochen laut Warnung
  wirkungslos ist oder das Wasser Blei, Nitrat oder andere Stoffe enthält
  (#516).
- Unter Warnungen vor Rauch, Großbrand, Chemie, Stromausfall, Explosion oder
  Luftangriff steht jetzt „Was jetzt zu tun ist“, auch wenn der Titel nur
  „Feuerwehreinsatz“ lautet; dazu gibt es zwei neue Listen, „Es brennt:
  Feuer im eigenen Haus“ und „Explosion oder Luftangriff: der sicherste
  Raum“ (#526).
- Neue Liste „Notruf geht nicht“ mit dem Weg zum nächsten Krankenhaus, zur
  Polizei und zur Feuerwehr aus der Offline-Karte, erreichbar aus der
  Stromausfall-Uhr und aus Warnungen vor einem Ausfall von Notruf oder
  Telefon (#527).
- Außerhalb Deutschlands steht jetzt „Keine Wetterwarnung“ statt „Keine
  amtliche Warnung“, weil die App dort nur Wetterwarnungen abruft; die
  Warnungsliste nennt dazu den amtlichen Warndienst des Landes (#524).
- Der erste Warnabruf nach dem Start hält die Übersicht nicht mehr kurz an,
  und unter Windows und Linux schreibt nicht mehr jeder Abruf die
  Einstellungsdatei neu (#514).
- Haushalte in Schweden bekommen neben Wetterwarnungen auch die amtlichen
  Warnmeldungen an die Bevölkerung (VMA) von Krisinformation.se und können
  ihr Län wählen (#531).

### Linux

- PreppSuite startet jetzt auch auf anderen Rechnern als dem, auf dem das
  Paket gebaut wurde; bisher fand das Programm dort eine mitgelieferte
  Bibliothek nicht und endete sofort (#515).
- Der Übersetzer läuft jetzt auch auf Linux-Systemen mit älterer glibc, etwa
  Debian 13; nötig ist glibc 2.38 oder neuer (#534).

### Sicherheit

- Unter Windows druckt PreppSuite jetzt mit derselben geprüften
  PDF-Bibliothek, mit der es PDFs anzeigt; die zweite von 2022 liegt weder
  dem Windows- noch dem Linux-Paket mehr bei (#513).
- Die Programmpakete enthalten keine Ordnerpfade der Rechner mehr, auf denen
  sie gebaut wurden (#518).
- Ein präpariertes EPUB oder Videopaket, das sich auf ein Vielfaches seiner
  Größe auspackt, wird abgelehnt, statt den Arbeitsspeicher zu füllen und
  die App zu beenden (#512).

### Wissen

- Ein heruntergeladenes Wissensarchiv wird mit der Prüfsumme von Kiwix
  verglichen; passt es nicht, übernimmt die App es nicht und bietet „Neu
  laden“ an (#520).
- Welche Artikel gelesen wurden, bleibt nicht mehr im Speicher der
  Browser-Komponente liegen; was frühere Fassungen dort abgelegt haben, wird
  nach dem Update und mit „Haushalt und lokale Daten löschen“ entfernt
  (#521).
- Ein beschädigtes oder präpariertes Wissensarchiv kann die App nicht mehr
  dazu bringen, für einen einzelnen Titel den Rest der Datei in den
  Arbeitsspeicher zu lesen (#327).

### Vorrat

- Einträge, die mit =, +, - oder @ beginnen, werden beim CSV-Export so
  geschrieben, dass Excel und LibreOffice sie nicht als Formel rechnen; der
  Import liest sie unverändert zurück (#522).

### Karte

- Für die Schweiz (mit Liechtenstein) lassen sich die amtlichen
  Notfalltreffpunkte und für Norwegen die öffentlichen Schutzräume laden:
  auf einen Tipp das ganze Land, ohne den Standort zu nennen, danach auch
  ohne Netz in Liste und Karte (#530).
- Die Umgebung eines Treffpunkts oder eines anderen Orts lässt sich aus der
  Offlinekarte auf ein Blatt drucken oder als PDF sichern: in drei
  Maßstäben, mit nummerierten Orten, Maßstabsleiste und Nordpfeil, lesbar
  auch in Schwarz-Weiß. Karten, die mit eigenem Schlüssel von MapTiler
  geladen wurden, sind davon ausgenommen (#529).
- Auf iPhone und Android zeigt ein Pfeil zum Treffpunkt und dreht sich mit
  dem Telefon, ebenso bei Defibrillatoren, Notbrunnen, Infopunkten und
  Schutzräumen. Er zeigt Luftlinie und nennt seine Genauigkeit; ist der
  Kompass zu ungenau, bleibt es bei Entfernung und Himmelsrichtung (#532).

### Windows

- Erinnerungen werden beim Start der App wieder zuverlässig geplant, und
  scheitert die Einrichtung der Mitteilungen einmal, versucht die App es
  erneut (#517).
- „Vorlesen“ gibt es jetzt auch unter Windows, wenn eine passende Stimme
  installiert ist: bei Erste Hilfe, bei Warnungen und bei den Notfall-Sätzen
  (#519).

### Mitteilungen

- Die Stromausfall-Uhr stellt für ein eigenes Gerät auf Wunsch einen echten
  Wecker: auf iPhone und iPad ab iOS 26 klingelt er auch bei Stummschaltung
  und in einem Fokus, unter Android übernimmt ihn die Wecker-App (#528).

### Mac

- Die Menüleiste erscheint in der Sprache der App, und „Einstellungen…“ (⌘,)
  öffnet die Einstellungen (#525).
- Liegt eine Karte oder ein Archiv auf einem Netzlaufwerk, das gerade nicht
  erreichbar ist, startet die App trotzdem sofort. Sie merkt sich die Datei
  und verbindet das Laufwerk, wenn du es verlangst. Das gilt auch für einen
  gemeinsamen Ordner: Er wird abgeglichen, sobald das Laufwerk im Finder
  verbunden ist oder du „Jetzt abgleichen“ wählst (#523).

### Dateien übernehmen

- GPX, KML, CSV, PDF, EPUB, Markdown, ZIM, PMTiles und Datensicherungen
  lassen sich aus anderen Apps mit PreppSuite öffnen oder an PreppSuite
  teilen, am Computer auch ins Fenster ziehen. Die App fragt vorher und
  zeigt dann den gewohnten Import (#533).

## 3.2.0 – 2026-12-23

### Wissen

- Eine Seite aus einem Wissensarchiv, deren Aufbau außergewöhnlich tief
  verschachtelt ist, lässt sich jetzt lesen. Bisher brach die eingebaute
  Artikelansicht dabei mit einer Fehlermeldung ab (#482).

### Scanner

- Unter Android beendete ein Fehler beim Abfragen der Kameras die ganze
  App; jetzt startet der Scanner trotzdem. Auf dem iPhone hakt die
  Oberfläche beim Schließen des Scanners nicht mehr (#482).

### Mitteilungen

- Unter Android konnte eine Erinnerung, die vor einem Update der App
  geplant war, beim Auslösen abstürzen, statt zu erscheinen. Unter Windows
  hält eine Mitteilung die Oberfläche nicht mehr an (#482).

### Gemeinsamer Ordner

- Das Ergebnis der Prüfung auf Starkregen und Hochwasser und der Ort für das
  Tageslicht gehen nur noch in einen verschlüsselten gemeinsamen Ordner;
  bisher standen Adresse und Koordinaten auch in einem unverschlüsselten,
  obwohl die App sagte, das Ergebnis bleibe auf dem Gerät (#498).
- Der Hinweis beim Foto im Hausrat, die gedruckte Hausratliste und die
  Erinnerung an die Datensicherung sagen jetzt richtig, dass Fotos in einen
  verschlüsselten gemeinsamen Ordner mitgehen (#499).
- Jede Änderung überträgt in einem verschlüsselten Ordner nur noch rund ein
  Zehntel der bisherigen Datenmenge, sobald alle Geräte darin aktualisiert
  sind; mit älteren Geräten läuft der Abgleich weiter wie bisher (#500).

### Warnungen

- Wird die App beendet, während sie Warnungen meldet, geht keine mehr
  verloren: Der nächste Abruf meldet, was noch nicht angezeigt wurde (#479).
- Außerhalb Deutschlands beendet eine Wartungsseite, ein veralteter oder ein
  nicht ganz lesbarer MeteoAlarm-Feed keine laufende Warnung mehr; die App
  nennt den Stand dann nicht mehr aktuell (#490).
- An Tagen mit vielen Warnungen kommen die für den eigenen Kreis und extreme
  zuerst an, und ein Hintergrundabruf auf dem iPhone, dem die Zeit ausgeht,
  hat sie schon gemeldet (#491).
- Eine Wetterwarnung aus einem anderen Bundesland meldet sich nicht mehr bei
  jedem Haushalt in Deutschland, nur weil es einen der genannten Orte in zwei
  Ländern gibt (#509).
- Das Startbildschirm-Widget zeigt „Stand veraltet“ jetzt von selbst, wenn
  seit über einer Stunde kein Abruf mehr gelungen ist, auch ohne Netz und
  mit abgeschalteten Mitteilungen (#492).
- Geht die Uhr des Geräts nach, etwa nach einem Stromausfall, bleibt eine
  laufende Warnung im Banner, und die App nennt den Stand veraltet und weist
  auf Datum und Uhrzeit hin (#494).
- Antwortet bei den Autobahnsperrungen eine der beobachteten Autobahnen
  nicht, steht das jetzt da, statt dass „keine Sperrung“ auch für sie gilt
  (#489).
- Unter den Warnungen steht der Ausblick des Deutschen Wetterdienstes für
  das eigene Bundesland, im Wortlaut und mit Ausgabezeit: was er in den
  nächsten vier Tagen erwartet, mit dem Weg zu den Handlungskarten, auch
  ohne Netz mit Altersangabe (#484).
- Verlangt eine Warnung das Abkochen des Trinkwassers, führt sie zur neuen
  Liste „Abkochgebot“ (was nur abgekocht geht, was weitergeht), und jede
  Trinkwasserwarnung zeigt, wie weit der eigene Vorrat reicht (#485).

### Karte

- Die Hochwasserkarte zeigt für Niedersachsen wieder die echten
  Wassertiefen; „nicht überflutet“ steht nur noch da, wo die Karte das
  ausdrücklich sagt, und gespeicherte Ergebnisse von vorher werden neu
  abgefragt (#489).
- „Unter 10 cm“ steht bei Starkregen nur noch, wenn die Karte des eigenen
  Bundeslands das sagt; bisher galt dafür auch die Null der Nachbarkarte, im
  Saarland beim extremen Starkregen überall (#489).
- Antwortet bei der Schutzraumsuche nur eine der beiden Quellen, bleiben die
  Schutzräume der anderen mit ihrem Datum stehen, auch in der gespeicherten
  Fassung ohne Netz (#493).
- „In der Nähe“ zeigt einen anderen Filter oder einen kleineren Umkreis
  sofort, ohne die Karte neu zu lesen, und die erste Suche ist schneller
  (#502).
- Ohne eigenen Schlüssel lassen sich Großstädte und ganze Bundesländer
  wieder laden, die Größenangabe stimmt ungefähr, und erreicht ein Download
  die 50 MB von OpenFreeMap trotzdem, bleiben die fertigen Zoomstufen als
  Karte; außerhalb des geladenen Gebiets steht eine gröbere Karte statt
  einer grauen Fläche (#503).
- Beim Eintippen eines Orts im Kartendownload bleibt das Feld darunter bis zum
  Knopf erreichbar, statt hinter der Tastatur abgeschnitten zu sein (#510).

### Erste Hilfe

- Neue Anleitung „Kohlenmonoxid“ und neue Ereignisliste „Heizung aus im
  Winter“, beide auch aus der Stromausfall-Uhr erreichbar; die Suche findet
  jetzt auch Erste-Hilfe-Anleitungen, etwa über „Kopfschmerz“ oder „Grill“
  (#483).

### Haushalt

- Aus den Notfallkarten lässt sich ein A4-Bogen mit Karten in
  Scheckkartengröße für Geldbeutel und Kinderjacke drucken, mit Rufnummern
  und bei Erwachsenen auch den Treffpunkten; Anschrift und Geburtsdatum
  werden nur beim Drucken abgefragt und nicht gespeichert (#487).
- „Stimmt das noch?“ führt einmal im Jahr (oder in einem anderen Abstand)
  Karte für Karte durch Personen, Kontakt, Treffpunkte, Warnregion,
  Notgepäck und Ausdruck; Notfallkarten und Notfallplan zeigen, wann sie
  zuletzt geändert und bestätigt wurden (#486).
- Die Stromausfall-Uhr meldet sich, wenn die Zeit von Kühlschrank und
  Gefriergerät um ist, auch ohne Netz und bei geschlossener App; unter
  Android läuft dazu ein stiller Countdown mit, unter Linux ist das nicht
  möglich (#444).
- Auf der Stromausfall-Uhr lassen sich eigene Geräte mit Akku eintragen; sie
  zeigt, bis wann ein Akku laut Anleitung reicht und was dann vereinbart
  ist, und meldet sich vorher, ohne das Gerät zu nennen. Die Liste bleibt
  auf dem Gerät und in seiner Sicherung (#488).

### Datensicherung

- Wer das Teilen-Blatt ohne Auswahl schließt, bekommt keine „Letzte
  Datensicherung: heute“ mehr, sondern den Hinweis, dass keine
  Datensicherung gespeichert wurde (#495).
- Reicht der Speicher zum Zurückholen einer automatischen Sicherung nicht,
  bleibt alles, wie es war, und die App nennt den Grund; bisher konnte
  danach ein leerer Haushalt erscheinen (#497).
- Ein Stromausfall beim Speichern kostet unter Windows und Linux nicht mehr
  den Haushalt; fehlt das Profil und liegen die Einträge noch auf dem Gerät,
  bietet die Einrichtung sie auf allen Geräten zur Übernahme an (#480).
- Eine Sicherung mit vielen Fotos ist etwa dreimal so schnell geschrieben
  und wiederhergestellt, und der Bildschirm bleibt so lange an (#501).

### Windows und Linux

- Der mitgeführte Datenordner behält Haushalt und Einstellungen, wenn die
  Einstellungsdatei beschädigt oder kurz nicht lesbar ist; bisher startete
  die App dann leer und überschrieb sie (#496).

## 3.1.0 – 2026-12-15

### Übergabe zwischen Geräten

- Konnte das zeigende Gerät eine Übergabe nicht abschließen, etwa wegen
  eines alten Vorratseintrags mit ungültiger Zahl, übernahm es zuerst die
  Daten des anderen Geräts, zeigte selbst nichts an, und das filmende Gerät
  meldete „Die Bilder passen nicht zusammen“, bei jedem Versuch wieder.
  Jetzt übernimmt es in diesem Fall nichts, nennt auf seinem Bildschirm den
  Eintrag, der korrigiert werden muss, und das andere Gerät sagt, dass der
  Grund dort steht (#352).
- Beim Zeigen und beim Abfilmen bleibt der Bildschirm jetzt an, bis man den
  Bildschirm verlässt. Bisher schaltete er sich nach der üblichen Sperrzeit
  ab, und bei einem großen Vorrat, der über die Bilderfolge eine Minute und
  länger braucht, brach die Übertragung damit ab (#352).
- Wer beim Abfilmen eines anderen Haushalts „Zusammenführen“ wählte und die
  Übergabe dann scheiterte, etwa weil das andere Gerät nicht erreichbar war,
  blieb trotzdem in den anderen Haushalt umgezogen, ohne dessen Daten, und
  ein gemeinsamer Ordner meldete danach einen anderen Haushalt. Jetzt bleibt
  das Gerät in diesem Fall in seinem eigenen Haushalt, mit allen Einträgen
  und Einstellungen wie vorher (#352).
- Ist das andere Gerät nicht erreichbar, nennt die Meldung jetzt Gäste-,
  Hotel- und Campingplatz-WLANs, die Geräte oft voneinander trennen, und den
  Weg über die Bilderfolge ohne Netz. Außerdem klappt die Übergabe jetzt
  auch, wenn zwei Geräte nur per Kabel verbunden sind oder ein Router keine
  Adressen verteilt (#352).

### Stromausfall

- Wer den Beginn eines Stromausfalls nachträglich korrigiert, wählt jetzt
  zuerst den Tag und dann die Uhrzeit. Bisher nahm die App den Tag selbst an
  und konnte so den falschen treffen: Ein Ausfall seit Samstagabend, am
  Sonntagabend korrigiert, lief dann erst eine halbe Stunde, und die Karte
  nannte Restzeit für einen längst verdorbenen Kühlschrank. „Läuft seit“
  nennt jetzt immer auch den Tag (#310).
- Solange niemand angegeben hat, wie voll das Gefriergerät ist, rechnet die
  Stromausfall-Uhr jetzt vorsichtshalber mit einem halb vollen Gerät (etwa
  24 Stunden) statt stillschweigend mit einem vollen (48 Stunden), und die
  Karte des Gefriergeräts sagt, womit gerechnet wird. Bisher stand ein halb
  leeres Gerät nach 26 Stunden noch auf „22 Std.“, obwohl das Aufgetaute
  schon wegmusste (#310).

### Warnungen

- Fiel die Abfrage des eigenen Kreises einmal aus, blieb eine Warnung, die
  auch für einen gefolgten Ort galt, diesem Ort zugeordnet, oft wochenlang.
  Wurde der Ort danach entfernt oder der eigene Kreis korrigiert, stand eine
  schwere Warnung für den eigenen Kreis nicht mehr im Banner. Jetzt holt der
  eigene Kreis die Warnung beim nächsten Abruf zurück, ohne sie noch einmal
  zu melden (#461).
- Unter Android konnte dieselbe neue Warnung zweimal mit Ton kommen, wenn
  der Abruf in der geöffneten App und der Hintergrundabruf zur selben Zeit
  liefen, bei extremen Warnungen auch durch „Nicht stören“. Jetzt meldet nur
  einer der beiden Abrufe die Warnung (#463).
- Eine Warnung, für die die Quelle keine Stufe angibt, stand als „Gering“ in
  der App und wurde nie gemeldet, etwa eine Hochwasser-Vorwarnung an der
  Weißen Elster. Sie zählt jetzt wie eine mäßige Warnung, wird also gemeldet
  und mit ihr eingeordnet, und heißt „Stufe nicht angegeben“ (#308).
- Abgelaufene Warnungen für Orte, denen der Haushalt nicht folgt, löscht die
  App jetzt nach einem Tag statt nach 30 Tagen; die eigenen bleiben 30 Tage
  im Verlauf. Dazu sucht die Datenbank Warnungen nach Ablauf und Datum über
  einen Index. Abruf, Banner und Liste bleiben dadurch auch nach Wochen mit
  vielen Wetterwarnungen schnell (#301).

### Medikamente

- Wer für ein Medikament in täglichem Gebrauch eine neue Packung mit
  derselben Stückzahl wie beim letzten Mal einträgt, startet damit jetzt
  eine neue Zählung. Bisher blieb die alte Zählung stehen: Das Medikament
  zeigte weiter 0 Tage Reichweite, blieb auf der Einkaufsliste, und die
  Erinnerung an das nächste Rezept kam nicht (#471).

### Vorrat

- Ein im Formular entfernter Strichcode bleibt jetzt entfernt. Bisher stand
  er nach dem Speichern wieder am Artikel, und „Per Scan abbuchen“ bot nach
  einem Fehlscan weiter den falschen Artikel an (#473).
- Wer im Abbuchen-Dialog den vorgeschlagenen Rest in Packungen bestätigt,
  bucht jetzt genau den Rest ab. Bisher lehnte der Dialog seinen eigenen,
  aufgerundeten Vorschlag als mehr als den Bestand ab (etwa „0,703“ Glas bei
  260 g), oder ein abgerundeter Vorschlag ließ einen Krümel stehen, für den
  weiter Ablauf-Erinnerungen kamen (#472).

### Zahleneingabe

- Auf Deutsch und Spanisch wird eine Zahl mit Tausenderpunkt wie „1.500“
  jetzt mit einem Hinweis abgewiesen, statt sie als 1,5 zu lesen. Bisher
  wurde etwa ein Verbraucher mit 1.500 Wh/h als 1,5 Wh/h gespeichert, und
  der Energieplan zeigte eine tausendfach zu lange Laufzeit; ebenso Gas in
  Gramm, Preise im Hausrat und Mengen im Vorrat. Wasser in „litres“, „cl“,
  „dl“ oder „L.“ zählt jetzt im Vorrats-Rechner mit, und die spanischen
  Einheiten gramo, kilo, mililitro und litro werden angenommen (#323).

### Daten und Speicher

- Stand die Uhr einmal vor (von Hand verstellt oder ein mitgeführter Ordner
  an einem Rechner mit falscher Uhr), legte die App keine tägliche Kopie der
  Datenbank mehr an, bis die echte Zeit den Stempel der Kopie eingeholt
  hatte. Eine Kopie, deren Zeitstempel mehr als einen Tag in der Zukunft
  liegt, zählt jetzt nicht mehr und wird mit der nächsten Kopie entfernt
  (#474).
- Die tägliche Kopie der Datenbank wurde nur angeboten, wenn die
  Einstellungen unlesbar waren, nicht wenn die Datenbank selbst beschädigt
  war; dann zeigte jeder Bereich seinen eigenen Fehler. Eine Datenbank, die
  sich nicht öffnen lässt, führt jetzt zur Seite „Der Haushalt lässt sich
  gerade nicht laden“ mit dem Angebot der Kopie. Ist die Datenbank in
  Ordnung, bietet die App keine Kopie mehr an, die sie samt den Änderungen
  seit der Kopie beiseiteschieben würde (#316).
- Geteilte Datensicherungen, als GPX oder KML exportierte Treffpunkte und
  geteilte Einkaufslisten blieben für immer im temporären Ordner liegen, die
  Treffpunkte unverschlüsselt und auch nach „Haushalt löschen“; auf iPhone
  und Android ebenso die unverschlüsselte Kopie jedes ausgewählten Fotos.
  Jetzt räumt der nächste Start diese Dateien auf, „Haushalt löschen“
  sofort, und Fotokopien werden gleich nach dem Einlesen gelöscht.
  Teildateien abgebrochener Archiv-Downloads, die 30 Tage nicht
  weitergeladen wurden, entfernt die App beim Start, denn Kiwix-Archive
  erscheinen monatlich unter neuem Namen und lassen sich dann nicht mehr
  fortsetzen (#325).
- Lief beim Herunterladen eines Archivs oder einer Offline-Karte der
  Speicher voll oder verschwand das Laufwerk, blieb die Anzeige stehen,
  „Abbrechen“ reagierte nicht und jeder weitere Download galt als schon
  laufend, bis die App neu startete. Jetzt endet der Download sofort mit der
  Meldung, dass kein Platz mehr ist; ein Datenträgerfehler heißt nicht mehr
  „Datei unlesbar“. Ein Suchindex, der wegen eines vollen oder fehlenden
  Laufwerks nicht weiterkommt, bleibt nicht mehr auf „läuft“ stehen, sondern
  gilt als angehalten und lässt sich fortsetzen (#340).

### Gemeinsamer Ordner

- Jeder Abgleich, auch einer ohne Neuigkeiten, schrieb alle zwei Minuten
  eine Probedatei in den gemeinsamen Ordner und weckte damit den
  Cloud-Dienst auf allen Geräten; außerdem speicherte er jedes Mal die
  Einstellungen neu, unter Windows und Linux durch Neuschreiben der ganzen
  Einstellungsdatei, die ein Stromausfall in diesem Moment beschädigen
  konnte. Jetzt prüft die App den Ordner nur beim ersten Abgleich und nach
  einem Fehler, speichert die Einstellungen nur bei einer Änderung und liest
  für die Fotolisten nur Einträge mit Foto (#317).

### iPhone und iPad

- Wer das Sperrbildschirm-Bild der Notfallkarte im Teilen-Menü mit „Bild
  sichern“ in den Fotos ablegt, wird jetzt um Erlaubnis gefragt; vorher
  fehlte der Text, den iOS dafür verlangt, und die App konnte an dieser
  Stelle beendet werden (#459).
- „Geräte im lokalen Netz“ fand auf iPhone und iPad nie ein Gerät, weil iOS
  die dafür nötigen Rundsendungen ohne eine besondere Berechtigung von Apple
  stumm verwirft. Der Eintrag ist dort jetzt ausgeblendet; die Übergabe per
  QR-Code funktioniert weiter wie bisher (#462).

### Einstellungen

- Die Unterzeile von „Über PreppSuite“ nennt jetzt auch den Datenschutz. In
  der Fassung aus dem App Store verspricht sie keine „Unterstützung“ mehr,
  die es dort nicht gibt (#464).

### App-Sperre

- Wer die App-Sperre einschaltet, muss die gerade zweimal eingegebene
  Passphrase nicht sofort ein drittes Mal eingeben. Die Einstellungen
  bleiben mit der Bestätigung sichtbar, und wie im Hinweis beschrieben wird
  die Passphrase beim Zurückkehren in die App verlangt (#465).

### Bedienbarkeit

- Bei doppelter Schriftgröße läuft der Hinweis „Dieses Gerät kann nicht
  anrufen“ nicht mehr über den Bildschirm hinaus, und die Nummer steht jetzt
  oben. Auch der Weg zum Treffpunkt lässt sich scrollen, und bei der Zahl
  der Erwachsenen, Kinder und Tiere bricht das Wort nicht mehr mitten durch
  (#344).
- Die Überschriften im Notfall-Bereich (aktuelle Warnungen,
  Offline-Bereitschaft, Offline-Pakete, wichtige Angaben) sind für
  Bildschirmleser jetzt als Überschriften ausgezeichnet, man kann also
  direkt zu ihnen springen (#344).
- Die Schrittnummern in den Erste-Hilfe-Anleitungen, bei Gefahrstoffaustritt
  und beim Einbruchschutz wachsen bei großer Schrift mit und werden nicht
  mehr am Kreisrand abgeschnitten (#344).

### Krisenorganisation

- Im Resilienzplan sagen die Löschknöpfe bei Quellen und Nachbarschaftshilfe
  jetzt, was sie entfernen, auch dem Bildschirmleser. Ein entfernter Eintrag
  lässt sich mit „Rückgängig“ zurückholen (#344).

### Sprache

- „UKW“ heißt im Radio-Empfangsplan auf Englisch und Spanisch jetzt „FM“,
  auch im Briefing und im Notfallordner. Der Strahlungswert wird in der
  eingestellten Sprache vorgelesen, der Link zu MeteoAlarm öffnet die Seite
  in der eingestellten Sprache, und bei einer einzigen Notfallkarte steht „1
  Person“ statt „1 Personen“. Auf Spanisch schließt der Hinweis zu
  Jodtabletten 45-Jährige nicht mehr in beide Gruppen ein (#344).
- Die exportierten Dateien für Ablaufdaten (Kalender), Vorräte (CSV) und
  eigene Orte (GPX/KML) tragen jetzt einen Namen in der eingestellten
  Sprache, wie die PDFs schon bisher (#344).
- Scheitert das Abrufen oder Laden eines Erste-Hilfe-Videopakets, das Öffnen
  eines Artikels oder die Ortssuche beim Kartendownload, sagt die App jetzt
  in der eingestellten Sprache, was los ist, statt englischer
  Fehlermeldungen aus dem Inneren der App (#344).

### Android

- Die Mitteilungskategorien in den Android-Einstellungen (Warnungen, extreme
  Warnungen, ablaufende Vorräte, Fristen, Rezepte, Akkus, Datensicherung,
  Warntag) heißen jetzt in der eingestellten Sprache der App und nicht mehr
  immer deutsch. Die Kategorie der Dokumentfristen trägt nicht mehr den
  Titel der ersten Erinnerung (#344).

### Pegel

- Liefert die Pegelquelle statt Daten eine Webseite, etwa die Anmeldeseite
  eines Hotel-WLANs oder eine Wartungsseite, lud der Pegel-Bildschirm endlos
  und der Aktualisieren-Knopf blieb gesperrt. Jetzt zeigt er den zuletzt
  abgerufenen Wert mit dem Hinweis „Keine Verbindung“, und die Pegelliste
  sagt, dass sie sich nicht laden ließ (#460).

### Strahlung

- Eine Messstelle, deren Wert dauerhaft erhöht blieb, galt nach etwa
  dreieinhalb Tagen als „gewöhnlich für diese Messstelle“, weil der
  Vergleichswert nur die letzte Woche samt der Erhöhung selbst war. Der
  Vergleichswert ist jetzt das Jahr der Messstelle aus den Tagesmitteln des
  BfS, ohne eine noch laufende Erhöhung. Liegt einen ganzen Tag lang jeder
  Stundenwert über dem höchsten Tagesmittel des vergangenen Jahres, zeigt
  die App „Seit einem Tag durchgehend erhöht“ und erklärt, was das BfS dazu
  sagt (#324).

### Datenschutz und Abrufe

- Jede Anfrage der App nennt jetzt Name und Version der App mit der Adresse
  ihres Quelltexts. Bisher schickten einige Abrufe eine feste Kennung
  „PreppSuite/1.0“, die Warnungen, Pegel, Strahlung und andere Messwerte
  dagegen gar keine eigene; ein Dienst, der solche Anfragen ablehnt, hätte
  Warnungen still ausfallen lassen können. Die Datenschutzhinweise
  beschreiben die Kennung (#437).

### Sicherheit und Stabilität

- Fremde Zip-, Tar- und Bilddateien liest die App mit gehärteten
  Bibliotheken, die bei abgeschnittenen oder präparierten Dateien nicht mehr
  über deren Ende hinaus lesen. Unter Android stürzt der Strichcode-Scanner
  nicht mehr ab, wenn er direkt nach dem Öffnen wieder geschlossen wird, und
  die Karte gibt beim Verlassen ihren Speicher frei (#441).

## 3.0.9 – 2026-12-08

### macOS

- Die Mac-App trägt jetzt die Angaben, die der Mac App Store verlangt:
  die Kategorie Dienstprogramme, die Antwort zur Exportkontrolle und ein
  Privacy-Manifest. Wo macOS Apps nach Kategorien ordnet, steht PreppSuite
  jetzt unter den Dienstprogrammen (#457).

## 3.0.8 – 2026-12-04

### Erinnerungen unter Windows

- Unter Windows häuften sich die Erinnerungen: Jeder Start der App und
  jede Änderung plante sie noch einmal dazu, und eine Erinnerung kam so oft,
  wie sie geplant worden war. Ausgeschaltete Erinnerungen und gelöschte
  Vorräte meldeten sich weiter. Jetzt ist jede Erinnerung nur einmal
  geplant, und was frühere Fassungen angehäuft haben, räumt der nächste
  Start ab, auch bei ausgeschalteten Mitteilungen (#343).

## 3.0.7 – 2026-12-04

### Warnungen

- Wer in der Übersicht die Zahl der Erwachsenen, Kinder oder Tiere
  änderte, löste mit jedem Tipp einen vollständigen Warnabruf aus, und
  mehrere liefen gleichzeitig. Jetzt ruft die App nur neu ab, wenn sich
  Land, eigene Region oder ein weiterer Ort ändert (#452).

### Speichern und Fehlermeldungen

- Scheitert das Speichern, sagt die App es jetzt auf dem Bildschirm, statt
  so zu tun, als sei alles gesichert: in den Checklisten (Zeile hinzufügen,
  abhaken, neue Liste, kopieren, löschen), in der Nachbarschaft (löschen,
  rückgängig, übernehmen), in den eigenen Dokumenten (hinzufügen,
  entfernen, neu durchsuchen, Ordner und Vorschläge übernehmen oder
  verwerfen, Suchindex leeren), in der Krisenorganisation, beim Hinzufügen eines
  Wissensarchivs, bei der Wahl der Artikelanzeige und der Kartenquelle
  (#435).
- „Kopiert.“ unter „Mein Standort“ erscheint erst, wenn das System die
  Koordinaten wirklich in die Zwischenablage übernommen hat (#435).
- Die Nachbarschaft meldet „gelöscht“ erst, wenn das Angebot wirklich
  gelöscht ist (#435).
- Ein Dokument, dessen Durchsuchen scheitert, bleibt nicht mehr dauerhaft
  auf „wird durchsucht“ stehen, und ein gescheiterter Ordnerimport hält
  seine Fortschrittsanzeige nicht mehr fest (#435).
- Die Krisenorganisation springt nach einem gescheiterten Speichern auf
  den gespeicherten Stand zurück; eine neue Checkliste schließt ihren Dialog
  erst, wenn sie gespeichert ist (#435).

### Nach dem Schließen eines Bildschirms

- Wurde ein Bildschirm geschlossen, während er noch speicherte, konnte die
  App an mehreren Stellen einen Fehler werfen oder einen alten Stand
  behalten: Treffpunkte auf der Karte folgen jetzt dem gespeicherten
  Haushaltsplan, ein importiertes oder entferntes Erste-Hilfe-Videopaket
  und eine gewählte Kartenquelle kommen im Rest der App an (#436).
- Die Tageskopie der Datenbank wird zurückgespielt, auch wenn ihr Angebot
  währenddessen neu aufgebaut wird; vorher scheiterte das still (#436).

## 3.0.6 – 2026-12-03

### Warnorte und Regionalschlüssel

- Der Regionalschlüssel lässt sich in allen drei Feldern (Einrichtung,
  „Meine Region“, „Weitere Orte“) in jeder üblichen Form eingeben: als
  fünfstelliger Kreisschlüssel, als achtstelliger Gemeindeschlüssel oder als
  zwölfstelliger Regionalschlüssel, auch mit Leerzeichen, Punkten oder
  Strichen. Gespeichert wird wie bisher der Kreis (#433).
- Statt einer Nummer lässt sich ein Ortsname tippen: Die App schlägt die
  passenden Orte mit Kreis, Land und Schlüssel vor. Bezirke von Hamburg und
  Ortsteile von Berlin führen auf den Schlüssel der Stadt, etwa
  Hamburg-Harburg auf 02000 (#433).
- Ein Infofeld erklärt den Regionalschlüssel und verlinkt das amtliche
  Gemeindeverzeichnis der Statistischen Ämter, in dem sich jeder Schlüssel
  nachschlagen lässt (#433).
- Die Region Hannover, die StädteRegion Aachen und der Regionalverband
  Saarbrücken tragen wieder ihren eigenen Namen statt den einer Stadt darin
  (#433).
- Die Einrichtung zeigt keine Fehlermeldung mehr, nachdem ein Ort gewählt
  wurde (#433).

## 3.0.5 – 2026-12-01

- Wer den CSV-Import mit „Zurück“ verließ, während er noch schrieb, ließ
  auf dem iPad ein schwarzes Fenster zurück; der Import schließt jetzt nur
  noch seinen eigenen Bildschirm (#430).
- Die Zeile über den Vorratsringen schreibt „1 Kind“, „1 erwachsene
  Person“, „1 Hund“ statt „1 Kinder“, „1 Erwachsene“, „1 Hunde“ (#429).

## 3.0.4 – 2026-12-01

Durchsicht vom 26. November (#388–#412) und Vorbereitung für den App Store
(#172, #313, #315, #341, #342, #354, #419–#428). Die Einzelheiten stehen im
Release-Text auf GitHub; in Stichworten:

- Datenbanken mit ChaCha20-Poly1305 statt AES-256-CBC, einmalige Umstellung
  beim ersten Start (#419).
- Warnungen bei gesperrtem iPhone, Lage nur bei aktuellem Stand als „ruhig“,
  keine doppelten DWD-Meldungen (#388, #394, #395).
- Gesundheitsdaten nur noch in versiegelten gemeinsamen Ordnern (#428).
- Onlinekarte von OpenFreeMap, Offline-Downloads in deren Grenzen (#424,
  #427).
- Neue Bilder in der Ersten Hilfe, Lizenzseite und Datenschutzerklärung in
  der App (#172, #354, #425).
