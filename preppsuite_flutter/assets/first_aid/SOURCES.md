# Herkunft der Erste-Hilfe-Bilder

Die Bilder neben den Erste-Hilfe-Anleitungen stammen nicht aus diesem
Projekt. Sie ersetzen seit Dezember 2026 die selbst angefertigten
Bildtafeln, die bei der Abnahme abgelehnt wurden (#172). Diese Datei hält
für jede Datei fest, woher sie kommt, wer sie gemacht hat, unter welcher
Lizenz sie steht und was mit ihr geschah. Sie liegt neben den Bildern und
wird nicht mit der App ausgeliefert; in der App stehen dieselben Angaben
unter „Lizenzen“ → „Abbildungen Erste Hilfe“
(`assets/licenses/first-aid-images.txt`). Welche Anleitung welches Bild
zeigt und was es beschreibt, steht in
`lib/features/first_aid/application/first_aid_images.dart`.
`test/features/first_aid/first_aid_images_test.dart` hält diese Datei,
die Ordner und die Liste in der App beieinander.

Abgerufen am 01.12.2026, nur lesend, jeweils die Originaldatei:
Wikimedia-Commons-Dateien über `upload.wikimedia.org`, Health Icons aus
dem Repository `resolvetosavelives/healthicons` (Zweig `main`), OpenMoji
aus `hfg-gmuend/openmoji` (Zweig `master`). Die SHA-1 ist die der
Originaldatei; bei Commons stimmt sie mit der überein, die die Dateiseite
nennt.

## Bearbeitung

Nur technisch, nichts am Inhalt:

- Handlungsbilder: auf höchstens 1200 Pixel an der langen Seite
  verkleinert (Pillow, Lanczos), als WebP gespeichert (`cwebp -q 85
  -alpha_q 100 -m 6 -sharp_yuv`). Die stabile Seitenlage ist kleiner als
  1200 Pixel und blieb in ihrer Größe.
- SVG-Vorlagen (Elektroden, Zecke) in ihren eigenen Maßen mit macOS
  AppKit gerastert, dann wie oben.
- Piktogramme: Health-Icons-SVG mit AppKit auf 192 × 192 Pixel
  gerastert, OpenMoji-PNG von 618 auf 192 Pixel verkleinert, beides als
  verlustfreies WebP (`cwebp -lossless -z 9`).

Nichts ist beschnitten, umgefärbt oder beschriftet. Bilder unter CC BY-SA
bleiben so; nur die einfarbigen Health-Icons-Piktogramme (CC0) färbt die
App beim Zeichnen in ihre eigene Farbe, damit sie im dunklen
Erscheinungsbild hell sind.

## Handlungsbilder (`images/`)

| Datei | Anleitung | Original | Urheber | Lizenz | SHA-1 des Originals |
|---|---|---|---|---|---|
| `images/cpr-compressions.webp` | cpr-adult | [File:CPR_10.png](https://commons.wikimedia.org/wiki/File:CPR_10.png), 2134 × 2134 PNG | Francesca Moretti | CC0 1.0 | `d78fdf029c4d1161b9fa302a2bfaec8ba7666227` |
| `images/cpr-hand-position.webp` | cpr-adult | [File:CPR_5.png](https://commons.wikimedia.org/wiki/File:CPR_5.png), 2134 × 2134 PNG | Francesca Moretti | CC0 1.0 | `f2f6f7cee8b5eeb33ed4dfbb28eece78cc385373` |
| `images/aed-device.webp` | aed | [File:AED_1.png](https://commons.wikimedia.org/wiki/File:AED_1.png), 2134 × 2134 PNG | Francesca Moretti | CC0 1.0 | `542e714c34589169cf9fde3e35981247910660da` |
| `images/aed-electrodes.webp` | aed | [File:Defibrilation_electrode_position_svg_hariadhi.svg](https://commons.wikimedia.org/wiki/File:Defibrilation_electrode_position_svg_hariadhi.svg), SVG | Hariadhi | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | `cf2176275df6db4f81629c0624b35d9f5cd6e63d` |
| `images/recovery-position.webp` | recovery-position | [File:People_-_Recovery_position_--_Smart-Servier.png](https://commons.wikimedia.org/wiki/File:People_-_Recovery_position_--_Smart-Servier.png), 911 × 383 PNG | Laboratoires Servier (Servier Medical Art) | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | `c30223d160554634d965130951083963f8f83244` |
| `images/choking.webp` | choking | [File:AbdominalThrust_HeimlichManoeuvre.jpg](https://commons.wikimedia.org/wiki/File:AbdominalThrust_HeimlichManoeuvre.jpg), 2516 × 1828 JPEG | TenarAiuola | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | `dccfd7a224a459206122c4325b75b4e19cb30a0e` |
| `images/nosebleed.webp` | nosebleed | [File:BleedingNose.jpg](https://commons.wikimedia.org/wiki/File:BleedingNose.jpg), 2008 × 1976 JPEG | TenarAiuola | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | `86decd1a7d6b82cb74f60d8480243d335053090d` |
| `images/tick-removal.webp` | tick | [File:Tickremoval.svg](https://commons.wikimedia.org/wiki/File:Tickremoval.svg), SVG | CDC; Vektorfassung Pixelsquid nach Doc James | gemeinfrei (Public domain, PD US HHS CDC) | `e82a39ddbcde3bdd9167013758ce6f99b517f720` |
| `images/stroke-facial-droop.webp` | stroke | [File:Stroke-facial-droop.jpg](https://commons.wikimedia.org/wiki/File:Stroke-facial-droop.jpg), 2362 × 2362 JPEG | Another-anon-artist-234 | CC0 1.0 | `d878d6f64a864d5afcf011446462d40a9658aef7` |
| `images/heart-attack.webp` | heart-attack | [File:HeartAttack.jpg](https://commons.wikimedia.org/wiki/File:HeartAttack.jpg), 1768 × 1312 JPEG | TenarAiuola | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | `6ebd8d75fabf700fabb1c1049d9fcc0394aa21bc` |

CC0 1.0: <https://creativecommons.org/publicdomain/zero/1.0/>

### Gegen den Text geprüft

Jedes Bild ist vor der Aufnahme angesehen und mit den Schritten der
Anleitung in `content/first_aid/de.md` und `en.md` verglichen worden.

- **Herzdruckmassage** (`CPR 10`, `CPR 5`): Arme gestreckt, Schultern
  senkrecht über den Händen, die Hände übereinander auf der Mitte des
  Brustkorbs, von oben gesehen mit verschränkten Fingern quer zum
  Brustbein. Passt zu Schritt 3 und 4.
- **Defibrillator** (`AED 1`): Einschalt- und Schockknopf, auf den
  Elektroden die Klebestellen: rechts unter dem Schlüsselbein, links
  seitlich. Das grüne Kreuz ist das Erste-Hilfe-Zeichen, kein Rotes
  Kreuz. **Elektroden** (Hariadhi): eine unter dem rechten
  Schlüsselbein, eine seitlich unter der linken Achsel, wie Schritt 3.
- **Stabile Seitenlage** (Servier): Seitenlage, Hand unter der Wange,
  oberes Bein in Hüfte und Knie etwa rechtwinklig. Kleine Abweichung:
  der untere Arm liegt gestreckt nach vorn, nicht im Ellbogen nach oben
  angewinkelt wie in Schritt 2. Das widerspricht keinem Schritt; der Text
  bleibt maßgeblich.
- **Ersticken** (TenarAiuola): links Schläge zwischen die Schulterblätter
  bei vorgebeugtem Oberkörper, rechts Oberbauchkompression von hinten mit
  der umgriffenen Faust zwischen Nabel und Brustbein. Schritt 2 und 3.
- **Nasenbluten** (TenarAiuola): Kopf nach vorn geneigt, die Nasenflügel
  werden zusammengedrückt. Im Bild drückt die helfende Person; der Text
  sagt nicht, wer drückt.
- **Zecke** (CDC): Pinzette dicht an der Haut, gerade herausziehen. Wie
  Schritt 1.
- **Schlaganfall**: hängender Mundwinkel auf einer Seite, wie Schritt 1.
- **Herzinfarkt** (TenarAiuola): halb sitzend, von hinten gestützt,
  Oberkörper hoch, wie Schritt 2.

Die Signatur „AMK“ in den drei Bleistiftskizzen gehört zum Bild und
bleibt, wie die Lizenz es verlangt.

## Piktogramme (`pictograms/`)

Alle 192 × 192 Pixel. Health Icons: Urheber Resolve to Save Lives,
Lizenz CC0 1.0 (`LICENSE` des Repositorys: Icons CC0 1.0, Code der
Website MIT). OpenMoji: „OpenMoji – the open-source emoji and icon
project“, Lizenz [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

| Datei | Anleitung | Original | Urheber | Lizenz | SHA-1 des Originals |
|---|---|---|---|---|---|
| `pictograms/phone.webp` | emergency-call | [objects/phone.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/objects/phone.svg) | Health Icons | CC0 1.0 | `43e107681208242b971d928022d9abcc740f2740` |
| `pictograms/ring-buoy.webp` | drowning | [color/618x618/1F6DF.png](https://github.com/hfg-gmuend/openmoji/blob/master/color/618x618/1F6DF.png) | OpenMoji | CC BY-SA 4.0 | `73f313d756551c1a546cd68d27d32555d836a95d` |
| `pictograms/burn.webp` | burns | [conditions/burn.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/conditions/burn.svg) | Health Icons | CC0 1.0 | `4154b915b571c1511d74502953d7865b667cd7ca` |
| `pictograms/sling.webp` | fracture | [devices/sling.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/devices/sling.svg) | Health Icons | CC0 1.0 | `3e4a1c346091fa7c1ca5673b57e6a09484f50fb8` |
| `pictograms/spine.webp` | spinal-injury | [body/spine.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/body/spine.svg) | Health Icons | CC0 1.0 | `592429adf12fd66f18eb88741e482429410ee0b1` |
| `pictograms/head.webp` | head-injury | [body/head.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/body/head.svg) | Health Icons | CC0 1.0 | `ede8b088c36c33d6348b0d5847c6f43bf8464582` |
| `pictograms/bandage-adhesive.webp` | cuts-and-grazes | [objects/bandage-adhesive.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/objects/bandage-adhesive.svg) | Health Icons | CC0 1.0 | `94b7719cf22051ad0338879064d77bdc16d07d7a` |
| `pictograms/mosquito.webp` | insect-bite | [zoonoses/mosquito.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/zoonoses/mosquito.svg) | Health Icons | CC0 1.0 | `17764fd9def27ff70979993f94746683161b99ad` |
| `pictograms/animal-snake.webp` | snakebite | [zoonoses/animal-snake.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/zoonoses/animal-snake.svg) | Health Icons | CC0 1.0 | `c0659f21c434f8e6c645e3702bcee62af5d22244` |
| `pictograms/jellyfish.webp` | jellyfish | [color/618x618/1FABC.png](https://github.com/hfg-gmuend/openmoji/blob/master/color/618x618/1FABC.png) | OpenMoji | CC BY-SA 4.0 | `0edc0ca6bf465e0707a9083f092d561db621c6dd` |
| `pictograms/tooth.webp` | dental-avulsion | [body/tooth.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/body/tooth.svg) | Health Icons | CC0 1.0 | `7634a600e54e8b17797eb28a028515e81c131f49` |
| `pictograms/eye.webp` | flash-eye | [body/eye.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/body/eye.svg) | Health Icons | CC0 1.0 | `8030c1a3896d838154747a15cc3c814ef0674c87` |
| `pictograms/asthma-inhaler.webp` | asthma | [devices/asthma-inhaler.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/devices/asthma-inhaler.svg) | Health Icons | CC0 1.0 | `6347020fe093078f88b5239db385ea8c0299f981` |
| `pictograms/sugar.webp` | hypoglycaemia | [nutrition/sugar.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/nutrition/sugar.svg) | Health Icons | CC0 1.0 | `5cc4816734fda602f53b1b8e6a11523a02577ca4` |
| `pictograms/thermometer.webp` | fever | [devices/thermometer.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/devices/thermometer.svg) | Health Icons | CC0 1.0 | `f50aef1c237d508a606216c0f03bd5db599bb7b7` |
| `pictograms/pregnant.webp` | childbirth | [people/pregnant.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/people/pregnant.svg) | Health Icons | CC0 1.0 | `e3d2657f115495a7278cb755182874b0ae5c24e9` |
| `pictograms/poison.webp` | poisoning | [symbols/poison.svg](https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/symbols/poison.svg) | Health Icons | CC0 1.0 | `127c77e4a98eb289c82ebfd96fb17e407755dc5c` |

Kein Piktogramm trägt ein rotes Kreuz oder einen roten Halbmond; das
Krankenwagen-Emoji ist deshalb nicht dabei. Der Rettungsring ist rot-weiß
gestreift, aber kein Schutzzeichen.

## Bewusst ohne Bild

- **cpr-child:** Kein freies Bild zeigt den Zwei-Daumen-Griff am
  Säugling, den die Anleitung lehrt; die freien Bilder zeigen zwei
  Finger. Die Anleitung bleibt ohne Bild.
- **severe-bleeding:** Keine freie Zeichnung eines Tourniquets; Bilder mit
  Druckpunkten lehren, was die Anleitung nicht lehrt. Es bleibt bei der
  Zeichnung der App.
- **shock:** Das vorgesehene Bild
  ([File:Antishock_body_position.svg](https://commons.wikimedia.org/wiki/File:Antishock_body_position.svg),
  Leotrubach, gemeinfrei) wurde angesehen und **nicht** übernommen: Es
  zeigt die Oberschenkel senkrecht angehoben, die Knie rechtwinklig
  gebeugt und nichts darunter. Die Anleitung legt die Beine etwa 30 cm
  hoch. Das ist eine andere Lagerung.
- Alle übrigen Anleitungen haben weder Handlungsbild noch Piktogramm, die
  zu seelischer Not mit Absicht.

## Offen vor der Einreichung im App Store

**Die CC0-Freigabe der drei Moretti-Bilder ist nicht belegt.** `CPR 10`,
`CPR 5` und `AED 1` hat nicht die Zeichnerin selbst auf Commons
hochgeladen, sondern ein anderes Konto; als Quelle steht dort nur „These
works were created in a joint project to create CPR stickers“, und es gibt
kein VRT-Ticket (Freigabe über das Volunteer Response Team), das die
Freigabe der Urheberin belegt. Vor der Einreichung im App Store muss das
bestätigt werden, am besten schriftlich vom hochladenden Konto oder von
der Zeichnerin selbst. Gelingt das nicht, müssen
`images/cpr-compressions.webp`, `images/cpr-hand-position.webp` und
`images/aed-device.webp` wieder heraus; die Anleitungen fallen dann auf
die Zeichnung der App (cpr-adult) bzw. auf das Elektrodenbild allein
(aed) zurück.

## Zur Lizenz der stabilen Seitenlage

Die Datei auf Commons steht unter CC BY-SA 3.0, so hat Servier sie 2016
veröffentlicht, und so ist sie hier eingetragen. Servier gibt dieselbe
Zeichnung auf smart.servier.com heute unter CC BY 4.0 heraus. Diese
Fassung ist nicht abgerufen und nicht verglichen worden; solange die
Commons-Datei verwendet wird, gilt CC BY-SA 3.0.
