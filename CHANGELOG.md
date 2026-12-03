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
