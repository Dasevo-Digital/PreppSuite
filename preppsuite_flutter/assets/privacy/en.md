# Privacy notes for PreppSuite

As of 28 December 2026

These notes apply to PreppSuite on iPhone and iPad, Android, macOS, Windows and Linux. They describe what the app stores on the device, which services it asks and when, and what those services learn. The German version is the authoritative one.

## Summary

- PreppSuite needs no account, and there is no project server. The app sends no data to whoever provides it.
- Household, supplies, documents, emergency cards, your own places and the settings stay on the device, encrypted wherever the system offers a key store. They only go elsewhere through a backup, a shared folder, a transfer or a share that you start yourself.
- No advertising, no usage measurement, no analytics or tracking services, no automatic crash reports and no push services.
- For warnings, readings, maps, searches and downloads the app asks public services directly from the device. Each of these providers learns the IP address, the time and what was asked for. What that is for each one is listed below.
- Your own position only leaves the device rounded, to about a kilometre. The exception is the heavy rain and flood check: it asks about exactly the point you have checked.

## Controller

The controller is whoever publishes this edition of the app. Name, postal address and e-mail address are in the privacy policy of the entry in the App Store or on Google Play and, for the packages to download, on the page the package comes from. Where this edition of the app knows the address of that policy, "Online version" in the app leads there.

The controller receives no personal data through the app. The device asks the services named below directly. What their operators do with the requests, for example how long they keep logs, is their own responsibility and is set out in their own privacy policies.

## Data on the device

The app stores what you enter: household and people, emergency cards with health details such as blood group, allergies and medication, supplies and possessions with photos and prices, documents and deadlines, checklists, crisis plan, contacts for the sign of life, your own devices in a power cut with their runtime and the agreed next step, your own places and meeting points, and the settings. Added to that are downloaded maps, knowledge archives, language packs and videos, and caches of public data: warnings, readings and search results.

**Encryption.** The app's databases are encrypted with ChaCha20-Poly1305. Databases of older versions that still use AES-256-CBC are converted once at start-up. Photos of supplies and possessions and the private settings (household profile, warning regions, your own places, crisis plan, contacts, your own devices in a power cut, the key of the shared folder) are sealed with AES-256-GCM. The key is kept in the operating system's key store. New installations encrypt from the start; older ones switch over after a backup, in the "Local encryption" card in the settings. This protects the files at rest, not against someone holding the unlocked device. That is what the app lock is for.

**What stays unencrypted.** Without a key, database, photos and private settings are stored in plain text: in the carried edition on a USB stick, because a key in one computer's keychain would not travel with it, on devices without a usable key store, and in an installation that is waiting to be recovered. Always unencrypted are language, colour scheme and notification switches, the caches of public data, and maps, knowledge archives and the emergency points kept with the offline map, because they are public data. On macOS only the signed packages from version 3.0.3 on keep a key in the keychain. An older installation that is still unencrypted says so in the "Local encryption" card and switches over there.

**Copies on the device.** Once a day the app makes a copy of the household database in its own folder, encrypted like the database itself; the last seven are kept. The home screen widget only receives the two lamps of the overview and the time of the last poll. The error log (64 KB at most, the oldest entries drop out) holds errors and where in the program they happened, but no household data. It only leaves the device if you copy or share it yourself.

**Backups.** A backup is a file you create and store yourself. Household, settings, photos and your own documents are encrypted in it with a passphrase you choose. Maps and knowledge archives are in it in plain text, because they are public data; which ones they are is stated only in the encrypted part. Android's cloud backup is switched off for the app. On iOS, databases, photos and large downloads are excluded from the device backup.

**Shared folder.** If you connect devices through a shared folder, for example via Nextcloud, Syncthing, iCloud Drive or Dropbox, each device writes its data as a file into that folder. An encrypted folder seals these files with a key derived from a shared passphrase (Argon2id, AES-256-GCM); a household with local encryption switched on creates new folders encrypted. Only an encrypted folder also receives the photos of supplies and possessions, each sealed on its own and under a name that does not reveal which picture it is. The same goes for health details: the emergency cards and the medicines somebody takes (with a daily amount, an assigned person or a prescription reminder). It also goes for two exact places: the result of the heavy rain and flood check with its coordinates and address, and the place for the daylight display. An unencrypted folder receives none of this; it stays on the devices until the folder is encrypted, and what an older version of the app still writes there is not taken in. An unencrypted folder can be read by the folder's provider. The service behind the folder is not run by PreppSuite; it can store connection data and the files, and the number and size of the photo files roughly show how many photos a household has. The passphrase has to reach every device by a separate, secure route. Your own places, the coordinates of meeting points and the list of your own devices in a power cut do not go through the folder.

**Transfer without a network.** This transfer connects two devices on the same local network or through a sequence of QR codes. On the local network the sending device announces itself with a short, anonymous message; the QR code on screen holds the address and the key, and the household goes encrypted directly from device to device. On a foreign or shared network, keep the code out of sight and end the transfer afterwards.

**Sharing, printing, messages.** PDFs, emergency cards, offers to the neighbourhood and the error log are made on the device. They only go where you send them yourself through the share sheet, the print dialogue or the clipboard. A sign of life is prepared in the phone's SMS app and only sent when you tap send yourself; it contains the position only if you add it. Emergency calls are dialled by the phone app. The app asks for the address and date of birth on the cards for wallet and jacket only when printing; they are on the printout and are not stored.

## Network connections

All requests go over HTTPS directly from the device to the service concerned. Each provider learns the IP address, the time and what was asked for, and, in the user agent, the app's name and version with the address of its source code (`PreppSuite/<version> (+https://github.com/Dasevo-Digital/PreppSuite)`). That name is the same on every device running the same version and says nothing about the device or the person. What is sent beyond the IP address is stated for each service.

### Without any action of yours

**Warnings.** At start-up, every 15 minutes while the app is open, and on request through the refresh button, the app asks the Federal Office of Civil Protection and Disaster Assistance (`warnung.bund.de`) and MeteoAlarm (`feeds.meteoalarm.org`). On Android this also happens in the background through WorkManager, at most every 15 minutes; on iOS in background app refresh, whenever the system allows it. Computers running macOS, Windows or Linux only ask while the app is running. The BBK receives requests for the nationwide warning lists, the district keys of your own and the additionally chosen regions, and the identifiers of warnings whose text the app fetches. The district keys show which districts someone is interested in. MeteoAlarm only receives the country. In Sweden the app also asks Krisinformation.se (`api.krisinformation.se`) for the warnings to the public (VMA), always for the whole country; the service does not learn which county you chose.

**Points for the offline map.** When an offline map is taken into use, the app loads all defibrillators and emergency points in its area once, and again every 60 days. For that the box of the map goes to QLever at the University of Freiburg (`qlever.dev`) and, as a fallback, to Overpass (see below): the map's area, not your position. The points are deleted when no offline map is chosen any more or another one takes its place.

### When a screen is opened

**Online map.** Without an offline map, or when the online map is chosen, the map loads the sections shown as tiles from OpenFreeMap (`tiles.openfreemap.org`). The provider sees which areas are viewed at which zoom.

**Outlook from the weather service.** If a German region is set, the Warnings tab fetches the written outlook for that state from the German Meteorological Service (`opendata.dwd.de`) when it is opened, at most once an hour. What is sent is the name of the state, in Bavaria its northern or southern half. The last text stays encrypted on the device, for the day without a network.

**Readings.** The pages for water levels, forest fire danger, air quality, radioactivity and motorways fetch the value for the chosen station or road when opened, and the list of stations while choosing one: the Federal Waterways and Shipping Administration (`www.pegelonline.wsv.de`), the German Meteorological Service (`opendata.dwd.de`), the German Environment Agency (`luftdaten.umweltbundesamt.de`), the Federal Office for Radiation Protection (`www.imis.bfs.de`) and Autobahn GmbH (`verkehr.autobahn.de`). What is sent is the identifier of the station or the number of the motorway, not the position. You choose the station yourself from the list.

**Knowledge library.** The list of Kiwix archives and their cover pictures come from `opds.library.kiwix.org`; language and search term are sent.

**Translator.** When language packs are missing, the app asks Mozilla for the list of translation models (`firefox.settings.services.mozilla.com`). Nothing is sent beyond the request itself.

### On explicit action

**Place search.** A place or postcode you type goes to OpenStreetMap's Nominatim (`nominatim.openstreetmap.org`). When the app is to determine the federal state for your position or for a checked point, it sends Nominatim the coordinates rounded to two decimal places, which is about a kilometre.

**Shelters.** The shelter search asks Overpass (`overpass-api.de`, `overpass.private.coffee`, `overpass.kumi.systems`) and WWBOTA (`api.wwbota.org`) about a search area. Its centre is first placed on a grid of 0.01 degrees, about 1.1 by 0.7 kilometres, so the request reveals the grid square, not the position. The results of up to ten search areas stay on the device for a week.

**Defibrillators and emergency points.** The search for defibrillators, emergency wells, help points and sirens asks `overpass-api.de` first, then QLever (`qlever.dev`), then the two other Overpass servers, each time with a circle around the same grid point. The last search stays encrypted on the device, for the day without a network. With an offline map the search still asks for the current state and shows the stored points until an answer arrives.

**Official registers.** The app loads Switzerland's emergency meeting points (`data.geo.admin.ch`, the federal geodata portal) and Norway's public shelters (`data-api.dsb.no`, the Norwegian Directorate for Civil Protection) only when you tap "Load register" or "Load again" at the emergency points or the shelters. The request is always for the whole country, never for a place. The register stays on the device unencrypted until you remove it there: it is a public list and says nothing about what you look for.

**Heavy rain and floods.** This check sends the exact coordinates of the checked point, your position or an address you enter, because the hazard maps apply to individual plots. They go to the Federal Agency for Cartography and Geodesy (`sgx.geodatenzentrum.de`, the point and 16 points within 25 metres), in Lower Saxony, Bavaria and North Rhine-Westphalia to the state (`www.umweltkarten-niedersachsen.de`, `www.lfu.bayern.de`, `www.wms.nrw.de`), and in the other states and as a fallback to the Federal Institute of Hydrology (`geoportal.bafg.de`). The app stores the result on the device. It only reaches the household's other devices through an encrypted shared folder, through "Transfer without a network" or with a backup.

**Map download.** An offline map is loaded from OpenFreeMap (`tiles.openfreemap.org`) or, if you enter a key of your own, from MapTiler (`api.maptiler.com`). The provider sees the chosen area and, in the User-Agent, the app's name and version with the address of its source code, as OpenFreeMap's terms ask; MapTiler also receives the key.

**Knowledge archives.** A ZIM archive comes from Kiwix's download server (`download.kiwix.org`), which forwards to a mirror nearby. Both see which file is loaded. The app then shows articles through a helper server that can only be reached on the device itself (`127.0.0.1`). It loads no content or scripts from the network for that; a link out of an archive only opens in the browser when tapped. Which articles somebody has read is not meant to stay on the device: the system's browser component that shows an article may not store it. On Windows it keeps a history of its own all the same; the app deletes that folder at every start. What earlier versions left there is deleted once after the update, and also with "Delete household and local data". On Linux the app has drawn articles itself since version 3.0.4 and stores nothing of them; what the browser component stored there before is not deleted.

**Language packs.** The models for the translator come from Mozilla (`firefox-settings-attachments.cdn.mozilla.net` or the server Mozilla's list names). Translation then happens on the device. On Android, to read text on photos in further languages, the app loads their recognition data from GitHub (`raw.githubusercontent.com`).

**Product search.** A scanned or typed barcode goes to Open Food Facts (`world.openfoodfacts.org`). Quantities and other household data are not sent.

**First aid videos.** A video pack comes from the address you enter yourself, or from a file. The operator of that address sees which files are loaded.

**Links.** Some buttons open a web page in the browser or a place in the system's maps app: the source of a warning (`warnung.bund.de`, `meteoalarm.org`, `krisinformation.se`), outside Germany the country's official warning service (`warnungen.at-alert.at`, `be-alert.be`, `alert.swiss`, `brs.dk`, `proteccioncivil.es`, `112.fi`, `fr-alert.gouv.fr`, `gov.uk`, `it-alert.gov.it`, `lu-alert.lu`, `nl-alert.nl`, `nodvarsel.no`, `prociv.gov.pt`, `krisinformation.se`), OpenStreetMap (`www.openstreetmap.org`), Apple Maps (`maps.apple.com`), the public broadcasters (`ndr.de`, `wdr.de`, `br.de`, `swr.de`, `hr.de`, `mdr.de`, `rbb-online.de`, `sr.de`, `radiobremen.de`, `deutschlandfunk.de`), the Federal Network Agency (`bundesnetzagentur.de`), the DARC amateur radio club (`darc.de`), the European Resuscitation Council (`erc.edu`), the federal food preparedness portal (`ernaehrungsvorsorge.de`) and the municipality directory of the Federal and State Statistical Offices (`statistikportal.de`). For a defibrillator or emergency point its position goes along, not yours. From the moment it opens, the terms of the browser, maps app and web page apply.

### Services outside the EU

The German authorities' services are in Germany, those of the two official registers in Switzerland and Norway. Mozilla and GitHub are companies in the USA, MapTiler is based in Switzerland, and Kiwix's mirrors are in various countries. Other providers may also use delivery networks outside the EU. These services receive only what the request in question needs.

## Permissions

- **Location**, only while in use: determine the federal state, find shelters, defibrillators and emergency points, show the position for an emergency call or a sign of life, show the way to the meeting point and check for heavy rain. The app asks the system's location service, on Android its own location service and not Google Play services.
- **Camera**: read barcodes and QR codes and photograph supplies or text. Recognition happens on the device, on Android without Google ML Kit.
- **Photos**: attach a picture to a supply item or a possession, or translate the text on a photo.
- **Local network**: "Transfer without a network".
- **Notifications**: warnings and reminders, for example of expiry dates, deadlines and backups. All notifications are created on the device; there are no push messages through a server.
- **Alarms**, only if you ask for one: the blackout clock can set an alarm for a device of your own. On iPhone and iPad (iOS 26 or later) the system sets it and asks for permission first. On Android the device's clock app is given only the time and a text that does not name the device.
- **Face ID, Touch ID or fingerprint**: unlock the app lock, if you switch that on. The app only learns whether the system recognised the person.
- **Background app refresh** on iOS and **start after reboot** on Android: fetch warnings in the background and schedule reminders again after a restart.

Every permission can be withdrawn in the system settings. The other parts of the app keep working.

## Legal bases

What is entered in the app is processed by the app on the device to provide the functions you want. Storing and reading on the device are strictly necessary for that (section 25 (2) no. 2 TDDDG). The requests to the services named above are made to provide a function you call up or have set up in the app (Art. 6 (1) (b) GDPR). Where the app asks without any action of yours, for warnings and the points for the offline map, there is in addition the legitimate interest of warning of dangers in time and finding help even without a network (Art. 6 (1) (f) GDPR). Health details and other household data go to none of these services.

## Retention and deletion

Data on the device stays until you delete it in the app or choose "Delete household and local data". After "Delete household and local data", downloaded maps, archives and other packages stay, as do the document files themselves and how the app is set up, such as language, appearance and app lock. The app deletes expired warnings 30 days after they ended, shelter search results after a week and the daily copies after seven days. Copies in backups, shared folders and their cloud histories are yours to remove. How long the services named above keep their logs is up to them.

**Removing the app.** On iPhone, iPad and Android, removing the app also removes household, downloads and settings; files in folders you chose yourself stay. On Mac, Windows and Linux the data stays where it is. There, choose "Delete household and local data" first, and after removing the app delete its folders: `~/Library/Containers/de.dasevo.preppsuite` on the Mac, `%APPDATA%\de.dasevo\preppsuite` on Windows, `~/.local/share/de.dasevo.preppsuite` and `~/.cache/de.dasevo.preppsuite` on Linux. Unless you chose another place, downloaded maps and archives are there in the folder "PreppSuite" under Downloads. With the carried edition, the data is in the folder "PreppSuite-Daten" on the drive, including parts of the map you looked at and files you share. Versions up to 3.3.0 put these on the computer they ran on; the app removes them when it is started there again.

## Your rights

You have the rights of access, rectification, erasure, restriction of processing, data portability and objection towards the controller (Art. 15 to 21 GDPR). As the controller receives no data through the app, it can usually only tell you that it holds none; the data on the device is in your own hands. Requests to the services named above go to their operators. You also have the right to lodge a complaint with a data protection supervisory authority (Art. 77 GDPR), for example the one where you live.

Nobody is obliged to provide any data: the app works without an account, and what works without a network also works without the services named above. There is no automated decision-making within the meaning of Art. 22 GDPR.

## Changes

If what the app stores or which services it asks changes, these notes are updated with the app. The app always shows the version that belongs to it.
