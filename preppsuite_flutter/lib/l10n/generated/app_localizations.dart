import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @airQualityEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Particulates, ozone and nitrogen dioxide at a station near you.'**
  String get airQualityEntryHint;

  /// No description provided for @airQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Air quality'**
  String get airQualityTitle;

  /// No description provided for @airQualityNoneChosen.
  ///
  /// In en, this message translates to:
  /// **'No station chosen yet'**
  String get airQualityNoneChosen;

  /// No description provided for @airQualityChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a station'**
  String get airQualityChoose;

  /// No description provided for @airQualityChange.
  ///
  /// In en, this message translates to:
  /// **'Another station'**
  String get airQualityChange;

  /// No description provided for @airQualityRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get airQualityRefresh;

  /// No description provided for @airQualitySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Place, station or state'**
  String get airQualitySearchHint;

  /// No description provided for @airQualitySearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No station found.'**
  String get airQualitySearchEmpty;

  /// No description provided for @airQualityLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The readings cannot be reached right now.'**
  String get airQualityLoadFailed;

  /// No description provided for @airQualityOffline.
  ///
  /// In en, this message translates to:
  /// **'Last stored reading — fetching just failed.'**
  String get airQualityOffline;

  /// No description provided for @airQualityStale.
  ///
  /// In en, this message translates to:
  /// **'This reading is over three hours old. The station is not reporting at the moment.'**
  String get airQualityStale;

  /// No description provided for @airQualityIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Not every pollutant this station measures reported this hour. The class covers what did.'**
  String get airQualityIncomplete;

  /// No description provided for @airQualityComponents.
  ///
  /// In en, this message translates to:
  /// **'Individual pollutants'**
  String get airQualityComponents;

  /// No description provided for @airQualityLeading.
  ///
  /// In en, this message translates to:
  /// **'Decisive: {code} at {value} {unit}'**
  String airQualityLeading(String code, String value, String unit);

  /// No description provided for @airQualitySpan.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String airQualitySpan(String min, String max);

  /// No description provided for @airQualityMeasuredAt.
  ///
  /// In en, this message translates to:
  /// **'Measured on {when}'**
  String airQualityMeasuredAt(String when);

  /// No description provided for @airQualityVeryGood.
  ///
  /// In en, this message translates to:
  /// **'Very good'**
  String get airQualityVeryGood;

  /// No description provided for @airQualityGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get airQualityGood;

  /// No description provided for @airQualityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get airQualityModerate;

  /// No description provided for @airQualityPoor.
  ///
  /// In en, this message translates to:
  /// **'Poor'**
  String get airQualityPoor;

  /// No description provided for @airQualityVeryPoor.
  ///
  /// In en, this message translates to:
  /// **'Very poor'**
  String get airQualityVeryPoor;

  /// No description provided for @airQualityUnknown.
  ///
  /// In en, this message translates to:
  /// **'No class'**
  String get airQualityUnknown;

  /// No description provided for @airQualityNoWarning.
  ///
  /// In en, this message translates to:
  /// **'This is a measurement, not a warning. If something is actually being warned about, the warning arrives through this app\'s warning list.'**
  String get airQualityNoWarning;

  /// No description provided for @airQualityAdvice.
  ///
  /// In en, this message translates to:
  /// **'What the UBA recommends at each class is published by the UBA itself. This app gives no health advice of its own.'**
  String get airQualityAdvice;

  /// No description provided for @airQualitySource.
  ///
  /// In en, this message translates to:
  /// **'Source: Umweltbundesamt air quality index. The classification and thresholds are the UBA\'s.'**
  String get airQualitySource;

  /// No description provided for @roadClosureTitle.
  ///
  /// In en, this message translates to:
  /// **'Motorway closures'**
  String get roadClosureTitle;

  /// No description provided for @roadClosureEntryHint.
  ///
  /// In en, this message translates to:
  /// **'What is shut on the motorways you watch.'**
  String get roadClosureEntryHint;

  /// No description provided for @roadClosureNoneChosen.
  ///
  /// In en, this message translates to:
  /// **'No motorway chosen yet'**
  String get roadClosureNoneChosen;

  /// No description provided for @roadClosureWhy.
  ///
  /// In en, this message translates to:
  /// **'When a region has to be left, “which way is open” is a more concrete question than any checklist. The service answers per road — so the roads that matter are named once.'**
  String get roadClosureWhy;

  /// No description provided for @roadClosureChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose motorways'**
  String get roadClosureChoose;

  /// No description provided for @roadClosureChange.
  ///
  /// In en, this message translates to:
  /// **'Change the selection'**
  String get roadClosureChange;

  /// No description provided for @roadClosureDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get roadClosureDone;

  /// No description provided for @roadClosureRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get roadClosureRefresh;

  /// No description provided for @roadClosureLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The traffic reports cannot be reached right now.'**
  String get roadClosureLoadFailed;

  /// No description provided for @roadClosureSilent.
  ///
  /// In en, this message translates to:
  /// **'No answer for {roads}. What is closed there is not listed here.'**
  String roadClosureSilent(String roads);

  /// No description provided for @roadClosureNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get roadClosureNow;

  /// No description provided for @roadClosureNothingNow.
  ///
  /// In en, this message translates to:
  /// **'No closure and no warning at the moment.'**
  String get roadClosureNothingNow;

  /// No description provided for @roadClosureLater.
  ///
  /// In en, this message translates to:
  /// **'Announced'**
  String get roadClosureLater;

  /// No description provided for @roadClosureBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get roadClosureBlocked;

  /// No description provided for @roadClosureFrom.
  ///
  /// In en, this message translates to:
  /// **'From {when}'**
  String roadClosureFrom(String when);

  /// No description provided for @roadClosureSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Autobahn GmbH des Bundes open traffic data. Roadworks that block nothing are not listed.'**
  String get roadClosureSource;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite'**
  String get appTitle;

  /// No description provided for @householdNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Household name'**
  String get householdNameLabel;

  /// No description provided for @countryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countryLabel;

  /// No description provided for @regionKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Regional key (optional)'**
  String get regionKeyLabel;

  /// No description provided for @regionKeyHelper.
  ///
  /// In en, this message translates to:
  /// **'Germany only, for more precise warnings. Type a place and pick it, or enter the key; not a postcode.'**
  String get regionKeyHelper;

  /// No description provided for @swedishCountyLabel.
  ///
  /// In en, this message translates to:
  /// **'County (län, optional)'**
  String get swedishCountyLabel;

  /// No description provided for @swedishCountyHelper.
  ///
  /// In en, this message translates to:
  /// **'Without a choice, the VMA for all of Sweden count.'**
  String get swedishCountyHelper;

  /// No description provided for @swedishCountyAll.
  ///
  /// In en, this message translates to:
  /// **'All of Sweden'**
  String get swedishCountyAll;

  /// No description provided for @regionKeyUnknown.
  ///
  /// In en, this message translates to:
  /// **'No district has this key. Enter the regional key, not a postcode.'**
  String get regionKeyUnknown;

  /// No description provided for @regionKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Place or key, e.g. Braunschweig or 03101'**
  String get regionKeyHint;

  /// No description provided for @regionKeyPickSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Tap a place in the list or enter the key.'**
  String get regionKeyPickSuggestion;

  /// No description provided for @regionSearchPick.
  ///
  /// In en, this message translates to:
  /// **'Tap a place to fill in its key:'**
  String get regionSearchPick;

  /// No description provided for @regionSearchNone.
  ///
  /// In en, this message translates to:
  /// **'No place of this name found. Try another spelling or enter the key.'**
  String get regionSearchNone;

  /// Read aloud for a suggested place that lies in a district, e.g. Hamburg-Harburg in Hamburg.
  ///
  /// In en, this message translates to:
  /// **'part of {area}, key {key}'**
  String regionSuggestionPartOf(String area, String key);

  /// Read aloud for a suggested place that is a district itself.
  ///
  /// In en, this message translates to:
  /// **'{area}, key {key}'**
  String regionSuggestionDistrict(String area, String key);

  /// No description provided for @regionKeyInfoButton.
  ///
  /// In en, this message translates to:
  /// **'What is the regional key?'**
  String get regionKeyInfoButton;

  /// No description provided for @regionKeyInfoBody.
  ///
  /// In en, this message translates to:
  /// **'Every municipality in Germany has an official key: 12 digits as the regional key (Regionalschlüssel), 8 as the municipality key (Gemeindeschlüssel). The first five digits are the district, and warnings go by the district alone. The boroughs of Hamburg and Berlin have their city\'s key: Hamburg 02000, Berlin 11000. So Hamburg-Harburg is 02000; the district of Harburg in Lower Saxony is a different place (03353).'**
  String get regionKeyInfoBody;

  /// No description provided for @regionKeyInfoRegister.
  ///
  /// In en, this message translates to:
  /// **'Every key is listed in the municipality directory of the Federal and State Statistical Offices. It opens in the browser.'**
  String get regionKeyInfoRegister;

  /// No description provided for @regionKeyRegisterOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not be opened. The address is {address}.'**
  String regionKeyRegisterOpenFailed(String address);

  /// No description provided for @createButton.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get createButton;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get fieldRequired;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'An unexpected error occurred. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check the network and try again.'**
  String get errorNoConnection;

  /// No description provided for @errorArchiveUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The archive could not be read. The file may have moved, or the disk it is on is not attached.'**
  String get errorArchiveUnreadable;

  /// No description provided for @errorFileUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file could not be reached.'**
  String get errorFileUnreadable;

  /// No description provided for @errorDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download stopped. Starting it again picks up where it left off.'**
  String get errorDownloadFailed;

  /// No description provided for @errorDownloadChecksum.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file does not match its publisher\'s checksum, so it is damaged or altered. The app has discarded it.'**
  String get errorDownloadChecksum;

  /// No description provided for @errorDownloadInsecureRedirect.
  ///
  /// In en, this message translates to:
  /// **'The server wanted to send the download on to an unencrypted address. The app does not download from there. Try again later.'**
  String get errorDownloadInsecureRedirect;

  /// No description provided for @errorServiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The service did not answer. That is not on you — try again later.'**
  String get errorServiceUnavailable;

  /// No description provided for @errorDatabase.
  ///
  /// In en, this message translates to:
  /// **'The app\'s database reported a problem. Restarting usually clears it.'**
  String get errorDatabase;

  /// No description provided for @errorDiskFull.
  ///
  /// In en, this message translates to:
  /// **'The disk is full. Free up some space and try again.'**
  String get errorDiskFull;

  /// No description provided for @errorLocalDataLocked.
  ///
  /// In en, this message translates to:
  /// **'The local data is locked. Restart the app and read the notice on the first screen.'**
  String get errorLocalDataLocked;

  /// No description provided for @errorLocalDataBusy.
  ///
  /// In en, this message translates to:
  /// **'The databases are being encrypted. Please wait until that has finished.'**
  String get errorLocalDataBusy;

  /// No description provided for @errorPlatformRefused.
  ///
  /// In en, this message translates to:
  /// **'The system refused. Check in the settings whether PreppSuite has permission for it.'**
  String get errorPlatformRefused;

  /// No description provided for @navInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get navInventory;

  /// No description provided for @navHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household'**
  String get navHousehold;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @menuAbout.
  ///
  /// In en, this message translates to:
  /// **'About {app}'**
  String menuAbout(String app);

  /// No description provided for @menuSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings…'**
  String get menuSettings;

  /// No description provided for @menuServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get menuServices;

  /// No description provided for @menuHide.
  ///
  /// In en, this message translates to:
  /// **'Hide {app}'**
  String menuHide(String app);

  /// No description provided for @menuHideOthers.
  ///
  /// In en, this message translates to:
  /// **'Hide Others'**
  String get menuHideOthers;

  /// No description provided for @menuShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show All'**
  String get menuShowAll;

  /// No description provided for @menuQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit {app}'**
  String menuQuit(String app);

  /// No description provided for @menuEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get menuEdit;

  /// No description provided for @menuUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get menuUndo;

  /// No description provided for @menuRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get menuRedo;

  /// No description provided for @menuCut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get menuCut;

  /// No description provided for @menuCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get menuCopy;

  /// No description provided for @menuPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get menuPaste;

  /// No description provided for @menuSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get menuSelectAll;

  /// No description provided for @menuSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get menuSpeech;

  /// No description provided for @menuStartSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Start Speaking'**
  String get menuStartSpeaking;

  /// No description provided for @menuStopSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Stop Speaking'**
  String get menuStopSpeaking;

  /// No description provided for @menuView.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get menuView;

  /// No description provided for @menuEnterFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Enter Full Screen'**
  String get menuEnterFullScreen;

  /// No description provided for @menuExitFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Exit Full Screen'**
  String get menuExitFullScreen;

  /// No description provided for @menuWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get menuWindow;

  /// No description provided for @menuMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get menuMinimize;

  /// No description provided for @menuZoom.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get menuZoom;

  /// No description provided for @menuBringAllToFront.
  ///
  /// In en, this message translates to:
  /// **'Bring All to Front'**
  String get menuBringAllToFront;

  /// No description provided for @menuHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get menuHelp;

  /// No description provided for @navShelters.
  ///
  /// In en, this message translates to:
  /// **'Shelters'**
  String get navShelters;

  /// No description provided for @inventoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get inventoryTitle;

  /// No description provided for @inventoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No items yet. Tap + to add your first one.'**
  String get inventoryEmpty;

  /// No description provided for @addItemButton.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItemButton;

  /// No description provided for @editItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit item'**
  String get editItemTitle;

  /// No description provided for @addItemTitle.
  ///
  /// In en, this message translates to:
  /// **'Add item'**
  String get addItemTitle;

  /// No description provided for @itemNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get itemNameLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get categoryLabel;

  /// No description provided for @categoryWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get categoryWater;

  /// No description provided for @categoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get categoryFood;

  /// No description provided for @categoryMedical.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get categoryMedical;

  /// No description provided for @categoryTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get categoryTools;

  /// No description provided for @categoryDocuments.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get categoryDocuments;

  /// No description provided for @categoryEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get categoryEnergy;

  /// No description provided for @categoryHygiene.
  ///
  /// In en, this message translates to:
  /// **'Hygiene'**
  String get categoryHygiene;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @quantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantityLabel;

  /// No description provided for @unitLabel.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unitLabel;

  /// No description provided for @storageLocationLabel.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get storageLocationLabel;

  /// No description provided for @expirationDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Expiration date (optional)'**
  String get expirationDateLabel;

  /// No description provided for @minQuantityLabel.
  ///
  /// In en, this message translates to:
  /// **'Minimum quantity (optional)'**
  String get minQuantityLabel;

  /// No description provided for @caloriesTotalHint.
  ///
  /// In en, this message translates to:
  /// **'Comes to {total} kcal in stock.'**
  String caloriesTotalHint(Object total);

  /// No description provided for @supplyCalculatorDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Supplies for {days} days'**
  String supplyCalculatorDaysLabel(int days);

  /// No description provided for @supplyCalculatorWaterLabel.
  ///
  /// In en, this message translates to:
  /// **'Drinking water'**
  String get supplyCalculatorWaterLabel;

  /// No description provided for @supplyCalculatorCaloriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get supplyCalculatorCaloriesLabel;

  /// No description provided for @supplyCalculatorProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {target} {unit}'**
  String supplyCalculatorProgress(String current, String target, String unit);

  /// No description provided for @notesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get notesLabel;

  /// No description provided for @saveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveButton;

  /// No description provided for @deleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteButton;

  /// No description provided for @lowStockBadge.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get lowStockBadge;

  /// No description provided for @expiredBadge.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get expiredBadge;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get invalidNumber;

  /// No description provided for @numberThousandsPoint.
  ///
  /// In en, this message translates to:
  /// **'Without a thousands separator: 1500, not 1.500'**
  String get numberThousandsPoint;

  /// No description provided for @clearDateButton.
  ///
  /// In en, this message translates to:
  /// **'Clear date'**
  String get clearDateButton;

  /// No description provided for @scanBarcodeButton.
  ///
  /// In en, this message translates to:
  /// **'Scan barcode'**
  String get scanBarcodeButton;

  /// No description provided for @scannerHint.
  ///
  /// In en, this message translates to:
  /// **'Hold the barcode in view'**
  String get scannerHint;

  /// No description provided for @scannerTorchOn.
  ///
  /// In en, this message translates to:
  /// **'Turn the light on'**
  String get scannerTorchOn;

  /// No description provided for @scannerTorchOff.
  ///
  /// In en, this message translates to:
  /// **'Turn the light off'**
  String get scannerTorchOff;

  /// No description provided for @scannedBarcodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Barcode: {barcode}'**
  String scannedBarcodeLabel(String barcode);

  /// No description provided for @productNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product not found — fill in the details by hand.'**
  String get productNotFound;

  /// No description provided for @productNutritionLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Open Food Facts gives nutrition figures that are not possible per 100 g or 100 ml, usually the whole package’s. They were not filled in — please copy them from the label.'**
  String get productNutritionLeftOut;

  /// No description provided for @itemPhotoLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get itemPhotoLabel;

  /// No description provided for @addPhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhotoButton;

  /// No description provided for @takePhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhotoButton;

  /// No description provided for @chooseFromGalleryButton.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGalleryButton;

  /// No description provided for @removePhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhotoButton;

  /// No description provided for @itemPhotoNumbered.
  ///
  /// In en, this message translates to:
  /// **'Photo {number} of {count}'**
  String itemPhotoNumbered(int number, int count);

  /// No description provided for @itemPhotosHint.
  ///
  /// In en, this message translates to:
  /// **'Up to three photos. The first one is shown in the list.'**
  String get itemPhotosHint;

  /// No description provided for @photoMakeFirstButton.
  ///
  /// In en, this message translates to:
  /// **'Show this one first'**
  String get photoMakeFirstButton;

  /// No description provided for @itemMorePhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more photo} other{{count} more photos}}'**
  String itemMorePhotos(int count);

  /// No description provided for @csvImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get csvImportButton;

  /// No description provided for @csvImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import CSV'**
  String get csvImportTitle;

  /// No description provided for @csvImportInstructionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Expected format'**
  String get csvImportInstructionsTitle;

  /// No description provided for @csvImportInstructionsBody.
  ///
  /// In en, this message translates to:
  /// **'The first row must be a header row. Required columns: name, category, quantity, unit, storageLocation. Optional columns: expirationDate, minQuantity, notes. German column names are also recognized (Name, Kategorie, Menge, Einheit, Lagerort, Ablaufdatum, Mindestbestand, Notizen).\n\nCategory: water, food, medical, tools, documents, energy, hygiene, or other (German names also work, e.g. Wasser, Lebensmittel).\nDates: YYYY-MM-DD or DD.MM.YYYY.\nNumbers: \".\" or \",\" as the decimal separator.\nDelimiter: \",\" or \";\", detected automatically.'**
  String get csvImportInstructionsBody;

  /// No description provided for @csvImportPickFileButton.
  ///
  /// In en, this message translates to:
  /// **'Choose CSV file…'**
  String get csvImportPickFileButton;

  /// No description provided for @csvImportChangeFileButton.
  ///
  /// In en, this message translates to:
  /// **'Choose a different file…'**
  String get csvImportChangeFileButton;

  /// No description provided for @csvImportParsing.
  ///
  /// In en, this message translates to:
  /// **'Reading file…'**
  String get csvImportParsing;

  /// No description provided for @csvImportSummary.
  ///
  /// In en, this message translates to:
  /// **'{valid} of {total} rows can be imported.'**
  String csvImportSummary(int valid, int total);

  /// No description provided for @csvImportRowError.
  ///
  /// In en, this message translates to:
  /// **'Row {row}: {reason}'**
  String csvImportRowError(int row, String reason);

  /// No description provided for @csvImportReasonMissingColumns.
  ///
  /// In en, this message translates to:
  /// **'Missing required columns (name, category, quantity, unit, storage location).'**
  String get csvImportReasonMissingColumns;

  /// No description provided for @csvImportReasonNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Name is missing.'**
  String get csvImportReasonNameMissing;

  /// No description provided for @csvImportReasonUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category \"{value}\".'**
  String csvImportReasonUnknownCategory(String value);

  /// No description provided for @csvImportReasonInvalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Invalid quantity \"{value}\".'**
  String csvImportReasonInvalidQuantity(String value);

  /// No description provided for @csvImportReasonUnitMissing.
  ///
  /// In en, this message translates to:
  /// **'Unit is missing.'**
  String get csvImportReasonUnitMissing;

  /// No description provided for @csvImportReasonStorageLocationMissing.
  ///
  /// In en, this message translates to:
  /// **'Storage location is missing.'**
  String get csvImportReasonStorageLocationMissing;

  /// No description provided for @csvImportReasonInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'Invalid date \"{value}\".'**
  String csvImportReasonInvalidDate(String value);

  /// No description provided for @csvImportReasonInvalidMinQuantity.
  ///
  /// In en, this message translates to:
  /// **'Invalid minimum quantity \"{value}\".'**
  String csvImportReasonInvalidMinQuantity(String value);

  /// No description provided for @csvImportImportButton.
  ///
  /// In en, this message translates to:
  /// **'Import {count} rows'**
  String csvImportImportButton(int count);

  /// No description provided for @csvImportSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'{count} items imported.'**
  String csvImportSuccessMessage(int count);

  /// No description provided for @csvImportNoValidRows.
  ///
  /// In en, this message translates to:
  /// **'No valid rows found in this file.'**
  String get csvImportNoValidRows;

  /// No description provided for @csvImportFileReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not read this file: {error}'**
  String csvImportFileReadError(String error);

  /// No description provided for @csvImportRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Row {row}'**
  String csvImportRowLabel(int row);

  /// No description provided for @csvImportEditRowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get csvImportEditRowTooltip;

  /// No description provided for @csvImportRemoveRowTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove from import'**
  String get csvImportRemoveRowTooltip;

  /// No description provided for @csvImportEditRowTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit row'**
  String get csvImportEditRowTitle;

  /// No description provided for @cameraDeniedTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera not allowed'**
  String get cameraDeniedTitle;

  /// No description provided for @cameraDeniedBody.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite is not allowed to use the camera. Allow it in the system settings, then open this screen again.'**
  String get cameraDeniedBody;

  /// No description provided for @cameraUnsupportedTitle.
  ///
  /// In en, this message translates to:
  /// **'No camera'**
  String get cameraUnsupportedTitle;

  /// No description provided for @cameraUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'This device cannot scan with a camera.'**
  String get cameraUnsupportedBody;

  /// No description provided for @cameraFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The camera did not come'**
  String get cameraFailedTitle;

  /// No description provided for @cameraFailedBody.
  ///
  /// In en, this message translates to:
  /// **'The viewfinder would not start.'**
  String get cameraFailedBody;

  /// No description provided for @cameraAlternativeBarcode.
  ///
  /// In en, this message translates to:
  /// **'Without a camera, by hand: go back and type the name, quantity and unit yourself.'**
  String get cameraAlternativeBarcode;

  /// No description provided for @cameraAlternativeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Without a camera, a household travels through the shared folder or through a file.'**
  String get cameraAlternativeTransfer;

  /// No description provided for @hazardReleaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Hazardous material in the air'**
  String get hazardReleaseTitle;

  /// No description provided for @hazardReleaseEntryHint.
  ///
  /// In en, this message translates to:
  /// **'What to do when something has been released — indoors, outdoors, in the car.'**
  String get hazardReleaseEntryHint;

  /// No description provided for @hazardReleaseIntro.
  ///
  /// In en, this message translates to:
  /// **'When a warning says hazardous material has been released, the first minutes decide. What follows is the instruction of the German Federal Office of Civil Protection and Disaster Assistance (BBK), reproduced and not interpreted.'**
  String get hazardReleaseIntro;

  /// No description provided for @hazardReleaseHomeTitle.
  ///
  /// In en, this message translates to:
  /// **'If you are at home'**
  String get hazardReleaseHomeTitle;

  /// No description provided for @hazardReleaseHomeStay.
  ///
  /// In en, this message translates to:
  /// **'Stay in the building. Take in passers-by who are at risk, and tell the other residents.'**
  String get hazardReleaseHomeStay;

  /// No description provided for @hazardReleaseHomeWindows.
  ///
  /// In en, this message translates to:
  /// **'Close windows and doors.'**
  String get hazardReleaseHomeWindows;

  /// No description provided for @hazardReleaseHomeVent.
  ///
  /// In en, this message translates to:
  /// **'Switch off fans and air conditioning, close the ventilation slots in the window frames.'**
  String get hazardReleaseHomeVent;

  /// No description provided for @hazardReleaseHomeRoom.
  ///
  /// In en, this message translates to:
  /// **'Go to a sheltered inner room, ideally one with no outside window.'**
  String get hazardReleaseHomeRoom;

  /// No description provided for @hazardReleaseHomeCandles.
  ///
  /// In en, this message translates to:
  /// **'No candles or anything like them — they use up oxygen for nothing.'**
  String get hazardReleaseHomeCandles;

  /// No description provided for @hazardReleaseHomeRadio.
  ///
  /// In en, this message translates to:
  /// **'Switch on the radio, FM and the regional station, or the television. Follow the announcements from the authorities and emergency services.'**
  String get hazardReleaseHomeRadio;

  /// No description provided for @hazardReleaseHomePhone.
  ///
  /// In en, this message translates to:
  /// **'Use the telephone only in an emergency.'**
  String get hazardReleaseHomePhone;

  /// No description provided for @hazardReleaseHomeMask.
  ///
  /// In en, this message translates to:
  /// **'If the material gets in: use whatever breathing protection you have, improvise a mask if you must.'**
  String get hazardReleaseHomeMask;

  /// No description provided for @hazardReleaseHomeWait.
  ///
  /// In en, this message translates to:
  /// **'Wait for the all-clear before leaving the building or opening a window.'**
  String get hazardReleaseHomeWait;

  /// No description provided for @hazardReleaseOutsideTitle.
  ///
  /// In en, this message translates to:
  /// **'If you are outdoors'**
  String get hazardReleaseOutsideTitle;

  /// No description provided for @hazardReleaseOutsideCross.
  ///
  /// In en, this message translates to:
  /// **'Move across the wind, neither with it nor against it. Breathe through protection, through a handkerchief if that is all there is.'**
  String get hazardReleaseOutsideCross;

  /// No description provided for @hazardReleaseOutsideBuilding.
  ///
  /// In en, this message translates to:
  /// **'Get to the nearest closed building and ask to be let in.'**
  String get hazardReleaseOutsideBuilding;

  /// No description provided for @hazardReleaseOutsideClothes.
  ///
  /// In en, this message translates to:
  /// **'After contact, change outer clothing and shoes as you enter, bag them in plastic and leave them out of the living area, in front of the building if you can.'**
  String get hazardReleaseOutsideClothes;

  /// No description provided for @hazardReleaseOutsideWash.
  ///
  /// In en, this message translates to:
  /// **'Wash in this order: hands thoroughly first, then face and hair, then nose and ears — with soap and water.'**
  String get hazardReleaseOutsideWash;

  /// No description provided for @hazardReleaseOutsideBio.
  ///
  /// In en, this message translates to:
  /// **'For biological material, disinfect your hands as well.'**
  String get hazardReleaseOutsideBio;

  /// No description provided for @hazardReleaseCarTitle.
  ///
  /// In en, this message translates to:
  /// **'If you are in the car'**
  String get hazardReleaseCarTitle;

  /// No description provided for @hazardReleaseCarVent.
  ///
  /// In en, this message translates to:
  /// **'Switch off the ventilation and close the windows.'**
  String get hazardReleaseCarVent;

  /// No description provided for @hazardReleaseCarRadio.
  ///
  /// In en, this message translates to:
  /// **'Listen to the radio, FM and the regional station, and follow the instructions.'**
  String get hazardReleaseCarRadio;

  /// No description provided for @hazardReleaseCarBuilding.
  ///
  /// In en, this message translates to:
  /// **'Get to the nearest closed building, unless the authorities say otherwise.'**
  String get hazardReleaseCarBuilding;

  /// No description provided for @hazardReleaseCellarTitle.
  ///
  /// In en, this message translates to:
  /// **'Cellar or upper floor? That depends on the material'**
  String get hazardReleaseCellarTitle;

  /// No description provided for @hazardReleaseCellarChemical.
  ///
  /// In en, this message translates to:
  /// **'With chemicals, avoid the cellar. Most gases and vapours are heavier than air and collect in hollows and cellars.'**
  String get hazardReleaseCellarChemical;

  /// No description provided for @hazardReleaseCellarRadio.
  ///
  /// In en, this message translates to:
  /// **'With radioactive material it is the other way round: go to a cellar room by preference. Ionising radiation is attenuated as it passes through matter, and in a cellar the attenuation by the surrounding earth and the floors above is particularly large.'**
  String get hazardReleaseCellarRadio;

  /// No description provided for @hazardReleaseCellarNote.
  ///
  /// In en, this message translates to:
  /// **'This is not a contradiction but the same thought twice: gas sinks, radiation is slowed by mass. Which case it is, the warning says.'**
  String get hazardReleaseCellarNote;

  /// No description provided for @hazardReleaseIodineLink.
  ///
  /// In en, this message translates to:
  /// **'Radioactive iodine: what iodine tablets do'**
  String get hazardReleaseIodineLink;

  /// No description provided for @hazardReleaseSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Federal Office of Civil Protection and Disaster Assistance (BBK), \"Handeln bei Gefahrstoff-Freisetzung\".'**
  String get hazardReleaseSource;

  /// No description provided for @iodineTitle.
  ///
  /// In en, this message translates to:
  /// **'Iodine tablets'**
  String get iodineTitle;

  /// No description provided for @iodineEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Who takes them, when — and why only when told to.'**
  String get iodineEntryHint;

  /// No description provided for @iodineIntro.
  ///
  /// In en, this message translates to:
  /// **'A nuclear accident can release radioactive iodine. It gathers in the thyroid and can cause cancer there later. A high-dose iodine tablet saturates the thyroid with non-radioactive iodine beforehand, so that it takes up no more. This is called thyroid blocking.'**
  String get iodineIntro;

  /// No description provided for @iodineOnlyOnOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Only when explicitly told to'**
  String get iodineOnlyOnOrderTitle;

  /// No description provided for @iodineOnlyOnOrderBody.
  ///
  /// In en, this message translates to:
  /// **'High-dose iodine tablets should be taken only when the civil protection authorities explicitly call for it — and only at the dose they name. The BfS strongly advises against taking them on your own judgement, because the side effects can reach acute cardiovascular failure.'**
  String get iodineOnlyOnOrderBody;

  /// No description provided for @iodineOnlyThyroidTitle.
  ///
  /// In en, this message translates to:
  /// **'They protect the thyroid and nothing else'**
  String get iodineOnlyThyroidTitle;

  /// No description provided for @iodineOnlyThyroidBody.
  ///
  /// In en, this message translates to:
  /// **'And only against radioactive iodine. Against every other radioactive substance they do nothing. Having taken one is not protection and does not replace following the instructions.'**
  String get iodineOnlyThyroidBody;

  /// No description provided for @iodineWhoTitle.
  ///
  /// In en, this message translates to:
  /// **'Who'**
  String get iodineWhoTitle;

  /// No description provided for @iodineWhoUnder45.
  ///
  /// In en, this message translates to:
  /// **'Everybody up to 45, in the affected areas. The dose depends on age and is named by the authorities.'**
  String get iodineWhoUnder45;

  /// No description provided for @iodineWhoChildren.
  ///
  /// In en, this message translates to:
  /// **'Particularly important for children and adolescents up to 18 — their thyroid is especially sensitive.'**
  String get iodineWhoChildren;

  /// No description provided for @iodineWhoPregnant.
  ///
  /// In en, this message translates to:
  /// **'Pregnant women as well, there above all to protect the unborn child.'**
  String get iodineWhoPregnant;

  /// No description provided for @iodineWhoOver45.
  ///
  /// In en, this message translates to:
  /// **'Over 45 it is advised against. There the risk of side effects outweighs the thyroid cancer avoided.'**
  String get iodineWhoOver45;

  /// No description provided for @iodineWhoThyroid.
  ///
  /// In en, this message translates to:
  /// **'Anybody with a thyroid condition takes them only after talking to their own doctor.'**
  String get iodineWhoThyroid;

  /// No description provided for @iodineWhenTitle.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get iodineWhenTitle;

  /// No description provided for @iodineWhenBody.
  ///
  /// In en, this message translates to:
  /// **'The timing decides whether they work. About an hour before contact with the air carrying the radioactive iodine is ideal. Taken too early, the iodine has already been broken down; taken too late, the thyroid has already taken up the radioactive kind. The civil protection authorities announce the moment through the media.'**
  String get iodineWhenBody;

  /// No description provided for @iodineHowOftenTitle.
  ///
  /// In en, this message translates to:
  /// **'How often'**
  String get iodineHowOftenTitle;

  /// No description provided for @iodineHowOftenBody.
  ///
  /// In en, this message translates to:
  /// **'Once is generally enough. A further tablet only if the authority recommends it.'**
  String get iodineHowOftenBody;

  /// No description provided for @iodineWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where from'**
  String get iodineWhereTitle;

  /// No description provided for @iodineWhereBody.
  ///
  /// In en, this message translates to:
  /// **'The federal states are responsible. Around nuclear power stations the tablets are either pre-distributed to households or held locally, in town halls and fire stations. Beyond that, more than 180 million tablets are stored across the country; in an event they are handed out at fire stations, town halls, pharmacies or well-known polling stations, after a call in the media.'**
  String get iodineWhereBody;

  /// No description provided for @iodineRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'How far'**
  String get iodineRangeTitle;

  /// No description provided for @iodineRangeBody.
  ///
  /// In en, this message translates to:
  /// **'In an accident with substantial release, taking them can be recommended for adults up to 100 kilometres away — and for children across the whole of Germany.'**
  String get iodineRangeBody;

  /// No description provided for @iodineHazardLink.
  ///
  /// In en, this message translates to:
  /// **'What else to do: hazardous material in the air'**
  String get iodineHazardLink;

  /// No description provided for @iodineSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Federal Office for Radiation Protection (BfS), \"Einnahme und Wirkung von Jodtabletten\".'**
  String get iodineSource;

  /// No description provided for @burglaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Burglary'**
  String get burglaryTitle;

  /// No description provided for @burglaryEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Catching somebody at it, what follows, and how to prevent it.'**
  String get burglaryEntryHint;

  /// No description provided for @burglaryRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'The rule that comes first'**
  String get burglaryRuleTitle;

  /// No description provided for @burglaryRuleBody.
  ///
  /// In en, this message translates to:
  /// **'Do not put yourself or anybody else in danger. Avoid any confrontation where you can, and on no account put yourself in the burglar\'s way.'**
  String get burglaryRuleBody;

  /// No description provided for @burglaryCaughtTitle.
  ///
  /// In en, this message translates to:
  /// **'If you catch somebody at it'**
  String get burglaryCaughtTitle;

  /// No description provided for @burglaryCaughtLeave.
  ///
  /// In en, this message translates to:
  /// **'Try to leave the flat or the house, and tell the neighbours.'**
  String get burglaryCaughtLeave;

  /// No description provided for @burglaryCaughtWindow.
  ///
  /// In en, this message translates to:
  /// **'If you cannot get out: open a window if you can and call for help.'**
  String get burglaryCaughtWindow;

  /// No description provided for @burglaryCaughtCall.
  ///
  /// In en, this message translates to:
  /// **'Call the emergency number at once: 110 in Germany, 112 elsewhere.'**
  String get burglaryCaughtCall;

  /// No description provided for @burglaryCaughtDescribe.
  ///
  /// In en, this message translates to:
  /// **'Give the police as good a description as you can: the person, any getaway vehicle, and which way they went.'**
  String get burglaryCaughtDescribe;

  /// No description provided for @burglaryAfterTitle.
  ///
  /// In en, this message translates to:
  /// **'Afterwards'**
  String get burglaryAfterTitle;

  /// No description provided for @burglaryAfterThreat.
  ///
  /// In en, this message translates to:
  /// **'If you are under acute threat, call 110 in Germany, 112 elsewhere.'**
  String get burglaryAfterThreat;

  /// No description provided for @burglaryAfterReport.
  ///
  /// In en, this message translates to:
  /// **'Report it, at any police station. Also where the attempt failed or nothing was taken.'**
  String get burglaryAfterReport;

  /// No description provided for @burglaryAfterNoTidy.
  ///
  /// In en, this message translates to:
  /// **'Do not tidy up. Leave everything as you found it and touch as little as possible until the traces have been secured.'**
  String get burglaryAfterNoTidy;

  /// No description provided for @burglaryAfterList.
  ///
  /// In en, this message translates to:
  /// **'Put together a list of what was taken, as precisely as you can. Receipts and serial numbers help if something turns up again.'**
  String get burglaryAfterList;

  /// No description provided for @burglaryAfterKeys.
  ///
  /// In en, this message translates to:
  /// **'If keys have gone: have the lock cylinders replaced as a precaution.'**
  String get burglaryAfterKeys;

  /// No description provided for @burglaryAfterPhone.
  ///
  /// In en, this message translates to:
  /// **'Have stolen cards and phones blocked, through the German blocking hotline 116 116.'**
  String get burglaryAfterPhone;

  /// No description provided for @burglaryPossessionsLink.
  ///
  /// In en, this message translates to:
  /// **'The list of valuables the police mean here, you already have'**
  String get burglaryPossessionsLink;

  /// No description provided for @burglaryPossessionsHint.
  ///
  /// In en, this message translates to:
  /// **'This app\'s household inventory is exactly that — filled in before anything happens, it is the list you will be asked for afterwards.'**
  String get burglaryPossessionsHint;

  /// No description provided for @burglaryPreventTitle.
  ///
  /// In en, this message translates to:
  /// **'Prevention'**
  String get burglaryPreventTitle;

  /// No description provided for @burglaryPreventWho.
  ///
  /// In en, this message translates to:
  /// **'Most burglaries are not the work of professionals but of opportunists going at windows and doors with simple levering tools. The way in is usually an easily reachable window, or a window or flat door.'**
  String get burglaryPreventWho;

  /// No description provided for @burglaryPreventDay.
  ///
  /// In en, this message translates to:
  /// **'Contrary to the common belief, burglaries often happen in daylight — during school, work and shopping hours, in the early evening and at weekends. More than a third of all home burglaries are daytime ones.'**
  String get burglaryPreventDay;

  /// No description provided for @burglaryPreventMechanical.
  ///
  /// In en, this message translates to:
  /// **'The police recommend mechanically securing every window and door. Technology does not deter what it lets in.'**
  String get burglaryPreventMechanical;

  /// No description provided for @burglaryPreventNew.
  ///
  /// In en, this message translates to:
  /// **'For new building and conversions: tested burglar-resistant windows and doors to DIN EN 1627 ff., from resistance class RC 2. There it is established that leaf, frame, lock and fittings together leave no weak point.'**
  String get burglaryPreventNew;

  /// No description provided for @burglaryPreventRetro.
  ///
  /// In en, this message translates to:
  /// **'For retrofitting: systems to DIN 18104 parts 1 and 2. The parts have to be matched to one another in their effect.'**
  String get burglaryPreventRetro;

  /// No description provided for @burglaryPreventSide.
  ///
  /// In en, this message translates to:
  /// **'Side doors can be retrofitted with solid bolts, strong bars or a crossbar lock.'**
  String get burglaryPreventSide;

  /// No description provided for @burglaryPreventFit.
  ///
  /// In en, this message translates to:
  /// **'Fitted security works only where it is fitted properly. And technology does not replace the second thing the police name: security-aware behaviour and an attentive neighbourhood.'**
  String get burglaryPreventFit;

  /// No description provided for @burglarySource.
  ///
  /// In en, this message translates to:
  /// **'Source: the crime prevention body of the German federal states and the federation (polizei-beratung.de) and the K-EINBRUCH campaign. Figures from the 2025 police crime statistics.'**
  String get burglarySource;

  /// No description provided for @supplyGroupsSummary.
  ///
  /// In en, this message translates to:
  /// **'{covered} of {total} groups covered for {days} days'**
  String supplyGroupsSummary(int covered, int total, int days);

  /// No description provided for @supplyGroupsWeakest.
  ///
  /// In en, this message translates to:
  /// **'shortest: {group}, {percent}%'**
  String supplyGroupsWeakest(String group, int percent);

  /// No description provided for @supplyGroupsUnassignedShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item without a group} other{{count} items without a group}}'**
  String supplyGroupsUnassignedShort(int count);

  /// No description provided for @supplyGroupsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the supply groups'**
  String get supplyGroupsOpen;

  /// No description provided for @supplyGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Supply groups'**
  String get supplyGroupsTitle;

  /// No description provided for @supplyGroupsEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Does the supply cover every group, not only the calories?'**
  String get supplyGroupsEntryHint;

  /// No description provided for @supplyGroupsIntro.
  ///
  /// In en, this message translates to:
  /// **'Ten days of calories can be ten days of pasta. The German Federal Office for Agriculture and Food states, in its stockpiling calculator, an amount per person and day for each food group. This is your stock beside it.'**
  String get supplyGroupsIntro;

  /// No description provided for @supplyGroupsPersonsNote.
  ///
  /// In en, this message translates to:
  /// **'Counted per person and day, without distinguishing by age — that is how the BLE table works. Drinking water is different: there their footnote names children separately, and the supply calculator follows the footnote. A litre counts as a kilogram, as with oil or milk.'**
  String get supplyGroupsPersonsNote;

  /// No description provided for @supplyGroupGrain.
  ///
  /// In en, this message translates to:
  /// **'Grain products, bread, potatoes'**
  String get supplyGroupGrain;

  /// No description provided for @supplyGroupVegetables.
  ///
  /// In en, this message translates to:
  /// **'Vegetables, mushrooms'**
  String get supplyGroupVegetables;

  /// No description provided for @supplyGroupFruit.
  ///
  /// In en, this message translates to:
  /// **'Fruit'**
  String get supplyGroupFruit;

  /// No description provided for @supplyGroupDrinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get supplyGroupDrinks;

  /// No description provided for @supplyGroupDairy.
  ///
  /// In en, this message translates to:
  /// **'Milk and dairy'**
  String get supplyGroupDairy;

  /// No description provided for @supplyGroupProtein.
  ///
  /// In en, this message translates to:
  /// **'Eggs, meat, sausage and fish'**
  String get supplyGroupProtein;

  /// No description provided for @supplyGroupFats.
  ///
  /// In en, this message translates to:
  /// **'Fats and oil'**
  String get supplyGroupFats;

  /// No description provided for @supplyGroupNone.
  ///
  /// In en, this message translates to:
  /// **'In no group'**
  String get supplyGroupNone;

  /// No description provided for @supplyGroupLabel.
  ///
  /// In en, this message translates to:
  /// **'Supply group'**
  String get supplyGroupLabel;

  /// No description provided for @supplyGroupHelper.
  ///
  /// In en, this message translates to:
  /// **'Food and water only. Without one, the item counts towards no group.'**
  String get supplyGroupHelper;

  /// No description provided for @supplyGroupsUnassignedTitle.
  ///
  /// In en, this message translates to:
  /// **'Without a group'**
  String get supplyGroupsUnassignedTitle;

  /// No description provided for @supplyGroupsUnassignedBody.
  ///
  /// In en, this message translates to:
  /// **'These items count nowhere above. The app does not assign them itself — \"pasta bake seasoning\" is not grain, and guessing here would be wrong once too often.'**
  String get supplyGroupsUnassignedBody;

  /// No description provided for @supplyGroupsUnmeasuredTitle.
  ///
  /// In en, this message translates to:
  /// **'Group yes, amount no'**
  String get supplyGroupsUnmeasuredTitle;

  /// No description provided for @supplyGroupsUnmeasuredBody.
  ///
  /// In en, this message translates to:
  /// **'These have a group, but their unit is no amount, such as “tin” or “piece”. They are missing from the figures above too. In grams, kilograms, millilitres or litres they count.'**
  String get supplyGroupsUnmeasuredBody;

  /// No description provided for @supplyGroupsAllAssigned.
  ///
  /// In en, this message translates to:
  /// **'Every food and water item is in a group.'**
  String get supplyGroupsAllAssigned;

  /// No description provided for @supplyGroupsSource.
  ///
  /// In en, this message translates to:
  /// **'Source: the stockpiling calculator of the German Federal Office for Agriculture and Food (BLE), amounts per person and day at 2200 kcal.'**
  String get supplyGroupsSource;

  /// No description provided for @supplyGroupsShare.
  ///
  /// In en, this message translates to:
  /// **'{have} of {target}'**
  String supplyGroupsShare(String have, String target);

  /// No description provided for @recipeIngredientsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ingredients'**
  String get recipeIngredientsTitle;

  /// No description provided for @recipeInStock.
  ///
  /// In en, this message translates to:
  /// **'In the inventory: {names}'**
  String recipeInStock(String names);

  /// No description provided for @recipeNotInStock.
  ///
  /// In en, this message translates to:
  /// **'Not found in the inventory'**
  String get recipeNotInStock;

  /// No description provided for @recipeOnlyCookable.
  ///
  /// In en, this message translates to:
  /// **'Only show what the inventory has the words for'**
  String get recipeOnlyCookable;

  /// No description provided for @recipeMatchNote.
  ///
  /// In en, this message translates to:
  /// **'Names are compared, not contents: the app can see that \"chickpeas\" appears in your inventory — not whether the tin is still full or the amount is enough. A generic ingredient counts whatever you have assigned to the matching food group.'**
  String get recipeMatchNote;

  /// No description provided for @recipeNoneCookable.
  ///
  /// In en, this message translates to:
  /// **'No recipe has all of its ingredients named in the inventory.'**
  String get recipeNoneCookable;

  /// No description provided for @cancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelButton;

  /// No description provided for @navChecklists.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get navChecklists;

  /// No description provided for @checklistsTitle.
  ///
  /// In en, this message translates to:
  /// **'Checklists'**
  String get checklistsTitle;

  /// No description provided for @checklistKindPreparation.
  ///
  /// In en, this message translates to:
  /// **'Preparation'**
  String get checklistKindPreparation;

  /// No description provided for @checklistKindResponse.
  ///
  /// In en, this message translates to:
  /// **'When it happens'**
  String get checklistKindResponse;

  /// No description provided for @checklistKindPreparationIntro.
  ///
  /// In en, this message translates to:
  /// **'What has to be there before anything happens.'**
  String get checklistKindPreparationIntro;

  /// No description provided for @checklistKindResponseIntro.
  ///
  /// In en, this message translates to:
  /// **'What to do while it is happening.'**
  String get checklistKindResponseIntro;

  /// No description provided for @checklistKindLabel.
  ///
  /// In en, this message translates to:
  /// **'Kind of list'**
  String get checklistKindLabel;

  /// No description provided for @checklistKindEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this part yet.'**
  String get checklistKindEmpty;

  /// No description provided for @checklistsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No checklists yet. Tap + to create your first one.'**
  String get checklistsEmpty;

  /// No description provided for @createTemplateButton.
  ///
  /// In en, this message translates to:
  /// **'New checklist'**
  String get createTemplateButton;

  /// No description provided for @createTemplateTitle.
  ///
  /// In en, this message translates to:
  /// **'New checklist'**
  String get createTemplateTitle;

  /// No description provided for @templateTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Checklist name'**
  String get templateTitleLabel;

  /// No description provided for @checklistCategoryFirstAid.
  ///
  /// In en, this message translates to:
  /// **'First aid'**
  String get checklistCategoryFirstAid;

  /// No description provided for @checklistCategoryCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get checklistCategoryCustom;

  /// No description provided for @builtInBadge.
  ///
  /// In en, this message translates to:
  /// **'Built-in'**
  String get builtInBadge;

  /// No description provided for @duplicateTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get duplicateTemplateAction;

  /// No description provided for @deleteTemplateAction.
  ///
  /// In en, this message translates to:
  /// **'Delete checklist'**
  String get deleteTemplateAction;

  /// No description provided for @addChecklistItemHint.
  ///
  /// In en, this message translates to:
  /// **'Add an item…'**
  String get addChecklistItemHint;

  /// No description provided for @addButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addButton;

  /// No description provided for @checklistProgress.
  ///
  /// In en, this message translates to:
  /// **'{checked} of {total}'**
  String checklistProgress(int checked, int total);

  /// No description provided for @budgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budgetTitle;

  /// No description provided for @budgetEmpty.
  ///
  /// In en, this message translates to:
  /// **'No spending recorded yet. Tap + to add your first entry.'**
  String get budgetEmpty;

  /// No description provided for @addBudgetEntryButton.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get addBudgetEntryButton;

  /// No description provided for @addBudgetEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Add entry'**
  String get addBudgetEntryTitle;

  /// No description provided for @editBudgetEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get editBudgetEntryTitle;

  /// No description provided for @budgetLabelLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get budgetLabelLabel;

  /// No description provided for @amountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amountLabel;

  /// No description provided for @currencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currencyLabel;

  /// No description provided for @purchaseDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase date (optional)'**
  String get purchaseDateLabel;

  /// No description provided for @budgetTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get budgetTotalLabel;

  /// No description provided for @warningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get warningsTitle;

  /// No description provided for @warningsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No warnings for your region right now.'**
  String get warningsEmpty;

  /// No description provided for @warningsEmptyWeather.
  ///
  /// In en, this message translates to:
  /// **'No weather warnings for your country right now.'**
  String get warningsEmptyWeather;

  /// No description provided for @warningsEmptyVma.
  ///
  /// In en, this message translates to:
  /// **'No weather warnings and no VMA for your country right now.'**
  String get warningsEmptyVma;

  /// No description provided for @warningsNinaHintTitle.
  ///
  /// In en, this message translates to:
  /// **'Warnings while the app is closed'**
  String get warningsNinaHintTitle;

  /// No description provided for @warningsNinaHintBody.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite polls the official warning feeds every 15 minutes and shows them as an overview. For immediate alerts that reach you with the app closed, use NINA from Germany\'s Federal Office of Civil Protection — the same official source, in seconds rather than minutes.'**
  String get warningsNinaHintBody;

  /// No description provided for @warningsWeatherOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings only'**
  String get warningsWeatherOnlyTitle;

  /// No description provided for @warningsWeatherOnlyBody.
  ///
  /// In en, this message translates to:
  /// **'For your country, PreppSuite only fetches MeteoAlarm’s weather warnings. Warnings about fires, hazardous substances or contaminated drinking water do not appear here. They come from your country’s official warning service.'**
  String get warningsWeatherOnlyBody;

  /// No description provided for @warningsVmaTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings and VMA'**
  String get warningsVmaTitle;

  /// No description provided for @warningsVmaBody.
  ///
  /// In en, this message translates to:
  /// **'For Sweden, PreppSuite fetches MeteoAlarm’s weather warnings and the VMA from Krisinformation.se. VMA (viktigt meddelande till allmänheten) are the official warnings to the public, for example about fires or hazardous substances. They also come by siren and radio; do not rely on the app alone.'**
  String get warningsVmaBody;

  /// No description provided for @warningsOfficialServiceOpen.
  ///
  /// In en, this message translates to:
  /// **'Open {service}'**
  String warningsOfficialServiceOpen(String service);

  /// No description provided for @warningDayToday.
  ///
  /// In en, this message translates to:
  /// **'Today is the nationwide warning day'**
  String get warningDayToday;

  /// No description provided for @warningDayIn.
  ///
  /// In en, this message translates to:
  /// **'Nationwide warning day in {days, plural, =1{one day} other{{days} days}}'**
  String warningDayIn(int days);

  /// No description provided for @warningDayBody.
  ///
  /// In en, this message translates to:
  /// **'Test warning at 11:00, all-clear at 11:45. Sirens, Cell Broadcast, radio and the warning apps are tested together. It is the one day a year on which you can find out whether what is meant to reach you actually does – a warning that never arrives goes unnoticed otherwise.'**
  String get warningDayBody;

  /// No description provided for @warningDayNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Today is the nationwide warning day'**
  String get warningDayNotificationTitle;

  /// No description provided for @warningDayNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'The test warning goes out at 11:00 and the all-clear at 11:45. A good moment to check that sirens, Cell Broadcast and the warning apps reach you.'**
  String get warningDayNotificationBody;

  /// No description provided for @pegelTitle.
  ///
  /// In en, this message translates to:
  /// **'Water levels'**
  String get pegelTitle;

  /// No description provided for @pegelEntryHint.
  ///
  /// In en, this message translates to:
  /// **'The level on your own river, with the gauge\'s reference values'**
  String get pegelEntryHint;

  /// No description provided for @pegelNoneChosen.
  ///
  /// In en, this message translates to:
  /// **'No gauge chosen yet.'**
  String get pegelNoneChosen;

  /// No description provided for @pegelUpstreamHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the gauge upstream of you. The nearest one is no help if it lies downstream – it shows what has already passed, not what is coming.'**
  String get pegelUpstreamHint;

  /// No description provided for @pegelChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a gauge'**
  String get pegelChoose;

  /// No description provided for @pegelChange.
  ///
  /// In en, this message translates to:
  /// **'Choose another gauge'**
  String get pegelChange;

  /// No description provided for @pegelSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a gauge or waterway'**
  String get pegelSearchHint;

  /// No description provided for @pegelSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No gauge found.'**
  String get pegelSearchEmpty;

  /// No description provided for @pegelLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The gauge list could not be loaded. It needs a connection once.'**
  String get pegelLoadFailed;

  /// No description provided for @pegelOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection – this is the last value fetched.'**
  String get pegelOffline;

  /// No description provided for @pegelStale.
  ///
  /// In en, this message translates to:
  /// **'More than an hour old. Inland gauges report every 15 minutes, so what is missing is the connection and not the water.'**
  String get pegelStale;

  /// No description provided for @pegelMeasuredAt.
  ///
  /// In en, this message translates to:
  /// **'Measured {time}'**
  String pegelMeasuredAt(String time);

  /// No description provided for @pegelRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get pegelRefresh;

  /// No description provided for @pegelKilometre.
  ///
  /// In en, this message translates to:
  /// **'River kilometre {km}'**
  String pegelKilometre(String km);

  /// No description provided for @pegelReferences.
  ///
  /// In en, this message translates to:
  /// **'This gauge\'s reference values'**
  String get pegelReferences;

  /// No description provided for @pegelNoReferences.
  ///
  /// In en, this message translates to:
  /// **'No reference values are published for this gauge, so the number stands without a scale.'**
  String get pegelNoReferences;

  /// No description provided for @pegelNoMeldestufe.
  ///
  /// In en, this message translates to:
  /// **'No warning level: those are set by the states and are not in this data. Official flood warnings are in the warning list.'**
  String get pegelNoMeldestufe;

  /// No description provided for @pegelSource.
  ///
  /// In en, this message translates to:
  /// **'Source: PEGELONLINE, run by Germany\'s waterways administration. Federal waterways only – the brook that floods a village is not in here.'**
  String get pegelSource;

  /// No description provided for @pegelBandRecordLow.
  ///
  /// In en, this message translates to:
  /// **'Lower than ever measured'**
  String get pegelBandRecordLow;

  /// No description provided for @pegelBandLow.
  ///
  /// In en, this message translates to:
  /// **'Low water'**
  String get pegelBandLow;

  /// No description provided for @pegelBandOrdinary.
  ///
  /// In en, this message translates to:
  /// **'Within the ordinary range'**
  String get pegelBandOrdinary;

  /// No description provided for @pegelBandElevated.
  ///
  /// In en, this message translates to:
  /// **'Above the mean'**
  String get pegelBandElevated;

  /// No description provided for @pegelBandFlood.
  ///
  /// In en, this message translates to:
  /// **'Flood'**
  String get pegelBandFlood;

  /// No description provided for @pegelBandRecordHigh.
  ///
  /// In en, this message translates to:
  /// **'Higher than ever measured'**
  String get pegelBandRecordHigh;

  /// No description provided for @pegelBandUnknown.
  ///
  /// In en, this message translates to:
  /// **'Cannot be placed'**
  String get pegelBandUnknown;

  /// No description provided for @pegelTrendRising.
  ///
  /// In en, this message translates to:
  /// **'Rising, {change} cm in 24 hours'**
  String pegelTrendRising(String change);

  /// No description provided for @pegelTrendFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling, {change} cm in 24 hours'**
  String pegelTrendFalling(String change);

  /// No description provided for @pegelTrendSteady.
  ///
  /// In en, this message translates to:
  /// **'Barely changed in 24 hours'**
  String get pegelTrendSteady;

  /// No description provided for @pegelTrendUnknown.
  ///
  /// In en, this message translates to:
  /// **'History not available'**
  String get pegelTrendUnknown;

  /// No description provided for @pegelRefMean.
  ///
  /// In en, this message translates to:
  /// **'Mean level'**
  String get pegelRefMean;

  /// No description provided for @pegelRefMeanFlood.
  ///
  /// In en, this message translates to:
  /// **'Mean flood level'**
  String get pegelRefMeanFlood;

  /// No description provided for @pegelRefHighest.
  ///
  /// In en, this message translates to:
  /// **'Highest level measured'**
  String get pegelRefHighest;

  /// No description provided for @pegelRefMeanLow.
  ///
  /// In en, this message translates to:
  /// **'Mean low level'**
  String get pegelRefMeanLow;

  /// No description provided for @pegelRefLowest.
  ///
  /// In en, this message translates to:
  /// **'Lowest level measured'**
  String get pegelRefLowest;

  /// No description provided for @warningSeverityMinor.
  ///
  /// In en, this message translates to:
  /// **'Minor'**
  String get warningSeverityMinor;

  /// No description provided for @warningSeverityModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get warningSeverityModerate;

  /// No description provided for @warningSeveritySevere.
  ///
  /// In en, this message translates to:
  /// **'Severe'**
  String get warningSeveritySevere;

  /// No description provided for @warningSeverityExtreme.
  ///
  /// In en, this message translates to:
  /// **'Extreme'**
  String get warningSeverityExtreme;

  /// No description provided for @warningSeverityUnknown.
  ///
  /// In en, this message translates to:
  /// **'Level not given'**
  String get warningSeverityUnknown;

  /// No description provided for @warningBannerMore.
  ///
  /// In en, this message translates to:
  /// **'+{count} more'**
  String warningBannerMore(int count);

  /// No description provided for @warningExpiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get warningExpiredLabel;

  /// No description provided for @warningSourceBbk.
  ///
  /// In en, this message translates to:
  /// **'German Federal Office for Civil Protection (BBK)'**
  String get warningSourceBbk;

  /// No description provided for @warningSourceMeteoalarm.
  ///
  /// In en, this message translates to:
  /// **'MeteoAlarm'**
  String get warningSourceMeteoalarm;

  /// No description provided for @warningSourceKrisinformation.
  ///
  /// In en, this message translates to:
  /// **'Krisinformation.se (Sweden)'**
  String get warningSourceKrisinformation;

  /// No description provided for @exportPdfButton.
  ///
  /// In en, this message translates to:
  /// **'Export missing equipment'**
  String get exportPdfButton;

  /// No description provided for @pdfReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Missing Equipment Report'**
  String get pdfReportTitle;

  /// No description provided for @pdfGeneratedOn.
  ///
  /// In en, this message translates to:
  /// **'Generated on {date}'**
  String pdfGeneratedOn(String date);

  /// No description provided for @pdfChecklistSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Open checklist items'**
  String get pdfChecklistSectionTitle;

  /// No description provided for @pdfNoMissingChecklistItems.
  ///
  /// In en, this message translates to:
  /// **'Nothing open — every checklist is complete.'**
  String get pdfNoMissingChecklistItems;

  /// No description provided for @pdfInventorySectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Low-stock inventory items'**
  String get pdfInventorySectionTitle;

  /// No description provided for @pdfNoLowStockItems.
  ///
  /// In en, this message translates to:
  /// **'Nothing below its minimum quantity.'**
  String get pdfNoLowStockItems;

  /// No description provided for @pdfColumnItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get pdfColumnItem;

  /// No description provided for @pdfColumnQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get pdfColumnQuantity;

  /// No description provided for @pdfColumnMinQuantity.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get pdfColumnMinQuantity;

  /// No description provided for @pdfColumnUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get pdfColumnUnit;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @languageSystemOption.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystemOption;

  /// No description provided for @languageGermanOption.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get languageGermanOption;

  /// No description provided for @languageEnglishOption.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishOption;

  /// No description provided for @languageSpanishOption.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get languageSpanishOption;

  /// No description provided for @inventoryAttentionTooltip.
  ///
  /// In en, this message translates to:
  /// **'{count} item(s) low on stock or expired'**
  String inventoryAttentionTooltip(int count);

  /// No description provided for @settingsCategoryWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings and places'**
  String get settingsCategoryWarnings;

  /// No description provided for @settingsCategoryWarningsBody.
  ///
  /// In en, this message translates to:
  /// **'Notifications, monitored places and refresh status'**
  String get settingsCategoryWarningsBody;

  /// No description provided for @settingsCategoryReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsCategoryReminders;

  /// No description provided for @settingsCategoryRemindersBody.
  ///
  /// In en, this message translates to:
  /// **'Batteries, equipment and expiry dates'**
  String get settingsCategoryRemindersBody;

  /// No description provided for @settingsCategoryAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance and language'**
  String get settingsCategoryAppearance;

  /// No description provided for @settingsCategoryAppearanceBody.
  ///
  /// In en, this message translates to:
  /// **'Colour scheme and app language'**
  String get settingsCategoryAppearanceBody;

  /// No description provided for @settingsCrisisModeTitle.
  ///
  /// In en, this message translates to:
  /// **'Crisis mode'**
  String get settingsCrisisModeTitle;

  /// No description provided for @settingsCrisisModeHint.
  ///
  /// In en, this message translates to:
  /// **'Makes text and controls larger throughout the app and reduces animations.'**
  String get settingsCrisisModeHint;

  /// No description provided for @settingsCategoryData.
  ///
  /// In en, this message translates to:
  /// **'Data and security'**
  String get settingsCategoryData;

  /// No description provided for @settingsCategoryDataBody.
  ///
  /// In en, this message translates to:
  /// **'Lock, sharing, backup and reset'**
  String get settingsCategoryDataBody;

  /// No description provided for @settingsCategoryOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline and storage'**
  String get settingsCategoryOffline;

  /// No description provided for @settingsCategoryOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Maps, archives and storage locations'**
  String get settingsCategoryOfflineBody;

  /// No description provided for @settingsCategoryAbout.
  ///
  /// In en, this message translates to:
  /// **'About PreppSuite'**
  String get settingsCategoryAbout;

  /// No description provided for @settingsCategoryAboutBody.
  ///
  /// In en, this message translates to:
  /// **'Versions, licences, error log, privacy and supporting the app'**
  String get settingsCategoryAboutBody;

  /// No description provided for @settingsCategoryAboutBodyStore.
  ///
  /// In en, this message translates to:
  /// **'Versions, licences, error log and privacy'**
  String get settingsCategoryAboutBodyStore;

  /// No description provided for @themeSystemOption.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystemOption;

  /// No description provided for @themeLightOption.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLightOption;

  /// No description provided for @themeDarkOption.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDarkOption;

  /// No description provided for @settingsMyRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'My region'**
  String get settingsMyRegionTitle;

  /// No description provided for @settingsNoRegionSet.
  ///
  /// In en, this message translates to:
  /// **'No region set'**
  String get settingsNoRegionSet;

  /// No description provided for @settingsNoAdditionalRegions.
  ///
  /// In en, this message translates to:
  /// **'No additional regions added yet.'**
  String get settingsNoAdditionalRegions;

  /// No description provided for @settingsAddRegionButton.
  ///
  /// In en, this message translates to:
  /// **'Add region'**
  String get settingsAddRegionButton;

  /// No description provided for @settingsAddRegionDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add region'**
  String get settingsAddRegionDialogTitle;

  /// No description provided for @settingsRegionTypeKreis.
  ///
  /// In en, this message translates to:
  /// **'District (Kreis)'**
  String get settingsRegionTypeKreis;

  /// No description provided for @settingsRegionTypeBundesland.
  ///
  /// In en, this message translates to:
  /// **'State (Bundesland)'**
  String get settingsRegionTypeBundesland;

  /// No description provided for @settingsKreisSchluesselLabel.
  ///
  /// In en, this message translates to:
  /// **'Regional key'**
  String get settingsKreisSchluesselLabel;

  /// No description provided for @settingsKreisSchluesselHelper.
  ///
  /// In en, this message translates to:
  /// **'Type a place and pick it, or enter the key, e.g. 03241 for the Hannover region.'**
  String get settingsKreisSchluesselHelper;

  /// No description provided for @settingsBundeslandLabel.
  ///
  /// In en, this message translates to:
  /// **'Federal state'**
  String get settingsBundeslandLabel;

  /// No description provided for @settingsBundeslandRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a federal state.'**
  String get settingsBundeslandRequired;

  /// No description provided for @settingsWarningReadinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning readiness'**
  String get settingsWarningReadinessTitle;

  /// No description provided for @settingsWarningReadinessBody.
  ///
  /// In en, this message translates to:
  /// **'Checks the local setup. The operating system schedules background refreshes and does not guarantee them.'**
  String get settingsWarningReadinessBody;

  /// No description provided for @settingsWarningReadinessNotifications.
  ///
  /// In en, this message translates to:
  /// **'Warning notifications'**
  String get settingsWarningReadinessNotifications;

  /// No description provided for @settingsWarningReadinessRegions.
  ///
  /// In en, this message translates to:
  /// **'Monitored regions'**
  String get settingsWarningReadinessRegions;

  /// No description provided for @settingsWarningReadinessRefresh.
  ///
  /// In en, this message translates to:
  /// **'Last complete refresh'**
  String get settingsWarningReadinessRefresh;

  /// No description provided for @settingsWarningReadinessEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get settingsWarningReadinessEnabled;

  /// No description provided for @settingsWarningReadinessDisabled.
  ///
  /// In en, this message translates to:
  /// **'Not enabled'**
  String get settingsWarningReadinessDisabled;

  /// No description provided for @settingsWarningReadinessSystemBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked by the system. Warnings will not appear as notifications.'**
  String get settingsWarningReadinessSystemBlocked;

  /// No description provided for @settingsWarningReadinessSystemAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get settingsWarningReadinessSystemAllow;

  /// No description provided for @settingsWarningReadinessRegionsSet.
  ///
  /// In en, this message translates to:
  /// **'Primary place and {count} additional regions'**
  String settingsWarningReadinessRegionsSet(int count);

  /// No description provided for @settingsWarningReadinessRegionsMissing.
  ///
  /// In en, this message translates to:
  /// **'No primary place configured yet'**
  String get settingsWarningReadinessRegionsMissing;

  /// No description provided for @settingsWarningReadinessNeverUpdated.
  ///
  /// In en, this message translates to:
  /// **'No complete refresh yet'**
  String get settingsWarningReadinessNeverUpdated;

  /// No description provided for @settingsWarningReadinessJustNow.
  ///
  /// In en, this message translates to:
  /// **'Updated just now'**
  String get settingsWarningReadinessJustNow;

  /// No description provided for @settingsWarningReadinessMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {minutes} minutes ago'**
  String settingsWarningReadinessMinutesAgo(int minutes);

  /// No description provided for @settingsWarningReadinessHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {hours} hours ago'**
  String settingsWarningReadinessHoursAgo(int hours);

  /// No description provided for @settingsWarningReadinessDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {days} days ago'**
  String settingsWarningReadinessDaysAgo(int days);

  /// No description provided for @settingsWarningReadinessBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Background refresh skipped'**
  String get settingsWarningReadinessBlockedTitle;

  /// No description provided for @settingsWarningReadinessBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'The last scheduled refresh could not open the local data. Open the app once after unlocking the device.'**
  String get settingsWarningReadinessBlockedBody;

  /// No description provided for @settingsWarningReadinessLaggingTitle.
  ///
  /// In en, this message translates to:
  /// **'Partly unreachable'**
  String get settingsWarningReadinessLaggingTitle;

  /// No description provided for @warningSourceLaggingMeteoAlarm.
  ///
  /// In en, this message translates to:
  /// **'The European weather warnings (MeteoAlarm) could not be reached in the last refresh. The official BBK warnings are not affected.'**
  String get warningSourceLaggingMeteoAlarm;

  /// No description provided for @warningSourceLaggingWeather.
  ///
  /// In en, this message translates to:
  /// **'The weather warnings (MeteoAlarm) could not be reached in the last refresh. New ones may be missing.'**
  String get warningSourceLaggingWeather;

  /// No description provided for @warningSourceLaggingKrisinformation.
  ///
  /// In en, this message translates to:
  /// **'The VMA (Krisinformation.se) could not be reached in the last refresh. New ones may be missing.'**
  String get warningSourceLaggingKrisinformation;

  /// No description provided for @settingsLocalEncryptionTitle.
  ///
  /// In en, this message translates to:
  /// **'Local encryption'**
  String get settingsLocalEncryptionTitle;

  /// No description provided for @settingsLocalEncryptionStateEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Encrypted'**
  String get settingsLocalEncryptionStateEncrypted;

  /// No description provided for @settingsLocalEncryptionStatePlain.
  ///
  /// In en, this message translates to:
  /// **'Not encrypted'**
  String get settingsLocalEncryptionStatePlain;

  /// No description provided for @settingsLocalEncryptionStatePartial.
  ///
  /// In en, this message translates to:
  /// **'{count} databases still unencrypted'**
  String settingsLocalEncryptionStatePartial(int count);

  /// No description provided for @settingsLocalEncryptionStateRecovery.
  ///
  /// In en, this message translates to:
  /// **'Key unavailable'**
  String get settingsLocalEncryptionStateRecovery;

  /// No description provided for @settingsLocalEncryptionUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This build ships without an encryption library.'**
  String get settingsLocalEncryptionUnsupported;

  /// No description provided for @settingsLocalEncryptionPortable.
  ///
  /// In en, this message translates to:
  /// **'A carried data folder is not encrypted: the key would stay on this computer and the folder would open nowhere else.'**
  String get settingsLocalEncryptionPortable;

  /// No description provided for @settingsLocalEncryptionNoKeyStore.
  ///
  /// In en, this message translates to:
  /// **'This device does not grant access to a key store. On macOS the app needs its Developer ID signature for that, which this build does not have. Without a key store, the database, personal settings and photos stay unencrypted.'**
  String get settingsLocalEncryptionNoKeyStore;

  /// No description provided for @settingsLocalEncryptionScope.
  ///
  /// In en, this message translates to:
  /// **'Also encrypted: personal settings and photos of supplies and possessions. Not covered: PDFs, maps, ZIM archives and anything you export.'**
  String get settingsLocalEncryptionScope;

  /// No description provided for @settingsLocalEncryptionTestBackup.
  ///
  /// In en, this message translates to:
  /// **'Test a backup'**
  String get settingsLocalEncryptionTestBackup;

  /// No description provided for @settingsLocalEncryptionTestBackupHint.
  ///
  /// In en, this message translates to:
  /// **'Reads a backup file to its end and says whether the household and its files are still complete in it. Nothing is changed.'**
  String get settingsLocalEncryptionTestBackupHint;

  /// No description provided for @settingsLocalEncryptionBackupUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read as a backup of this household.'**
  String get settingsLocalEncryptionBackupUnreadable;

  /// No description provided for @settingsLocalEncryptionBackupNever.
  ///
  /// In en, this message translates to:
  /// **'No backup tested yet.'**
  String get settingsLocalEncryptionBackupNever;

  /// No description provided for @settingsLocalEncryptionBackupStale.
  ///
  /// In en, this message translates to:
  /// **'The tested backup is more than a day old.'**
  String get settingsLocalEncryptionBackupStale;

  /// No description provided for @settingsLocalEncryptionBackupTooOld.
  ///
  /// In en, this message translates to:
  /// **'This backup is from {date}. Before encrypting, test a backup that is at most a day old.'**
  String settingsLocalEncryptionBackupTooOld(String date);

  /// No description provided for @settingsLocalEncryptionStart.
  ///
  /// In en, this message translates to:
  /// **'Encrypt local data now'**
  String get settingsLocalEncryptionStart;

  /// No description provided for @settingsLocalEncryptionConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypt now?'**
  String get settingsLocalEncryptionConfirmTitle;

  /// No description provided for @settingsLocalEncryptionConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Every local database is rewritten. It temporarily needs as much free space as the largest one takes. Keep the device powered and the app open while it runs. PreppSuite has to be restarted afterwards.'**
  String get settingsLocalEncryptionConfirmBody;

  /// No description provided for @settingsLocalEncryptionRunning.
  ///
  /// In en, this message translates to:
  /// **'Encrypting the databases. Please leave the app open.'**
  String get settingsLocalEncryptionRunning;

  /// No description provided for @settingsLocalEncryptionDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Encryption finished'**
  String get settingsLocalEncryptionDoneTitle;

  /// No description provided for @settingsLocalEncryptionDoneBody.
  ///
  /// In en, this message translates to:
  /// **'Close PreppSuite now and open it again.'**
  String get settingsLocalEncryptionDoneBody;

  /// No description provided for @settingsLocalEncryptionFailed.
  ///
  /// In en, this message translates to:
  /// **'The upgrade stopped. The data is readable and unchanged.'**
  String get settingsLocalEncryptionFailed;

  /// No description provided for @localDataRecoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Local data locked'**
  String get localDataRecoveryTitle;

  /// No description provided for @localDataRecoveryBody.
  ///
  /// In en, this message translates to:
  /// **'This device can no longer find the key for its local databases. The files are still there, but unreadable without it. The way back is a backup.'**
  String get localDataRecoveryBody;

  /// No description provided for @localDataRecoveryRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get localDataRecoveryRetry;

  /// No description provided for @localDataRecoveryStartOver.
  ///
  /// In en, this message translates to:
  /// **'Set up again'**
  String get localDataRecoveryStartOver;

  /// No description provided for @localDataRecoveryStartOverBody.
  ///
  /// In en, this message translates to:
  /// **'The unreadable files are renamed, not deleted, and stay where they are. PreppSuite then asks from the beginning, where \"Restore from a backup\" brings the household back under the id it had.'**
  String get localDataRecoveryStartOverBody;

  /// No description provided for @settingsNotificationsToggleLabel.
  ///
  /// In en, this message translates to:
  /// **'Notify me about new warnings'**
  String get settingsNotificationsToggleLabel;

  /// No description provided for @settingsNotificationsToggleHint.
  ///
  /// In en, this message translates to:
  /// **'No push server: the app checks by itself, every 15 minutes and only while it is running.'**
  String get settingsNotificationsToggleHint;

  /// No description provided for @settingsNotificationsToggleHintBackground.
  ///
  /// In en, this message translates to:
  /// **'No push server: the app checks by itself, every 15 minutes while it is open. In the background the system decides how often it may check.'**
  String get settingsNotificationsToggleHintBackground;

  /// No description provided for @warningNotifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Which warnings notify you'**
  String get warningNotifyTitle;

  /// No description provided for @warningNotifyIntro.
  ///
  /// In en, this message translates to:
  /// **'Everything else is shown in the app only.'**
  String get warningNotifyIntro;

  /// No description provided for @warningNotifyOff.
  ///
  /// In en, this message translates to:
  /// **'Switch notifications on above for this choice to take effect.'**
  String get warningNotifyOff;

  /// No description provided for @warningNotifyDistrictOnly.
  ///
  /// In en, this message translates to:
  /// **'{place} only'**
  String warningNotifyDistrictOnly(String place);

  /// No description provided for @warningNotifyDistrictOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Warnings for other districts of the state are shown in the app only.'**
  String get warningNotifyDistrictOnlyHint;

  /// No description provided for @warningNotifyDistrictAndState.
  ///
  /// In en, this message translates to:
  /// **'{place} and {state}'**
  String warningNotifyDistrictAndState(String place, String state);

  /// No description provided for @warningNotifyDistrictAndStateHint.
  ///
  /// In en, this message translates to:
  /// **'Warnings for other districts of the state notify you too.'**
  String get warningNotifyDistrictAndStateHint;

  /// No description provided for @warningNotifyFollowed.
  ///
  /// In en, this message translates to:
  /// **'Other places too'**
  String get warningNotifyFollowed;

  /// No description provided for @warningNotifyNoDistrict.
  ///
  /// In en, this message translates to:
  /// **'Your main place is not set yet. Once it is, you can choose here between your city and the whole state.'**
  String get warningNotifyNoDistrict;

  /// No description provided for @warningNotifyLevel.
  ///
  /// In en, this message translates to:
  /// **'From level'**
  String get warningNotifyLevel;

  /// No description provided for @warningNotifyLevelHint.
  ///
  /// In en, this message translates to:
  /// **'Warnings without a level count as “{level}”.'**
  String warningNotifyLevelHint(String level);

  /// No description provided for @warningNotifyOwnHazards.
  ///
  /// In en, this message translates to:
  /// **'Always notify of hazards in {place}'**
  String warningNotifyOwnHazards(String place);

  /// No description provided for @warningNotifyOwnHazardsHint.
  ///
  /// In en, this message translates to:
  /// **'Contaminated drinking water, for example: civil protection often sends that at the level “Minor”. Weather and floods are not included.'**
  String get warningNotifyOwnHazardsHint;

  /// No description provided for @warningNotifyNow.
  ///
  /// In en, this message translates to:
  /// **'{running, plural, =0{No warning is in force for your places right now.} one{One warning is in force for your places right now. {ringing, plural, =0{With this choice it would not have notified you.} other{With this choice it would have notified you.}}} other{{running} warnings are in force for your places right now. {ringing, plural, =0{With this choice none of them would have notified you.} one{With this choice one of them would have notified you.} other{With this choice {ringing} of them would have notified you.}}}}'**
  String warningNotifyNow(int running, int ringing);

  /// No description provided for @warningNotifyNationwide.
  ///
  /// In en, this message translates to:
  /// **'Warnings for all of Germany, and those without a recognisable place, always notify you from the chosen level up.'**
  String get warningNotifyNationwide;

  /// No description provided for @settingsExtremeWarningsTitle.
  ///
  /// In en, this message translates to:
  /// **'Extreme warnings through Do Not Disturb'**
  String get settingsExtremeWarningsTitle;

  /// No description provided for @notificationChannelWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get notificationChannelWarnings;

  /// No description provided for @notificationChannelExtremeWarnings.
  ///
  /// In en, this message translates to:
  /// **'Extreme warnings'**
  String get notificationChannelExtremeWarnings;

  /// No description provided for @notificationChannelExtremeWarningsBody.
  ///
  /// In en, this message translates to:
  /// **'Warnings of the highest level, such as evacuations.'**
  String get notificationChannelExtremeWarningsBody;

  /// No description provided for @notificationChannelExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiring supplies'**
  String get notificationChannelExpiry;

  /// No description provided for @notificationChannelDocumentDeadlines.
  ///
  /// In en, this message translates to:
  /// **'Document deadlines'**
  String get notificationChannelDocumentDeadlines;

  /// No description provided for @notificationChannelRefill.
  ///
  /// In en, this message translates to:
  /// **'Prescriptions'**
  String get notificationChannelRefill;

  /// No description provided for @notificationChannelCharge.
  ///
  /// In en, this message translates to:
  /// **'Batteries'**
  String get notificationChannelCharge;

  /// No description provided for @notificationChannelEquipmentChecks.
  ///
  /// In en, this message translates to:
  /// **'Check batteries and devices'**
  String get notificationChannelEquipmentChecks;

  /// No description provided for @notificationChannelBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get notificationChannelBackup;

  /// No description provided for @notificationChannelReview.
  ///
  /// In en, this message translates to:
  /// **'Review of your own details'**
  String get notificationChannelReview;

  /// No description provided for @notificationChannelOutage.
  ///
  /// In en, this message translates to:
  /// **'Power cut clock'**
  String get notificationChannelOutage;

  /// No description provided for @notificationChannelOutageRunning.
  ///
  /// In en, this message translates to:
  /// **'Power cut in progress'**
  String get notificationChannelOutageRunning;

  /// No description provided for @notificationChannelOutageDevices.
  ///
  /// In en, this message translates to:
  /// **'Your own devices in a power cut'**
  String get notificationChannelOutageDevices;

  /// No description provided for @notificationChannelWarningDay.
  ///
  /// In en, this message translates to:
  /// **'National warning day'**
  String get notificationChannelWarningDay;

  /// No description provided for @settingsExtremeWarningsHint.
  ///
  /// In en, this message translates to:
  /// **'Android sets this per channel, and only you can allow it. Opens the channel “Extreme Warnungen”; switch on “Override Do Not Disturb” there. Other warnings stay quiet.'**
  String get settingsExtremeWarningsHint;

  /// No description provided for @settingsExtremeWarningsFailed.
  ///
  /// In en, this message translates to:
  /// **'The setting could not be opened. It is under Settings → Apps → PreppSuite → Notifications → Extreme Warnungen.'**
  String get settingsExtremeWarningsFailed;

  /// No description provided for @settingsUseLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Determine state via location'**
  String get settingsUseLocationButton;

  /// No description provided for @settingsLocationNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t match your location to a German state.'**
  String get settingsLocationNoMatchMessage;

  /// No description provided for @shelterMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Shelters'**
  String get shelterMapTitle;

  /// No description provided for @shelterInfoLine.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap and WWBOTA/DLBOTA loaded within {radius} km.'**
  String shelterInfoLine(int radius);

  /// No description provided for @shelterInfoLineIdle.
  ///
  /// In en, this message translates to:
  /// **'Sources: OpenStreetMap and WWBOTA/DLBOTA, within {radius} km.'**
  String shelterInfoLineIdle(int radius);

  /// No description provided for @shelterLegendTitle.
  ///
  /// In en, this message translates to:
  /// **'Marker guide'**
  String get shelterLegendTitle;

  /// No description provided for @shelterLegendSummary.
  ///
  /// In en, this message translates to:
  /// **'Green {green} · Yellow {yellow} · Red {red}'**
  String shelterLegendSummary(int green, int yellow, int red);

  /// No description provided for @shelterLegendGreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get shelterLegendGreenLabel;

  /// No description provided for @shelterLegendGreenDescription.
  ///
  /// In en, this message translates to:
  /// **'officially confirmed as a usable shelter'**
  String get shelterLegendGreenDescription;

  /// No description provided for @shelterLegendYellowLabel.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get shelterLegendYellowLabel;

  /// No description provided for @shelterLegendYellowDescription.
  ///
  /// In en, this message translates to:
  /// **'possible shelter, access/use unconfirmed'**
  String get shelterLegendYellowDescription;

  /// No description provided for @shelterLegendRedLabel.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get shelterLegendRedLabel;

  /// No description provided for @shelterLegendRedDescription.
  ///
  /// In en, this message translates to:
  /// **'not released, historical, or informational only'**
  String get shelterLegendRedDescription;

  /// No description provided for @shelterLegendBlueLabel.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get shelterLegendBlueLabel;

  /// No description provided for @shelterLegendBlueDescription.
  ///
  /// In en, this message translates to:
  /// **'official public shelter; used only when the authorities order it'**
  String get shelterLegendBlueDescription;

  /// No description provided for @shelterDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This map does not replace an official warning, evacuation, or emergency-response instruction.'**
  String get shelterDisclaimer;

  /// No description provided for @shelterNoConfirmedShelters.
  ///
  /// In en, this message translates to:
  /// **'No currently released public shelters are known in Germany in the loaded official data. If that changes, they\'ll appear here in green.'**
  String get shelterNoConfirmedShelters;

  /// No description provided for @shelterFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All {count}'**
  String shelterFilterAll(int count);

  /// No description provided for @shelterFilterCount.
  ///
  /// In en, this message translates to:
  /// **'{label} {count}'**
  String shelterFilterCount(String label, int count);

  /// No description provided for @shelterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Postal code or place'**
  String get shelterSearchHint;

  /// No description provided for @shelterSearchButton.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get shelterSearchButton;

  /// No description provided for @shelterSearchNoResult.
  ///
  /// In en, this message translates to:
  /// **'No result found.'**
  String get shelterSearchNoResult;

  /// No description provided for @shelterUseLocationButton.
  ///
  /// In en, this message translates to:
  /// **'Investigate current location'**
  String get shelterUseLocationButton;

  /// No description provided for @shelterRefreshButton.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get shelterRefreshButton;

  /// No description provided for @shelterWwbotaErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'WWBOTA/DLBOTA could not be loaded.'**
  String get shelterWwbotaErrorMessage;

  /// No description provided for @shelterOverpassErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap/Overpass could not be loaded.'**
  String get shelterOverpassErrorMessage;

  /// No description provided for @shelterEmptyPrompt.
  ///
  /// In en, this message translates to:
  /// **'No location loaded yet. Use your current location or search for a place.'**
  String get shelterEmptyPrompt;

  /// No description provided for @shelterListHeading.
  ///
  /// In en, this message translates to:
  /// **'Shelters found'**
  String get shelterListHeading;

  /// No description provided for @shelterListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this radius. Try a wider one, or a different place.'**
  String get shelterListEmpty;

  /// No description provided for @shelterListUnanswered.
  ///
  /// In en, this message translates to:
  /// **'No match, but at least one source did not answer. Whether there is anything here is open.'**
  String get shelterListUnanswered;

  /// No description provided for @shelterDistanceMeters.
  ///
  /// In en, this message translates to:
  /// **'{meters} m {direction}'**
  String shelterDistanceMeters(int meters, String direction);

  /// No description provided for @shelterDistanceKilometers.
  ///
  /// In en, this message translates to:
  /// **'{km} km {direction}'**
  String shelterDistanceKilometers(String km, String direction);

  /// No description provided for @shelterListSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{distance} · {confidence} · {source}'**
  String shelterListSubtitle(String distance, String confidence, String source);

  /// No description provided for @shelterCapacity.
  ///
  /// In en, this message translates to:
  /// **'laid out for {count} people'**
  String shelterCapacity(int count);

  /// No description provided for @officialShelterUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Public shelter'**
  String get officialShelterUnnamed;

  /// No description provided for @shelterDirectionNorth.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get shelterDirectionNorth;

  /// No description provided for @shelterDirectionNorthEast.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get shelterDirectionNorthEast;

  /// No description provided for @shelterDirectionEast.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get shelterDirectionEast;

  /// No description provided for @shelterDirectionSouthEast.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get shelterDirectionSouthEast;

  /// No description provided for @shelterDirectionSouth.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get shelterDirectionSouth;

  /// No description provided for @shelterDirectionSouthWest.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get shelterDirectionSouthWest;

  /// No description provided for @shelterDirectionWest.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get shelterDirectionWest;

  /// No description provided for @shelterDirectionNorthWest.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get shelterDirectionNorthWest;

  /// No description provided for @shelterShowOnMap.
  ///
  /// In en, this message translates to:
  /// **'Show {name} on the map'**
  String shelterShowOnMap(String name);

  /// No description provided for @shelterMarkerTooltip.
  ///
  /// In en, this message translates to:
  /// **'{name} · {confidence} · {source}'**
  String shelterMarkerTooltip(String name, String confidence, String source);

  /// No description provided for @expiryReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Supply expiring soon'**
  String get expiryReminderTitle;

  /// No description provided for @expiryReminderBody.
  ///
  /// In en, this message translates to:
  /// **'{name} expires in {days} days.'**
  String expiryReminderBody(String name, int days);

  /// No description provided for @expiryReminderBodyMedicine.
  ///
  /// In en, this message translates to:
  /// **'A medicine expires in {days} days.'**
  String expiryReminderBodyMedicine(int days);

  /// No description provided for @expiryReminderBodyMedicineTomorrow.
  ///
  /// In en, this message translates to:
  /// **'A medicine expires tomorrow.'**
  String get expiryReminderBodyMedicineTomorrow;

  /// No description provided for @expiryReminderBodyTomorrow.
  ///
  /// In en, this message translates to:
  /// **'{name} expires tomorrow.'**
  String expiryReminderBodyTomorrow(String name);

  /// No description provided for @settingsExpiryRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'A reminder before a supply expires. Choose how many days ahead.'**
  String get settingsExpiryRemindersHint;

  /// No description provided for @settingsExpiryRemindersDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications above so reminders can be scheduled.'**
  String get settingsExpiryRemindersDisabledHint;

  /// No description provided for @settingsExpiryRemindersNoneHint.
  ///
  /// In en, this message translates to:
  /// **'No lead time selected — no reminders will be scheduled.'**
  String get settingsExpiryRemindersNoneHint;

  /// No description provided for @settingsScheduledRemindersUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Linux does not support scheduled notifications.'**
  String get settingsScheduledRemindersUnsupported;

  /// No description provided for @settingsChargeReminderHint.
  ///
  /// In en, this message translates to:
  /// **'Reminds you to charge and test power banks, rechargeable batteries, torches and emergency radios.'**
  String get settingsChargeReminderHint;

  /// No description provided for @settingsChargeReminderDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications above to schedule the charging reminder.'**
  String get settingsChargeReminderDisabledHint;

  /// No description provided for @settingsChargeReminderNoneHint.
  ///
  /// In en, this message translates to:
  /// **'No charging reminder is scheduled.'**
  String get settingsChargeReminderNoneHint;

  /// No description provided for @settingsChargeReminderCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom…'**
  String get settingsChargeReminderCustom;

  /// No description provided for @settingsChargeReminderCustomTitle.
  ///
  /// In en, this message translates to:
  /// **'Own interval'**
  String get settingsChargeReminderCustomTitle;

  /// No description provided for @settingsChargeReminderCustomLabel.
  ///
  /// In en, this message translates to:
  /// **'Days between checks'**
  String get settingsChargeReminderCustomLabel;

  /// No description provided for @settingsChargeReminderCustomInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number between {min} and {max}.'**
  String settingsChargeReminderCustomInvalid(int min, int max);

  /// No description provided for @settingsChargeReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsChargeReminderOff;

  /// No description provided for @chargeReminderInterval.
  ///
  /// In en, this message translates to:
  /// **'every {days} days'**
  String chargeReminderInterval(int days);

  /// No description provided for @chargeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Check batteries and devices'**
  String get chargeReminderTitle;

  /// No description provided for @chargeReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Charge and test power banks, rechargeable batteries, torches and emergency radios.'**
  String get chargeReminderBody;

  /// No description provided for @expiryLeadDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String expiryLeadDaysLabel(int days);

  /// No description provided for @itemExpiryRemindersLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminders for this item'**
  String get itemExpiryRemindersLabel;

  /// No description provided for @itemExpiryRemindersTitle.
  ///
  /// In en, this message translates to:
  /// **'Lead time for this item'**
  String get itemExpiryRemindersTitle;

  /// No description provided for @itemExpiryRemindersHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to this entry only. Without one of its own, what counts is the setting made for the whole household.'**
  String get itemExpiryRemindersHint;

  /// No description provided for @itemExpiryRemindersDefault.
  ///
  /// In en, this message translates to:
  /// **'As set for the household'**
  String get itemExpiryRemindersDefault;

  /// No description provided for @itemExpiryRemindersOwn.
  ///
  /// In en, this message translates to:
  /// **'Its own lead times'**
  String get itemExpiryRemindersOwn;

  /// No description provided for @itemExpiryRemindersNever.
  ///
  /// In en, this message translates to:
  /// **'Never remind me about this item'**
  String get itemExpiryRemindersNever;

  /// No description provided for @itemExpiryRemindersNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get itemExpiryRemindersNone;

  /// No description provided for @itemExpiryRemindersDefaultNone.
  ///
  /// In en, this message translates to:
  /// **'As the household: no reminder'**
  String get itemExpiryRemindersDefaultNone;

  /// No description provided for @itemExpiryRemindersDefaultWith.
  ///
  /// In en, this message translates to:
  /// **'As the household: {days}'**
  String itemExpiryRemindersDefaultWith(String days);

  /// No description provided for @expiryLeadDayOneLabel.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get expiryLeadDayOneLabel;

  /// No description provided for @consumeAction.
  ///
  /// In en, this message translates to:
  /// **'Use up'**
  String get consumeAction;

  /// No description provided for @consumeDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Use up {name}'**
  String consumeDialogTitle(String name);

  /// No description provided for @consumeDialogAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get consumeDialogAmountLabel;

  /// No description provided for @consumeDialogRemaining.
  ///
  /// In en, this message translates to:
  /// **'In stock: {quantity} {unit}'**
  String consumeDialogRemaining(String quantity, String unit);

  /// No description provided for @consumeDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deduct'**
  String get consumeDialogConfirm;

  /// No description provided for @consumeDialogAll.
  ///
  /// In en, this message translates to:
  /// **'Used up entirely'**
  String get consumeDialogAll;

  /// No description provided for @consumeInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount must be greater than 0 and at most the stock on hand.'**
  String get consumeInvalidAmount;

  /// No description provided for @consumeDialogEquals.
  ///
  /// In en, this message translates to:
  /// **'That is {amount} {unit}.'**
  String consumeDialogEquals(String amount, String unit);

  /// No description provided for @consumeDialogAmountHint.
  ///
  /// In en, this message translates to:
  /// **'How much {unit}?'**
  String consumeDialogAmountHint(String unit);

  /// No description provided for @packageNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Package (optional)'**
  String get packageNameLabel;

  /// No description provided for @packageNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. jar, tin, piece'**
  String get packageNameHint;

  /// No description provided for @packageSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Contents per package'**
  String get packageSizeLabel;

  /// No description provided for @packageHelp.
  ///
  /// In en, this message translates to:
  /// **'Lets you deduct what was used in whole packages; the app converts to {unit}.'**
  String packageHelp(String unit);

  /// No description provided for @packageIncomplete.
  ///
  /// In en, this message translates to:
  /// **'A package needs both a name and its contents.'**
  String get packageIncomplete;

  /// No description provided for @packageSizeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above 0.'**
  String get packageSizeInvalid;

  /// No description provided for @inventoryPackageCount.
  ///
  /// In en, this message translates to:
  /// **'{count} × {package}'**
  String inventoryPackageCount(String count, String package);

  /// No description provided for @inventoryPackageCountApprox.
  ///
  /// In en, this message translates to:
  /// **'≈ {count} × {package}'**
  String inventoryPackageCountApprox(String count, String package);

  /// No description provided for @syncAgeMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} minutes'**
  String syncAgeMinutes(int count);

  /// No description provided for @syncAgeHours.
  ///
  /// In en, this message translates to:
  /// **'{count} hours'**
  String syncAgeHours(int count);

  /// No description provided for @syncAgeDays.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String syncAgeDays(int count);

  /// No description provided for @csvExportButton.
  ///
  /// In en, this message translates to:
  /// **'Export as CSV'**
  String get csvExportButton;

  /// No description provided for @csvExportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save supplies as CSV'**
  String get csvExportDialogTitle;

  /// No description provided for @csvExportFileName.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-supplies'**
  String get csvExportFileName;

  /// No description provided for @csvExportSuccessMessage.
  ///
  /// In en, this message translates to:
  /// **'{count} items exported'**
  String csvExportSuccessMessage(int count);

  /// No description provided for @csvExportEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'There are no items to export yet.'**
  String get csvExportEmptyMessage;

  /// No description provided for @csvExportErrorMessage.
  ///
  /// In en, this message translates to:
  /// **'The file could not be written.'**
  String get csvExportErrorMessage;

  /// No description provided for @calendarExportButton.
  ///
  /// In en, this message translates to:
  /// **'Expiry dates as calendar'**
  String get calendarExportButton;

  /// No description provided for @calendarExportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save expiry dates as a calendar file'**
  String get calendarExportDialogTitle;

  /// No description provided for @calendarExportFileName.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-expiry-dates'**
  String get calendarExportFileName;

  /// No description provided for @calendarExportEmpty.
  ///
  /// In en, this message translates to:
  /// **'No item has an upcoming expiry date, and the battery reminder is off.'**
  String get calendarExportEmpty;

  /// No description provided for @calendarExportSuccess.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Calendar file saved with the battery reminder} =1{Calendar file saved with one expiry date} other{Calendar file saved with {count} expiry dates}}'**
  String calendarExportSuccess(int count);

  /// No description provided for @calendarExpiryTitle.
  ///
  /// In en, this message translates to:
  /// **'Best before: {name}'**
  String calendarExpiryTitle(String name);

  /// No description provided for @profileSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your household'**
  String get profileSetupTitle;

  /// No description provided for @profileSetupIntro.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite runs entirely on this device. There is no account and no server — just these details, so warnings and supply targets match your situation.'**
  String get profileSetupIntro;

  /// No description provided for @profileSetupSubmit.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get profileSetupSubmit;

  /// Screen-reader name of the minus button beside a counter.
  ///
  /// In en, this message translates to:
  /// **'One fewer: {label}'**
  String stepperDecrease(String label);

  /// Screen-reader name of the plus button beside a counter.
  ///
  /// In en, this message translates to:
  /// **'One more: {label}'**
  String stepperIncrease(String label);

  /// Spoken form of a counter, so the number is not read on its own.
  ///
  /// In en, this message translates to:
  /// **'{label}: {value}'**
  String stepperValue(String label, int value);

  /// No description provided for @deleteItemAction.
  ///
  /// In en, this message translates to:
  /// **'Delete “{item}”'**
  String deleteItemAction(String item);

  /// No description provided for @mapDownloadSearchAction.
  ///
  /// In en, this message translates to:
  /// **'Search for this place'**
  String get mapDownloadSearchAction;

  /// Banner line, so severity is a word and not only a colour.
  ///
  /// In en, this message translates to:
  /// **'{severity}: {headline}'**
  String warningBannerSeverity(String severity, String headline);

  /// No description provided for @shoppingListTitle.
  ///
  /// In en, this message translates to:
  /// **'Shopping list'**
  String get shoppingListTitle;

  /// No description provided for @shoppingListTargetHeading.
  ///
  /// In en, this message translates to:
  /// **'Against the target for {days} days'**
  String shoppingListTargetHeading(int days);

  /// No description provided for @shoppingListTargetMet.
  ///
  /// In en, this message translates to:
  /// **'Water and energy are covered for {days} days.'**
  String shoppingListTargetMet(int days);

  /// No description provided for @shoppingListWaterGap.
  ///
  /// In en, this message translates to:
  /// **'{liters} l of water still to buy'**
  String shoppingListWaterGap(String liters);

  /// No description provided for @shoppingListEnergyGap.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal of food still to buy'**
  String shoppingListEnergyGap(String kcal);

  /// No description provided for @shoppingListDaysCovered.
  ///
  /// In en, this message translates to:
  /// **'The stores currently last {covered} of {days} days.'**
  String shoppingListDaysCovered(int covered, int days);

  /// No description provided for @shoppingListDaysUnknown.
  ///
  /// In en, this message translates to:
  /// **'No people in the household, so there is nothing to work out.'**
  String get shoppingListDaysUnknown;

  /// No description provided for @shoppingListItemsHeading.
  ///
  /// In en, this message translates to:
  /// **'Below the minimum'**
  String get shoppingListItemsHeading;

  /// No description provided for @shoppingListItemsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is below its minimum.'**
  String get shoppingListItemsEmpty;

  /// No description provided for @shoppingListNoMinimums.
  ///
  /// In en, this message translates to:
  /// **'Only items you gave a minimum quantity appear here. Set one on an item and it will be watched.'**
  String get shoppingListNoMinimums;

  /// No description provided for @shoppingListShortfall.
  ///
  /// In en, this message translates to:
  /// **'{amount} {unit} short of {minimum}'**
  String shoppingListShortfall(String amount, String unit, String minimum);

  /// No description provided for @shoppingListCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy list'**
  String get shoppingListCopy;

  /// No description provided for @shoppingListCopied.
  ///
  /// In en, this message translates to:
  /// **'Shopping list copied.'**
  String get shoppingListCopied;

  /// No description provided for @rotationTitle.
  ///
  /// In en, this message translates to:
  /// **'Use next'**
  String get rotationTitle;

  /// No description provided for @rotationExpiredHeading.
  ///
  /// In en, this message translates to:
  /// **'Past its date'**
  String get rotationExpiredHeading;

  /// No description provided for @rotationSoonHeading.
  ///
  /// In en, this message translates to:
  /// **'Use soon'**
  String get rotationSoonHeading;

  /// No description provided for @rotationLaterHeading.
  ///
  /// In en, this message translates to:
  /// **'Keeps for now'**
  String get rotationLaterHeading;

  /// No description provided for @rotationExpiredSince.
  ///
  /// In en, this message translates to:
  /// **'{days} days past'**
  String rotationExpiredSince(int days);

  /// No description provided for @rotationExpiresToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get rotationExpiresToday;

  /// No description provided for @rotationDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{days} days left'**
  String rotationDaysLeft(int days);

  /// No description provided for @rotationEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here to rotate. Only items with a date and something left in them are listed.'**
  String get rotationEmpty;

  /// No description provided for @rotationHint.
  ///
  /// In en, this message translates to:
  /// **'Salt and the like carry no date and are left out on purpose — they would bury the rows that do have one.'**
  String get rotationHint;

  /// No description provided for @consumeScanAction.
  ///
  /// In en, this message translates to:
  /// **'Scan to use'**
  String get consumeScanAction;

  /// No description provided for @consumeScanNotFound.
  ///
  /// In en, this message translates to:
  /// **'No item with barcode {barcode} in this household.'**
  String consumeScanNotFound(String barcode);

  /// No description provided for @sharingErrorLocked.
  ///
  /// In en, this message translates to:
  /// **'This folder is encrypted and this device does not have the passphrase. Nothing is being read or written until you enter it.'**
  String get sharingErrorLocked;

  /// No description provided for @folderEncryptionOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Everything in the folder is readable by anyone who can see it — including your sync provider. Photos from the inventory and the household inventory, emergency cards, medicines in use, the result of the heavy rain and flood check and the place for daylight therefore stay on each device until the folder is encrypted.'**
  String get folderEncryptionOff;

  /// No description provided for @folderEncryptionOn.
  ///
  /// In en, this message translates to:
  /// **'On. The folder holds only sealed files. Photos from the inventory and the household inventory, emergency cards, medicines in use, the result of the heavy rain and flood check and the place for daylight travel with them, sealed.'**
  String get folderEncryptionOn;

  /// No description provided for @folderEncryptionOnPlainLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{On, but the folder still holds one device file in plain text, from a device that no longer takes part or does not have the passphrase yet. Anyone who can see the folder can read it.} other{On, but the folder still holds {count} device files in plain text, from devices that no longer take part or do not have the passphrase yet. Anyone who can see the folder can read them.}}'**
  String folderEncryptionOnPlainLeft(int count);

  /// No description provided for @folderEncryptionDeletePlain.
  ///
  /// In en, this message translates to:
  /// **'Delete plain-text files'**
  String get folderEncryptionDeletePlain;

  /// No description provided for @folderEncryptionDeletePlainBody.
  ///
  /// In en, this message translates to:
  /// **'Only device files in plain text are deleted. The other devices have not read them since encryption was turned on. A device that still takes part writes its file again, sealed, once it has the passphrase.'**
  String get folderEncryptionDeletePlainBody;

  /// No description provided for @folderEncryptionPlainDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One plain-text file deleted.} other{{count} plain-text files deleted.}}'**
  String folderEncryptionPlainDeleted(int count);

  /// No description provided for @folderEncryptionEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on encryption'**
  String get folderEncryptionEnable;

  /// No description provided for @folderEncryptionUnlock.
  ///
  /// In en, this message translates to:
  /// **'Enter passphrase'**
  String get folderEncryptionUnlock;

  /// No description provided for @folderEncryptionPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get folderEncryptionPassphrase;

  /// No description provided for @folderEncryptionRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat passphrase'**
  String get folderEncryptionRepeat;

  /// No description provided for @folderEncryptionMismatch.
  ///
  /// In en, this message translates to:
  /// **'The two entries are not the same.'**
  String get folderEncryptionMismatch;

  /// No description provided for @folderEncryptionTooShort.
  ///
  /// In en, this message translates to:
  /// **'At least {count} characters. This is the only thing standing between the folder and whoever can read it.'**
  String folderEncryptionTooShort(int count);

  /// No description provided for @folderEncryptionWrong.
  ///
  /// In en, this message translates to:
  /// **'That passphrase does not open this folder.'**
  String get folderEncryptionWrong;

  /// No description provided for @folderEncryptionNoRecovery.
  ///
  /// In en, this message translates to:
  /// **'There is no way back in without it. PreppSuite cannot reset it, and neither can anyone else — write it down somewhere safe before you continue.'**
  String get folderEncryptionNoRecovery;

  /// No description provided for @folderEncryptionOtherDevices.
  ///
  /// In en, this message translates to:
  /// **'Every other device in this household has to be updated and given the same passphrase. Until it is, it stops seeing new rows.'**
  String get folderEncryptionOtherDevices;

  /// No description provided for @folderEncryptionEnabled.
  ///
  /// In en, this message translates to:
  /// **'The shared folder is now encrypted.'**
  String get folderEncryptionEnabled;

  /// No description provided for @folderEncryptionUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Folder unlocked.'**
  String get folderEncryptionUnlocked;

  /// No description provided for @householdPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency plan'**
  String get householdPlanTitle;

  /// No description provided for @householdPlanIntro.
  ///
  /// In en, this message translates to:
  /// **'Agreed before it is needed. Everyone in the household should know these by heart, so write down only what you would actually say out loud.'**
  String get householdPlanIntro;

  /// No description provided for @householdPlanEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing agreed yet.'**
  String get householdPlanEmpty;

  /// No description provided for @householdPlanMeetingNear.
  ///
  /// In en, this message translates to:
  /// **'Meeting point nearby'**
  String get householdPlanMeetingNear;

  /// No description provided for @householdPlanMeetingNearHint.
  ///
  /// In en, this message translates to:
  /// **'Reachable on foot, without a plan — the corner, the neighbour\'s drive.'**
  String get householdPlanMeetingNearHint;

  /// No description provided for @householdPlanMeetingFar.
  ///
  /// In en, this message translates to:
  /// **'Meeting point further out'**
  String get householdPlanMeetingFar;

  /// No description provided for @householdPlanMeetingFarHint.
  ///
  /// In en, this message translates to:
  /// **'For when the whole area is cleared and the near one cannot be reached.'**
  String get householdPlanMeetingFarHint;

  /// No description provided for @householdPlanContactName.
  ///
  /// In en, this message translates to:
  /// **'Out-of-area contact'**
  String get householdPlanContactName;

  /// No description provided for @householdPlanContactNameHint.
  ///
  /// In en, this message translates to:
  /// **'Someone outside the region everyone rings. Local lines are the first to congest; a call to the next county often gets through when one across the street does not.'**
  String get householdPlanContactNameHint;

  /// No description provided for @householdPlanContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Their number'**
  String get householdPlanContactPhone;

  /// No description provided for @householdPlanKitLocation.
  ///
  /// In en, this message translates to:
  /// **'Where the emergency luggage is'**
  String get householdPlanKitLocation;

  /// No description provided for @householdPlanKitLocationHint.
  ///
  /// In en, this message translates to:
  /// **'So nobody searches for it in the dark.'**
  String get householdPlanKitLocationHint;

  /// No description provided for @householdPlanShutoff.
  ///
  /// In en, this message translates to:
  /// **'Where water, gas and power are shut off'**
  String get householdPlanShutoff;

  /// No description provided for @householdPlanContactPoint.
  ///
  /// In en, this message translates to:
  /// **'The municipality\'s contact point'**
  String get householdPlanContactPoint;

  /// No description provided for @householdPlanContactPointHint.
  ///
  /// In en, this message translates to:
  /// **'The building on emergency power that opens when the power has been out for a long time – it gives information, and an emergency call can be handed over there when no phone works. Its name changes with the state; the municipality knows where the nearest one is. Not a meeting point – this is where you go for help, not to find each other.'**
  String get householdPlanContactPointHint;

  /// No description provided for @householdPlanNotes.
  ///
  /// In en, this message translates to:
  /// **'Anything else'**
  String get householdPlanNotes;

  /// No description provided for @householdPlanSaved.
  ///
  /// In en, this message translates to:
  /// **'Plan saved.'**
  String get householdPlanSaved;

  /// No description provided for @householdPlanCleared.
  ///
  /// In en, this message translates to:
  /// **'Plan removed.'**
  String get householdPlanCleared;

  /// No description provided for @householdPlanClear.
  ///
  /// In en, this message translates to:
  /// **'Remove plan'**
  String get householdPlanClear;

  /// No description provided for @householdPlanClearConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the plan for every device in this household?'**
  String get householdPlanClearConfirm;

  /// No description provided for @householdPlanShared.
  ///
  /// In en, this message translates to:
  /// **'This plan reaches every device in the household through the shared folder.'**
  String get householdPlanShared;

  /// No description provided for @householdPlanNothingEntered.
  ///
  /// In en, this message translates to:
  /// **'Write down at least one thing before saving.'**
  String get householdPlanNothingEntered;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Is this still right?'**
  String get reviewTitle;

  /// No description provided for @reviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Numbers change, medicines change, children outgrow the clothes in the emergency kit. Here you go through your own details, card by card. You can stop at any time and carry on from there next time.'**
  String get reviewIntro;

  /// No description provided for @reviewDue.
  ///
  /// In en, this message translates to:
  /// **'Your own details are due for a review.'**
  String get reviewDue;

  /// No description provided for @reviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next review: {date}'**
  String reviewNext(String date);

  /// No description provided for @reviewNoReminder.
  ///
  /// In en, this message translates to:
  /// **'No reminder set'**
  String get reviewNoReminder;

  /// No description provided for @reviewGoOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Go through the open item (1)} other{Go through the open items ({count})}}'**
  String reviewGoOpen(int count);

  /// No description provided for @reviewGoAll.
  ///
  /// In en, this message translates to:
  /// **'Go through everything'**
  String get reviewGoAll;

  /// No description provided for @reviewProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String reviewProgress(int current, int total);

  /// No description provided for @reviewConfirm.
  ///
  /// In en, this message translates to:
  /// **'Still right'**
  String get reviewConfirm;

  /// No description provided for @reviewChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get reviewChange;

  /// No description provided for @reviewEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter'**
  String get reviewEnter;

  /// No description provided for @reviewLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get reviewLater;

  /// No description provided for @reviewPrintAgain.
  ///
  /// In en, this message translates to:
  /// **'Print again'**
  String get reviewPrintAgain;

  /// No description provided for @reviewPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get reviewPrint;

  /// No description provided for @reviewPrintFine.
  ///
  /// In en, this message translates to:
  /// **'Fine as it is'**
  String get reviewPrintFine;

  /// No description provided for @reviewConfirmedOn.
  ///
  /// In en, this message translates to:
  /// **'Confirmed: {date}'**
  String reviewConfirmedOn(String date);

  /// No description provided for @reviewChangedOn.
  ///
  /// In en, this message translates to:
  /// **'Last changed: {date}'**
  String reviewChangedOn(String date);

  /// No description provided for @reviewNeverConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed yet'**
  String get reviewNeverConfirmed;

  /// No description provided for @reviewDoneAll.
  ///
  /// In en, this message translates to:
  /// **'Everything reviewed.'**
  String get reviewDoneAll;

  /// No description provided for @reviewDoneOpen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item is still open.} other{{count} items are still open.}} You can carry on at any time.'**
  String reviewDoneOpen(int count);

  /// No description provided for @reviewPeopleTitle.
  ///
  /// In en, this message translates to:
  /// **'Who lives here'**
  String get reviewPeopleTitle;

  /// No description provided for @reviewPeopleHint.
  ///
  /// In en, this message translates to:
  /// **'Are the numbers still right? The app works out water and food from them.'**
  String get reviewPeopleHint;

  /// No description provided for @reviewPeopleCards.
  ///
  /// In en, this message translates to:
  /// **'Emergency cards: {names}'**
  String reviewPeopleCards(String names);

  /// No description provided for @reviewCardHint.
  ///
  /// In en, this message translates to:
  /// **'Are the details and numbers on this card still right?'**
  String get reviewCardHint;

  /// No description provided for @reviewCardNameOnly.
  ///
  /// In en, this message translates to:
  /// **'So far the card holds only the name.'**
  String get reviewCardNameOnly;

  /// No description provided for @reviewContactHint.
  ///
  /// In en, this message translates to:
  /// **'Best to ring briefly: is the number still right, and does the person know that everyone rings them in an emergency?'**
  String get reviewContactHint;

  /// No description provided for @reviewContactCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get reviewContactCall;

  /// No description provided for @reviewMeetingHint.
  ///
  /// In en, this message translates to:
  /// **'Are the places still as they were, and does everyone know them by heart?'**
  String get reviewMeetingHint;

  /// No description provided for @reviewRegionTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning region'**
  String get reviewRegionTitle;

  /// No description provided for @reviewRegionHint.
  ///
  /// In en, this message translates to:
  /// **'Are the warnings still for the right place?'**
  String get reviewRegionHint;

  /// No description provided for @reviewKitTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency kit'**
  String get reviewKitTitle;

  /// No description provided for @reviewKitHint.
  ///
  /// In en, this message translates to:
  /// **'Do the clothes still fit, the children’s above all? Are medicines, copies and batteries still usable?'**
  String get reviewKitHint;

  /// No description provided for @reviewPrintTitle.
  ///
  /// In en, this message translates to:
  /// **'Printed copy'**
  String get reviewPrintTitle;

  /// No description provided for @reviewPrintedOn.
  ///
  /// In en, this message translates to:
  /// **'Last printed: {date}'**
  String reviewPrintedOn(String date);

  /// No description provided for @reviewPrintedNever.
  ///
  /// In en, this message translates to:
  /// **'The app knows of no printed copy. On paper the plan helps even when the battery is flat.'**
  String get reviewPrintedNever;

  /// No description provided for @reviewPrintOutdated.
  ///
  /// In en, this message translates to:
  /// **'The plan or the emergency cards have been changed since.'**
  String get reviewPrintOutdated;

  /// No description provided for @reviewTaskHint.
  ///
  /// In en, this message translates to:
  /// **'Check interval from the crisis organisation'**
  String get reviewTaskHint;

  /// No description provided for @reviewReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Remind'**
  String get reviewReminderTitle;

  /// No description provided for @reviewReminderNever.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get reviewReminderNever;

  /// No description provided for @reviewReminderQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Every 3 months'**
  String get reviewReminderQuarterly;

  /// No description provided for @reviewReminderHalfYearly.
  ///
  /// In en, this message translates to:
  /// **'Every 6 months'**
  String get reviewReminderHalfYearly;

  /// No description provided for @reviewReminderYearly.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get reviewReminderYearly;

  /// No description provided for @reviewReminderTwoYearly.
  ///
  /// In en, this message translates to:
  /// **'Every 2 years'**
  String get reviewReminderTwoYearly;

  /// No description provided for @reviewReminderHint.
  ///
  /// In en, this message translates to:
  /// **'The notification names nobody and nothing from your details.'**
  String get reviewReminderHint;

  /// No description provided for @reviewReminderDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications are switched off. What is due is shown here and on the overview.'**
  String get reviewReminderDisabled;

  /// No description provided for @reviewReminderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'On this system the app cannot schedule a notification. What is due is shown here and on the overview.'**
  String get reviewReminderUnsupported;

  /// No description provided for @reviewReminderBody.
  ///
  /// In en, this message translates to:
  /// **'Time to go through your own details briefly.'**
  String get reviewReminderBody;

  /// No description provided for @reviewPlainFolder.
  ///
  /// In en, this message translates to:
  /// **'The shared folder is not encrypted, so confirmations stay on this device.'**
  String get reviewPlainFolder;

  /// No description provided for @drillsEmergencyMode.
  ///
  /// In en, this message translates to:
  /// **'Emergency mode'**
  String get drillsEmergencyMode;

  /// No description provided for @drillsCallEmergency.
  ///
  /// In en, this message translates to:
  /// **'Call 112'**
  String get drillsCallEmergency;

  /// No description provided for @drillsHarmless.
  ///
  /// In en, this message translates to:
  /// **'A drill changes no supplies and sends no messages.'**
  String get drillsHarmless;

  /// No description provided for @drillsReset.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get drillsReset;

  /// No description provided for @drillsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency mode and drills'**
  String get drillsTitle;

  /// No description provided for @drillsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A card to work through, and realistic household drills'**
  String get drillsSubtitle;

  /// No description provided for @drillsImmediateDanger.
  ///
  /// In en, this message translates to:
  /// **'In immediate danger, call 112 first. Then check the official warnings, tell your family what the household plan says, and save power.'**
  String get drillsImmediateDanger;

  /// No description provided for @drillsSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Drill mode'**
  String get drillsSectionTitle;

  /// No description provided for @emergencyCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency cards'**
  String get emergencyCardsTitle;

  /// No description provided for @emergencyCardsIntro.
  ///
  /// In en, this message translates to:
  /// **'What an ambulance would want to know, for each person in the household. Only the name is needed — a card that says nothing but a name and an allergy is worth having.'**
  String get emergencyCardsIntro;

  /// No description provided for @emergencyCardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No cards yet.'**
  String get emergencyCardsEmpty;

  /// No description provided for @emergencyCardsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 person} other{{count} people}}'**
  String emergencyCardsCount(int count);

  /// No description provided for @emergencyCardAdd.
  ///
  /// In en, this message translates to:
  /// **'Add person'**
  String get emergencyCardAdd;

  /// No description provided for @emergencyCardEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit card'**
  String get emergencyCardEdit;

  /// No description provided for @emergencyCardName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get emergencyCardName;

  /// No description provided for @emergencyCardBirthYear.
  ///
  /// In en, this message translates to:
  /// **'Year of birth'**
  String get emergencyCardBirthYear;

  /// No description provided for @emergencyCardBirthYearHint.
  ///
  /// In en, this message translates to:
  /// **'The year only. A paramedic needs roughly who they are treating, not a birthday.'**
  String get emergencyCardBirthYearHint;

  /// No description provided for @emergencyCardBloodType.
  ///
  /// In en, this message translates to:
  /// **'Blood type'**
  String get emergencyCardBloodType;

  /// No description provided for @emergencyCardAllergies.
  ///
  /// In en, this message translates to:
  /// **'Allergies'**
  String get emergencyCardAllergies;

  /// No description provided for @emergencyCardMedication.
  ///
  /// In en, this message translates to:
  /// **'Regular medication'**
  String get emergencyCardMedication;

  /// No description provided for @emergencyCardMedicationHint.
  ///
  /// In en, this message translates to:
  /// **'The thing to keep in the stores, and the thing nobody should have to guess at.'**
  String get emergencyCardMedicationHint;

  /// No description provided for @emergencyCardConditions.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get emergencyCardConditions;

  /// No description provided for @emergencyCardInsurance.
  ///
  /// In en, this message translates to:
  /// **'Health insurance'**
  String get emergencyCardInsurance;

  /// No description provided for @emergencyCardDoctor.
  ///
  /// In en, this message translates to:
  /// **'Doctor'**
  String get emergencyCardDoctor;

  /// No description provided for @emergencyCardContact.
  ///
  /// In en, this message translates to:
  /// **'Who to call about this person'**
  String get emergencyCardContact;

  /// No description provided for @emergencyCardDoctors.
  ///
  /// In en, this message translates to:
  /// **'Doctors'**
  String get emergencyCardDoctors;

  /// No description provided for @emergencyCardDoctorAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a doctor'**
  String get emergencyCardDoctorAdd;

  /// No description provided for @emergencyCardSpecialty.
  ///
  /// In en, this message translates to:
  /// **'Speciality'**
  String get emergencyCardSpecialty;

  /// No description provided for @emergencyCardSpecialtyHint.
  ///
  /// In en, this message translates to:
  /// **'GP, cardiologist'**
  String get emergencyCardSpecialtyHint;

  /// No description provided for @emergencyCardContacts.
  ///
  /// In en, this message translates to:
  /// **'Who to call about this person'**
  String get emergencyCardContacts;

  /// No description provided for @emergencyCardContactAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a contact'**
  String get emergencyCardContactAdd;

  /// No description provided for @emergencyCardRelation.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get emergencyCardRelation;

  /// No description provided for @emergencyCardRelationHint.
  ///
  /// In en, this message translates to:
  /// **'Partner, son, neighbour'**
  String get emergencyCardRelationHint;

  /// No description provided for @emergencyCardPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get emergencyCardPhone;

  /// No description provided for @emergencyCardPersonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get emergencyCardPersonRemove;

  /// No description provided for @emergencyCardNotes.
  ///
  /// In en, this message translates to:
  /// **'Anything else'**
  String get emergencyCardNotes;

  /// No description provided for @emergencyCardNameRequired.
  ///
  /// In en, this message translates to:
  /// **'A card needs a name.'**
  String get emergencyCardNameRequired;

  /// No description provided for @emergencyCardRemoved.
  ///
  /// In en, this message translates to:
  /// **'Card removed.'**
  String get emergencyCardRemoved;

  /// No description provided for @lockScreenCardAction.
  ///
  /// In en, this message translates to:
  /// **'As lock-screen picture'**
  String get lockScreenCardAction;

  /// No description provided for @lockScreenCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Picture for the lock screen'**
  String get lockScreenCardTitle;

  /// No description provided for @lockScreenCardIntro.
  ///
  /// In en, this message translates to:
  /// **'Paramedics do not unlock a stranger\'s phone, but they see its lock screen. The picture opens in the share sheet: choose \"Save Image\" there and set it as the lock-screen wallpaper in Settings.'**
  String get lockScreenCardIntro;

  /// No description provided for @lockScreenCardPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Anybody who holds the phone can read what is on the picture. Choose only what should help in an emergency.'**
  String get lockScreenCardPrivacy;

  /// No description provided for @cardPersonNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Without a name nobody knows whom to ask for on the phone.'**
  String get cardPersonNameMissing;

  /// No description provided for @lockScreenCardLeftOff.
  ///
  /// In en, this message translates to:
  /// **'Does not fit on the picture: {fields}. Choose fewer or create it anyway.'**
  String lockScreenCardLeftOff(String fields);

  /// No description provided for @lockScreenCardCreateAnyway.
  ///
  /// In en, this message translates to:
  /// **'Create anyway'**
  String get lockScreenCardCreateAnyway;

  /// No description provided for @lockScreenCardCreate.
  ///
  /// In en, this message translates to:
  /// **'Create picture'**
  String get lockScreenCardCreate;

  /// No description provided for @lockScreenCardHeading.
  ///
  /// In en, this message translates to:
  /// **'IN CASE OF EMERGENCY'**
  String get lockScreenCardHeading;

  /// No description provided for @lockScreenCardCall.
  ///
  /// In en, this message translates to:
  /// **'Call in an emergency'**
  String get lockScreenCardCall;

  /// No description provided for @lockScreenCardFailed.
  ///
  /// In en, this message translates to:
  /// **'The picture could not be created.'**
  String get lockScreenCardFailed;

  /// No description provided for @walletCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cards for wallet and jacket'**
  String get walletCardsTitle;

  /// No description provided for @walletCardsIntro.
  ///
  /// In en, this message translates to:
  /// **'An A4 sheet of bank-card-sized cards to cut out, in case you get separated or the phone is dead. A child\'s card says who to ring about the child. An adult\'s also has the contact outside the region and the meeting points.'**
  String get walletCardsIntro;

  /// No description provided for @walletCardsWearInside.
  ///
  /// In en, this message translates to:
  /// **'Wear it inside, out of sight: anybody who can read a child\'s name can call the child by it.'**
  String get walletCardsWearInside;

  /// No description provided for @walletCardsNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Address and date of birth only go onto the printout. The app does not store them. Left empty, they are not on the card.'**
  String get walletCardsNotSaved;

  /// No description provided for @walletCardsAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get walletCardsAddress;

  /// No description provided for @walletCardsBirthDate.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get walletCardsBirthDate;

  /// No description provided for @walletCardsChild.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get walletCardsChild;

  /// No description provided for @walletCardsAdult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get walletCardsAdult;

  /// No description provided for @walletCardsEmpty.
  ///
  /// In en, this message translates to:
  /// **'These cards are made from the emergency cards. Add a person there first.'**
  String get walletCardsEmpty;

  /// No description provided for @walletCardsNoNumber.
  ///
  /// In en, this message translates to:
  /// **'There is no phone number here. Enter on the emergency card who to ring.'**
  String get walletCardsNoNumber;

  /// No description provided for @walletCardsHealth.
  ///
  /// In en, this message translates to:
  /// **'Print health data too'**
  String get walletCardsHealth;

  /// No description provided for @walletCardsHealthNote.
  ///
  /// In en, this message translates to:
  /// **'What is on the emergency card, such as allergies and medication. Whoever finds the card can read it.'**
  String get walletCardsHealthNote;

  /// No description provided for @walletCardsLeftOff.
  ///
  /// In en, this message translates to:
  /// **'The card of {name} has no room for: {fields}. Shorten the details, or print anyway. The card will then say what is missing.'**
  String walletCardsLeftOff(String name, String fields);

  /// No description provided for @walletCardsPrint.
  ///
  /// In en, this message translates to:
  /// **'Print the sheet'**
  String get walletCardsPrint;

  /// No description provided for @walletCardsPrintAnyway.
  ///
  /// In en, this message translates to:
  /// **'Print anyway'**
  String get walletCardsPrintAnyway;

  /// No description provided for @walletCardsFailed.
  ///
  /// In en, this message translates to:
  /// **'The sheet could not be printed.'**
  String get walletCardsFailed;

  /// No description provided for @walletSheetHow.
  ///
  /// In en, this message translates to:
  /// **'Print at actual size (100%), not fitted to the page. Cut along the solid line and fold along the dashed one.'**
  String get walletSheetHow;

  /// No description provided for @walletSheetScale.
  ///
  /// In en, this message translates to:
  /// **'To check with a ruler: this line is 5 cm long if the scale is right.'**
  String get walletSheetScale;

  /// No description provided for @walletSheetNotAll.
  ///
  /// In en, this message translates to:
  /// **'No room on the card for: {fields}'**
  String walletSheetNotAll(String fields);

  /// No description provided for @emergencyCardRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove the card for {name}?'**
  String emergencyCardRemoveConfirm(String name);

  /// No description provided for @emergencyCardsHealthWarning.
  ///
  /// In en, this message translates to:
  /// **'This is health data. The shared folder is not encrypted, so it does not go into it and stays on this device. Encrypt the folder for it to reach your other devices.'**
  String get emergencyCardsHealthWarning;

  /// No description provided for @emergencyCardsHealthEncrypted.
  ///
  /// In en, this message translates to:
  /// **'This is health data. The shared folder it travels through is encrypted.'**
  String get emergencyCardsHealthEncrypted;

  /// No description provided for @emergencyCardBirthYearInvalid.
  ///
  /// In en, this message translates to:
  /// **'That is not a year.'**
  String get emergencyCardBirthYearInvalid;

  /// No description provided for @settingsSharingTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared folder'**
  String get settingsSharingTitle;

  /// No description provided for @sharingIntro.
  ///
  /// In en, this message translates to:
  /// **'Supplies, checklists and spending live in a folder several devices can see — a Nextcloud, Syncthing, iCloud Drive or Dropbox directory. PreppSuite only writes files there. What carries them is your choice.'**
  String get sharingIntro;

  /// No description provided for @sharingInactive.
  ///
  /// In en, this message translates to:
  /// **'This device shares nothing. Everything stays here.'**
  String get sharingInactive;

  /// No description provided for @sharingActiveFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder: {path}'**
  String sharingActiveFolder(String path);

  /// No description provided for @sharingChooseFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get sharingChooseFolderAction;

  /// No description provided for @sharingChangeFolderAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a different folder'**
  String get sharingChangeFolderAction;

  /// No description provided for @sharingLeaveAction.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get sharingLeaveAction;

  /// No description provided for @sharingSyncNowAction.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get sharingSyncNowAction;

  /// No description provided for @sharingSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing …'**
  String get sharingSyncing;

  /// No description provided for @sharingNeverSynced.
  ///
  /// In en, this message translates to:
  /// **'Never synced yet.'**
  String get sharingNeverSynced;

  /// No description provided for @sharingLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synced {age} ago.'**
  String sharingLastSynced(String age);

  /// No description provided for @sharingDeviceCount.
  ///
  /// In en, this message translates to:
  /// **'{count} devices share this folder.'**
  String sharingDeviceCount(int count);

  /// No description provided for @sharingDeviceCountOne.
  ///
  /// In en, this message translates to:
  /// **'Only this device uses the folder so far.'**
  String get sharingDeviceCountOne;

  /// No description provided for @sharingReceived.
  ///
  /// In en, this message translates to:
  /// **'Took {count} entries from other devices.'**
  String sharingReceived(int count);

  /// No description provided for @sharingUpToDate.
  ///
  /// In en, this message translates to:
  /// **'Everything is up to date.'**
  String get sharingUpToDate;

  /// No description provided for @sharingErrorUnwritable.
  ///
  /// In en, this message translates to:
  /// **'This folder cannot be written to. If PreppSuite has lost access to it, for example after a reinstall, just pick the folder again. Otherwise check that it is still there and writable.'**
  String get sharingErrorUnwritable;

  /// No description provided for @sharingErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'There is already a household in this folder, and it cannot be read. It probably comes from a newer version of PreppSuite.'**
  String get sharingErrorUnreadable;

  /// No description provided for @sharingErrorIncomplete.
  ///
  /// In en, this message translates to:
  /// **'This folder holds a household\'s data, but its identity file cannot be read right now. Wait until the folder has finished loading and try again.'**
  String get sharingErrorIncomplete;

  /// No description provided for @sharingErrorNeedsPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Your household is shared encrypted, so a new folder needs a passphrase.'**
  String get sharingErrorNeedsPassphrase;

  /// No description provided for @sharingErrorNotEncrypted.
  ///
  /// In en, this message translates to:
  /// **'There is a household in this folder without encryption, and yours is shared encrypted. So that nothing lands there unencrypted, the folder was not taken over. Pick an empty folder and PreppSuite sets it up encrypted.'**
  String get sharingErrorNotEncrypted;

  /// No description provided for @sharingErrorNothingReadable.
  ///
  /// In en, this message translates to:
  /// **'This folder holds a household\'s files, but none of them can be read here. Your own data was therefore not deleted. Wait until the folder has finished loading and try again.'**
  String get sharingErrorNothingReadable;

  /// No description provided for @sharingFoundSealedTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up the folder encrypted'**
  String get sharingFoundSealedTitle;

  /// No description provided for @sharingFoundSealedIntro.
  ///
  /// In en, this message translates to:
  /// **'The folder is empty. Your household has been shared encrypted before, so PreppSuite sets up this folder encrypted too. Choose a passphrase for it.'**
  String get sharingFoundSealedIntro;

  /// No description provided for @sharingUnlockBeforeReplaceIntro.
  ///
  /// In en, this message translates to:
  /// **'The folder is encrypted. Your own data on this device is deleted only once the passphrase opens it and the other household can be read.'**
  String get sharingUnlockBeforeReplaceIntro;

  /// No description provided for @sharingErrorVersion.
  ///
  /// In en, this message translates to:
  /// **'The files in this folder come from a newer version. Nothing was changed.'**
  String get sharingErrorVersion;

  /// No description provided for @sharingErrorFailed.
  ///
  /// In en, this message translates to:
  /// **'The sync failed. The next attempt runs on its own.'**
  String get sharingErrorFailed;

  /// No description provided for @sharingErrorInvalidRows.
  ///
  /// In en, this message translates to:
  /// **'Until this is corrected, this device does not write its data to the folder. What the other devices write still arrives.'**
  String get sharingErrorInvalidRows;

  /// No description provided for @sharingJoinedOther.
  ///
  /// In en, this message translates to:
  /// **'This device now belongs to the household “{name}”. Its existing entries came along.'**
  String sharingJoinedOther(String name);

  /// No description provided for @sharingLeaveDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing?'**
  String get sharingLeaveDialogTitle;

  /// No description provided for @sharingLeaveDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This device will stop syncing. Nothing is deleted — not here and not in the folder.'**
  String get sharingLeaveDialogBody;

  /// No description provided for @sharingLeaveDialogConfirm.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get sharingLeaveDialogConfirm;

  /// No description provided for @sharingErrorDifferentHousehold.
  ///
  /// In en, this message translates to:
  /// **'This folder belongs to a different household. Nothing was merged — two unrelated sets of data cannot be pulled apart again.'**
  String get sharingErrorDifferentHousehold;

  /// No description provided for @mapAttributionOffline.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors · © OpenMapTiles'**
  String get mapAttributionOffline;

  /// No description provided for @mapAttributionOnline.
  ///
  /// In en, this message translates to:
  /// **'OpenFreeMap © OpenMapTiles Data from OpenStreetMap'**
  String get mapAttributionOnline;

  /// No description provided for @mapAttributionMapTiler.
  ///
  /// In en, this message translates to:
  /// **'© MapTiler © OpenStreetMap contributors · © OpenMapTiles'**
  String get mapAttributionMapTiler;

  /// No description provided for @settingsOfflineMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline map'**
  String get settingsOfflineMapTitle;

  /// No description provided for @offlineMapIntro.
  ///
  /// In en, this message translates to:
  /// **'Without a map of your own the app fetches tiles from OpenFreeMap, so it needs a connection. A PMTiles file on the device replaces that entirely.'**
  String get offlineMapIntro;

  /// No description provided for @offlineMapInactive.
  ///
  /// In en, this message translates to:
  /// **'No map chosen. Tiles come from the network.'**
  String get offlineMapInactive;

  /// No description provided for @offlineMapActive.
  ///
  /// In en, this message translates to:
  /// **'{name}'**
  String offlineMapActive(String name);

  /// No description provided for @offlineMapZoomRange.
  ///
  /// In en, this message translates to:
  /// **'Zoom levels {min} to {max}.'**
  String offlineMapZoomRange(int min, int max);

  /// No description provided for @offlineMapChooseAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a map'**
  String get offlineMapChooseAction;

  /// No description provided for @offlineMapChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a different map'**
  String get offlineMapChangeAction;

  /// No description provided for @offlineMapForgetAction.
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get offlineMapForgetAction;

  /// No description provided for @offlineMapErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file cannot be read. A PMTiles version 3 archive is expected.'**
  String get offlineMapErrorUnreadable;

  /// No description provided for @storageAway.
  ///
  /// In en, this message translates to:
  /// **'The file is on a drive that is not connected right now. PreppSuite still remembers it.'**
  String get storageAway;

  /// No description provided for @storageConnectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect drive'**
  String get storageConnectAction;

  /// No description provided for @storageConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'The drive could not be connected. Is it switched on and on the network?'**
  String get storageConnectFailed;

  /// No description provided for @offlineMapErrorNotVector.
  ///
  /// In en, this message translates to:
  /// **'The archive holds finished image tiles rather than vector data. PreppSuite draws the map itself and needs vector tiles.'**
  String get offlineMapErrorNotVector;

  /// No description provided for @offlineMapErrorSchema.
  ///
  /// In en, this message translates to:
  /// **'The archive uses a different schema than the built-in map style. An OpenMapTiles-schema archive is needed — see docs/karte-offline.md in the source.'**
  String get offlineMapErrorSchema;

  /// No description provided for @navKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get navKnowledge;

  /// No description provided for @knowledgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get knowledgeTitle;

  /// No description provided for @knowledgeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No knowledge file yet'**
  String get knowledgeEmptyTitle;

  /// No description provided for @knowledgeEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'A ZIM file on the device — Kiwix\'s Wikipedia, for instance — makes looking things up independent of the network. The button below fetches one from the Kiwix library; a file that is already here can be picked.'**
  String get knowledgeEmptyBody;

  /// No description provided for @knowledgeChooseAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get knowledgeChooseAction;

  /// No description provided for @knowledgeChangeAction.
  ///
  /// In en, this message translates to:
  /// **'Choose a different file'**
  String get knowledgeChangeAction;

  /// No description provided for @articleLinkLeavesArchive.
  ///
  /// In en, this message translates to:
  /// **'That link points outside the archive. PreppSuite only shows what is in the file.'**
  String get articleLinkLeavesArchive;

  /// No description provided for @knowledgeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles'**
  String get knowledgeSearchHint;

  /// No description provided for @knowledgeSearchNote.
  ///
  /// In en, this message translates to:
  /// **'Searches titles, not the text of the articles.'**
  String get knowledgeSearchNote;

  /// No description provided for @knowledgeNoResults.
  ///
  /// In en, this message translates to:
  /// **'No title starts with “{query}”.'**
  String knowledgeNoResults(String query);

  /// No description provided for @knowledgeSuggestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to start'**
  String get knowledgeSuggestionsTitle;

  /// No description provided for @knowledgeSuggestionsBody.
  ///
  /// In en, this message translates to:
  /// **'You can keep several archives side by side and switch with one tap. The files stay where they are.'**
  String get knowledgeSuggestionsBody;

  /// No description provided for @knowledgeSuggestionWikibooks.
  ///
  /// In en, this message translates to:
  /// **'Textbooks, including a full secondary-school maths course.'**
  String get knowledgeSuggestionWikibooks;

  /// No description provided for @knowledgeSuggestionKlexikon.
  ///
  /// In en, this message translates to:
  /// **'An encyclopedia written for primary-school children.'**
  String get knowledgeSuggestionKlexikon;

  /// No description provided for @knowledgeSuggestionPhet.
  ///
  /// In en, this message translates to:
  /// **'Interactive physics, chemistry and maths experiments.'**
  String get knowledgeSuggestionPhet;

  /// No description provided for @knowledgeSuggestionWikiversity.
  ///
  /// In en, this message translates to:
  /// **'Course and teaching material.'**
  String get knowledgeSuggestionWikiversity;

  /// No description provided for @knowledgeSuggestionWikipedia.
  ///
  /// In en, this message translates to:
  /// **'Everything else. The largest of these by far.'**
  String get knowledgeSuggestionWikipedia;

  /// No description provided for @knowledgeSuggestionMedicine.
  ///
  /// In en, this message translates to:
  /// **'Wikipedia\'s medical articles alone, at a fraction of the size.'**
  String get knowledgeSuggestionMedicine;

  /// No description provided for @knowledgeSuggestionIfixit.
  ///
  /// In en, this message translates to:
  /// **'Repair instructions for appliances and electronics, with pictures.'**
  String get knowledgeSuggestionIfixit;

  /// No description provided for @knowledgeSuggestionKhan.
  ///
  /// In en, this message translates to:
  /// **'The school curriculum end to end — English only, no German archive exists.'**
  String get knowledgeSuggestionKhan;

  /// No description provided for @knowledgeAddAction.
  ///
  /// In en, this message translates to:
  /// **'Add another archive'**
  String get knowledgeAddAction;

  /// No description provided for @knowledgeRemoveAction.
  ///
  /// In en, this message translates to:
  /// **'Remove this archive'**
  String get knowledgeRemoveAction;

  /// No description provided for @knowledgeSwitchFailed.
  ///
  /// In en, this message translates to:
  /// **'{name} cannot be opened. The file may have moved.'**
  String knowledgeSwitchFailed(String name);

  /// No description provided for @knowledgeErrorUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The file cannot be read. A ZIM archive is expected, of the kind Kiwix publishes.'**
  String get knowledgeErrorUnreadable;

  /// No description provided for @knowledgeArticleUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Articles cannot be shown on this platform — the browser component is missing. Searching works, reading does not.'**
  String get knowledgeArticleUnsupported;

  /// No description provided for @knowledgeArticleNoEngine.
  ///
  /// In en, this message translates to:
  /// **'The system\'s browser component is missing. On Linux that is WebKitGTK (package libwebkit2gtk-4.1), on Windows the WebView2 runtime.'**
  String get knowledgeArticleNoEngine;

  /// No description provided for @knowledgeSource.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String knowledgeSource(String name);

  /// No description provided for @knowledgeModeTitles.
  ///
  /// In en, this message translates to:
  /// **'Titles'**
  String get knowledgeModeTitles;

  /// No description provided for @knowledgeModeFullText.
  ///
  /// In en, this message translates to:
  /// **'Full text'**
  String get knowledgeModeFullText;

  /// No description provided for @knowledgeFullTextNote.
  ///
  /// In en, this message translates to:
  /// **'Searches the text of the articles.'**
  String get knowledgeFullTextNote;

  /// No description provided for @knowledgeIndexMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'No full-text index'**
  String get knowledgeIndexMissingTitle;

  /// No description provided for @knowledgeIndexMissingBody.
  ///
  /// In en, this message translates to:
  /// **'Searching the text needs an index. The app builds it once — after that it answers instantly.'**
  String get knowledgeIndexMissingBody;

  /// No description provided for @knowledgeIndexCountAction.
  ///
  /// In en, this message translates to:
  /// **'Count articles'**
  String get knowledgeIndexCountAction;

  /// No description provided for @knowledgeIndexBuildAction.
  ///
  /// In en, this message translates to:
  /// **'Build index'**
  String get knowledgeIndexBuildAction;

  /// No description provided for @knowledgeIndexContinueAction.
  ///
  /// In en, this message translates to:
  /// **'Keep building'**
  String get knowledgeIndexContinueAction;

  /// No description provided for @knowledgeIndexCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get knowledgeIndexCancelAction;

  /// No description provided for @knowledgeIndexDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard index'**
  String get knowledgeIndexDiscardAction;

  /// No description provided for @knowledgeIndexStorage.
  ///
  /// In en, this message translates to:
  /// **'Search index: {size}'**
  String knowledgeIndexStorage(String size);

  /// No description provided for @knowledgeIndexCompactHint.
  ///
  /// In en, this message translates to:
  /// **'This index uses an older format that does not rank matches: they appear in the order of the archive. After a rebuild the best matches come first. The index then needs more storage.'**
  String get knowledgeIndexCompactHint;

  /// No description provided for @knowledgeIndexCompactAction.
  ///
  /// In en, this message translates to:
  /// **'Rebuild index'**
  String get knowledgeIndexCompactAction;

  /// No description provided for @knowledgeIndexArticles.
  ///
  /// In en, this message translates to:
  /// **'{count} articles in this file.'**
  String knowledgeIndexArticles(int count);

  /// No description provided for @knowledgeIndexLargeWarning.
  ///
  /// In en, this message translates to:
  /// **'That is a lot. Expect several hours and several gigabytes on disk. You can stop at any time and keep what was done.'**
  String get knowledgeIndexLargeWarning;

  /// No description provided for @knowledgeIndexScanning.
  ///
  /// In en, this message translates to:
  /// **'Counting articles: {done} of {total}.'**
  String knowledgeIndexScanning(int done, int total);

  /// No description provided for @knowledgeIndexIndexing.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} articles.'**
  String knowledgeIndexIndexing(int done, int total);

  /// No description provided for @knowledgeIndexPartial.
  ///
  /// In en, this message translates to:
  /// **'Stopped at {done} of {total} articles. Searches what is already in there.'**
  String knowledgeIndexPartial(int done, int total);

  /// No description provided for @knowledgeIndexReady.
  ///
  /// In en, this message translates to:
  /// **'{count} articles indexed.'**
  String knowledgeIndexReady(int count);

  /// No description provided for @downloadFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get downloadFolderTitle;

  /// No description provided for @downloadFolderChange.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get downloadFolderChange;

  /// No description provided for @downloadFolderReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get downloadFolderReset;

  /// No description provided for @downloadResumingLabel.
  ///
  /// In en, this message translates to:
  /// **'Connection dropped — resuming…'**
  String get downloadResumingLabel;

  /// No description provided for @downloadRunningLabel.
  ///
  /// In en, this message translates to:
  /// **'Downloading {name}'**
  String downloadRunningLabel(String name);

  /// No description provided for @downloadCheckingLabel.
  ///
  /// In en, this message translates to:
  /// **'Checking {name}'**
  String downloadCheckingLabel(String name);

  /// No description provided for @downloadCancelAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get downloadCancelAction;

  /// No description provided for @downloadFailedLabel.
  ///
  /// In en, this message translates to:
  /// **'Download stopped: {error}'**
  String downloadFailedLabel(String error);

  /// No description provided for @downloadFinishedLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} has finished downloading.'**
  String downloadFinishedLabel(String name);

  /// No description provided for @downloadFinishedUncheckedLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} has finished downloading. Its publisher stated no checksum, so the file has not been checked.'**
  String downloadFinishedUncheckedLabel(String name);

  /// No description provided for @downloadNotOpenedLabel.
  ///
  /// In en, this message translates to:
  /// **'{name} has downloaded, but cannot be opened: {reason}'**
  String downloadNotOpenedLabel(String name, String reason);

  /// No description provided for @downloadRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get downloadRetryAction;

  /// No description provided for @downloadAgainAction.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get downloadAgainAction;

  /// No description provided for @downloadDismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get downloadDismissAction;

  /// No description provided for @downloadOfSize.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String downloadOfSize(String done, String total);

  /// No description provided for @progressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String progressPercent(int percent);

  /// No description provided for @downloadBusyMessage.
  ///
  /// In en, this message translates to:
  /// **'A download is already running. Only one goes at a time.'**
  String get downloadBusyMessage;

  /// No description provided for @downloadStartAction.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadStartAction;

  /// No description provided for @downloadConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Download?'**
  String get downloadConfirmTitle;

  /// No description provided for @downloadConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'{name} is {size} and will be saved to {folder}. It keeps going while the app stays open, and can be resumed later.'**
  String downloadConfirmBody(String name, String size, String folder);

  /// No description provided for @knowledgeDownloadAction.
  ///
  /// In en, this message translates to:
  /// **'Download an archive'**
  String get knowledgeDownloadAction;

  /// No description provided for @kiwixTitle.
  ///
  /// In en, this message translates to:
  /// **'Kiwix library'**
  String get kiwixTitle;

  /// No description provided for @kiwixIntro.
  ///
  /// In en, this message translates to:
  /// **'Wikipedia and other collections as a ZIM file, free and without an account. Pick a language and download what you want offline.'**
  String get kiwixIntro;

  /// No description provided for @kiwixLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get kiwixLanguageLabel;

  /// No description provided for @kiwixSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search collections'**
  String get kiwixSearchHint;

  /// No description provided for @kiwixNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Another language, or another search term?'**
  String get kiwixNoResults;

  /// No description provided for @kiwixLoadError.
  ///
  /// In en, this message translates to:
  /// **'The library could not be reached: {error}'**
  String kiwixLoadError(String error);

  /// No description provided for @kiwixArticleCount.
  ///
  /// In en, this message translates to:
  /// **'{count} articles'**
  String kiwixArticleCount(String count);

  /// No description provided for @kiwixFullTextTag.
  ///
  /// In en, this message translates to:
  /// **'full-text index'**
  String get kiwixFullTextTag;

  /// No description provided for @kiwixFlavourMaxi.
  ///
  /// In en, this message translates to:
  /// **'complete'**
  String get kiwixFlavourMaxi;

  /// No description provided for @kiwixFlavourMini.
  ///
  /// In en, this message translates to:
  /// **'introductions only'**
  String get kiwixFlavourMini;

  /// No description provided for @kiwixFlavourNopic.
  ///
  /// In en, this message translates to:
  /// **'without pictures'**
  String get kiwixFlavourNopic;

  /// No description provided for @kiwixResultCount.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total}'**
  String kiwixResultCount(String shown, String total);

  /// No description provided for @kiwixLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get kiwixLoadMore;

  /// No description provided for @mapDownloadAction.
  ///
  /// In en, this message translates to:
  /// **'Download a map'**
  String get mapDownloadAction;

  /// No description provided for @mapDownloadTitle.
  ///
  /// In en, this message translates to:
  /// **'Download map area'**
  String get mapDownloadTitle;

  /// No description provided for @mapDownloadZoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Detail'**
  String get mapDownloadZoomLabel;

  /// No description provided for @mapDownloadZoomHint.
  ///
  /// In en, this message translates to:
  /// **'Level 12 shows towns and main roads, level 14 individual streets and buildings.'**
  String get mapDownloadZoomHint;

  /// No description provided for @mapDownloadTileCount.
  ///
  /// In en, this message translates to:
  /// **'{count} tiles, roughly {size}'**
  String mapDownloadTileCount(String count, String size);

  /// No description provided for @mapDownloadTooLarge.
  ///
  /// In en, this message translates to:
  /// **'{count} tiles, roughly {size}, is too much. Shrink the area or the detail level.'**
  String mapDownloadTooLarge(String count, String size);

  /// No description provided for @mapDownloadRunning.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} tiles, {size} downloaded'**
  String mapDownloadRunning(String done, String total, String size);

  /// No description provided for @mapDownloadFinished.
  ///
  /// In en, this message translates to:
  /// **'The map is ready and now in use.'**
  String get mapDownloadFinished;

  /// No description provided for @mapDownloadShortened.
  ///
  /// In en, this message translates to:
  /// **'The map is ready and now in use. It goes to level {level} instead of level {planned}: the tiles were larger than estimated, and OpenFreeMap allows at most {size} per download. For more levels, choose a smaller area or use your own MapTiler key.'**
  String mapDownloadShortened(String level, String planned, String size);

  /// No description provided for @mapDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed: {error}'**
  String mapDownloadFailed(String error);

  /// No description provided for @mapDownloadOverTileLimit.
  ///
  /// In en, this message translates to:
  /// **'This download is larger than OpenFreeMap allows per download: at most {tiles} tiles and {size}. Choose a smaller area or fewer detail levels, or download with your own MapTiler key.'**
  String mapDownloadOverTileLimit(String tiles, String size);

  /// No description provided for @mapDownloadOverByteLimit.
  ///
  /// In en, this message translates to:
  /// **'The download went past the {size} OpenFreeMap allows per download and was stopped. Nothing of it was kept. Choose a smaller area or fewer detail levels, or download with your own MapTiler key.'**
  String mapDownloadOverByteLimit(String size);

  /// No description provided for @mapDownloadSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Map source'**
  String get mapDownloadSourceLabel;

  /// No description provided for @mapDownloadSourceOpenFreeMap.
  ///
  /// In en, this message translates to:
  /// **'OpenFreeMap (free, no key)'**
  String get mapDownloadSourceOpenFreeMap;

  /// No description provided for @mapDownloadSourceMapTiler.
  ///
  /// In en, this message translates to:
  /// **'MapTiler (needs an account and a key)'**
  String get mapDownloadSourceMapTiler;

  /// No description provided for @mapDownloadApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get mapDownloadApiKeyLabel;

  /// No description provided for @mapDownloadApiKeyHint.
  ///
  /// In en, this message translates to:
  /// **'From your MapTiler account. Stays on this device.'**
  String get mapDownloadApiKeyHint;

  /// No description provided for @mapDownloadPolite.
  ///
  /// In en, this message translates to:
  /// **'The tiles come from a public server other people use too. Take no more than you need.'**
  String get mapDownloadPolite;

  /// No description provided for @mapDownloadOpenFreeMapLimit.
  ///
  /// In en, this message translates to:
  /// **'Since {date}, OpenFreeMap allows at most {tiles} tiles and {size} per download. The app picks the detail levels so that it fits. Larger areas need your own MapTiler key.'**
  String mapDownloadOpenFreeMapLimit(String date, String tiles, String size);

  /// No description provided for @mapDownloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Own area, level {zoom}'**
  String mapDownloadLabel(String zoom);

  /// No description provided for @mapDownloadSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Town, district, state or country'**
  String get mapDownloadSearchHint;

  /// No description provided for @mapDownloadSearchNoResults.
  ///
  /// In en, this message translates to:
  /// **'Nothing found. Another name?'**
  String get mapDownloadSearchNoResults;

  /// No description provided for @mapDownloadSearchFailed.
  ///
  /// In en, this message translates to:
  /// **'The place search could not be reached: {error}'**
  String mapDownloadSearchFailed(String error);

  /// No description provided for @mapDownloadAreaViewport.
  ///
  /// In en, this message translates to:
  /// **'Visible area'**
  String get mapDownloadAreaViewport;

  /// No description provided for @mapDownloadAreaPlace.
  ///
  /// In en, this message translates to:
  /// **'{name} · {kind}'**
  String mapDownloadAreaPlace(String name, String kind);

  /// No description provided for @mapDownloadDetailAuto.
  ///
  /// In en, this message translates to:
  /// **'The deepest level this area still fits at.'**
  String get mapDownloadDetailAuto;

  /// No description provided for @mapDownloadDeepestPossible.
  ///
  /// In en, this message translates to:
  /// **'At level 14 that would be {count} tiles — too many. Level {level} is the deepest this area goes.'**
  String mapDownloadDeepestPossible(String count, String level);

  /// No description provided for @mapDownloadScopePlace.
  ///
  /// In en, this message translates to:
  /// **'This place only'**
  String get mapDownloadScopePlace;

  /// No description provided for @mapDownloadScopeRegion.
  ///
  /// In en, this message translates to:
  /// **'With the state'**
  String get mapDownloadScopeRegion;

  /// No description provided for @mapDownloadScopeCountry.
  ///
  /// In en, this message translates to:
  /// **'Whole country'**
  String get mapDownloadScopeCountry;

  /// Label for the whole-planet base band of a map download
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get mapDownloadWorldBase;

  /// Download scope covering the continent the place sits in
  ///
  /// In en, this message translates to:
  /// **'Whole continent'**
  String get mapDownloadScopeContinent;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get mapContinentEurope;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'Africa'**
  String get mapContinentAfrica;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get mapContinentAsia;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get mapContinentNorthAmerica;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'South America'**
  String get mapContinentSouthAmerica;

  /// Continent name
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get mapContinentOceania;

  /// No description provided for @mapDownloadStaggered.
  ///
  /// In en, this message translates to:
  /// **'Staggered: coarser further out, full detail in the middle.'**
  String get mapDownloadStaggered;

  /// No description provided for @mapDownloadStep.
  ///
  /// In en, this message translates to:
  /// **'{label}: level {from} to {to}, {count} tiles'**
  String mapDownloadStep(String label, String from, String to, String count);

  /// No description provided for @mapDownloadNoPlan.
  ///
  /// In en, this message translates to:
  /// **'Even staggered this does not fit. Choose somewhere smaller.'**
  String get mapDownloadNoPlan;

  /// No description provided for @mapDownloadOwnKeyWouldGive.
  ///
  /// In en, this message translates to:
  /// **'With your own MapTiler key it would be {count} tiles, with more detail levels.'**
  String mapDownloadOwnKeyWouldGive(String count);

  /// No description provided for @mapDownloadEstimatedTime.
  ///
  /// In en, this message translates to:
  /// **'Takes roughly {minutes} minutes.'**
  String mapDownloadEstimatedTime(String minutes);

  /// No description provided for @mapDownloadResolving.
  ///
  /// In en, this message translates to:
  /// **'Working out the surroundings …'**
  String get mapDownloadResolving;

  /// No description provided for @mapDownloadUnfinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unfinished download'**
  String get mapDownloadUnfinishedTitle;

  /// No description provided for @mapDownloadUnfinishedBody.
  ///
  /// In en, this message translates to:
  /// **'{label} — {done} of {total} tiles are already here.'**
  String mapDownloadUnfinishedBody(String label, String done, String total);

  /// No description provided for @mapDownloadResumeAction.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get mapDownloadResumeAction;

  /// No description provided for @mapDownloadDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get mapDownloadDiscardAction;

  /// No description provided for @settingsLocationServicesOff.
  ///
  /// In en, this message translates to:
  /// **'Location services are switched off. Turn them on in the system settings.'**
  String get settingsLocationServicesOff;

  /// No description provided for @settingsLocationDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location access is denied for PreppSuite. The system will not ask again — allow it in the system settings.'**
  String get settingsLocationDeniedForever;

  /// No description provided for @settingsLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'This needs access to your location. Pick the federal state from the list instead.'**
  String get settingsLocationDenied;

  /// No description provided for @settingsLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location is not available on this device: {detail}'**
  String settingsLocationUnavailable(String detail);

  /// No description provided for @navMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get navMap;

  /// No description provided for @distressTitle.
  ///
  /// In en, this message translates to:
  /// **'Distress signal'**
  String get distressTitle;

  /// No description provided for @distressIntro.
  ///
  /// In en, this message translates to:
  /// **'For when there is no network left but somebody might still see you. The screen flashes in a rhythm rescuers know — hold it up, towards the slope or the valley.'**
  String get distressIntro;

  /// No description provided for @distressBattery.
  ///
  /// In en, this message translates to:
  /// **'This costs brightness, and so battery. Switch it on when somebody might be there, not on the off chance.'**
  String get distressBattery;

  /// No description provided for @distressStart.
  ///
  /// In en, this message translates to:
  /// **'Start signalling'**
  String get distressStart;

  /// No description provided for @distressStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get distressStop;

  /// No description provided for @distressPause.
  ///
  /// In en, this message translates to:
  /// **'Pause — this is where the answer goes'**
  String get distressPause;

  /// No description provided for @distressFlash.
  ///
  /// In en, this message translates to:
  /// **'Signal {number} of {total}'**
  String distressFlash(int number, int total);

  /// No description provided for @distressSos.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get distressSos;

  /// No description provided for @distressSosHint.
  ///
  /// In en, this message translates to:
  /// **'Three short, three long, three short — as one character, not as three letters.'**
  String get distressSosHint;

  /// No description provided for @distressAlpine.
  ///
  /// In en, this message translates to:
  /// **'Alpine distress signal'**
  String get distressAlpine;

  /// No description provided for @distressAlpineHint.
  ///
  /// In en, this message translates to:
  /// **'Six signals inside a minute, then a minute of nothing, then again. The pause is part of it: it tells the signal apart from somebody walking about with a torch.'**
  String get distressAlpineHint;

  /// No description provided for @distressAlpineAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer to a distress signal'**
  String get distressAlpineAnswer;

  /// No description provided for @distressAlpineAnswerHint.
  ///
  /// In en, this message translates to:
  /// **'Three signals inside a minute, into the other one’s pause: I have seen you.'**
  String get distressAlpineAnswerHint;

  /// No description provided for @myPositionAction.
  ///
  /// In en, this message translates to:
  /// **'Pass on my position'**
  String get myPositionAction;

  /// No description provided for @myPositionTitle.
  ///
  /// In en, this message translates to:
  /// **'My position'**
  String get myPositionTitle;

  /// No description provided for @myPositionIntro.
  ///
  /// In en, this message translates to:
  /// **'Read out whatever is asked for. A control room usually wants degrees and minutes, and reads them back.'**
  String get myPositionIntro;

  /// No description provided for @myPositionOffline.
  ///
  /// In en, this message translates to:
  /// **'The app works this out itself. It needs no network — which is when it is wanted.'**
  String get myPositionOffline;

  /// No description provided for @myPositionMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure again'**
  String get myPositionMeasure;

  /// No description provided for @myPositionCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied.'**
  String get myPositionCopied;

  /// No description provided for @myPositionAccuracy.
  ///
  /// In en, this message translates to:
  /// **'The receiver reports ±{metres} m.'**
  String myPositionAccuracy(int metres);

  /// No description provided for @myPositionAccuracyPoor.
  ///
  /// In en, this message translates to:
  /// **'That will not reach a house number. Measure again under open sky, and tell the control room how rough it is.'**
  String get myPositionAccuracyPoor;

  /// No description provided for @myPositionApproximate.
  ///
  /// In en, this message translates to:
  /// **'The device only gives PreppSuite your approximate location. For a precise position, allow precise location for PreppSuite in the device settings.'**
  String get myPositionApproximate;

  /// No description provided for @myPositionStale.
  ///
  /// In en, this message translates to:
  /// **'This fix is {minutes} minutes old. The device could not get a fresh one just now — measure again under open sky before passing it on.'**
  String myPositionStale(int minutes);

  /// No description provided for @nearbyStale.
  ///
  /// In en, this message translates to:
  /// **'Worked out from the last known position, {minutes} minutes old.'**
  String nearbyStale(int minutes);

  /// No description provided for @positionStale.
  ///
  /// In en, this message translates to:
  /// **'No fresh fix: this is the last known position (taken {time}).'**
  String positionStale(String time);

  /// No description provided for @positionStaleWay.
  ///
  /// In en, this message translates to:
  /// **'No fresh fix: distance and direction are measured from the last known position (taken {time}). If you have moved since, you are somewhere else.'**
  String positionStaleWay(String time);

  /// No description provided for @myPositionDms.
  ///
  /// In en, this message translates to:
  /// **'Degrees, minutes, seconds'**
  String get myPositionDms;

  /// No description provided for @myPositionDmsHint.
  ///
  /// In en, this message translates to:
  /// **'What a control room asks for on the telephone — and what survives being read aloud and written down.'**
  String get myPositionDmsHint;

  /// No description provided for @myPositionUtm.
  ///
  /// In en, this message translates to:
  /// **'UTM'**
  String get myPositionUtm;

  /// No description provided for @myPositionUtmHint.
  ///
  /// In en, this message translates to:
  /// **'Metres on a grid. Emergency services and the technical relief service work in these.'**
  String get myPositionUtmHint;

  /// No description provided for @myPositionMgrs.
  ///
  /// In en, this message translates to:
  /// **'MGRS'**
  String get myPositionMgrs;

  /// No description provided for @myPositionMgrsHint.
  ///
  /// In en, this message translates to:
  /// **'The same grid as one short reference, the way a gridded map labels it.'**
  String get myPositionMgrsHint;

  /// No description provided for @myPositionPlusCode.
  ///
  /// In en, this message translates to:
  /// **'Plus Code'**
  String get myPositionPlusCode;

  /// No description provided for @myPositionPlusCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Ten characters and no map at all, for somebody who is going to type it in.'**
  String get myPositionPlusCodeHint;

  /// No description provided for @myPositionDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimal degrees'**
  String get myPositionDecimal;

  /// No description provided for @myPositionDecimalHint.
  ///
  /// In en, this message translates to:
  /// **'What goes into a map app.'**
  String get myPositionDecimalHint;

  /// No description provided for @mapMyLocationAction.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get mapMyLocationAction;

  /// No description provided for @mapCoverageMissing.
  ///
  /// In en, this message translates to:
  /// **'The offline map does not reach this far. At most a coarser level is shown.'**
  String get mapCoverageMissing;

  /// No description provided for @mapCoverageIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The offline map only covers part of this view — roughly {present} tiles out of {total}. The rest is coarser or empty because it was never downloaded.'**
  String mapCoverageIncomplete(int present, int total);

  /// No description provided for @mapCoverageUseOnline.
  ///
  /// In en, this message translates to:
  /// **'Use the online map'**
  String get mapCoverageUseOnline;

  /// No description provided for @mapCoverageUseOffline.
  ///
  /// In en, this message translates to:
  /// **'Use the offline map'**
  String get mapCoverageUseOffline;

  /// No description provided for @mapTilesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Some tiles never arrived from the tile server. What is missing is the connection, not the app.'**
  String get mapTilesUnavailable;

  /// No description provided for @mapSourceOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get mapSourceOffline;

  /// No description provided for @mapSourceOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get mapSourceOnline;

  /// No description provided for @mapSourceOfflineDetail.
  ///
  /// In en, this message translates to:
  /// **'Drawing from {name}, zoom {min} to {max}.'**
  String mapSourceOfflineDetail(String name, int min, int max);

  /// No description provided for @mapSourceOnlineDetail.
  ///
  /// In en, this message translates to:
  /// **'Drawing tiles from OpenFreeMap. Needs a connection.'**
  String get mapSourceOnlineDetail;

  /// No description provided for @mapSourceNoArchive.
  ///
  /// In en, this message translates to:
  /// **'No map on this device yet. Until one is downloaded, the tiles come from OpenFreeMap and need a connection.'**
  String get mapSourceNoArchive;

  /// No description provided for @mapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// No description provided for @supplyCalculatorHouseholdLine.
  ///
  /// In en, this message translates to:
  /// **'{who} — from the household'**
  String supplyCalculatorHouseholdLine(String who);

  /// No description provided for @supplyCalculatorAdults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 adult} other{{count} adults}}'**
  String supplyCalculatorAdults(int count);

  /// No description provided for @supplyCalculatorChildren.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 child} other{{count} children}}'**
  String supplyCalculatorChildren(int count);

  /// No description provided for @supplyCalculatorDogs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 dog} other{{count} dogs}}'**
  String supplyCalculatorDogs(int count);

  /// No description provided for @supplyCalculatorCats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 cat} other{{count} cats}}'**
  String supplyCalculatorCats(int count);

  /// No description provided for @supplyCalculatorPetFoodNote.
  ///
  /// In en, this message translates to:
  /// **'Pet food is not counted in the calories — dogs and cats need a supply of their own. Their drinking water is included.'**
  String get supplyCalculatorPetFoodNote;

  /// No description provided for @supplyCalculatorSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the numbers come from'**
  String get supplyCalculatorSourceTitle;

  /// No description provided for @supplyCalculatorSourceBody.
  ///
  /// In en, this message translates to:
  /// **'For adults the BBK states 1.5 litres of fluid a day plus 0.5 litres for cooking, and around 2200 kcal. For children the BBK itself states nothing, but points at the Federal Office for Agriculture and Food, whose stockpiling table says it in a footnote: children up to 12 (not infants) need an average of 1 litre a day, per the DGE and the Max Rubner Institute. The app uses that — 1 litre plus the same 0.5 litres for cooking. From 65 the same footnote recommends 2 litres a day; age is not in the household profile, so that appears only as a note on the inventory screen. The 1400 kcal for a child remain this app\'s own cautious estimate — there is no official figure. For infants nobody states an amount: the footnote excludes them in so many words — “children (not infants)” — and this app invents no figure for it. The BZfE names only the kind of supply: formula or infant food, purees, clean water to prepare them with, plus nappies and care products. Enter those as items of their own and size them by what your child actually gets through in a day. For dogs and cats only water is counted, at the veterinary rule of thumb of roughly 60 ml per kilogram: 1.2 litres for a 20 kg dog, 0.25 litres for a 4 kg cat. What the two litres are not: water for anything but drinking and cooking. The BBK guide counts them explicitly as 1.5 litres to drink and 0.5 to cook with; for washing, dishes and the toilet it names no amount at all, only a container to keep it in. This app invents no figure for it — that is planned through the “Water” checklist instead. For anything exact, the BMEL\'s Vorratskalkulator.'**
  String get supplyCalculatorSourceBody;

  /// No description provided for @householdChildrenLabel.
  ///
  /// In en, this message translates to:
  /// **'Children'**
  String get householdChildrenLabel;

  /// No description provided for @householdDogsLabel.
  ///
  /// In en, this message translates to:
  /// **'Dogs'**
  String get householdDogsLabel;

  /// No description provided for @householdCatsLabel.
  ///
  /// In en, this message translates to:
  /// **'Cats'**
  String get householdCatsLabel;

  /// No description provided for @householdAdultsLabel.
  ///
  /// In en, this message translates to:
  /// **'Adults'**
  String get householdAdultsLabel;

  /// No description provided for @storageTipsTitle.
  ///
  /// In en, this message translates to:
  /// **'Storage tips'**
  String get storageTipsTitle;

  /// No description provided for @waterTreatmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Making water drinkable'**
  String get waterTreatmentTitle;

  /// No description provided for @waterTreatmentIntro.
  ///
  /// In en, this message translates to:
  /// **'The stock is one thing. When it runs low, or the tap is no longer safe, what counts is what can be done with what is there — and what cannot.'**
  String get waterTreatmentIntro;

  /// No description provided for @waterTreatmentChemistryTitle.
  ///
  /// In en, this message translates to:
  /// **'No method helps against chemistry'**
  String get waterTreatmentChemistryTitle;

  /// No description provided for @waterTreatmentChemistryBody.
  ///
  /// In en, this message translates to:
  /// **'Fuel, chemicals and radioactive material come out of water by none of these methods. Water from a flooded street, or from near a heating oil tank that has floated loose, does not become drinkable by boiling. That water stays where it is.'**
  String get waterTreatmentChemistryBody;

  /// No description provided for @waterTreatmentBoilTitle.
  ///
  /// In en, this message translates to:
  /// **'Boiling'**
  String get waterTreatmentBoilTitle;

  /// No description provided for @waterTreatmentBoilCloudy.
  ///
  /// In en, this message translates to:
  /// **'Cloudy water first through a clean cloth, paper towel or coffee filter — or let it settle and draw off the clear water.'**
  String get waterTreatmentBoilCloudy;

  /// No description provided for @waterTreatmentBoilStep.
  ///
  /// In en, this message translates to:
  /// **'Bring clear water to a rolling boil. The WHO holds a rolling boil to be enough to inactivate bacteria, viruses and parasites; the CDC recommends one minute at a rolling boil, three minutes at high altitude above about 2000 metres.'**
  String get waterTreatmentBoilStep;

  /// No description provided for @waterTreatmentBoilStore.
  ///
  /// In en, this message translates to:
  /// **'Let it cool and keep it in clean containers with tight covers.'**
  String get waterTreatmentBoilStore;

  /// No description provided for @waterTreatmentChlorineTitle.
  ///
  /// In en, this message translates to:
  /// **'Disinfectant'**
  String get waterTreatmentChlorineTitle;

  /// No description provided for @waterTreatmentChlorineStep.
  ///
  /// In en, this message translates to:
  /// **'Dose as the label says, stir well, and let it stand for at least 30 minutes before drinking.'**
  String get waterTreatmentChlorineStep;

  /// No description provided for @waterTreatmentChlorineLimit.
  ///
  /// In en, this message translates to:
  /// **'Works against bacteria and viruses, but less well than boiling against the parasites Cryptosporidium and Giardia — chlorine and iodine tablets do not kill Cryptosporidium. Where you can boil, boil.'**
  String get waterTreatmentChlorineLimit;

  /// No description provided for @waterTreatmentFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filtering'**
  String get waterTreatmentFilterTitle;

  /// No description provided for @waterTreatmentFilterBody.
  ///
  /// In en, this message translates to:
  /// **'A filter takes out the cloudiness and, depending on the filter, germs as well. What it does is written on it — not every one holds back viruses. It replaces boiling only where it says so.'**
  String get waterTreatmentFilterBody;

  /// No description provided for @waterTreatmentSources.
  ///
  /// In en, this message translates to:
  /// **'Sources: WHO Guidelines for Drinking-water Quality and \"Boil water\"; CDC, making water safe in an emergency.'**
  String get waterTreatmentSources;

  /// No description provided for @waterTreatmentOpen.
  ///
  /// In en, this message translates to:
  /// **'Making water drinkable'**
  String get waterTreatmentOpen;

  /// No description provided for @storageTipsIntro.
  ///
  /// In en, this message translates to:
  /// **'The BBK recommends a ten-day supply and, for the amounts, points at the stockpiling tables of the Federal Office for Agriculture and Food. They are here — scaled to your household.'**
  String get storageTipsIntro;

  /// No description provided for @storagePeopleLine.
  ///
  /// In en, this message translates to:
  /// **'For {count} people — from the household'**
  String storagePeopleLine(Object count);

  /// No description provided for @storageDaysLabel.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String storageDaysLabel(Object days);

  /// No description provided for @storageFewerDays.
  ///
  /// In en, this message translates to:
  /// **'One day fewer'**
  String get storageFewerDays;

  /// No description provided for @storageMoreDays.
  ///
  /// In en, this message translates to:
  /// **'One day more'**
  String get storageMoreDays;

  /// No description provided for @storageScaledNote.
  ///
  /// In en, this message translates to:
  /// **'The table is printed for one person and ten days. Every amount here is converted.'**
  String get storageScaledNote;

  /// No description provided for @storageDietMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed diet'**
  String get storageDietMixed;

  /// No description provided for @storageDietVegetarian.
  ///
  /// In en, this message translates to:
  /// **'Vegetarian'**
  String get storageDietVegetarian;

  /// No description provided for @storageAmountGrams.
  ///
  /// In en, this message translates to:
  /// **'{value} g'**
  String storageAmountGrams(Object value);

  /// No description provided for @storageAmountKilograms.
  ///
  /// In en, this message translates to:
  /// **'{value} kg'**
  String storageAmountKilograms(Object value);

  /// No description provided for @storageAmountLiters.
  ///
  /// In en, this message translates to:
  /// **'{value} l'**
  String storageAmountLiters(Object value);

  /// No description provided for @storageAmountPieces.
  ///
  /// In en, this message translates to:
  /// **'{count} pcs'**
  String storageAmountPieces(Object count);

  /// No description provided for @storageKcal.
  ///
  /// In en, this message translates to:
  /// **'{kcal} kcal'**
  String storageKcal(Object kcal);

  /// No description provided for @storageVariantLine.
  ///
  /// In en, this message translates to:
  /// **'or {name}: {kcal} kcal'**
  String storageVariantLine(Object kcal, Object name);

  /// No description provided for @storageAddToInventory.
  ///
  /// In en, this message translates to:
  /// **'Add to inventory'**
  String get storageAddToInventory;

  /// No description provided for @storageFromTableNote.
  ///
  /// In en, this message translates to:
  /// **'Taken from the BLE stockpiling table.'**
  String get storageFromTableNote;

  /// No description provided for @storageUnitGram.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get storageUnitGram;

  /// No description provided for @storageUnitLiter.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get storageUnitLiter;

  /// No description provided for @storageUnitPiece.
  ///
  /// In en, this message translates to:
  /// **'pcs'**
  String get storageUnitPiece;

  /// No description provided for @storageNutrientProtein.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get storageNutrientProtein;

  /// No description provided for @storageNutrientFiber.
  ///
  /// In en, this message translates to:
  /// **'Fibre'**
  String get storageNutrientFiber;

  /// No description provided for @storageNutrientIron.
  ///
  /// In en, this message translates to:
  /// **'Iron'**
  String get storageNutrientIron;

  /// No description provided for @storageNutrientVitaminB12.
  ///
  /// In en, this message translates to:
  /// **'Vitamin B12'**
  String get storageNutrientVitaminB12;

  /// No description provided for @storageNutrientHealthyFats.
  ///
  /// In en, this message translates to:
  /// **'Healthy fats'**
  String get storageNutrientHealthyFats;

  /// No description provided for @storageNutrientFluid.
  ///
  /// In en, this message translates to:
  /// **'Fluid'**
  String get storageNutrientFluid;

  /// No description provided for @storageNutrientLegendTitle.
  ///
  /// In en, this message translates to:
  /// **'What the markers mean'**
  String get storageNutrientLegendTitle;

  /// No description provided for @storageNutrientLegendBody.
  ///
  /// In en, this message translates to:
  /// **'The markers on the foods are not in the official table — they are this app\'s own reading. They show what a food is mainly there for, so you can see what leaves with a group you drop. Orientation, not dietary advice.'**
  String get storageNutrientLegendBody;

  /// No description provided for @storageTipsGeneralTitle.
  ///
  /// In en, this message translates to:
  /// **'General tips'**
  String get storageTipsGeneralTitle;

  /// No description provided for @storageTipRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate the stock: always use the oldest first and replace it. Then nothing expires and nothing was bought for the bin.'**
  String get storageTipRotate;

  /// No description provided for @storageTipCoolDryDark.
  ///
  /// In en, this message translates to:
  /// **'Store cool, dry and dark, ideally in tightly closing containers.'**
  String get storageTipCoolDryDark;

  /// No description provided for @storageTipEatWhatYouStore.
  ///
  /// In en, this message translates to:
  /// **'Only store what you actually eat. A supply nobody likes is never used up and eventually thrown away.'**
  String get storageTipEatWhatYouStore;

  /// No description provided for @storageTipNoPower.
  ///
  /// In en, this message translates to:
  /// **'Count on a power cut: plan nothing that has to be refrigerated or frozen.'**
  String get storageTipNoPower;

  /// No description provided for @storageTipReadyToEat.
  ///
  /// In en, this message translates to:
  /// **'Choose part of it so that it can be eaten without cooking — in case the gas or the hob goes too.'**
  String get storageTipReadyToEat;

  /// No description provided for @storageTipCanOpener.
  ///
  /// In en, this message translates to:
  /// **'Remember a tin opener that works without electricity.'**
  String get storageTipCanOpener;

  /// No description provided for @storageTipSpecialNeeds.
  ///
  /// In en, this message translates to:
  /// **'Small children, pets, medication and special diets belong on the list too. The table does not cover them.'**
  String get storageTipSpecialNeeds;

  /// No description provided for @storageVeganTitle.
  ///
  /// In en, this message translates to:
  /// **'Vegan?'**
  String get storageVeganTitle;

  /// No description provided for @storageVeganBody.
  ///
  /// In en, this message translates to:
  /// **'There is no official vegan table — the BLE publishes these two and no third, and the app does not invent one. On a vegan diet, two lines of the vegetarian table are replaced: 2.5 kg of milk and dairy, and the five eggs. Fortified plant drinks and soy products cover protein and calcium. For vitamin B12, iodine, iron and omega-3 the DGE issues an explicit warning on a vegan diet — B12 can only be covered reliably by a supplement, and that then belongs in the supply like everything else.'**
  String get storageVeganBody;

  /// No description provided for @storageSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Where the numbers come from'**
  String get storageSourceTitle;

  /// No description provided for @storageSourceBody.
  ///
  /// In en, this message translates to:
  /// **'On its \"Bevorraten\" page the BBK gives ten days and 1.5 litres of fluid plus 0.5 litres for cooking a day; for the amounts it points at the stockpiling tables of the Federal Office for Agriculture and Food (BLE, 2024, ernaehrungsvorsorge.de). Every line here comes from there: a basic supply for one person and ten days at an average 2,200 kcal a day, once as a mixed diet and once ovo-lacto-vegetarian. The energy figures are from the Bundeslebensmittelschlüssel 3.02 of the Max Rubner Institute; the amounts follow the DGE, ÖGE and SGE reference values. Scaling is linear in people and days. The markers on the foods are this app\'s addition and appear in no official table.'**
  String get storageSourceBody;

  /// No description provided for @nutritionSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nutrition'**
  String get nutritionSectionTitle;

  /// No description provided for @nutritionSectionHint.
  ///
  /// In en, this message translates to:
  /// **'Per 100 g each — or per 100 ml for drinks — exactly as the label states them. Scanning a barcode fills in what it says; the app does the multiplying.'**
  String get nutritionSectionHint;

  /// No description provided for @proteinLabel.
  ///
  /// In en, this message translates to:
  /// **'Protein'**
  String get proteinLabel;

  /// No description provided for @carbohydrateLabel.
  ///
  /// In en, this message translates to:
  /// **'Carbohydrates'**
  String get carbohydrateLabel;

  /// No description provided for @fatLabel.
  ///
  /// In en, this message translates to:
  /// **'Fat'**
  String get fatLabel;

  /// No description provided for @fiberLabel.
  ///
  /// In en, this message translates to:
  /// **'Fibre'**
  String get fiberLabel;

  /// No description provided for @supplyCalculatorInfantNote.
  ///
  /// In en, this message translates to:
  /// **'Infants are not counted here — what to stock for them is under “Where the figures come from”.'**
  String get supplyCalculatorInfantNote;

  /// No description provided for @supplyCalculatorSeniorNote.
  ///
  /// In en, this message translates to:
  /// **'From 65 the DGE recommends 2 litres of drinking a day rather than 1.5 — so plan half a litre more per person and day for older people in the household.'**
  String get supplyCalculatorSeniorNote;

  /// No description provided for @warningFilterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Place, region or keyword'**
  String get warningFilterSearchHint;

  /// No description provided for @warningFilterSearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get warningFilterSearchClear;

  /// No description provided for @warningFilterActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get warningFilterActive;

  /// No description provided for @warningFilterExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get warningFilterExpired;

  /// No description provided for @warningFilterMyRegions.
  ///
  /// In en, this message translates to:
  /// **'My regions'**
  String get warningFilterMyRegions;

  /// No description provided for @warningFilterSevere.
  ///
  /// In en, this message translates to:
  /// **'Severe and up'**
  String get warningFilterSevere;

  /// No description provided for @warningFilterResultCount.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} warnings'**
  String warningFilterResultCount(Object shown, Object total);

  /// No description provided for @warningFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get warningFilterClear;

  /// No description provided for @warningsEmptyFiltered.
  ///
  /// In en, this message translates to:
  /// **'None of the {total} warnings match the filter.'**
  String warningsEmptyFiltered(Object total);

  /// No description provided for @checklistCategoryInformation.
  ///
  /// In en, this message translates to:
  /// **'Staying informed'**
  String get checklistCategoryInformation;

  /// No description provided for @checklistCategoryEvacuation.
  ///
  /// In en, this message translates to:
  /// **'Emergency luggage'**
  String get checklistCategoryEvacuation;

  /// No description provided for @checklistCategorySafety.
  ///
  /// In en, this message translates to:
  /// **'Safety at home'**
  String get checklistCategorySafety;

  /// No description provided for @checklistCategoryHazards.
  ///
  /// In en, this message translates to:
  /// **'Natural hazards'**
  String get checklistCategoryHazards;

  /// No description provided for @checklistCategoryWellbeing.
  ///
  /// In en, this message translates to:
  /// **'Fears and worries'**
  String get checklistCategoryWellbeing;

  /// No description provided for @checklistCategoryPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get checklistCategoryPets;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get navWarnings;

  /// No description provided for @navMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get navMore;

  /// No description provided for @incomingFileTitle.
  ///
  /// In en, this message translates to:
  /// **'Take in this file?'**
  String get incomingFileTitle;

  /// No description provided for @incomingFilePlaces.
  ///
  /// In en, this message translates to:
  /// **'Import “{name}” as places?'**
  String incomingFilePlaces(String name);

  /// No description provided for @incomingFileInventory.
  ///
  /// In en, this message translates to:
  /// **'Import “{name}” as supplies? You see the entries first.'**
  String incomingFileInventory(String name);

  /// No description provided for @incomingFileDocument.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” to your documents?'**
  String incomingFileDocument(String name);

  /// No description provided for @incomingFileArchive.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” to Knowledge as an archive?'**
  String incomingFileArchive(String name);

  /// No description provided for @incomingFileMap.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}” as the offline map?'**
  String incomingFileMap(String name);

  /// No description provided for @incomingFileMapReplaces.
  ///
  /// In en, this message translates to:
  /// **'It replaces “{name}”. The previous file is not deleted.'**
  String incomingFileMapReplaces(String name);

  /// No description provided for @incomingFileBackup.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is a data backup. On the next page you can restore it. Nothing changes until then.'**
  String incomingFileBackup(String name);

  /// No description provided for @incomingFileMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One more file follows.} other{{count} more files follow.}}'**
  String incomingFileMore(int count);

  /// No description provided for @incomingFileImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get incomingFileImport;

  /// No description provided for @incomingFileAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get incomingFileAdd;

  /// No description provided for @incomingFileUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get incomingFileUse;

  /// No description provided for @incomingFileContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get incomingFileContinue;

  /// No description provided for @incomingFileRefusedTitle.
  ///
  /// In en, this message translates to:
  /// **'File not taken in'**
  String get incomingFileRefusedTitle;

  /// No description provided for @incomingFileUnknown.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite cannot use “{name}”. It takes GPX and KML (places), CSV (supplies), PDF, EPUB and Markdown (documents), ZIM (Knowledge), PMTiles (map) and a data backup.'**
  String incomingFileUnknown(String name);

  /// No description provided for @incomingFileDamaged.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is damaged or holds something other than its name says.'**
  String incomingFileDamaged(String name);

  /// No description provided for @incomingFileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is too large. A file of this kind can be at most {limit}.'**
  String incomingFileTooLarge(String name, String limit);

  /// No description provided for @incomingFileUnreadable.
  ///
  /// In en, this message translates to:
  /// **'“{name}” cannot be read. Save the file on this device and open it again.'**
  String incomingFileUnreadable(String name);

  /// No description provided for @incomingFileCopying.
  ///
  /// In en, this message translates to:
  /// **'Taking in the file'**
  String get incomingFileCopying;

  /// No description provided for @incomingArchiveDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is now in Knowledge.'**
  String incomingArchiveDone(String name);

  /// No description provided for @incomingMapDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is now the offline map.'**
  String incomingMapDone(String name);

  /// No description provided for @incomingFileDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop here to take in'**
  String get incomingFileDrop;

  /// No description provided for @overviewSupplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Supply for {days} days'**
  String overviewSupplyTitle(Object days);

  /// No description provided for @overviewSupplyWater.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target} L'**
  String overviewSupplyWater(Object current, Object target);

  /// No description provided for @overviewSupplyCalories.
  ///
  /// In en, this message translates to:
  /// **'{current} of {target} kcal'**
  String overviewSupplyCalories(int current, int target);

  /// No description provided for @overviewAttentionTitle.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get overviewAttentionTitle;

  /// No description provided for @overviewNothingStored.
  ///
  /// In en, this message translates to:
  /// **'Nothing has been added to the inventory yet.'**
  String get overviewNothingStored;

  /// No description provided for @overviewChargeDue.
  ///
  /// In en, this message translates to:
  /// **'Check the rechargeable equipment'**
  String get overviewChargeDue;

  /// No description provided for @overviewChargeOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue by {days, plural, =1{one day} other{{days} days}}'**
  String overviewChargeOverdue(int days);

  /// No description provided for @overviewChargeDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get overviewChargeDueToday;

  /// No description provided for @overviewChargeNext.
  ///
  /// In en, this message translates to:
  /// **'Next check in {days, plural, =1{one day} other{{days} days}}'**
  String overviewChargeNext(int days);

  /// No description provided for @overviewChargeNeverChecked.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed yet'**
  String get overviewChargeNeverChecked;

  /// No description provided for @overviewChargeDone.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get overviewChargeDone;

  /// No description provided for @overviewExpired.
  ///
  /// In en, this message translates to:
  /// **'expired'**
  String get overviewExpired;

  /// No description provided for @overviewLowStock.
  ///
  /// In en, this message translates to:
  /// **'below minimum'**
  String get overviewLowStock;

  /// No description provided for @overviewExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'expires within 30 days'**
  String get overviewExpiringSoon;

  /// No description provided for @overviewNoWarnings.
  ///
  /// In en, this message translates to:
  /// **'No warnings for your regions right now.'**
  String get overviewNoWarnings;

  /// No description provided for @overviewNoWarningsWeather.
  ///
  /// In en, this message translates to:
  /// **'No weather warnings for your country right now.'**
  String get overviewNoWarningsWeather;

  /// No description provided for @overviewNoWarningsVma.
  ///
  /// In en, this message translates to:
  /// **'No weather warning and no VMA for your region right now.'**
  String get overviewNoWarningsVma;

  /// No description provided for @overviewChecklistLists.
  ///
  /// In en, this message translates to:
  /// **'{complete} of {total} preparation lists complete'**
  String overviewChecklistLists(Object complete, Object total);

  /// No description provided for @overviewResourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Resources'**
  String get overviewResourcesTitle;

  /// No description provided for @overviewItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String overviewItemCount(Object count);

  /// No description provided for @photoEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop photo'**
  String get photoEditTitle;

  /// No description provided for @photoEditHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the frame onto the part you want to keep.'**
  String get photoEditHint;

  /// No description provided for @photoEditRotateLeft.
  ///
  /// In en, this message translates to:
  /// **'Rotate left'**
  String get photoEditRotateLeft;

  /// No description provided for @photoEditRotateRight.
  ///
  /// In en, this message translates to:
  /// **'Rotate right'**
  String get photoEditRotateRight;

  /// No description provided for @photoEditReset.
  ///
  /// In en, this message translates to:
  /// **'Whole picture'**
  String get photoEditReset;

  /// No description provided for @photoEditFailed.
  ///
  /// In en, this message translates to:
  /// **'This picture cannot be edited. It stays as it is.'**
  String get photoEditFailed;

  /// No description provided for @editPhotoButton.
  ///
  /// In en, this message translates to:
  /// **'Crop photo'**
  String get editPhotoButton;

  /// No description provided for @sharingErrorEncryptionChanged.
  ///
  /// In en, this message translates to:
  /// **'Sync stopped: encryption metadata is missing or was reset. Restore the encrypted household.json from a backup. No unencrypted household data was written.'**
  String get sharingErrorEncryptionChanged;

  /// No description provided for @searchUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Search is currently unavailable. Please try again.'**
  String get searchUnavailable;

  /// No description provided for @inventoryFilters.
  ///
  /// In en, this message translates to:
  /// **'Filter and sort'**
  String get inventoryFilters;

  /// No description provided for @inventoryFilterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get inventoryFilterCategory;

  /// No description provided for @inventoryFilterLocation.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get inventoryFilterLocation;

  /// No description provided for @inventoryFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Stock status'**
  String get inventoryFilterStatus;

  /// No description provided for @inventoryFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get inventoryFilterAll;

  /// No description provided for @inventoryNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No storage location'**
  String get inventoryNoLocation;

  /// No description provided for @inventoryExpiringSoon.
  ///
  /// In en, this message translates to:
  /// **'Expires within 30 days'**
  String get inventoryExpiringSoon;

  /// No description provided for @inventorySortLabel.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get inventorySortLabel;

  /// No description provided for @inventorySortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get inventorySortName;

  /// No description provided for @inventorySortExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get inventorySortExpiry;

  /// No description provided for @inventorySortAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get inventorySortAttention;

  /// No description provided for @inventoryApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get inventoryApplyFilters;

  /// No description provided for @inventoryResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get inventoryResetFilters;

  /// No description provided for @inventoryFiltersActive.
  ///
  /// In en, this message translates to:
  /// **'Filters active'**
  String get inventoryFiltersActive;

  /// No description provided for @inventorySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search supplies'**
  String get inventorySearchHint;

  /// No description provided for @inventoryClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get inventoryClearSearch;

  /// No description provided for @inventoryNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching supplies. Adjust your search or filters.'**
  String get inventoryNoMatches;

  /// No description provided for @unsavedChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get unsavedChangesTitle;

  /// No description provided for @unsavedChangesMessage.
  ///
  /// In en, this message translates to:
  /// **'Your changes have not been saved yet.'**
  String get unsavedChangesMessage;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChanges;

  /// No description provided for @inventoryItemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Supply deleted'**
  String get inventoryItemDeleted;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @budgetEntryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Expense deleted'**
  String get budgetEntryDeleted;

  /// No description provided for @emergencyRadioChannels.
  ///
  /// In en, this message translates to:
  /// **'{count} channels'**
  String emergencyRadioChannels(int count);

  /// No description provided for @overviewStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Your first step towards preparedness'**
  String get overviewStartTitle;

  /// No description provided for @overviewStartHint.
  ///
  /// In en, this message translates to:
  /// **'Add water or food to see how long your household supplies will last.'**
  String get overviewStartHint;

  /// No description provided for @overviewAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Add your first supply'**
  String get overviewAddFirst;

  /// No description provided for @overviewOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get overviewOpen;

  /// No description provided for @warningMoreInformation.
  ///
  /// In en, this message translates to:
  /// **'More information from the warning source'**
  String get warningMoreInformation;

  /// No description provided for @warningWhatToDoNow.
  ///
  /// In en, this message translates to:
  /// **'What to do now'**
  String get warningWhatToDoNow;

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @checklistLinkStockAction.
  ///
  /// In en, this message translates to:
  /// **'Link to stock'**
  String get checklistLinkStockAction;

  /// No description provided for @checklistLinkStockTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose stock item'**
  String get checklistLinkStockTitle;

  /// No description provided for @checklistUnlinkStockAction.
  ///
  /// In en, this message translates to:
  /// **'Remove link'**
  String get checklistUnlinkStockAction;

  /// No description provided for @checklistNoStockToLink.
  ///
  /// In en, this message translates to:
  /// **'There is no stock item to link yet.'**
  String get checklistNoStockToLink;

  /// No description provided for @checklistLinkedStock.
  ///
  /// In en, this message translates to:
  /// **'{name}: {quantity} {unit} available'**
  String checklistLinkedStock(String name, String quantity, String unit);

  /// No description provided for @navEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get navEmergency;

  /// No description provided for @emergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency & readiness'**
  String get emergencyTitle;

  /// No description provided for @emergencyCall112.
  ///
  /// In en, this message translates to:
  /// **'Emergency 112'**
  String get emergencyCall112;

  /// No description provided for @emergencyCall110.
  ///
  /// In en, this message translates to:
  /// **'Police 110'**
  String get emergencyCall110;

  /// No description provided for @emergencyCurrentWarnings.
  ///
  /// In en, this message translates to:
  /// **'Current warnings'**
  String get emergencyCurrentWarnings;

  /// No description provided for @emergencyNoWarnings.
  ///
  /// In en, this message translates to:
  /// **'No relevant active warnings'**
  String get emergencyNoWarnings;

  /// No description provided for @emergencyNoWarningsWeather.
  ///
  /// In en, this message translates to:
  /// **'No active weather warnings'**
  String get emergencyNoWarningsWeather;

  /// No description provided for @emergencyNoWarningsVma.
  ///
  /// In en, this message translates to:
  /// **'No active weather warnings or VMA'**
  String get emergencyNoWarningsVma;

  /// No description provided for @readinessTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline readiness'**
  String get readinessTitle;

  /// No description provided for @readinessReady.
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get readinessReady;

  /// No description provided for @readinessNeedsWork.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get readinessNeedsWork;

  /// No description provided for @readinessInventory.
  ///
  /// In en, this message translates to:
  /// **'Stock recorded'**
  String get readinessInventory;

  /// No description provided for @readinessChecklists.
  ///
  /// In en, this message translates to:
  /// **'Checklists started'**
  String get readinessChecklists;

  /// No description provided for @readinessPlan.
  ///
  /// In en, this message translates to:
  /// **'Emergency plan completed'**
  String get readinessPlan;

  /// No description provided for @readinessCards.
  ///
  /// In en, this message translates to:
  /// **'Emergency cards recorded'**
  String get readinessCards;

  /// No description provided for @readinessMap.
  ///
  /// In en, this message translates to:
  /// **'Offline map available'**
  String get readinessMap;

  /// No description provided for @readinessKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Offline knowledge available'**
  String get readinessKnowledge;

  /// No description provided for @readinessMapMissing.
  ///
  /// In en, this message translates to:
  /// **'No offline map'**
  String get readinessMapMissing;

  /// No description provided for @readinessKnowledgeMissing.
  ///
  /// In en, this message translates to:
  /// **'No offline knowledge'**
  String get readinessKnowledgeMissing;

  /// No description provided for @emergencyPlanMissing.
  ///
  /// In en, this message translates to:
  /// **'Emergency plan has not been completed'**
  String get emergencyPlanMissing;

  /// No description provided for @emergencyPlanHeading.
  ///
  /// In en, this message translates to:
  /// **'Important details'**
  String get emergencyPlanHeading;

  /// No description provided for @knowledgeLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your archives'**
  String get knowledgeLibraryTitle;

  /// No description provided for @knowledgeLibraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No archives left in the library.'**
  String get knowledgeLibraryEmpty;

  /// No description provided for @knowledgeManageArchives.
  ///
  /// In en, this message translates to:
  /// **'Manage archives'**
  String get knowledgeManageArchives;

  /// No description provided for @knowledgeArchiveCount.
  ///
  /// In en, this message translates to:
  /// **'{count} archives on this device'**
  String knowledgeArchiveCount(int count);

  /// No description provided for @backupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create data backup'**
  String get backupCreate;

  /// No description provided for @backupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore data backup'**
  String get backupRestore;

  /// No description provided for @incomingBackup.
  ///
  /// In en, this message translates to:
  /// **'Handed over: “{name}”'**
  String incomingBackup(String name);

  /// No description provided for @incomingBackupHint.
  ///
  /// In en, this message translates to:
  /// **'You can restore this backup here.'**
  String get incomingBackupHint;

  /// No description provided for @incomingBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get incomingBackupRestore;

  /// No description provided for @backupHint.
  ///
  /// In en, this message translates to:
  /// **'Stock, checklists, emergency plan, emergency cards, photos, own documents, offline map and knowledge archives. The file contains personal data and should be stored securely.'**
  String get backupHint;

  /// No description provided for @backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Data backup saved.'**
  String get backupCreated;

  /// No description provided for @backupRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored: {count} newer records applied.'**
  String backupRestored(int count);

  /// No description provided for @backupInvalid.
  ///
  /// In en, this message translates to:
  /// **'This backup belongs to a different household or is damaged.'**
  String get backupInvalid;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'The data backup could not be processed.'**
  String get backupFailed;

  /// No description provided for @backupPassphraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypt backup'**
  String get backupPassphraseTitle;

  /// No description provided for @backupPassphrase.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get backupPassphrase;

  /// No description provided for @backupPassphraseRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat password'**
  String get backupPassphraseRepeat;

  /// No description provided for @backupPassphraseWarning.
  ///
  /// In en, this message translates to:
  /// **'Without this passphrase the file cannot be opened again – not by you either. There is no way back and no back door. Write it down where the passports are kept, and not on the device this backup is meant to replace.'**
  String get backupPassphraseWarning;

  /// No description provided for @backupPassphraseInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter at least {count} characters; both entries have to match.'**
  String backupPassphraseInvalid(int count);

  /// No description provided for @warningInstructionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended actions'**
  String get warningInstructionsTitle;

  /// No description provided for @warningShowMap.
  ///
  /// In en, this message translates to:
  /// **'Show area on map'**
  String get warningShowMap;

  /// No description provided for @warningDetailsPeriod.
  ///
  /// In en, this message translates to:
  /// **'Alert from: {start} – {end}'**
  String warningDetailsPeriod(String start, String end);

  /// No description provided for @warningDetailsUntilFurtherNotice.
  ///
  /// In en, this message translates to:
  /// **'until further notice'**
  String get warningDetailsUntilFurtherNotice;

  /// No description provided for @warningDetailsLevel.
  ///
  /// In en, this message translates to:
  /// **'Alert level: {severity}'**
  String warningDetailsLevel(String severity);

  /// No description provided for @warningDetailsAffectedRegions.
  ///
  /// In en, this message translates to:
  /// **'Affected region(s)'**
  String get warningDetailsAffectedRegions;

  /// No description provided for @warningDetailsNoInstructions.
  ///
  /// In en, this message translates to:
  /// **'No recommended actions were provided for this alert.'**
  String get warningDetailsNoInstructions;

  /// No description provided for @warningDetailsNoArea.
  ///
  /// In en, this message translates to:
  /// **'The warning source did not specify the affected area further.'**
  String get warningDetailsNoArea;

  /// No description provided for @warningDetailsSource.
  ///
  /// In en, this message translates to:
  /// **'Warning source and publication'**
  String get warningDetailsSource;

  /// No description provided for @warningDetailsRelevance.
  ///
  /// In en, this message translates to:
  /// **'Why this warning is shown'**
  String get warningDetailsRelevance;

  /// No description provided for @warningRelevanceOwnDistrict.
  ///
  /// In en, this message translates to:
  /// **'It affects your own district.'**
  String get warningRelevanceOwnDistrict;

  /// No description provided for @warningRelevanceFollowedDistrict.
  ///
  /// In en, this message translates to:
  /// **'It affects an additional saved district.'**
  String get warningRelevanceFollowedDistrict;

  /// No description provided for @warningRelevanceOwnState.
  ///
  /// In en, this message translates to:
  /// **'It affects your federal state.'**
  String get warningRelevanceOwnState;

  /// No description provided for @warningRelevanceFollowedState.
  ///
  /// In en, this message translates to:
  /// **'It affects an additional saved federal state.'**
  String get warningRelevanceFollowedState;

  /// No description provided for @warningRelevanceOwnCounty.
  ///
  /// In en, this message translates to:
  /// **'It affects your county.'**
  String get warningRelevanceOwnCounty;

  /// No description provided for @warningRelevanceNationwide.
  ///
  /// In en, this message translates to:
  /// **'It applies nationwide or the source does not name a more precise area.'**
  String get warningRelevanceNationwide;

  /// No description provided for @warningRelevanceWholeCountry.
  ///
  /// In en, this message translates to:
  /// **'It applies to the whole country or the source does not name a more precise area.'**
  String get warningRelevanceWholeCountry;

  /// No description provided for @warningRelevanceNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'No warning place is set up, so the app shows warnings for Germany.'**
  String get warningRelevanceNoPlaces;

  /// No description provided for @warningRelevanceNoCounty.
  ///
  /// In en, this message translates to:
  /// **'No county is set, so the app shows the VMA for all of Sweden.'**
  String get warningRelevanceNoCounty;

  /// No description provided for @warningRelevanceOtherRegion.
  ///
  /// In en, this message translates to:
  /// **'It is not assigned to one of your saved regions.'**
  String get warningRelevanceOtherRegion;

  /// No description provided for @warningDetailsPublished.
  ///
  /// In en, this message translates to:
  /// **'Published: {time}'**
  String warningDetailsPublished(String time);

  /// No description provided for @warningDetailsOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'The map, area and recommended actions were saved with this alert and remain readable offline.'**
  String get warningDetailsOfflineHint;

  /// No description provided for @knowledgeBrowseTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse archive'**
  String get knowledgeBrowseTitle;

  /// No description provided for @knowledgeBrowseBody.
  ///
  /// In en, this message translates to:
  /// **'Open the main page, choose an initial letter, or discover a random article.'**
  String get knowledgeBrowseBody;

  /// No description provided for @knowledgeMainPageAction.
  ///
  /// In en, this message translates to:
  /// **'Main page'**
  String get knowledgeMainPageAction;

  /// No description provided for @knowledgeRandomAction.
  ///
  /// In en, this message translates to:
  /// **'Random article'**
  String get knowledgeRandomAction;

  /// No description provided for @knowledgeArchiveStats.
  ///
  /// In en, this message translates to:
  /// **'{articles} entries · approximately {size}'**
  String knowledgeArchiveStats(int articles, String size);

  /// No description provided for @knowledgeArchiveUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked: Kiwix stated no checksum when it was downloaded.'**
  String get knowledgeArchiveUnchecked;

  /// No description provided for @knowledgeTotalSize.
  ///
  /// In en, this message translates to:
  /// **'Total size: approximately {size}'**
  String knowledgeTotalSize(String size);

  /// No description provided for @knowledgeDocumentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal documents'**
  String get knowledgeDocumentsTitle;

  /// No description provided for @knowledgeDocumentsIntro.
  ///
  /// In en, this message translates to:
  /// **'PDF, EPUB and Markdown files remain in their original location and are not duplicated.'**
  String get knowledgeDocumentsIntro;

  /// No description provided for @knowledgeDocumentAdd.
  ///
  /// In en, this message translates to:
  /// **'Add document'**
  String get knowledgeDocumentAdd;

  /// No description provided for @knowledgeDocumentAddFolder.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get knowledgeDocumentAddFolder;

  /// No description provided for @knowledgeDocumentFolderScope.
  ///
  /// In en, this message translates to:
  /// **'PDF, EPUB and Markdown files lying directly in this folder are taken in — no subfolders.'**
  String get knowledgeDocumentFolderScope;

  /// No description provided for @knowledgeDocumentFolderFound.
  ///
  /// In en, this message translates to:
  /// **'{found} files found'**
  String knowledgeDocumentFolderFound(int found);

  /// No description provided for @knowledgeDocumentFolderLimit.
  ///
  /// In en, this message translates to:
  /// **'The first {limit} will be taken in.'**
  String knowledgeDocumentFolderLimit(int limit);

  /// No description provided for @knowledgeDocumentFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no PDF, EPUB or Markdown files in this folder.'**
  String get knowledgeDocumentFolderEmpty;

  /// No description provided for @knowledgeDocumentFolderUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The folder could not be read.'**
  String get knowledgeDocumentFolderUnreadable;

  /// No description provided for @knowledgeDocumentFolderAdded.
  ///
  /// In en, this message translates to:
  /// **'{added} newly added, {known} were already in the library'**
  String knowledgeDocumentFolderAdded(int added, int known);

  /// No description provided for @knowledgeDocumentFolderProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} read'**
  String knowledgeDocumentFolderProgress(int done, int total);

  /// No description provided for @knowledgeDocumentFolderOnComputer.
  ///
  /// In en, this message translates to:
  /// **'Whole folders can be added on a computer; on a phone, one file at a time.'**
  String get knowledgeDocumentFolderOnComputer;

  /// No description provided for @knowledgeDocumentsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No personal documents have been added yet.'**
  String get knowledgeDocumentsEmpty;

  /// No description provided for @knowledgeDocumentUnreachableTitle.
  ///
  /// In en, this message translates to:
  /// **'No access to “{name}” any more'**
  String knowledgeDocumentUnreachableTitle(String name);

  /// No description provided for @knowledgeDocumentUnreachableBody.
  ///
  /// In en, this message translates to:
  /// **'Usually after an update: macOS no longer lets the app open a file that was picked outside its download folder, or the file is no longer where it was. Pick it once more and it carries on. Its search index and reading position stay.'**
  String get knowledgeDocumentUnreachableBody;

  /// No description provided for @knowledgeDocumentRelink.
  ///
  /// In en, this message translates to:
  /// **'Pick the file again'**
  String get knowledgeDocumentRelink;

  /// No description provided for @knowledgeDocumentRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from library'**
  String get knowledgeDocumentRemove;

  /// No description provided for @knowledgeDocumentOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The document could not be opened.'**
  String get knowledgeDocumentOpenFailed;

  /// No description provided for @knowledgeDocumentOpenExternal.
  ///
  /// In en, this message translates to:
  /// **'Open externally'**
  String get knowledgeDocumentOpenExternal;

  /// No description provided for @knowledgeDocumentContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get knowledgeDocumentContinue;

  /// No description provided for @emergencyDirectoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency calls, contacts & radio'**
  String get emergencyDirectoryTitle;

  /// No description provided for @emergencyMedicalService.
  ///
  /// In en, this message translates to:
  /// **'Non-emergency medical service 116117'**
  String get emergencyMedicalService;

  /// No description provided for @emergencyPoisonTitle.
  ///
  /// In en, this message translates to:
  /// **'Poison control centres'**
  String get emergencyPoisonTitle;

  /// No description provided for @emergencyPoisonHint.
  ///
  /// In en, this message translates to:
  /// **'For life-threatening symptoms, call 112 first. The responsible poison control centre advises in suspected poisoning cases.'**
  String get emergencyPoisonHint;

  /// No description provided for @emergencyRadioTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio frequency ranges'**
  String get emergencyRadioTitle;

  /// No description provided for @emergencyRadioHint.
  ///
  /// In en, this message translates to:
  /// **'Local station frequencies change. Run a station scan during an incident and follow official announcements. Transmit only where the relevant radio service permits it.'**
  String get emergencyRadioHint;

  /// No description provided for @emergencySirenTitle.
  ///
  /// In en, this message translates to:
  /// **'Siren signals'**
  String get emergencySirenTitle;

  /// No description provided for @emergencySirenHint.
  ///
  /// In en, this message translates to:
  /// **'Recommended nationwide but not regulated the same everywhere – when in doubt, what your own municipality announced is what counts. Every warning is followed by the same thing: get inside, close the windows, turn on the radio.'**
  String get emergencySirenHint;

  /// No description provided for @emergencySirenWarning.
  ///
  /// In en, this message translates to:
  /// **'Rising and falling wail, one minute'**
  String get emergencySirenWarning;

  /// No description provided for @emergencySirenWarningMeaning.
  ///
  /// In en, this message translates to:
  /// **'Warning. Danger nearby. Get into a building, close windows and doors, turn on the radio and wait for announcements.'**
  String get emergencySirenWarningMeaning;

  /// No description provided for @emergencySirenAllClear.
  ///
  /// In en, this message translates to:
  /// **'Steady continuous tone, one minute'**
  String get emergencySirenAllClear;

  /// No description provided for @emergencySirenAllClearMeaning.
  ///
  /// In en, this message translates to:
  /// **'All clear. The danger has passed. It arrives by the same route the warning did.'**
  String get emergencySirenAllClearMeaning;

  /// No description provided for @emergencySirenFire.
  ///
  /// In en, this message translates to:
  /// **'Tone interrupted twice, one minute'**
  String get emergencySirenFire;

  /// No description provided for @emergencySirenFireMeaning.
  ///
  /// In en, this message translates to:
  /// **'Fire brigade alert. It calls the responders and is not addressed to the public – no reason to do anything.'**
  String get emergencySirenFireMeaning;

  /// No description provided for @emergencyContactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby emergency contacts'**
  String get emergencyContactsTitle;

  /// No description provided for @emergencyContactsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No nearby contacts saved yet.'**
  String get emergencyContactsEmpty;

  /// No description provided for @emergencyContactAdd.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get emergencyContactAdd;

  /// No description provided for @emergencyContactName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get emergencyContactName;

  /// No description provided for @emergencyContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get emergencyContactPhone;

  /// No description provided for @emergencyContactAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get emergencyContactAddress;

  /// No description provided for @emergencyContactCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates (latitude, longitude)'**
  String get emergencyContactCoordinates;

  /// No description provided for @emergencyContactEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get emergencyContactEdit;

  /// No description provided for @emergencyContactDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete contact'**
  String get emergencyContactDelete;

  /// No description provided for @emergencyOpenMapAction.
  ///
  /// In en, this message translates to:
  /// **'Open on map'**
  String get emergencyOpenMapAction;

  /// No description provided for @prepperRecipesTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency recipes'**
  String get prepperRecipesTitle;

  /// No description provided for @prepperRecipesIntro.
  ///
  /// In en, this message translates to:
  /// **'Simple meals from shelf-stable supplies using little water and energy. Adjust quantities to the household.'**
  String get prepperRecipesIntro;

  /// No description provided for @preservationTitle.
  ///
  /// In en, this message translates to:
  /// **'Preserving food'**
  String get preservationTitle;

  /// No description provided for @preservationIntro.
  ///
  /// In en, this message translates to:
  /// **'Established methods for food on hand. Work cleanly, observe safe processing times, and discard swollen or suspicious jars.'**
  String get preservationIntro;

  /// No description provided for @storageOfficialCalculator.
  ///
  /// In en, this message translates to:
  /// **'Open official stock calculator'**
  String get storageOfficialCalculator;

  /// No description provided for @storageOfficialTips.
  ///
  /// In en, this message translates to:
  /// **'More food preparedness tips'**
  String get storageOfficialTips;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetTitle;

  /// No description provided for @resetSettings.
  ///
  /// In en, this message translates to:
  /// **'Reset app settings'**
  String get resetSettings;

  /// No description provided for @resetSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Restore defaults for language, appearance, notifications, reminders and map provider. Data and downloads remain.'**
  String get resetSettingsHint;

  /// No description provided for @resetHousehold.
  ///
  /// In en, this message translates to:
  /// **'Delete household and local data'**
  String get resetHousehold;

  /// No description provided for @resetHouseholdHint.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete this household’s inventory, checklists, emergency plan, emergency cards, crisis organisation, my places, sign-of-life contacts, household settings, the result of “Check your knowledge” and the list of personal documents from this device, along with stored warnings, readings and the parts of the map looked at. Downloaded maps and archives and the document files themselves stay.'**
  String get resetHouseholdHint;

  /// No description provided for @resetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset now?'**
  String get resetConfirmTitle;

  /// No description provided for @resetConfirmHousehold.
  ///
  /// In en, this message translates to:
  /// **'Local household data will be permanently deleted. Create a backup first if needed.'**
  String get resetConfirmHousehold;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Reset completed.'**
  String get resetDone;

  /// No description provided for @knowledgeDocumentIndexTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline search'**
  String get knowledgeDocumentIndexTitle;

  /// No description provided for @knowledgeDocumentIndexOption.
  ///
  /// In en, this message translates to:
  /// **'Make this document searchable'**
  String get knowledgeDocumentIndexOption;

  /// No description provided for @knowledgeDocumentIndexPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The text index stays only on this device. The original file is not copied.'**
  String get knowledgeDocumentIndexPrivacy;

  /// No description provided for @knowledgeDocumentIndexed.
  ///
  /// In en, this message translates to:
  /// **'Ready for offline search'**
  String get knowledgeDocumentIndexed;

  /// No description provided for @knowledgeDocumentIndexing.
  ///
  /// In en, this message translates to:
  /// **'Building index …'**
  String get knowledgeDocumentIndexing;

  /// No description provided for @knowledgeDocumentNotIndexed.
  ///
  /// In en, this message translates to:
  /// **'Not in search'**
  String get knowledgeDocumentNotIndexed;

  /// No description provided for @knowledgeDocumentNoText.
  ///
  /// In en, this message translates to:
  /// **'No readable text (possibly a scan)'**
  String get knowledgeDocumentNoText;

  /// No description provided for @knowledgeDocumentTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large for the index ({limit} maximum)'**
  String knowledgeDocumentTooLarge(String limit);

  /// No description provided for @knowledgeDocumentIndexFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not build index'**
  String get knowledgeDocumentIndexFailed;

  /// No description provided for @knowledgeDocumentReindex.
  ///
  /// In en, this message translates to:
  /// **'Rebuild search index'**
  String get knowledgeDocumentReindex;

  /// No description provided for @knowledgeDocumentChanged.
  ///
  /// In en, this message translates to:
  /// **'File changed, search index out of date'**
  String get knowledgeDocumentChanged;

  /// No description provided for @knowledgeDocumentChangedSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One document has changed since it was indexed. Search still finds its old contents.} other{{count} documents have changed since they were indexed. Search still finds their old contents.}}'**
  String knowledgeDocumentChangedSummary(int count);

  /// No description provided for @knowledgeDocumentRefreshChanged.
  ///
  /// In en, this message translates to:
  /// **'Update index'**
  String get knowledgeDocumentRefreshChanged;

  /// No description provided for @knowledgeDocumentClearIndex.
  ///
  /// In en, this message translates to:
  /// **'Delete search index'**
  String get knowledgeDocumentClearIndex;

  /// No description provided for @knowledgeDocumentClearIndexBody.
  ///
  /// In en, this message translates to:
  /// **'The search data for all personal documents will be deleted. Original files remain untouched.'**
  String get knowledgeDocumentClearIndexBody;

  /// No description provided for @knowledgeDocumentIndexSummary.
  ///
  /// In en, this message translates to:
  /// **'{indexed} of {total} documents searchable'**
  String knowledgeDocumentIndexSummary(int indexed, int total);

  /// No description provided for @knowledgePersonalResults.
  ///
  /// In en, this message translates to:
  /// **'Personal documents'**
  String get knowledgePersonalResults;

  /// No description provided for @knowledgePersonalResultHint.
  ///
  /// In en, this message translates to:
  /// **'Results from the local document index'**
  String get knowledgePersonalResultHint;

  /// No description provided for @radioEmergencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency radio frequencies'**
  String get radioEmergencyTitle;

  /// No description provided for @radioEmergencyEntryHint.
  ///
  /// In en, this message translates to:
  /// **'PMR446, Freenet, CB and amateur radio: frequencies, rules and guidance'**
  String get radioEmergencyEntryHint;

  /// No description provided for @radioEmergencyIntro.
  ///
  /// In en, this message translates to:
  /// **'112 remains the first route for emergencies. Radio frequencies are a possible fallback when approved equipment is available; they are not permanently monitored.'**
  String get radioEmergencyIntro;

  /// No description provided for @radioCbTitle.
  ///
  /// In en, this message translates to:
  /// **'CB radio: calling and assistance channels'**
  String get radioCbTitle;

  /// A CB channel with its mode, e.g. 'Channel 9 AM'.
  ///
  /// In en, this message translates to:
  /// **'Channel {channel} {mode}'**
  String radioCbChannel(int channel, String mode);

  /// No description provided for @radioCbHintsTitle.
  ///
  /// In en, this message translates to:
  /// **'CB radio guidance'**
  String get radioCbHintsTitle;

  /// No description provided for @radioCbRule.
  ///
  /// In en, this message translates to:
  /// **'CB radio is generally allocated in Germany. Use approved equipment only and observe power, mode and antenna requirements.'**
  String get radioCbRule;

  /// No description provided for @radioAmateurTitle.
  ///
  /// In en, this message translates to:
  /// **'Amateur radio: IARU emergency centres of activity'**
  String get radioAmateurTitle;

  /// No description provided for @radioAmateurRegionalCalling.
  ///
  /// In en, this message translates to:
  /// **'Regional calling channel'**
  String get radioAmateurRegionalCalling;

  /// No description provided for @radioAmateurInternational.
  ///
  /// In en, this message translates to:
  /// **'International'**
  String get radioAmateurInternational;

  /// No description provided for @radioLegalTitle.
  ///
  /// In en, this message translates to:
  /// **'Legal notice'**
  String get radioLegalTitle;

  /// No description provided for @radioAmateurLegal.
  ///
  /// In en, this message translates to:
  /// **'Amateur radio may only be operated in Germany with a valid amateur radio licence. These frequencies are information and activity centres, not guaranteed emergency services.'**
  String get radioAmateurLegal;

  /// No description provided for @radioNoGuaranteedMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Do not wait for a reply: always call 112 first when it is reachable.'**
  String get radioNoGuaranteedMonitoring;

  /// No description provided for @radioListenFirst.
  ///
  /// In en, this message translates to:
  /// **'Listen for an extended period before transmitting. Do not interfere with ongoing emergency traffic.'**
  String get radioListenFirst;

  /// No description provided for @radioEmergencyCall.
  ///
  /// In en, this message translates to:
  /// **'Call only in a genuine emergency. State location, hazard and required help first; keep it brief and clear.'**
  String get radioEmergencyCall;

  /// No description provided for @radioUseHintsTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage guidance'**
  String get radioUseHintsTitle;

  /// No description provided for @radioBriefMessage.
  ///
  /// In en, this message translates to:
  /// **'Use the lowest possible transmit power, confirm receipt, and agree fixed check-in times when energy is scarce.'**
  String get radioBriefMessage;

  /// No description provided for @radioOfficialRules.
  ///
  /// In en, this message translates to:
  /// **'Open Federal Network Agency rules'**
  String get radioOfficialRules;

  /// No description provided for @radioIaruSource.
  ///
  /// In en, this message translates to:
  /// **'Open DARC / IARU emergency frequencies'**
  String get radioIaruSource;

  /// No description provided for @knowledgeApolloTitle.
  ///
  /// In en, this message translates to:
  /// **'APOLLO knowledge base'**
  String get knowledgeApolloTitle;

  /// No description provided for @knowledgeApolloMissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Knowledge for exceptional circumstances'**
  String get knowledgeApolloMissionTitle;

  /// No description provided for @knowledgeApolloMissionBody.
  ///
  /// In en, this message translates to:
  /// **'Build a local library for practical action, core knowledge and learning at home. Archives stay on your device and can be read without an internet connection.'**
  String get knowledgeApolloMissionBody;

  /// No description provided for @knowledgeApolloReady.
  ///
  /// In en, this message translates to:
  /// **'Offline library opened and ready'**
  String get knowledgeApolloReady;

  /// No description provided for @knowledgeApolloNotReady.
  ///
  /// In en, this message translates to:
  /// **'No archive opened yet'**
  String get knowledgeApolloNotReady;

  /// No description provided for @knowledgeApolloStatus.
  ///
  /// In en, this message translates to:
  /// **'{count} archives registered · known size: {size}'**
  String knowledgeApolloStatus(int count, String size);

  /// No description provided for @knowledgeApolloStatusHint.
  ///
  /// In en, this message translates to:
  /// **'The bar is a guide for eight recommended core archives; you choose the size and selection.'**
  String get knowledgeApolloStatusHint;

  /// No description provided for @knowledgeApolloDownloadedTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloaded content'**
  String get knowledgeApolloDownloadedTitle;

  /// No description provided for @knowledgeApolloDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get knowledgeApolloDownloaded;

  /// No description provided for @knowledgeApolloOpened.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get knowledgeApolloOpened;

  /// No description provided for @knowledgeApolloStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Practical knowledge first'**
  String get knowledgeApolloStartTitle;

  /// No description provided for @knowledgeApolloStartBody.
  ///
  /// In en, this message translates to:
  /// **'Start with topics that directly help during a disruption. Add schooling and fundamentals afterwards.'**
  String get knowledgeApolloStartBody;

  /// No description provided for @knowledgeApolloMedicalTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine & first aid'**
  String get knowledgeApolloMedicalTitle;

  /// No description provided for @knowledgeApolloMedicalBody.
  ///
  /// In en, this message translates to:
  /// **'Use WikiMed to look up medical basics and first aid directly. It does not replace emergency or professional medical care.'**
  String get knowledgeApolloMedicalBody;

  /// No description provided for @knowledgeApolloSurvivalTitle.
  ///
  /// In en, this message translates to:
  /// **'Survival, bushcraft & self-reliance'**
  String get knowledgeApolloSurvivalTitle;

  /// No description provided for @knowledgeApolloSurvivalBody.
  ///
  /// In en, this message translates to:
  /// **'Treating water, shelter, sanitation and health after a disaster, appropriate technology and repairs: the water and post-disaster collections and Appropedia, with iFixit.'**
  String get knowledgeApolloSurvivalBody;

  /// No description provided for @knowledgeApolloRepairTitle.
  ///
  /// In en, this message translates to:
  /// **'Craft, energy & repair'**
  String get knowledgeApolloRepairTitle;

  /// No description provided for @knowledgeApolloRepairBody.
  ///
  /// In en, this message translates to:
  /// **'Tools, repairs, simple technology and practical craft: knowledge that keeps equipment and supplies usable longer.'**
  String get knowledgeApolloRepairBody;

  /// No description provided for @knowledgeApolloFoundationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fundamentals & education'**
  String get knowledgeApolloFoundationsTitle;

  /// No description provided for @knowledgeApolloBasicsTitle.
  ///
  /// In en, this message translates to:
  /// **'Nature, society & core knowledge'**
  String get knowledgeApolloBasicsTitle;

  /// No description provided for @knowledgeApolloBasicsBody.
  ///
  /// In en, this message translates to:
  /// **'Mathematics, language, science, history and dependable background articles for reference.'**
  String get knowledgeApolloBasicsBody;

  /// No description provided for @knowledgeApolloSchoolTitle.
  ///
  /// In en, this message translates to:
  /// **'Learning at home'**
  String get knowledgeApolloSchoolTitle;

  /// No description provided for @knowledgeApolloSchoolBody.
  ///
  /// In en, this message translates to:
  /// **'Child-friendly explanations, books, exercises and simulations for structured learning without a network.'**
  String get knowledgeApolloSchoolBody;

  /// No description provided for @knowledgeApolloAdvancedTitle.
  ///
  /// In en, this message translates to:
  /// **'Advanced study & curriculum'**
  String get knowledgeApolloAdvancedTitle;

  /// No description provided for @knowledgeApolloAdvancedBody.
  ///
  /// In en, this message translates to:
  /// **'More extensive courses for advanced topics. English-language resources are marked as a supplement.'**
  String get knowledgeApolloAdvancedBody;

  /// No description provided for @knowledgeApolloPersonalTitle.
  ///
  /// In en, this message translates to:
  /// **'Add your own material'**
  String get knowledgeApolloPersonalTitle;

  /// No description provided for @knowledgeApolloPersonalBody.
  ///
  /// In en, this message translates to:
  /// **'Add local PDF, EPUB and Markdown files and make readable text available to offline full-text search.'**
  String get knowledgeApolloPersonalBody;

  /// No description provided for @knowledgeApolloDownloadHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the Kiwix library with a matching search. Check language, edition and storage need before downloading.'**
  String get knowledgeApolloDownloadHint;

  /// No description provided for @statusSupplyTitle.
  ///
  /// In en, this message translates to:
  /// **'Supplies'**
  String get statusSupplyTitle;

  /// No description provided for @statusSupplyCovered.
  ///
  /// In en, this message translates to:
  /// **'Lasts {days} days'**
  String statusSupplyCovered(int days);

  /// No description provided for @statusSupplyShort.
  ///
  /// In en, this message translates to:
  /// **'Lasts {days} of {target} days'**
  String statusSupplyShort(int days, int target);

  /// No description provided for @statusSupplyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet'**
  String get statusSupplyUnknown;

  /// No description provided for @statusSupplyBasis.
  ///
  /// In en, this message translates to:
  /// **'Against the BBK’s own figures: {target} days, 2 l and 2200 kcal per person per day.'**
  String statusSupplyBasis(int target);

  /// No description provided for @statusSupplyUncounted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One entry is not counted} other{{count} entries are not counted}} — its unit names no measure.'**
  String statusSupplyUncounted(int count);

  /// No description provided for @statusSituationTitle.
  ///
  /// In en, this message translates to:
  /// **'Situation'**
  String get statusSituationTitle;

  /// No description provided for @statusSituationQuiet.
  ///
  /// In en, this message translates to:
  /// **'No official warning'**
  String get statusSituationQuiet;

  /// No description provided for @statusSituationQuietHint.
  ///
  /// In en, this message translates to:
  /// **'Authorities publish warnings, not all-clears. That none is in force is not a statement that nothing is wrong.'**
  String get statusSituationQuietHint;

  /// No description provided for @statusSituationQuietWeather.
  ///
  /// In en, this message translates to:
  /// **'No weather warning'**
  String get statusSituationQuietWeather;

  /// No description provided for @statusSituationQuietWeatherHint.
  ///
  /// In en, this message translates to:
  /// **'Only the weather is checked here, not fires, hazardous substances or drinking water.'**
  String get statusSituationQuietWeatherHint;

  /// No description provided for @statusSituationQuietVma.
  ///
  /// In en, this message translates to:
  /// **'No weather warning, no VMA'**
  String get statusSituationQuietVma;

  /// No description provided for @statusSituationQuietVmaHint.
  ///
  /// In en, this message translates to:
  /// **'VMA are Sweden’s official warnings. That none is in force is not a statement that nothing is wrong.'**
  String get statusSituationQuietVmaHint;

  /// No description provided for @statusSituationActive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One warning} other{{count} warnings}} for your area'**
  String statusSituationActive(int count);

  /// No description provided for @homeWidgetUpdated.
  ///
  /// In en, this message translates to:
  /// **'As of {time}'**
  String homeWidgetUpdated(String time);

  /// No description provided for @homeWidgetSituationNever.
  ///
  /// In en, this message translates to:
  /// **'Not fetched yet'**
  String get homeWidgetSituationNever;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Screen, supply, checklist entry …'**
  String get searchHint;

  /// No description provided for @searchStartHint.
  ///
  /// In en, this message translates to:
  /// **'Type to search the whole app: screens, supplies, checklist entries, the household inventory and the first aid guides.'**
  String get searchStartHint;

  /// No description provided for @searchNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found for “{query}”.'**
  String searchNothingFound(String query);

  /// No description provided for @searchAction.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchAction;

  /// No description provided for @searchGroupScreens.
  ///
  /// In en, this message translates to:
  /// **'Screens'**
  String get searchGroupScreens;

  /// No description provided for @searchGroupInventory.
  ///
  /// In en, this message translates to:
  /// **'Supplies'**
  String get searchGroupInventory;

  /// No description provided for @searchGroupChecklists.
  ///
  /// In en, this message translates to:
  /// **'Checklists'**
  String get searchGroupChecklists;

  /// No description provided for @searchGroupPossessions.
  ///
  /// In en, this message translates to:
  /// **'Household inventory'**
  String get searchGroupPossessions;

  /// No description provided for @settingsVersionInfoFirstAid.
  ///
  /// In en, this message translates to:
  /// **'First aid content'**
  String get settingsVersionInfoFirstAid;

  /// No description provided for @settingsVersionInfoFirstAidValue.
  ///
  /// In en, this message translates to:
  /// **'ERC 2025 sources, checked against German Red Cross 10/2026'**
  String get settingsVersionInfoFirstAidValue;

  /// No description provided for @settingsVersionInfoApp.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite app'**
  String get settingsVersionInfoApp;

  /// No description provided for @settingsVersionInfoAppValue.
  ///
  /// In en, this message translates to:
  /// **'{version} · build {build}'**
  String settingsVersionInfoAppValue(String version, String build);

  /// No description provided for @settingsVersionInfoDatabase.
  ///
  /// In en, this message translates to:
  /// **'Household database'**
  String get settingsVersionInfoDatabase;

  /// No description provided for @settingsVersionInfoKnowledgeIndex.
  ///
  /// In en, this message translates to:
  /// **'Knowledge archive full-text index'**
  String get settingsVersionInfoKnowledgeIndex;

  /// No description provided for @settingsVersionInfoDocumentsIndex.
  ///
  /// In en, this message translates to:
  /// **'Document full-text index'**
  String get settingsVersionInfoDocumentsIndex;

  /// No description provided for @settingsVersionInfoSchema.
  ///
  /// In en, this message translates to:
  /// **'Schema {version}'**
  String settingsVersionInfoSchema(int version);

  /// No description provided for @settingsVersionInfoOfflineMap.
  ///
  /// In en, this message translates to:
  /// **'Offline map format'**
  String get settingsVersionInfoOfflineMap;

  /// No description provided for @settingsVersionInfoPmtiles.
  ///
  /// In en, this message translates to:
  /// **'PMTiles v3'**
  String get settingsVersionInfoPmtiles;

  /// No description provided for @settingsVersionInfoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get settingsVersionInfoUnavailable;

  /// No description provided for @settingsLicensesTitle.
  ///
  /// In en, this message translates to:
  /// **'Licences'**
  String get settingsLicensesTitle;

  /// No description provided for @settingsLicensesHint.
  ///
  /// In en, this message translates to:
  /// **'Libraries, fonts and data by others that PreppSuite contains or shows, with their licence texts'**
  String get settingsLicensesHint;

  /// No description provided for @settingsLicensesLegalese.
  ///
  /// In en, this message translates to:
  /// **'Copyright (c) 2026 Dasevo Digital and superkuh. The code of PreppSuite is under the PolyForm Strict License 1.0.0. Libraries, fonts and data by others keep their own licences; they are listed here.'**
  String get settingsLicensesLegalese;

  /// No description provided for @readinessOpenDashboard.
  ///
  /// In en, this message translates to:
  /// **'Check readiness'**
  String get readinessOpenDashboard;

  /// No description provided for @readinessDashboardHint.
  ///
  /// In en, this message translates to:
  /// **'Offline packages and freshness of warning data'**
  String get readinessDashboardHint;

  /// No description provided for @readinessSummary.
  ///
  /// In en, this message translates to:
  /// **'{ready} of {total} areas ready'**
  String readinessSummary(int ready, int total);

  /// No description provided for @readinessSummaryHint.
  ///
  /// In en, this message translates to:
  /// **'Resolve missing items before an event and repeat the check after changes to the device.'**
  String get readinessSummaryHint;

  /// No description provided for @readinessOfflinePackages.
  ///
  /// In en, this message translates to:
  /// **'Offline packages'**
  String get readinessOfflinePackages;

  /// No description provided for @readinessPackageReady.
  ///
  /// In en, this message translates to:
  /// **'Opened and readable'**
  String get readinessPackageReady;

  /// No description provided for @readinessPackageMissing.
  ///
  /// In en, this message translates to:
  /// **'Not configured or unreadable'**
  String get readinessPackageMissing;

  /// No description provided for @readinessArchivesReady.
  ///
  /// In en, this message translates to:
  /// **'{count} archives registered; selected archive opened'**
  String readinessArchivesReady(int count);

  /// No description provided for @readinessWarningData.
  ///
  /// In en, this message translates to:
  /// **'Official warning data'**
  String get readinessWarningData;

  /// No description provided for @readinessWarningDataWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings'**
  String get readinessWarningDataWeather;

  /// No description provided for @readinessWarningDataVma.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings and VMA'**
  String get readinessWarningDataVma;

  /// No description provided for @readinessWarningNeverUpdated.
  ///
  /// In en, this message translates to:
  /// **'No complete refresh on this device yet'**
  String get readinessWarningNeverUpdated;

  /// No description provided for @readinessWarningUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last complete refresh: {age}'**
  String readinessWarningUpdated(String age);

  /// No description provided for @readinessWarningBlocked.
  ///
  /// In en, this message translates to:
  /// **'The latest background refresh could not access local data.'**
  String get readinessWarningBlocked;

  /// No description provided for @readinessBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup verified'**
  String get readinessBackup;

  /// No description provided for @readinessBackupNeverVerified.
  ///
  /// In en, this message translates to:
  /// **'No backup has been opened and verified successfully on this device yet'**
  String get readinessBackupNeverVerified;

  /// No description provided for @readinessBackupVerified.
  ///
  /// In en, this message translates to:
  /// **'Backup opened successfully: {age}'**
  String readinessBackupVerified(String age);

  /// No description provided for @readinessBackupStale.
  ///
  /// In en, this message translates to:
  /// **'Last backup verification: {age}; verify again before changes'**
  String readinessBackupStale(String age);

  /// No description provided for @readinessMapReadyNoPlaces.
  ///
  /// In en, this message translates to:
  /// **'{label} is readable; no saved places are available for a coverage check'**
  String readinessMapReadyNoPlaces(String label);

  /// No description provided for @readinessMapCoverage.
  ///
  /// In en, this message translates to:
  /// **'{covered} of {total} saved places are covered by {label}'**
  String readinessMapCoverage(int covered, int total, String label);

  /// No description provided for @readinessJustNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get readinessJustNow;

  /// No description provided for @readinessMinutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes ago'**
  String readinessMinutesAgo(int minutes);

  /// No description provided for @readinessHoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{hours} hours ago'**
  String readinessHoursAgo(int hours);

  /// No description provided for @readinessDaysAgo.
  ///
  /// In en, this message translates to:
  /// **'{days} days ago'**
  String readinessDaysAgo(int days);

  /// No description provided for @emergencyPlanExport.
  ///
  /// In en, this message translates to:
  /// **'Emergency plan as PDF'**
  String get emergencyPlanExport;

  /// No description provided for @emergencyPlanPdfCards.
  ///
  /// In en, this message translates to:
  /// **'Emergency cards'**
  String get emergencyPlanPdfCards;

  /// No description provided for @emergencyPlanPdfCardsWarning.
  ///
  /// In en, this message translates to:
  /// **'This sheet names health details: blood group, allergies, medication and conditions. Anyone who picks it up can read them, and no lock protects a piece of paper. Keep it where you keep your documents, take it with you rather than leaving it behind, and shred it instead of binning it.'**
  String get emergencyPlanPdfCardsWarning;

  /// No description provided for @emergencyPlanCardsAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Print the emergency cards as well?'**
  String get emergencyPlanCardsAskTitle;

  /// No description provided for @emergencyPlanCardsAskBody.
  ///
  /// In en, this message translates to:
  /// **'On paper the cards work when the phone is dead or gone — which is the reason to have them. It also means a loose sheet naming blood group, allergies, medication and conditions for {count, plural, =1{one person} other{{count} people}}. Nothing on paper can be revoked, wiped remotely or password-protected.'**
  String emergencyPlanCardsAskBody(int count);

  /// No description provided for @emergencyPlanCardsAskWithout.
  ///
  /// In en, this message translates to:
  /// **'Plan only'**
  String get emergencyPlanCardsAskWithout;

  /// No description provided for @emergencyPlanCardsAskWith.
  ///
  /// In en, this message translates to:
  /// **'Include the cards'**
  String get emergencyPlanCardsAskWith;

  /// No description provided for @emergencyPlanPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal emergency plan'**
  String get emergencyPlanPdfTitle;

  /// No description provided for @emergencyPlanPdfMeetingPoints.
  ///
  /// In en, this message translates to:
  /// **'Meeting points'**
  String get emergencyPlanPdfMeetingPoints;

  /// No description provided for @emergencyPlanPdfContact.
  ///
  /// In en, this message translates to:
  /// **'Contact outside the area'**
  String get emergencyPlanPdfContact;

  /// No description provided for @emergencyPlanPdfEquipment.
  ///
  /// In en, this message translates to:
  /// **'Emergency kit and shut-off points'**
  String get emergencyPlanPdfEquipment;

  /// No description provided for @emergencyPlanPdfEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not entered'**
  String get emergencyPlanPdfEmpty;

  /// No description provided for @settingsRegionUnknownKey.
  ///
  /// In en, this message translates to:
  /// **'Unknown key — please check'**
  String get settingsRegionUnknownKey;

  /// No description provided for @settingsRegionKeyInvalid.
  ///
  /// In en, this message translates to:
  /// **'A regional key has 5, 8 or 12 digits, for example 03101.'**
  String get settingsRegionKeyInvalid;

  /// No description provided for @shelterOverpassBusyMessage.
  ///
  /// In en, this message translates to:
  /// **'OpenStreetMap/Overpass is busy right now (request limit). Try again in a few seconds.'**
  String get shelterOverpassBusyMessage;

  /// No description provided for @shelterSourceFailureReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String shelterSourceFailureReason(String reason);

  /// No description provided for @shelterCachedAt.
  ///
  /// In en, this message translates to:
  /// **'From this source the map shows what it said on {date}, {time}.'**
  String shelterCachedAt(Object date, Object time);

  /// No description provided for @appLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockTitle;

  /// No description provided for @appLockDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Protects the app with a separate passphrase after you leave it.'**
  String get appLockDisabledHint;

  /// No description provided for @appLockEnabledHint.
  ///
  /// In en, this message translates to:
  /// **'The passphrase is required when you return to the app.'**
  String get appLockEnabledHint;

  /// No description provided for @appLockCarried.
  ///
  /// In en, this message translates to:
  /// **'A carried data folder has no app lock. The data in it is unencrypted so that the folder opens on every machine: whoever has the disk can read it without the app. A lock would only protect the open program, and a lock of the installation on this machine does not apply here.'**
  String get appLockCarried;

  /// No description provided for @appLockSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up app lock'**
  String get appLockSetTitle;

  /// No description provided for @appLockDisableTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off app lock'**
  String get appLockDisableTitle;

  /// No description provided for @appLockDialogHint.
  ///
  /// In en, this message translates to:
  /// **'The passphrase is not stored. It protects access to the open app.'**
  String get appLockDialogHint;

  /// No description provided for @appLockPassphraseLabel.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get appLockPassphraseLabel;

  /// No description provided for @appLockConfirmLabel.
  ///
  /// In en, this message translates to:
  /// **'Repeat passphrase'**
  String get appLockConfirmLabel;

  /// No description provided for @appLockPassphraseTooShort.
  ///
  /// In en, this message translates to:
  /// **'The passphrase must contain at least 12 characters.'**
  String get appLockPassphraseTooShort;

  /// No description provided for @appLockPassphraseMismatch.
  ///
  /// In en, this message translates to:
  /// **'The passphrases do not match.'**
  String get appLockPassphraseMismatch;

  /// No description provided for @appLockEnableButton.
  ///
  /// In en, this message translates to:
  /// **'Turn on lock'**
  String get appLockEnableButton;

  /// No description provided for @appLockDisableButton.
  ///
  /// In en, this message translates to:
  /// **'Turn off lock'**
  String get appLockDisableButton;

  /// No description provided for @appLockUnlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock PreppSuite'**
  String get appLockUnlockTitle;

  /// No description provided for @appLockUnlockButton.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get appLockUnlockButton;

  /// No description provided for @appLockIncorrectPassphrase.
  ///
  /// In en, this message translates to:
  /// **'The passphrase is incorrect.'**
  String get appLockIncorrectPassphrase;

  /// No description provided for @appLockEnabled.
  ///
  /// In en, this message translates to:
  /// **'The app lock is active.'**
  String get appLockEnabled;

  /// No description provided for @appLockDisabled.
  ///
  /// In en, this message translates to:
  /// **'The app lock is turned off.'**
  String get appLockDisabled;

  /// No description provided for @appLockStatusUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Lock status unavailable'**
  String get appLockStatusUnavailableTitle;

  /// No description provided for @appLockStatusUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'The lock status cannot be read safely right now. The app stays closed until it is available again.'**
  String get appLockStatusUnavailableBody;

  /// No description provided for @appLockSettingsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The lock status cannot be read safely right now.'**
  String get appLockSettingsUnavailable;

  /// No description provided for @appLockRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get appLockRetry;

  /// No description provided for @kiwixLanguageSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search language'**
  String get kiwixLanguageSearchHint;

  /// No description provided for @kiwixLanguageCount.
  ///
  /// In en, this message translates to:
  /// **'{count} languages'**
  String kiwixLanguageCount(int count);

  /// No description provided for @kiwixLanguageNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No language found.'**
  String get kiwixLanguageNoMatch;

  /// No description provided for @kiwixLanguageArchives.
  ///
  /// In en, this message translates to:
  /// **'{count} archives'**
  String kiwixLanguageArchives(int count);

  /// No description provided for @downloadRemainingHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min left'**
  String downloadRemainingHours(int hours, int minutes);

  /// No description provided for @downloadRemainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String downloadRemainingMinutes(int minutes);

  /// No description provided for @downloadRemainingSeconds.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s left'**
  String downloadRemainingSeconds(int seconds);

  /// No description provided for @articleLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The page could not be loaded.'**
  String get articleLoadFailed;

  /// No description provided for @articleHttpStatus.
  ///
  /// In en, this message translates to:
  /// **'The archive answered with {status}.'**
  String articleHttpStatus(String status);

  /// No description provided for @articleReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get articleReload;

  /// No description provided for @knowledgeArchiveNoCover.
  ///
  /// In en, this message translates to:
  /// **'No cover in this archive'**
  String get knowledgeArchiveNoCover;

  /// No description provided for @radiationTitle.
  ///
  /// In en, this message translates to:
  /// **'Gamma radiation'**
  String get radiationTitle;

  /// No description provided for @radiationValueSpoken.
  ///
  /// In en, this message translates to:
  /// **'{value} microsieverts per hour'**
  String radiationValueSpoken(String value);

  /// No description provided for @radiationEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Ambient dose rate at a BfS monitoring station'**
  String get radiationEntryHint;

  /// No description provided for @radiationNoneChosen.
  ///
  /// In en, this message translates to:
  /// **'No station chosen yet'**
  String get radiationNoneChosen;

  /// No description provided for @radiationChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a station'**
  String get radiationChoose;

  /// No description provided for @radiationChange.
  ///
  /// In en, this message translates to:
  /// **'Another station'**
  String get radiationChange;

  /// No description provided for @radiationRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get radiationRefresh;

  /// No description provided for @radiationSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Place or postal code'**
  String get radiationSearchHint;

  /// No description provided for @radiationSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No station found.'**
  String get radiationSearchEmpty;

  /// No description provided for @radiationLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The readings could not be loaded.'**
  String get radiationLoadFailed;

  /// No description provided for @radiationOffline.
  ///
  /// In en, this message translates to:
  /// **'Last known value. The BfS service could not be reached.'**
  String get radiationOffline;

  /// No description provided for @radiationStale.
  ///
  /// In en, this message translates to:
  /// **'More than two hours old. The network reports hourly, so this is a missing connection and not a standing value.'**
  String get radiationStale;

  /// No description provided for @radiationUnvalidated.
  ///
  /// In en, this message translates to:
  /// **'Unchecked raw value. BfS publishes hourly readings unchecked at first; a technical fault looks like a measurement.'**
  String get radiationUnvalidated;

  /// No description provided for @radiationMeasuredAt.
  ///
  /// In en, this message translates to:
  /// **'Measured until {time}'**
  String radiationMeasuredAt(String time);

  /// No description provided for @radiationHeight.
  ///
  /// In en, this message translates to:
  /// **'{metres} m above sea level'**
  String radiationHeight(String metres);

  /// No description provided for @radiationPostalCode.
  ///
  /// In en, this message translates to:
  /// **'Postal code {code}'**
  String radiationPostalCode(String code);

  /// No description provided for @radiationBaseline.
  ///
  /// In en, this message translates to:
  /// **'Usual at this station: {value} µSv/h'**
  String radiationBaseline(String value);

  /// No description provided for @radiationNoBaseline.
  ///
  /// In en, this message translates to:
  /// **'This station has no baseline of its own yet, so the reading is judged against the national natural range of {floor} to {ceiling} µSv/h, which is coarser — in the Black Forest 0.16 µSv/h is perfectly ordinary.'**
  String radiationNoBaseline(String floor, String ceiling);

  /// No description provided for @radiationSplit.
  ///
  /// In en, this message translates to:
  /// **'Of which {terrestrial} µSv/h from the ground and {cosmic} µSv/h from space'**
  String radiationSplit(String terrestrial, String cosmic);

  /// No description provided for @radiationBandOrdinary.
  ///
  /// In en, this message translates to:
  /// **'Ordinary for this station'**
  String get radiationBandOrdinary;

  /// No description provided for @radiationBandWeather.
  ///
  /// In en, this message translates to:
  /// **'Raised — which is the normal case after rain'**
  String get radiationBandWeather;

  /// No description provided for @radiationBandPersistent.
  ///
  /// In en, this message translates to:
  /// **'Raised all day long'**
  String get radiationBandPersistent;

  /// No description provided for @radiationBandUnusual.
  ///
  /// In en, this message translates to:
  /// **'Beyond what weather explains'**
  String get radiationBandUnusual;

  /// No description provided for @radiationBandUnknown.
  ///
  /// In en, this message translates to:
  /// **'Above the natural range, with no baseline of its own'**
  String get radiationBandUnknown;

  /// No description provided for @radiationWeatherExplained.
  ///
  /// In en, this message translates to:
  /// **'Rain washes radon decay products out of the air and lifts the reading by up to a factor of three for a few hours. This is harmless and falls back on its own; the half-life is about 30 minutes. Fresh snow does the same, while lying snow shields the ground and lowers the reading.'**
  String get radiationWeatherExplained;

  /// No description provided for @radiationPersistentExplained.
  ///
  /// In en, this message translates to:
  /// **'For at least 24 hours every hourly value has been above the highest daily average this station had in the past year. A shower does not explain that; its effect fades within a few hours. Per BfS, a radiological event comes into question when a clearly raised reading persists for a day or longer — and so does a faulty probe. A reading is not a warning: an official warning would arrive through this app’s warnings.'**
  String get radiationPersistentExplained;

  /// No description provided for @radiationUnusualExplained.
  ///
  /// In en, this message translates to:
  /// **'Per BfS, a radiological event only comes into question when a clearly raised reading persists for a day or longer or goes beyond that factor of three — or when the probe is faulty. A single value is not a warning: an official warning would arrive through this app’s warnings.'**
  String get radiationUnusualExplained;

  /// No description provided for @radiationNoWarning.
  ///
  /// In en, this message translates to:
  /// **'This is the reading and its context, not a warning. Official warnings arrive through this app’s warnings.'**
  String get radiationNoWarning;

  /// No description provided for @radiationSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Bundesamt für Strahlenschutz (BfS), ODL network. Datenlizenz Deutschland – Namensnennung 2.0.'**
  String get radiationSource;

  /// No description provided for @fireDangerTitle.
  ///
  /// In en, this message translates to:
  /// **'Forest fire danger'**
  String get fireDangerTitle;

  /// No description provided for @fireDangerEntryHint.
  ///
  /// In en, this message translates to:
  /// **'The DWD forest fire danger index for one station'**
  String get fireDangerEntryHint;

  /// No description provided for @fireDangerNoneChosen.
  ///
  /// In en, this message translates to:
  /// **'No station chosen yet'**
  String get fireDangerNoneChosen;

  /// No description provided for @fireDangerChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a station'**
  String get fireDangerChoose;

  /// No description provided for @fireDangerChange.
  ///
  /// In en, this message translates to:
  /// **'Another station'**
  String get fireDangerChange;

  /// No description provided for @fireDangerRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get fireDangerRefresh;

  /// No description provided for @fireDangerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Place or state'**
  String get fireDangerSearchHint;

  /// No description provided for @fireDangerSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No station found.'**
  String get fireDangerSearchEmpty;

  /// No description provided for @fireDangerLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The forest fire danger index could not be loaded.'**
  String get fireDangerLoadFailed;

  /// No description provided for @fireDangerOffline.
  ///
  /// In en, this message translates to:
  /// **'Last known state. The DWD server could not be reached.'**
  String get fireDangerOffline;

  /// No description provided for @fireDangerStale.
  ///
  /// In en, this message translates to:
  /// **'This is from {date} and not from today. The DWD issues the index only during the fire season, roughly March to October — outside it nothing new arrives.'**
  String fireDangerStale(String date);

  /// No description provided for @fireDangerStep.
  ///
  /// In en, this message translates to:
  /// **'Level {step} of 5'**
  String fireDangerStep(int step);

  /// No description provided for @fireDangerIssuedFor.
  ///
  /// In en, this message translates to:
  /// **'Issued for {date}'**
  String fireDangerIssuedFor(String date);

  /// No description provided for @fireDangerLevel1.
  ///
  /// In en, this message translates to:
  /// **'Very low danger'**
  String get fireDangerLevel1;

  /// No description provided for @fireDangerLevel2.
  ///
  /// In en, this message translates to:
  /// **'Low danger'**
  String get fireDangerLevel2;

  /// No description provided for @fireDangerLevel3.
  ///
  /// In en, this message translates to:
  /// **'Moderate danger'**
  String get fireDangerLevel3;

  /// No description provided for @fireDangerLevel4.
  ///
  /// In en, this message translates to:
  /// **'High danger'**
  String get fireDangerLevel4;

  /// No description provided for @fireDangerLevel5.
  ///
  /// In en, this message translates to:
  /// **'Very high danger'**
  String get fireDangerLevel5;

  /// No description provided for @fireDangerAhead.
  ///
  /// In en, this message translates to:
  /// **'The days ahead'**
  String get fireDangerAhead;

  /// No description provided for @fireDangerPeak.
  ///
  /// In en, this message translates to:
  /// **'Rises to level {step} in {days} days'**
  String fireDangerPeak(int step, int days);

  /// No description provided for @fireDangerPeakTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Rises to level {step} tomorrow'**
  String fireDangerPeakTomorrow(int step);

  /// No description provided for @fireDangerToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get fireDangerToday;

  /// No description provided for @fireDangerInDays.
  ///
  /// In en, this message translates to:
  /// **'In {days} days'**
  String fireDangerInDays(int days);

  /// No description provided for @fireDangerTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get fireDangerTomorrow;

  /// No description provided for @fireDangerNoWarning.
  ///
  /// In en, this message translates to:
  /// **'The index describes the meteorological potential for forest fire. It is not a warning and not a ban on entering a forest; bans are issued by the states, and official warnings arrive through this app’s warnings.'**
  String get fireDangerNoWarning;

  /// No description provided for @fireDangerSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Deutscher Wetterdienst (DWD), forest fire danger index WBI.'**
  String get fireDangerSource;

  /// No description provided for @fireDangerState.
  ///
  /// In en, this message translates to:
  /// **'State {state}'**
  String fireDangerState(String state);

  /// No description provided for @nearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearbyTitle;

  /// No description provided for @nearbyEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy, water, fuel — from the downloaded map, without a network.'**
  String get nearbyEntryHint;

  /// No description provided for @nearbySearchFrom.
  ///
  /// In en, this message translates to:
  /// **'Searching around {place}'**
  String nearbySearchFrom(String place);

  /// No description provided for @nearbyMapCentre.
  ///
  /// In en, this message translates to:
  /// **'the map centre'**
  String get nearbyMapCentre;

  /// No description provided for @nearbyMyPosition.
  ///
  /// In en, this message translates to:
  /// **'your position'**
  String get nearbyMyPosition;

  /// No description provided for @nearbyUseMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get nearbyUseMyLocation;

  /// No description provided for @nearbyFromOwnPlace.
  ///
  /// In en, this message translates to:
  /// **'Or search from one of your own places:'**
  String get nearbyFromOwnPlace;

  /// No description provided for @nearbyNoCentre.
  ///
  /// In en, this message translates to:
  /// **'No point chosen yet'**
  String get nearbyNoCentre;

  /// No description provided for @nearbyNoCentreWhy.
  ///
  /// In en, this message translates to:
  /// **'This search needs somewhere to start from. Take your position — or open the map, move it to the area and search from there.'**
  String get nearbyNoCentreWhy;

  /// No description provided for @nearbyOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open the map'**
  String get nearbyOpenMap;

  /// No description provided for @nearbyRadius.
  ///
  /// In en, this message translates to:
  /// **'Radius'**
  String get nearbyRadius;

  /// No description provided for @nearbyRadiusKm.
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String nearbyRadiusKm(int km);

  /// No description provided for @nearbySearching.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} tiles read'**
  String nearbySearching(int done, int total);

  /// No description provided for @nearbyNothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found.'**
  String get nearbyNothingFound;

  /// No description provided for @nearbyNothingFoundWhy.
  ///
  /// In en, this message translates to:
  /// **'The map carries none of these points within this radius. A wider radius may help — or the area was only downloaded coarsely.'**
  String get nearbyNothingFoundWhy;

  /// No description provided for @nearbyNoArchive.
  ///
  /// In en, this message translates to:
  /// **'No map downloaded'**
  String get nearbyNoArchive;

  /// No description provided for @nearbyNoArchiveWhy.
  ///
  /// In en, this message translates to:
  /// **'This search reads the map that is on this device. Without a downloaded map there is nothing to search.'**
  String get nearbyNoArchiveWhy;

  /// No description provided for @nearbyDownloadMap.
  ///
  /// In en, this message translates to:
  /// **'Download a map'**
  String get nearbyDownloadMap;

  /// No description provided for @nearbyTooShallow.
  ///
  /// In en, this message translates to:
  /// **'The map does not go deep enough'**
  String get nearbyTooShallow;

  /// No description provided for @nearbyTooShallowWhy.
  ///
  /// In en, this message translates to:
  /// **'Individual points first appear at zoom level 14. This archive stops short of it: it draws a perfectly good map and holds not one pharmacy. Download the area again at a greater level of detail.'**
  String get nearbyTooShallowWhy;

  /// No description provided for @nearbyOutsideArchive.
  ///
  /// In en, this message translates to:
  /// **'Outside the downloaded area'**
  String get nearbyOutsideArchive;

  /// No description provided for @nearbyOutsideArchiveWhy.
  ///
  /// In en, this message translates to:
  /// **'This point is not inside what was downloaded. The map knows nothing here — including that anything is missing.'**
  String get nearbyOutsideArchiveWhy;

  /// No description provided for @nearbyCaveats.
  ///
  /// In en, this message translates to:
  /// **'Only what was downloaded and what volunteers entered into OpenStreetMap can be found. A point being on the map is no promise that it is open, stocked or staffed.'**
  String get nearbyCaveats;

  /// No description provided for @nearbyShelterNote.
  ///
  /// In en, this message translates to:
  /// **'In OpenStreetMap a “shelter” is nearly always a bus shelter or a hiking hut, not a protective shelter. That is why the kind is not listed here.'**
  String get nearbyShelterNote;

  /// No description provided for @nearbyHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearest police or hospital'**
  String get nearbyHelpTitle;

  /// No description provided for @nearbyHelpHint.
  ///
  /// In en, this message translates to:
  /// **'Hospital, police and fire brigade from the offline map, without a network.'**
  String get nearbyHelpHint;

  /// No description provided for @nearbyHelpNote.
  ///
  /// In en, this message translates to:
  /// **'Small police and fire stations are not always staffed, above all at night, and not every hospital has an emergency department. If nobody is there, go on to the next place.'**
  String get nearbyHelpNote;

  /// No description provided for @nearbyHelpNone.
  ///
  /// In en, this message translates to:
  /// **'{place}: not on the map within this radius.'**
  String nearbyHelpNone(String place);

  /// No description provided for @nearbyHelpNoMap.
  ///
  /// In en, this message translates to:
  /// **'Downloading needs the internet. If that does not work right now, ask in the neighbourhood for the way to the nearest police station, fire station or hospital.'**
  String get nearbyHelpNoMap;

  /// No description provided for @nearbyKindWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get nearbyKindWater;

  /// No description provided for @nearbyKindHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get nearbyKindHealth;

  /// No description provided for @nearbyKindFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get nearbyKindFood;

  /// No description provided for @nearbyKindFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel and power'**
  String get nearbyKindFuel;

  /// No description provided for @nearbyKindHardware.
  ///
  /// In en, this message translates to:
  /// **'Tools and materials'**
  String get nearbyKindHardware;

  /// No description provided for @nearbyKindHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and authorities'**
  String get nearbyKindHelp;

  /// No description provided for @poiDrinkingWater.
  ///
  /// In en, this message translates to:
  /// **'Drinking water'**
  String get poiDrinkingWater;

  /// No description provided for @poiPharmacy.
  ///
  /// In en, this message translates to:
  /// **'Pharmacy'**
  String get poiPharmacy;

  /// No description provided for @poiHospital.
  ///
  /// In en, this message translates to:
  /// **'Hospital'**
  String get poiHospital;

  /// No description provided for @poiClinic.
  ///
  /// In en, this message translates to:
  /// **'Clinic'**
  String get poiClinic;

  /// No description provided for @poiDoctors.
  ///
  /// In en, this message translates to:
  /// **'Doctor\'s surgery'**
  String get poiDoctors;

  /// No description provided for @poiSupermarket.
  ///
  /// In en, this message translates to:
  /// **'Supermarket'**
  String get poiSupermarket;

  /// No description provided for @poiConvenience.
  ///
  /// In en, this message translates to:
  /// **'Convenience store'**
  String get poiConvenience;

  /// No description provided for @poiBakery.
  ///
  /// In en, this message translates to:
  /// **'Bakery'**
  String get poiBakery;

  /// No description provided for @poiButcher.
  ///
  /// In en, this message translates to:
  /// **'Butcher'**
  String get poiButcher;

  /// No description provided for @poiGreengrocer.
  ///
  /// In en, this message translates to:
  /// **'Greengrocer'**
  String get poiGreengrocer;

  /// No description provided for @poiMarketplace.
  ///
  /// In en, this message translates to:
  /// **'Marketplace'**
  String get poiMarketplace;

  /// No description provided for @poiDeli.
  ///
  /// In en, this message translates to:
  /// **'Delicatessen'**
  String get poiDeli;

  /// No description provided for @poiFuel.
  ///
  /// In en, this message translates to:
  /// **'Filling station'**
  String get poiFuel;

  /// No description provided for @poiChargingStation.
  ///
  /// In en, this message translates to:
  /// **'Charging point'**
  String get poiChargingStation;

  /// No description provided for @poiDoityourself.
  ///
  /// In en, this message translates to:
  /// **'DIY store'**
  String get poiDoityourself;

  /// No description provided for @poiHardware.
  ///
  /// In en, this message translates to:
  /// **'Hardware shop'**
  String get poiHardware;

  /// No description provided for @poiFireStation.
  ///
  /// In en, this message translates to:
  /// **'Fire station'**
  String get poiFireStation;

  /// No description provided for @poiPolice.
  ///
  /// In en, this message translates to:
  /// **'Police'**
  String get poiPolice;

  /// No description provided for @poiTownhall.
  ///
  /// In en, this message translates to:
  /// **'Town hall'**
  String get poiTownhall;

  /// No description provided for @poiCommunityCentre.
  ///
  /// In en, this message translates to:
  /// **'Community centre'**
  String get poiCommunityCentre;

  /// No description provided for @daylightTitle.
  ///
  /// In en, this message translates to:
  /// **'Daylight and moon'**
  String get daylightTitle;

  /// No description provided for @daylightEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Sun, twilight and moon — worked out on the device, without a network.'**
  String get daylightEntryHint;

  /// No description provided for @daylightNoPlace.
  ///
  /// In en, this message translates to:
  /// **'No place set yet'**
  String get daylightNoPlace;

  /// No description provided for @daylightNoPlaceWhy.
  ///
  /// In en, this message translates to:
  /// **'Where the sun and moon stand depends on where you are. Set the place once — it is remembered and never needed again.'**
  String get daylightNoPlaceWhy;

  /// No description provided for @daylightSetPlace.
  ///
  /// In en, this message translates to:
  /// **'Set the place'**
  String get daylightSetPlace;

  /// No description provided for @daylightChangePlace.
  ///
  /// In en, this message translates to:
  /// **'Change the place'**
  String get daylightChangePlace;

  /// No description provided for @daylightCoordinates.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get daylightCoordinates;

  /// No description provided for @daylightCoordinatesHint.
  ///
  /// In en, this message translates to:
  /// **'52.2689, 10.5268'**
  String get daylightCoordinatesHint;

  /// No description provided for @daylightCoordinatesBad.
  ///
  /// In en, this message translates to:
  /// **'Two numbers, latitude and longitude — for example 52.2689, 10.5268.'**
  String get daylightCoordinatesBad;

  /// No description provided for @daylightPlaceName.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get daylightPlaceName;

  /// No description provided for @daylightToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get daylightToday;

  /// No description provided for @daylightTomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get daylightTomorrow;

  /// No description provided for @daylightSunrise.
  ///
  /// In en, this message translates to:
  /// **'Sunrise'**
  String get daylightSunrise;

  /// No description provided for @daylightSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get daylightSunset;

  /// No description provided for @daylightSolarNoon.
  ///
  /// In en, this message translates to:
  /// **'Solar noon'**
  String get daylightSolarNoon;

  /// No description provided for @daylightCivilDawn.
  ///
  /// In en, this message translates to:
  /// **'First light'**
  String get daylightCivilDawn;

  /// No description provided for @daylightCivilDusk.
  ///
  /// In en, this message translates to:
  /// **'Last light'**
  String get daylightCivilDusk;

  /// No description provided for @daylightNauticalDawn.
  ///
  /// In en, this message translates to:
  /// **'Twilight begins'**
  String get daylightNauticalDawn;

  /// No description provided for @daylightNauticalDusk.
  ///
  /// In en, this message translates to:
  /// **'Twilight ends'**
  String get daylightNauticalDusk;

  /// No description provided for @daylightDayLength.
  ///
  /// In en, this message translates to:
  /// **'Day length {duration}'**
  String daylightDayLength(String duration);

  /// No description provided for @daylightEveningTwilight.
  ///
  /// In en, this message translates to:
  /// **'Then {duration} of usable light'**
  String daylightEveningTwilight(String duration);

  /// No description provided for @daylightAlwaysUp.
  ///
  /// In en, this message translates to:
  /// **'The sun does not set today.'**
  String get daylightAlwaysUp;

  /// No description provided for @daylightAlwaysDown.
  ///
  /// In en, this message translates to:
  /// **'The sun does not rise today.'**
  String get daylightAlwaysDown;

  /// No description provided for @daylightMoon.
  ///
  /// In en, this message translates to:
  /// **'Moon'**
  String get daylightMoon;

  /// No description provided for @daylightMoonrise.
  ///
  /// In en, this message translates to:
  /// **'Moonrise'**
  String get daylightMoonrise;

  /// No description provided for @daylightMoonset.
  ///
  /// In en, this message translates to:
  /// **'Moonset'**
  String get daylightMoonset;

  /// No description provided for @daylightMoonIllumination.
  ///
  /// In en, this message translates to:
  /// **'{percent} % lit'**
  String daylightMoonIllumination(int percent);

  /// No description provided for @daylightMoonUpAllDay.
  ///
  /// In en, this message translates to:
  /// **'The moon stays above the horizon all day.'**
  String get daylightMoonUpAllDay;

  /// No description provided for @daylightMoonDownAllDay.
  ///
  /// In en, this message translates to:
  /// **'The moon does not come above the horizon today.'**
  String get daylightMoonDownAllDay;

  /// No description provided for @daylightMoonNoRise.
  ///
  /// In en, this message translates to:
  /// **'No moonrise today — the moon rises about 50 minutes later each day.'**
  String get daylightMoonNoRise;

  /// No description provided for @daylightMoonNoSet.
  ///
  /// In en, this message translates to:
  /// **'No moonset today.'**
  String get daylightMoonNoSet;

  /// No description provided for @daylightWhy.
  ///
  /// In en, this message translates to:
  /// **'Without a light switch the sun is the working day, and whether the moon is up decides whether moving at night is possible. Both are questions with exact answers, and neither can be looked up without a network unless the answer is already in the device.'**
  String get daylightWhy;

  /// No description provided for @daylightAccuracy.
  ///
  /// In en, this message translates to:
  /// **'Everything here is computed on the device, nothing is fetched. Checked against the US Naval Observatory\'s tables: over 112 compared times, sun and moon are at most one minute out. The times assume a clear horizon — hills, trees and buildings shift them.'**
  String get daylightAccuracy;

  /// No description provided for @moonPhaseNew.
  ///
  /// In en, this message translates to:
  /// **'New moon'**
  String get moonPhaseNew;

  /// No description provided for @moonPhaseWaxingCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waxing crescent'**
  String get moonPhaseWaxingCrescent;

  /// No description provided for @moonPhaseFirstQuarter.
  ///
  /// In en, this message translates to:
  /// **'First quarter'**
  String get moonPhaseFirstQuarter;

  /// No description provided for @moonPhaseWaxingGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waxing gibbous'**
  String get moonPhaseWaxingGibbous;

  /// No description provided for @moonPhaseFull.
  ///
  /// In en, this message translates to:
  /// **'Full moon'**
  String get moonPhaseFull;

  /// No description provided for @moonPhaseWaningGibbous.
  ///
  /// In en, this message translates to:
  /// **'Waning gibbous'**
  String get moonPhaseWaningGibbous;

  /// No description provided for @moonPhaseLastQuarter.
  ///
  /// In en, this message translates to:
  /// **'Last quarter'**
  String get moonPhaseLastQuarter;

  /// No description provided for @moonPhaseWaningCrescent.
  ///
  /// In en, this message translates to:
  /// **'Waning crescent'**
  String get moonPhaseWaningCrescent;

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @radioEverydayTitle.
  ///
  /// In en, this message translates to:
  /// **'Licence-free radio: PMR446 and Freenet'**
  String get radioEverydayTitle;

  /// No description provided for @radioEverydayIntro.
  ///
  /// In en, this message translates to:
  /// **'The two bands many households actually own. They need no registration and no examination — and no infrastructure: device to device, one to a few kilometres. That is exactly why they belong here beside CB and amateur radio.'**
  String get radioEverydayIntro;

  /// No description provided for @radioPmrTitle.
  ///
  /// In en, this message translates to:
  /// **'PMR446'**
  String get radioPmrTitle;

  /// No description provided for @radioPmrRange.
  ///
  /// In en, this message translates to:
  /// **'446.0–446.2 MHz'**
  String get radioPmrRange;

  /// No description provided for @radioPmrChannels.
  ///
  /// In en, this message translates to:
  /// **'16 analogue channels, 12.5 kHz spacing'**
  String get radioPmrChannels;

  /// No description provided for @radioPmrPower.
  ///
  /// In en, this message translates to:
  /// **'At most 0.5 W ERP'**
  String get radioPmrPower;

  /// No description provided for @radioPmrAntenna.
  ///
  /// In en, this message translates to:
  /// **'Built-in antennas only'**
  String get radioPmrAntenna;

  /// No description provided for @radioPmrPeerToPeer.
  ///
  /// In en, this message translates to:
  /// **'Device to device only. No fixed station, no repeater, no linking into a network.'**
  String get radioPmrPeerToPeer;

  /// No description provided for @radioPmrSource.
  ///
  /// In en, this message translates to:
  /// **'Bundesnetzagentur, Vfg. 91/2025 (collective allocation for short-range devices), band 83. Replaces Vfg. 46/2020, valid until 31 December 2035. The channel plan itself is in the harmonised standard, not in the allocation.'**
  String get radioPmrSource;

  /// No description provided for @radioFreenetTitle.
  ///
  /// In en, this message translates to:
  /// **'Freenet Deutschland'**
  String get radioFreenetTitle;

  /// No description provided for @radioFreenetRange.
  ///
  /// In en, this message translates to:
  /// **'149.01875–149.11875 MHz'**
  String get radioFreenetRange;

  /// No description provided for @radioFreenetAnalogue.
  ///
  /// In en, this message translates to:
  /// **'6 channels at 12.5 kHz, analogue or digital'**
  String get radioFreenetAnalogue;

  /// No description provided for @radioFreenetDigital.
  ///
  /// In en, this message translates to:
  /// **'Plus 12 channels at 6.25 kHz, digital only'**
  String get radioFreenetDigital;

  /// No description provided for @radioFreenetPower.
  ///
  /// In en, this message translates to:
  /// **'At most 1 W ERP. Within 10 km of the Belgian and Polish borders, only 0.5 W.'**
  String get radioFreenetPower;

  /// No description provided for @radioFreenetHandheld.
  ///
  /// In en, this message translates to:
  /// **'Handheld radios with their own power supply, operable in one hand. Fixed stations are not permitted.'**
  String get radioFreenetHandheld;

  /// No description provided for @radioFreenetAntenna.
  ///
  /// In en, this message translates to:
  /// **'Only the built-in antenna or an exchangeable one on the radio itself. An antenna on a coaxial cable or a mast is not allowed.'**
  String get radioFreenetAntenna;

  /// No description provided for @radioFreenetPeerToPeer.
  ///
  /// In en, this message translates to:
  /// **'Device to device only. No repeater, no relay, no gateway to the internet.'**
  String get radioFreenetPeerToPeer;

  /// No description provided for @radioFreenetDuration.
  ///
  /// In en, this message translates to:
  /// **'No continuous transmission. The standard cuts off after 180 seconds; below that too, transmit only as long as needed.'**
  String get radioFreenetDuration;

  /// No description provided for @radioFreenetGermanyOnly.
  ///
  /// In en, this message translates to:
  /// **'This allocation applies in Germany only.'**
  String get radioFreenetGermanyOnly;

  /// No description provided for @radioFreenetExtras.
  ///
  /// In en, this message translates to:
  /// **'VOX and CTCSS are expressly permitted.'**
  String get radioFreenetExtras;

  /// No description provided for @radioFreenetSource.
  ///
  /// In en, this message translates to:
  /// **'Bundesnetzagentur, Vfg. 45/2025, corrected by Mitt. 193/2025. In force since 1 October 2025, valid until 30 September 2035; replaces Vfg. 60/2019.'**
  String get radioFreenetSource;

  /// No description provided for @radioCallingChannelTitle.
  ///
  /// In en, this message translates to:
  /// **'There is no official calling channel'**
  String get radioCallingChannelTitle;

  /// No description provided for @radioCallingChannelNone.
  ///
  /// In en, this message translates to:
  /// **'Neither PMR446 nor Freenet has an emergency or calling channel laid down by the regulator. What exists are conventions among operators — and they are not uniform.'**
  String get radioCallingChannelNone;

  /// No description provided for @radioCallingChannelThree.
  ///
  /// In en, this message translates to:
  /// **'The most widespread is the private “Channel 3” initiative: PMR446 446.03125 MHz, Freenet 149.0500 MHz, CB 26.985 MHz. One number for all three bands. Elsewhere channel 1 is used instead.'**
  String get radioCallingChannelThree;

  /// No description provided for @radioCallingChannelNoListener.
  ///
  /// In en, this message translates to:
  /// **'Do not count on anybody listening. Nobody is obliged to monitor any of these channels.'**
  String get radioCallingChannelNoListener;

  /// No description provided for @energyTitle.
  ///
  /// In en, this message translates to:
  /// **'Energy and fuel'**
  String get energyTitle;

  /// No description provided for @energyEntryHint.
  ///
  /// In en, this message translates to:
  /// **'How long power, gas, fuel and light last.'**
  String get energyEntryHint;

  /// No description provided for @energyIntro.
  ///
  /// In en, this message translates to:
  /// **'The app works out how long the food and water last. This is the same sum for what you cook, heat and light with.'**
  String get energyIntro;

  /// No description provided for @energyNothingYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing entered yet'**
  String get energyNothingYet;

  /// No description provided for @energyNothingYetWhy.
  ///
  /// In en, this message translates to:
  /// **'Enter what you have — and what uses it. Both figures are printed on the thing itself: “160 g/h” on the stove, “230 g” on the cartridge. Nothing here is estimated for you.'**
  String get energyNothingYetWhy;

  /// No description provided for @energyReserves.
  ///
  /// In en, this message translates to:
  /// **'Stored'**
  String get energyReserves;

  /// No description provided for @energyDraws.
  ///
  /// In en, this message translates to:
  /// **'Used by'**
  String get energyDraws;

  /// No description provided for @energyAddReserve.
  ///
  /// In en, this message translates to:
  /// **'Add a reserve'**
  String get energyAddReserve;

  /// No description provided for @energyAddDraw.
  ///
  /// In en, this message translates to:
  /// **'Add a consumer'**
  String get energyAddDraw;

  /// No description provided for @energyEditReserve.
  ///
  /// In en, this message translates to:
  /// **'Change the reserve'**
  String get energyEditReserve;

  /// No description provided for @energyEditDraw.
  ///
  /// In en, this message translates to:
  /// **'Change the consumer'**
  String get energyEditDraw;

  /// No description provided for @energyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get energyDelete;

  /// No description provided for @energyLabel.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get energyLabel;

  /// No description provided for @energyKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get energyKind;

  /// No description provided for @energyAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get energyAmount;

  /// No description provided for @energyPerHour.
  ///
  /// In en, this message translates to:
  /// **'Uses per hour'**
  String get energyPerHour;

  /// No description provided for @energyHoursPerDay.
  ///
  /// In en, this message translates to:
  /// **'Hours a day'**
  String get energyHoursPerDay;

  /// No description provided for @energyNumberNeeded.
  ///
  /// In en, this message translates to:
  /// **'A number greater than zero.'**
  String get energyNumberNeeded;

  /// No description provided for @energyHoursPerDayTooMany.
  ///
  /// In en, this message translates to:
  /// **'At most 24 hours a day.'**
  String get energyHoursPerDayTooMany;

  /// No description provided for @energyLabelNeeded.
  ///
  /// In en, this message translates to:
  /// **'A name, so the row still says something later.'**
  String get energyLabelNeeded;

  /// No description provided for @energyDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String energyDays(int days);

  /// No description provided for @energyOneDay.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get energyOneDay;

  /// No description provided for @energyZeroDays.
  ///
  /// In en, this message translates to:
  /// **'Does not last a day'**
  String get energyZeroDays;

  /// No description provided for @energyPerDayIs.
  ///
  /// In en, this message translates to:
  /// **'{amount} {unit} a day out of {stored} {unit}'**
  String energyPerDayIs(String amount, String unit, String stored);

  /// No description provided for @energyUnused.
  ///
  /// In en, this message translates to:
  /// **'Stored, but nothing uses it. Enter the consumer, or there is nothing to divide.'**
  String get energyUnused;

  /// No description provided for @energyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Something uses it and there is none.'**
  String get energyEmpty;

  /// No description provided for @energyShortest.
  ///
  /// In en, this message translates to:
  /// **'First to run out: {kind} – {days}'**
  String energyShortest(String kind, String days);

  /// No description provided for @energyShortestWhy.
  ///
  /// In en, this message translates to:
  /// **'That is the household\'s range. Four reserves each with a reassuring number are not four answers — the smallest one counts.'**
  String get energyShortestWhy;

  /// No description provided for @energyNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No range yet: every reserve needs a consumer, or there is nothing to divide.'**
  String get energyNoAnswer;

  /// No description provided for @energySources.
  ///
  /// In en, this message translates to:
  /// **'Every figure here is your own. This app estimates no consumption — what a stove uses is written on the stove, and what a device draws is written on its power supply. All it does is the arithmetic.'**
  String get energySources;

  /// No description provided for @energyKindElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get energyKindElectricity;

  /// No description provided for @energyKindGas.
  ///
  /// In en, this message translates to:
  /// **'Gas'**
  String get energyKindGas;

  /// No description provided for @energyKindLiquidFuel.
  ///
  /// In en, this message translates to:
  /// **'Liquid fuel'**
  String get energyKindLiquidFuel;

  /// No description provided for @energyKindSolidFuel.
  ///
  /// In en, this message translates to:
  /// **'Solid fuel'**
  String get energyKindSolidFuel;

  /// No description provided for @energyKindCandles.
  ///
  /// In en, this message translates to:
  /// **'Candlelight'**
  String get energyKindCandles;

  /// No description provided for @energyKindElectricityHint.
  ///
  /// In en, this message translates to:
  /// **'Power banks, batteries, a solar day\'s work — in watt-hours.'**
  String get energyKindElectricityHint;

  /// No description provided for @energyKindGasHint.
  ///
  /// In en, this message translates to:
  /// **'Cartridges and cylinders — in grams, the way a stove states its consumption.'**
  String get energyKindGasHint;

  /// No description provided for @energyKindLiquidFuelHint.
  ///
  /// In en, this message translates to:
  /// **'Petrol, diesel, paraffin, lamp oil, spirit — in litres.'**
  String get energyKindLiquidFuelHint;

  /// No description provided for @energyKindSolidFuelHint.
  ///
  /// In en, this message translates to:
  /// **'Firewood, briquettes, coal, pellets — in kilograms.'**
  String get energyKindSolidFuelHint;

  /// No description provided for @energyKindCandlesHint.
  ///
  /// In en, this message translates to:
  /// **'In burning hours: pieces times the burn time per piece from the packet.'**
  String get energyKindCandlesHint;

  /// No description provided for @energyUnitWattHours.
  ///
  /// In en, this message translates to:
  /// **'Wh'**
  String get energyUnitWattHours;

  /// No description provided for @energyUnitGrams.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get energyUnitGrams;

  /// No description provided for @energyUnitLiters.
  ///
  /// In en, this message translates to:
  /// **'l'**
  String get energyUnitLiters;

  /// No description provided for @energyUnitKilograms.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get energyUnitKilograms;

  /// No description provided for @energyUnitHours.
  ///
  /// In en, this message translates to:
  /// **'h'**
  String get energyUnitHours;

  /// No description provided for @energyHelperTitle.
  ///
  /// In en, this message translates to:
  /// **'Converting'**
  String get energyHelperTitle;

  /// No description provided for @energyHelperGasBottle.
  ///
  /// In en, this message translates to:
  /// **'Cylinder in kilograms? Times 1000 gives grams — 5 kg is 5000 g.'**
  String get energyHelperGasBottle;

  /// No description provided for @energyHelperCandles.
  ///
  /// In en, this message translates to:
  /// **'Candles? Pieces times the burn time each. 40 tea lights at 4 hours is 160 hours.'**
  String get energyHelperCandles;

  /// No description provided for @energyHelperPowerbank.
  ///
  /// In en, this message translates to:
  /// **'Power bank in mAh? Times 3.7 V, divided by 1000, gives watt-hours: 20000 mAh is 74 Wh. Careful — that is the cell, not the socket. Stepping up to 5 V loses something; how much depends on the device, which is why no percentage is given here.'**
  String get energyHelperPowerbank;

  /// No description provided for @transferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer without a network'**
  String get transferTitle;

  /// No description provided for @transferIntro.
  ///
  /// In en, this message translates to:
  /// **'One device shows a run of images, the other films them. No network, no shared folder, no pairing — the two devices only have to be next to each other.'**
  String get transferIntro;

  /// No description provided for @transferSend.
  ///
  /// In en, this message translates to:
  /// **'Show household'**
  String get transferSend;

  /// No description provided for @transferReceive.
  ///
  /// In en, this message translates to:
  /// **'Film household'**
  String get transferReceive;

  /// No description provided for @transferSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Show household'**
  String get transferSendTitle;

  /// No description provided for @transferSendHint.
  ///
  /// In en, this message translates to:
  /// **'Point the other device\'s camera at this screen. The images run in a loop — one that is missed comes round again on its own.'**
  String get transferSendHint;

  /// No description provided for @transferFrameOf.
  ///
  /// In en, this message translates to:
  /// **'Image {index} of {total}'**
  String transferFrameOf(int index, int total);

  /// No description provided for @transferSendNothing.
  ///
  /// In en, this message translates to:
  /// **'This household has nothing in it yet that could be transferred.'**
  String get transferSendNothing;

  /// No description provided for @transferSlower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get transferSlower;

  /// No description provided for @transferFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get transferFaster;

  /// No description provided for @transferReceiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Film household'**
  String get transferReceiveTitle;

  /// No description provided for @transferReceiveHint.
  ///
  /// In en, this message translates to:
  /// **'Hold it at the other device\'s screen and leave it there until it is full.'**
  String get transferReceiveHint;

  /// No description provided for @transferProgress.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total} images'**
  String transferProgress(int received, int total);

  /// No description provided for @transferWaiting.
  ///
  /// In en, this message translates to:
  /// **'No image recognised yet.'**
  String get transferWaiting;

  /// No description provided for @transferDone.
  ///
  /// In en, this message translates to:
  /// **'Complete. {rows} rows taken in.'**
  String transferDone(int rows);

  /// No description provided for @transferNothingNew.
  ///
  /// In en, this message translates to:
  /// **'Complete. All of it was already known.'**
  String get transferNothingNew;

  /// No description provided for @transferBroken.
  ///
  /// In en, this message translates to:
  /// **'The images do not fit together. Film it again.'**
  String get transferBroken;

  /// No description provided for @transferWrongHousehold.
  ///
  /// In en, this message translates to:
  /// **'That is a different household. Only what belongs to this one is taken in.'**
  String get transferWrongHousehold;

  /// No description provided for @transferCameraNeeded.
  ///
  /// In en, this message translates to:
  /// **'Filming needs the camera.'**
  String get transferCameraNeeded;

  /// No description provided for @transferSendOverNetwork.
  ///
  /// In en, this message translates to:
  /// **'Over the network (fast)'**
  String get transferSendOverNetwork;

  /// No description provided for @transferSendOverNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'Both devices are on the same network — home wifi, or a hotspot from one of the two phones. Guest, hotel and campsite wifi often keep devices apart; then the run of pictures works without a network. The code here is the key: only whoever films it gets in. The whole household crosses in one go, in both directions.'**
  String get transferSendOverNetworkHint;

  /// No description provided for @transferSendWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the other device …'**
  String get transferSendWaiting;

  /// No description provided for @transferSendNoNetwork.
  ///
  /// In en, this message translates to:
  /// **'This device is on no network. That leaves the run of images.'**
  String get transferSendNoNetwork;

  /// No description provided for @transferUseChain.
  ///
  /// In en, this message translates to:
  /// **'Show without a network instead'**
  String get transferUseChain;

  /// No description provided for @transferUseNetwork.
  ///
  /// In en, this message translates to:
  /// **'Use the network instead'**
  String get transferUseNetwork;

  /// No description provided for @transferSendChainHint.
  ///
  /// In en, this message translates to:
  /// **'Without a network: point the other device\'s camera at this screen. The images run in a loop — one that is missed comes round again on its own.'**
  String get transferSendChainHint;

  /// No description provided for @transferHandoverDone.
  ///
  /// In en, this message translates to:
  /// **'Synced. {rows} rows taken in.'**
  String transferHandoverDone(int rows);

  /// No description provided for @transferHandoverPhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One picture came with it.} other{{count} pictures came with it.}}'**
  String transferHandoverPhotos(int count);

  /// No description provided for @transferHandoverNothing.
  ///
  /// In en, this message translates to:
  /// **'Synced. Nothing new arrived on this device.'**
  String get transferHandoverNothing;

  /// No description provided for @transferUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The other device cannot be reached. Are both on the same network? Guest, hotel and campsite wifi often keep devices apart. Then tap “Show without a network instead” on the other device and film the pictures.'**
  String get transferUnreachable;

  /// No description provided for @portableTitle.
  ///
  /// In en, this message translates to:
  /// **'Data folder'**
  String get portableTitle;

  /// No description provided for @portableInstalled.
  ///
  /// In en, this message translates to:
  /// **'On this machine'**
  String get portableInstalled;

  /// No description provided for @portableInstalledHint.
  ///
  /// In en, this message translates to:
  /// **'Household, stock, photos and settings sit where this operating system keeps them for programs.'**
  String get portableInstalledHint;

  /// No description provided for @portableCarried.
  ///
  /// In en, this message translates to:
  /// **'On a disk you carry'**
  String get portableCarried;

  /// No description provided for @portableSourceBeside.
  ///
  /// In en, this message translates to:
  /// **'Found as a folder named “{folder}” beside the program.'**
  String portableSourceBeside(String folder);

  /// No description provided for @portableSourceChosen.
  ///
  /// In en, this message translates to:
  /// **'Chosen once and remembered.'**
  String get portableSourceChosen;

  /// No description provided for @portableSourceEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Named by the environment variable {variable}.'**
  String portableSourceEnvironment(String variable);

  /// No description provided for @portableExplain.
  ///
  /// In en, this message translates to:
  /// **'Create a folder called “{folder}” beside the program and the next launch uses it. Nothing is created on its own: an installed copy behaves exactly as it always has.'**
  String portableExplain(String folder);

  /// No description provided for @portableExplainMac.
  ///
  /// In en, this message translates to:
  /// **'On macOS the app runs sandboxed — deliberately, because that is what stops the system asking for folder access again after every update. A sandboxed app may not read a folder beside the program. So here the folder is chosen once per Mac instead of being found.'**
  String get portableExplainMac;

  /// No description provided for @portableChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get portableChoose;

  /// No description provided for @portableForget.
  ///
  /// In en, this message translates to:
  /// **'Back to this machine'**
  String get portableForget;

  /// No description provided for @portableRestartNeeded.
  ///
  /// In en, this message translates to:
  /// **'Takes effect at the next start.'**
  String get portableRestartNeeded;

  /// No description provided for @portableTakeover.
  ///
  /// In en, this message translates to:
  /// **'The first time a new, empty folder is used, the app takes over once what is on this machine — copied, not moved, and unencrypted, so that the folder opens on other machines too. The installation here is left untouched.'**
  String get portableTakeover;

  /// No description provided for @portableTakeoverLocked.
  ///
  /// In en, this message translates to:
  /// **'The household on this machine was not taken over: it is encrypted, and its key could not be read. It can be taken along with a backup made on this machine without the data folder and restored here.'**
  String get portableTakeoverLocked;

  /// No description provided for @portableTakeoverFailed.
  ///
  /// In en, this message translates to:
  /// **'The household on this machine could not be taken over; nothing there was changed. It can be taken along with a backup made on this machine without the data folder and restored here.'**
  String get portableTakeoverFailed;

  /// No description provided for @portableRelativeNote.
  ///
  /// In en, this message translates to:
  /// **'Maps, archives and documents that sit on the same disk are remembered relative to it. They are found again even when the disk comes up under a different letter on the next machine.'**
  String get portableRelativeNote;

  /// No description provided for @portableFolderUnusable.
  ///
  /// In en, this message translates to:
  /// **'This folder cannot be written to.'**
  String get portableFolderUnusable;

  /// No description provided for @portableChoiceMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'The chosen data folder is missing'**
  String get portableChoiceMissingTitle;

  /// No description provided for @portableChoiceMissingBody.
  ///
  /// In en, this message translates to:
  /// **'You picked a data folder once and it cannot be reached right now. Until it is back, the app is working with the data on this machine — a different household. Anything you enter now is not in the folder you chose.'**
  String get portableChoiceMissingBody;

  /// No description provided for @portableChoiceMissingWhere.
  ///
  /// In en, this message translates to:
  /// **'You chose: {path}'**
  String portableChoiceMissingWhere(String path);

  /// No description provided for @portableChoiceMissingHint.
  ///
  /// In en, this message translates to:
  /// **'Usually the disk is not plugged in; less often its settings cannot be read right now. Plug it in and start the app again.'**
  String get portableChoiceMissingHint;

  /// No description provided for @portableUnsupported.
  ///
  /// In en, this message translates to:
  /// **'A carried data folder is possible on computers only, not on phones: there the system decides where an app\'s data lives.'**
  String get portableUnsupported;

  /// No description provided for @articleReaderSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple view'**
  String get articleReaderSimple;

  /// No description provided for @articleReaderWhy.
  ///
  /// In en, this message translates to:
  /// **'This page is shown without the system\'s browser component: text, headings, lists, links and pictures. Scripts, typeset formulas and finer styling are missing.'**
  String get articleReaderWhy;

  /// No description provided for @articleReaderLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading …'**
  String get articleReaderLoading;

  /// No description provided for @articleReaderFailed.
  ///
  /// In en, this message translates to:
  /// **'The article could not be read.'**
  String get articleReaderFailed;

  /// No description provided for @articleReaderEmpty.
  ///
  /// In en, this message translates to:
  /// **'This page holds no readable text.'**
  String get articleReaderEmpty;

  /// No description provided for @articleReaderImageMissing.
  ///
  /// In en, this message translates to:
  /// **'Picture unavailable'**
  String get articleReaderImageMissing;

  /// No description provided for @articleReaderExternal.
  ///
  /// In en, this message translates to:
  /// **'Leads out of the archive and was not opened.'**
  String get articleReaderExternal;

  /// No description provided for @articleReaderOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in a browser'**
  String get articleReaderOpenInBrowser;

  /// No description provided for @articleViewerChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Showing an article'**
  String get articleViewerChoiceTitle;

  /// No description provided for @articleViewerChoiceWhy.
  ///
  /// In en, this message translates to:
  /// **'On Linux and Windows this app has no embedded browser component available. An article therefore opens either in a window of the system\'s own — or the app draws it itself.'**
  String get articleViewerChoiceWhy;

  /// No description provided for @articleViewerChoiceWindow.
  ///
  /// In en, this message translates to:
  /// **'A window of its own'**
  String get articleViewerChoiceWindow;

  /// No description provided for @articleViewerChoiceWindowWhy.
  ///
  /// In en, this message translates to:
  /// **'Shows the article in full: scripts, typeset formulas, the page\'s own layout. Needs the system\'s browser component — WebKitGTK on Linux, the WebView2 runtime on Windows.'**
  String get articleViewerChoiceWindowWhy;

  /// No description provided for @articleViewerChoiceBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'Inside the app'**
  String get articleViewerChoiceBuiltIn;

  /// No description provided for @articleViewerChoiceBuiltInWhy.
  ///
  /// In en, this message translates to:
  /// **'Needs nothing from the system and stays in the same window. The app\'s text size and colours apply to the article too. No scripts, no typeset formulas, no floated infoboxes.'**
  String get articleViewerChoiceBuiltInWhy;

  /// No description provided for @articleViewerChoiceFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'If the system\'s component is missing, the app draws the article itself in any case — this choice only changes what is tried first.'**
  String get articleViewerChoiceFallbackNote;

  /// No description provided for @outageTitle.
  ///
  /// In en, this message translates to:
  /// **'Power outage'**
  String get outageTitle;

  /// No description provided for @outageEntryHint.
  ///
  /// In en, this message translates to:
  /// **'How long the fridge and the freezer still hold.'**
  String get outageEntryHint;

  /// No description provided for @outageIntro.
  ///
  /// In en, this message translates to:
  /// **'While the power is off, the cold runs out. Tap when it starts and the app keeps counting, even if you close it.'**
  String get outageIntro;

  /// No description provided for @outageStart.
  ///
  /// In en, this message translates to:
  /// **'The power just went out'**
  String get outageStart;

  /// No description provided for @outageEnded.
  ///
  /// In en, this message translates to:
  /// **'The power is back'**
  String get outageEnded;

  /// No description provided for @outageRunningSince.
  ///
  /// In en, this message translates to:
  /// **'Running since {time}'**
  String outageRunningSince(String time);

  /// No description provided for @outageNoticeRefrigerator.
  ///
  /// In en, this message translates to:
  /// **'Refrigerator: {hours} hours are up'**
  String outageNoticeRefrigerator(int hours);

  /// No description provided for @outageNoticeRefrigeratorBody.
  ///
  /// In en, this message translates to:
  /// **'Since {time}. Discard the perishables in it. The app shows what your supplies say is in there.'**
  String outageNoticeRefrigeratorBody(String time);

  /// No description provided for @outageNoticeFreezer.
  ///
  /// In en, this message translates to:
  /// **'Freezer: {hours} hours are up'**
  String outageNoticeFreezer(int hours);

  /// No description provided for @outageNoticeFreezerBody.
  ///
  /// In en, this message translates to:
  /// **'Since {time}. What still has ice crystals may be refrozen. What has thawed has {hours} hours left.'**
  String outageNoticeFreezerBody(String time, int hours);

  /// No description provided for @outageNoticeThawed.
  ///
  /// In en, this message translates to:
  /// **'Freezer: discard what has thawed'**
  String get outageNoticeThawed;

  /// No description provided for @outageNoticeThawedBody.
  ///
  /// In en, this message translates to:
  /// **'The time for thawed food ran out at {time} as well. The app can take it out of the supplies.'**
  String outageNoticeThawedBody(String time);

  /// No description provided for @outageCountdownRefrigerator.
  ///
  /// In en, this message translates to:
  /// **'Power cut: refrigerator until {time}'**
  String outageCountdownRefrigerator(String time);

  /// No description provided for @outageCountdownFreezer.
  ///
  /// In en, this message translates to:
  /// **'Power cut: freezer until {time}'**
  String outageCountdownFreezer(String time);

  /// No description provided for @outageCountdownThawed.
  ///
  /// In en, this message translates to:
  /// **'Power cut: discard thawed food by {time}'**
  String outageCountdownThawed(String time);

  /// No description provided for @outageReminderOn.
  ///
  /// In en, this message translates to:
  /// **'The app tells you when the time of refrigerator and freezer is up, also without a network and when it is closed.'**
  String get outageReminderOn;

  /// No description provided for @outageReminderLate.
  ///
  /// In en, this message translates to:
  /// **'Android sometimes delivers these notifications later. The clock here is always right.'**
  String get outageReminderLate;

  /// No description provided for @outageReminderOff.
  ///
  /// In en, this message translates to:
  /// **'Notifications are switched off. The app does not tell you when the time is up.'**
  String get outageReminderOff;

  /// No description provided for @outageReminderTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Switch on notifications'**
  String get outageReminderTurnOn;

  /// No description provided for @outageReminderUnsupported.
  ///
  /// In en, this message translates to:
  /// **'On this system the app cannot plan a notification ahead. Keep an eye on the clock yourself.'**
  String get outageReminderUnsupported;

  /// No description provided for @outageDevicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your own devices'**
  String get outageDevicesTitle;

  /// No description provided for @outageDevicesIntro.
  ///
  /// In en, this message translates to:
  /// **'Devices with a battery that are to keep running. From what you enter the app works out how long a battery lasts, and shows what has been agreed for then.'**
  String get outageDevicesIntro;

  /// No description provided for @outageDevicesLimits.
  ///
  /// In en, this message translates to:
  /// **'The app monitors nothing and does not know whether a device is running. Old batteries last shorter than the manual says. A notification can be missed or fail to appear, for example in “Do not disturb”. If it matters, set an alarm clock as well.'**
  String get outageDevicesLimits;

  /// No description provided for @outageDevicesHere.
  ///
  /// In en, this message translates to:
  /// **'The list stays on this device and in its backup. If another device starts the clock, notifications come only after the app has been opened here.'**
  String get outageDevicesHere;

  /// No description provided for @outageDevicesMore.
  ///
  /// In en, this message translates to:
  /// **'Only the next {count} notifications are planned at a time. Open the app now and then so that the later ones are added.'**
  String outageDevicesMore(int count);

  /// No description provided for @outageDeviceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a device'**
  String get outageDeviceAdd;

  /// No description provided for @outageDeviceEdit.
  ///
  /// In en, this message translates to:
  /// **'Change device'**
  String get outageDeviceEdit;

  /// No description provided for @outageDeviceName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get outageDeviceName;

  /// No description provided for @outageDeviceNameHint.
  ///
  /// In en, this message translates to:
  /// **'What you call the device'**
  String get outageDeviceNameHint;

  /// No description provided for @outageDeviceNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the device a name.'**
  String get outageDeviceNameRequired;

  /// No description provided for @outageDeviceRuntime.
  ///
  /// In en, this message translates to:
  /// **'Runtime of one battery according to the manual'**
  String get outageDeviceRuntime;

  /// No description provided for @outageDeviceRuntimeHint.
  ///
  /// In en, this message translates to:
  /// **'The app does not know the device and suggests no figure.'**
  String get outageDeviceRuntimeHint;

  /// No description provided for @outageDeviceHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get outageDeviceHours;

  /// No description provided for @outageDeviceMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get outageDeviceMinutes;

  /// No description provided for @outageDeviceRuntimeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a runtime between 1 minute and 30 days.'**
  String get outageDeviceRuntimeInvalid;

  /// No description provided for @outageDeviceSpares.
  ///
  /// In en, this message translates to:
  /// **'Charged spare batteries'**
  String get outageDeviceSpares;

  /// No description provided for @outageDeviceNextStep.
  ///
  /// In en, this message translates to:
  /// **'What then?'**
  String get outageDeviceNextStep;

  /// No description provided for @outageDeviceNextStepHint.
  ///
  /// In en, this message translates to:
  /// **'What you have agreed for that case'**
  String get outageDeviceNextStepHint;

  /// No description provided for @outageDevicePhone.
  ///
  /// In en, this message translates to:
  /// **'Telephone number'**
  String get outageDevicePhone;

  /// No description provided for @outageDeviceLead.
  ///
  /// In en, this message translates to:
  /// **'Notify ahead'**
  String get outageDeviceLead;

  /// No description provided for @outageDeviceLeadNone.
  ///
  /// In en, this message translates to:
  /// **'At the end only'**
  String get outageDeviceLeadNone;

  /// No description provided for @outageDeviceLeadBefore.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ahead'**
  String outageDeviceLeadBefore(int minutes);

  /// No description provided for @outageDeviceLeadHint.
  ///
  /// In en, this message translates to:
  /// **'With notifications switched on, there is always one at the end of the runtime as well. It does not say which device is meant.'**
  String get outageDeviceLeadHint;

  /// No description provided for @outageDeviceRemoved.
  ///
  /// In en, this message translates to:
  /// **'Device deleted.'**
  String get outageDeviceRemoved;

  /// No description provided for @outageDeviceLasts.
  ///
  /// In en, this message translates to:
  /// **'{duration} per battery according to the manual'**
  String outageDeviceLasts(String duration);

  /// No description provided for @outageDeviceUntil.
  ///
  /// In en, this message translates to:
  /// **'Battery until {time}'**
  String outageDeviceUntil(String time);

  /// No description provided for @outageDeviceOver.
  ///
  /// In en, this message translates to:
  /// **'Runtime over since {time}'**
  String outageDeviceOver(String time);

  /// No description provided for @outageDeviceSparesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No spare battery} =1{1 spare battery} other{{count} spare batteries}}'**
  String outageDeviceSparesCount(int count);

  /// No description provided for @outageDeviceSparesUntil.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{With 1 spare battery until {time}} other{With {count} spare batteries until {time}}}'**
  String outageDeviceSparesUntil(int count, String time);

  /// No description provided for @outageDeviceThen.
  ///
  /// In en, this message translates to:
  /// **'Then: {step}'**
  String outageDeviceThen(String step);

  /// No description provided for @outageDeviceSwapped.
  ///
  /// In en, this message translates to:
  /// **'Battery changed'**
  String get outageDeviceSwapped;

  /// No description provided for @outageDeviceCharged.
  ///
  /// In en, this message translates to:
  /// **'Charged again'**
  String get outageDeviceCharged;

  /// No description provided for @outageDeviceSince.
  ///
  /// In en, this message translates to:
  /// **'This battery has been in use since {time}.'**
  String outageDeviceSince(String time);

  /// No description provided for @outageDeviceSinceQuestion.
  ///
  /// In en, this message translates to:
  /// **'Since when has this battery been in use?'**
  String get outageDeviceSinceQuestion;

  /// No description provided for @outageDeviceSinceTooEarly.
  ///
  /// In en, this message translates to:
  /// **'That time is before the power cut. Nothing was changed.'**
  String get outageDeviceSinceTooEarly;

  /// No description provided for @outageDeviceNotice.
  ///
  /// In en, this message translates to:
  /// **'Battery until {time}'**
  String outageDeviceNotice(String time);

  /// No description provided for @outageDeviceNoticeOver.
  ///
  /// In en, this message translates to:
  /// **'Runtime over since {time}'**
  String outageDeviceNoticeOver(String time);

  /// No description provided for @outageDeviceNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'The battery of a device of your own. Which one, and what has been agreed for then, is in the app.'**
  String get outageDeviceNoticeBody;

  /// No description provided for @outageDeviceAlarmSet.
  ///
  /// In en, this message translates to:
  /// **'Set alarm for {time}'**
  String outageDeviceAlarmSet(String time);

  /// No description provided for @outageDeviceAlarmIsSet.
  ///
  /// In en, this message translates to:
  /// **'Alarm set for {time}'**
  String outageDeviceAlarmIsSet(String time);

  /// No description provided for @outageDeviceAlarmRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove alarm'**
  String get outageDeviceAlarmRemove;

  /// No description provided for @outageDeviceAlarmTitle.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite: time is up'**
  String get outageDeviceAlarmTitle;

  /// No description provided for @outageDeviceAlarmOurs.
  ///
  /// In en, this message translates to:
  /// **'An alarm also rings when the sound is off and during a Focus. It does not say which device is meant. When the power is back or the time changes, the app removes it as soon as it is open here.'**
  String get outageDeviceAlarmOurs;

  /// No description provided for @outageDeviceAlarmClockApp.
  ///
  /// In en, this message translates to:
  /// **'The alarm is created in the clock app of this phone or tablet. After that PreppSuite can neither change nor delete it: when the power is back or the time changes, you have to do that there yourself. It is offered for the next 24 hours only.'**
  String get outageDeviceAlarmClockApp;

  /// No description provided for @outageDeviceAlarmTakenOff.
  ///
  /// In en, this message translates to:
  /// **'The time has changed, so the alarm has been removed. Set it again if you need it.'**
  String get outageDeviceAlarmTakenOff;

  /// No description provided for @outageDeviceAlarmNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite is not allowed to set alarms here. Allow it in the settings, or set the alarm in the Clock app.'**
  String get outageDeviceAlarmNotAllowed;

  /// No description provided for @outageDeviceAlarmFailed.
  ///
  /// In en, this message translates to:
  /// **'The alarm could not be set. Set it in the Clock app.'**
  String get outageDeviceAlarmFailed;

  /// No description provided for @outageChangeStart.
  ///
  /// In en, this message translates to:
  /// **'Different time'**
  String get outageChangeStart;

  /// No description provided for @outageStartQuestion.
  ///
  /// In en, this message translates to:
  /// **'Since when has the power been off?'**
  String get outageStartQuestion;

  /// No description provided for @outageStartInFuture.
  ///
  /// In en, this message translates to:
  /// **'That time has not come yet. Nothing was changed.'**
  String get outageStartInFuture;

  /// No description provided for @outageStoreRefrigerator.
  ///
  /// In en, this message translates to:
  /// **'Refrigerator'**
  String get outageStoreRefrigerator;

  /// No description provided for @outageStoreFreezer.
  ///
  /// In en, this message translates to:
  /// **'Freezer'**
  String get outageStoreFreezer;

  /// No description provided for @outageRemaining.
  ///
  /// In en, this message translates to:
  /// **'{left} left'**
  String outageRemaining(String left);

  /// No description provided for @outageRemainingHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String outageRemainingHours(int hours, int minutes);

  /// No description provided for @outageRemainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String outageRemainingMinutes(int minutes);

  /// No description provided for @outageUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {time}'**
  String outageUntil(String time);

  /// No description provided for @outageGrace.
  ///
  /// In en, this message translates to:
  /// **'Window over — discard in {left}'**
  String outageGrace(String left);

  /// No description provided for @outageSpoilt.
  ///
  /// In en, this message translates to:
  /// **'Discard perishable food'**
  String get outageSpoilt;

  /// No description provided for @outageFreezerFill.
  ///
  /// In en, this message translates to:
  /// **'Freezer'**
  String get outageFreezerFill;

  /// No description provided for @outageFreezerFull.
  ///
  /// In en, this message translates to:
  /// **'Well filled'**
  String get outageFreezerFull;

  /// No description provided for @outageFreezerHalf.
  ///
  /// In en, this message translates to:
  /// **'Half full or less'**
  String get outageFreezerHalf;

  /// No description provided for @outageFreezerWhy.
  ///
  /// In en, this message translates to:
  /// **'A full freezer holds for about 48 hours, a half-full one for about 24. The cold is in the food itself, not in the appliance.'**
  String get outageFreezerWhy;

  /// No description provided for @outageFreezerCountedAs.
  ///
  /// In en, this message translates to:
  /// **'Counted as: {fill}'**
  String outageFreezerCountedAs(String fill);

  /// No description provided for @outageFreezerUnanswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered yet. Until then the app counts on a half-full freezer, about 24 hours, to be safe.'**
  String get outageFreezerUnanswered;

  /// No description provided for @outageRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Rules'**
  String get outageRulesTitle;

  /// No description provided for @outageRuleClosed.
  ///
  /// In en, this message translates to:
  /// **'Keep the door shut. Every opening costs hours, and the figures here only hold for a closed door.'**
  String get outageRuleClosed;

  /// No description provided for @outageRuleTwoHours.
  ///
  /// In en, this message translates to:
  /// **'Anything that spent two hours above {degrees} °C goes — meat, fish, eggs, dairy, leftovers.'**
  String outageRuleTwoHours(int degrees);

  /// No description provided for @outageRuleTaste.
  ///
  /// In en, this message translates to:
  /// **'Never taste food to decide. You cannot taste it.'**
  String get outageRuleTaste;

  /// No description provided for @outageRuleRefreeze.
  ///
  /// In en, this message translates to:
  /// **'Refreezing is allowed while ice crystals remain. Quality suffers, safety does not.'**
  String get outageRuleRefreeze;

  /// No description provided for @outageRuleGenerator.
  ///
  /// In en, this message translates to:
  /// **'Run a generator outdoors only, at least 6 metres from windows, doors and an attached garage.'**
  String get outageRuleGenerator;

  /// No description provided for @outageRuleUnplug.
  ///
  /// In en, this message translates to:
  /// **'Unplug appliances: the power comes back as a surge.'**
  String get outageRuleUnplug;

  /// No description provided for @outageCallTitle.
  ///
  /// In en, this message translates to:
  /// **'When the emergency number does not work'**
  String get outageCallTitle;

  /// No description provided for @outageCallBody.
  ///
  /// In en, this message translates to:
  /// **'In a longer power cut, landline and mobile phones often fail as well. Then what helps is going to the nearest police station, fire station or hospital.'**
  String get outageCallBody;

  /// No description provided for @outageWarmthTitle.
  ///
  /// In en, this message translates to:
  /// **'When the home gets cold'**
  String get outageWarmthTitle;

  /// No description provided for @outageWarmthBody.
  ///
  /// In en, this message translates to:
  /// **'Never heat with a barbecue or a gas cooker. It gives off carbon monoxide, and you cannot smell it.'**
  String get outageWarmthBody;

  /// No description provided for @outageSource.
  ///
  /// In en, this message translates to:
  /// **'The hour figures come from FEMA (ready.gov) and the USDA (FSIS). No German authority publishes figures for this, which is why the source is named here.'**
  String get outageSource;

  /// No description provided for @outageContents.
  ///
  /// In en, this message translates to:
  /// **'In it, says the inventory: {names}'**
  String outageContents(String names);

  /// No description provided for @outageContentsNone.
  ///
  /// In en, this message translates to:
  /// **'Where the inventory gives “Fridge” or “Freezer” as a storage location, the app shows here what is in it and offers to book it out once the time is up.'**
  String get outageContentsNone;

  /// No description provided for @outageDiscardButton.
  ///
  /// In en, this message translates to:
  /// **'Book out …'**
  String get outageDiscardButton;

  /// No description provided for @outageDiscardTitleRefrigerator.
  ///
  /// In en, this message translates to:
  /// **'Book out of the fridge'**
  String get outageDiscardTitleRefrigerator;

  /// No description provided for @outageDiscardTitleFreezer.
  ///
  /// In en, this message translates to:
  /// **'Book out of the freezer'**
  String get outageDiscardTitleFreezer;

  /// No description provided for @outageDiscardHint.
  ///
  /// In en, this message translates to:
  /// **'The food is ticked. Untick anything that does not spoil. What stays ticked is set to zero in the inventory and goes on the shopping list through its minimum.'**
  String get outageDiscardHint;

  /// No description provided for @outageDiscardGraceHint.
  ///
  /// In en, this message translates to:
  /// **'The two hours for thawed food are still running, so nothing is ticked. Anything that still has ice crystals may be refrozen. Whatever you tick is set to zero in the inventory.'**
  String get outageDiscardGraceHint;

  /// No description provided for @outageDiscardMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicines that need to be kept cold: ready.gov says to discard them once the power has been out for more than a day, unless the label says otherwise. The leaflet says how long a medicine keeps without a fridge. Do not throw away life-saving medicines such as insulin: keep using them until there is a new supply, and ask a doctor or pharmacist.'**
  String get outageDiscardMedicine;

  /// No description provided for @outageDiscardConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Book out 1 item} other{Book out {count} items}}'**
  String outageDiscardConfirm(int count);

  /// No description provided for @outageDiscarded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item booked out.} other{{count} items booked out.}}'**
  String outageDiscarded(int count);

  /// No description provided for @dailyDoseLabel.
  ///
  /// In en, this message translates to:
  /// **'Taken per day'**
  String get dailyDoseLabel;

  /// No description provided for @dailyDoseHelper.
  ///
  /// In en, this message translates to:
  /// **'In the same unit as the stock: with 60 tablets and 2 a day, enter “2”. Leave empty if it is not taken daily.'**
  String get dailyDoseHelper;

  /// No description provided for @medicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Medication'**
  String get medicationTitle;

  /// No description provided for @medicationEntryHint.
  ///
  /// In en, this message translates to:
  /// **'How long the medication lasts.'**
  String get medicationEntryHint;

  /// No description provided for @medicationIntro.
  ///
  /// In en, this message translates to:
  /// **'The same arithmetic as for supplies and fuel, applied to the medicine cabinet: stock divided by what is taken per day. Both figures are yours — the app never guesses a dose.'**
  String get medicationIntro;

  /// No description provided for @medicationNothingYet.
  ///
  /// In en, this message translates to:
  /// **'No medication entered yet'**
  String get medicationNothingYet;

  /// No description provided for @medicationNothingYetWhy.
  ///
  /// In en, this message translates to:
  /// **'Enter a medicine as a supply item in the “medical” category and give what is taken per day. Only then is there something to work out.'**
  String get medicationNothingYetWhy;

  /// No description provided for @medicationNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No medicine has a daily amount entered — without one there is nothing to divide.'**
  String get medicationNoAnswer;

  /// No description provided for @medicationShortest.
  ///
  /// In en, this message translates to:
  /// **'Runs out first: {name} — {days}'**
  String medicationShortest(String name, String days);

  /// No description provided for @medicationShortestWhy.
  ///
  /// In en, this message translates to:
  /// **'That is the reach of the medicine cabinet. A refill needs a practice and a pharmacy, and in an emergency neither is available at once.'**
  String get medicationShortestWhy;

  /// No description provided for @medicationRunsOut.
  ///
  /// In en, this message translates to:
  /// **'Gone on {date}'**
  String medicationRunsOut(String date);

  /// No description provided for @medicationDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String medicationDays(int days);

  /// No description provided for @medicationOneDay.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get medicationOneDay;

  /// No description provided for @medicationZeroDays.
  ///
  /// In en, this message translates to:
  /// **'Less than a day'**
  String get medicationZeroDays;

  /// No description provided for @medicationStock.
  ///
  /// In en, this message translates to:
  /// **'{quantity} {unit} in stock, {dose} a day'**
  String medicationStock(String quantity, String unit, String dose);

  /// No description provided for @medicationWithoutDoseTitle.
  ///
  /// In en, this message translates to:
  /// **'Without a daily amount'**
  String get medicationWithoutDoseTitle;

  /// No description provided for @medicationWithoutDoseWhy.
  ///
  /// In en, this message translates to:
  /// **'These are in the stores but not counted. They are named here instead of being quietly skipped — otherwise the figure above would read as covering the whole cabinet.'**
  String get medicationWithoutDoseWhy;

  /// No description provided for @medicationSource.
  ///
  /// In en, this message translates to:
  /// **'FEMA and the CDC both advise keeping a supply of prescription medication and knowing how long it lasts. How large that supply may be is a matter for the practice — the app only counts what is there.'**
  String get medicationSource;

  /// No description provided for @possessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Household inventory'**
  String get possessionsTitle;

  /// No description provided for @possessionsEntryHint.
  ///
  /// In en, this message translates to:
  /// **'What the household owns — for the insurer.'**
  String get possessionsEntryHint;

  /// No description provided for @possessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing entered yet'**
  String get possessionsEmpty;

  /// No description provided for @possessionsWhy.
  ///
  /// In en, this message translates to:
  /// **'After a fire, a flood or a break-in the insurer asks what was there. Nobody answers that from memory. This list is not the supply store — it is what would have to be replaced.'**
  String get possessionsWhy;

  /// No description provided for @possessionsNoRoom.
  ///
  /// In en, this message translates to:
  /// **'No room given'**
  String get possessionsNoRoom;

  /// No description provided for @possessionsTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String possessionsTotal(String amount);

  /// No description provided for @possessionsWithoutPrice.
  ///
  /// In en, this message translates to:
  /// **'{count} entries without a price are not in the total.'**
  String possessionsWithoutPrice(int count);

  /// No description provided for @possessionsExport.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get possessionsExport;

  /// No description provided for @possessionsPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'Household inventory'**
  String get possessionsPdfTitle;

  /// No description provided for @possessionsKeepElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This list does not belong only in the home it describes. Print it and keep it elsewhere, or mail it to yourself. The photos are not in this file; they are in the app, with each item.'**
  String get possessionsKeepElsewhere;

  /// No description provided for @possessionAdd.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get possessionAdd;

  /// No description provided for @possessionAddTitle.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get possessionAddTitle;

  /// No description provided for @possessionEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get possessionEditTitle;

  /// No description provided for @possessionNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get possessionNameLabel;

  /// No description provided for @possessionNameNeeded.
  ///
  /// In en, this message translates to:
  /// **'A name, or the row will say nothing later.'**
  String get possessionNameNeeded;

  /// No description provided for @possessionRoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get possessionRoomLabel;

  /// No description provided for @possessionRoomHelper.
  ///
  /// In en, this message translates to:
  /// **'Living room, cellar, garage — however you walk through it.'**
  String get possessionRoomHelper;

  /// No description provided for @possessionSerialLabel.
  ///
  /// In en, this message translates to:
  /// **'Serial number'**
  String get possessionSerialLabel;

  /// No description provided for @possessionSerialHelper.
  ///
  /// In en, this message translates to:
  /// **'The one field that cannot be reconstructed afterwards. Usually on the back or underneath.'**
  String get possessionSerialHelper;

  /// No description provided for @possessionPriceLabel.
  ///
  /// In en, this message translates to:
  /// **'Purchase price'**
  String get possessionPriceLabel;

  /// No description provided for @possessionCurrencyLabel.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get possessionCurrencyLabel;

  /// No description provided for @possessionAcquiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Bought on'**
  String get possessionAcquiredLabel;

  /// No description provided for @possessionAcquiredNone.
  ///
  /// In en, this message translates to:
  /// **'No date'**
  String get possessionAcquiredNone;

  /// No description provided for @possessionPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get possessionPhotoTitle;

  /// No description provided for @possessionPhotoWhy.
  ///
  /// In en, this message translates to:
  /// **'A picture convinces an insurer more than any description. It only goes into a shared folder if that folder is encrypted.'**
  String get possessionPhotoWhy;

  /// No description provided for @possessionPhotoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get possessionPhotoCamera;

  /// No description provided for @possessionPhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get possessionPhotoGallery;

  /// No description provided for @possessionPhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get possessionPhotoRemove;

  /// No description provided for @possessionRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete entry?'**
  String get possessionRemoveTitle;

  /// No description provided for @possessionRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be removed on every device in the household.'**
  String possessionRemoveBody(String name);

  /// No description provided for @possessionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String possessionsCount(int count);

  /// No description provided for @firstAidTitle.
  ///
  /// In en, this message translates to:
  /// **'First aid'**
  String get firstAidTitle;

  /// No description provided for @firstAidContentVersionTitle.
  ///
  /// In en, this message translates to:
  /// **'Where these guides come from'**
  String get firstAidContentVersionTitle;

  /// No description provided for @firstAidContentVersionBody.
  ///
  /// In en, this message translates to:
  /// **'Content follows the 2025 Guidelines of the European Resuscitation Council and was checked guide by guide against the German Red Cross\'s first aid pages in October 2026. Some guides follow the IFRC, the paediatricians, the German Life Saving Association, the fire services or a German clinical guideline; each one names its source. What a first aid course teaches is agreed jointly by the aid organisations; in a course, what is said there applies.'**
  String get firstAidContentVersionBody;

  /// No description provided for @firstAidEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Instructions, drawings and a pacer for chest compressions, no network needed.'**
  String get firstAidEntryHint;

  /// No description provided for @firstAidSearchHint.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get firstAidSearchHint;

  /// No description provided for @firstAidSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no guide here for that.'**
  String get firstAidSearchEmpty;

  /// No description provided for @firstAidClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get firstAidClearSearch;

  /// No description provided for @firstAidDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'These guides do not replace a first aid course, an emergency call or a doctor\'s advice. In doubt: call 112 and stay on the line — the dispatcher will talk you through it. For anything beyond first aid, ask a doctor.'**
  String get firstAidDisclaimer;

  /// No description provided for @firstAidGroupBasics.
  ///
  /// In en, this message translates to:
  /// **'First of all'**
  String get firstAidGroupBasics;

  /// No description provided for @firstAidGroupLifeThreatening.
  ///
  /// In en, this message translates to:
  /// **'Life-threatening'**
  String get firstAidGroupLifeThreatening;

  /// No description provided for @firstAidGroupInjury.
  ///
  /// In en, this message translates to:
  /// **'Injuries'**
  String get firstAidGroupInjury;

  /// No description provided for @firstAidGroupIllness.
  ///
  /// In en, this message translates to:
  /// **'Sudden illness'**
  String get firstAidGroupIllness;

  /// No description provided for @firstAidGroupEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Cold, heat, poison'**
  String get firstAidGroupEnvironment;

  /// No description provided for @firstAidGroupMental.
  ///
  /// In en, this message translates to:
  /// **'Mental distress'**
  String get firstAidGroupMental;

  /// No description provided for @firstAidCallNow.
  ///
  /// In en, this message translates to:
  /// **'Call 112'**
  String get firstAidCallNow;

  /// No description provided for @firstAidCallFirst.
  ///
  /// In en, this message translates to:
  /// **'Here you call first and help second.'**
  String get firstAidCallFirst;

  /// No description provided for @firstAidSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get firstAidSteps;

  /// No description provided for @firstAidReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read the steps aloud'**
  String get firstAidReadAloud;

  /// No description provided for @firstAidStopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get firstAidStopReading;

  /// No description provided for @firstAidCautions.
  ///
  /// In en, this message translates to:
  /// **'Do not'**
  String get firstAidCautions;

  /// No description provided for @firstAidSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String firstAidSource(String source);

  /// No description provided for @firstAidOpenPacer.
  ///
  /// In en, this message translates to:
  /// **'Start the pacer'**
  String get firstAidOpenPacer;

  /// No description provided for @firstAidImageOpen.
  ///
  /// In en, this message translates to:
  /// **'Enlarge the picture'**
  String get firstAidImageOpen;

  /// No description provided for @firstAidImageCredit.
  ///
  /// In en, this message translates to:
  /// **'Picture: {author}, {licence}'**
  String firstAidImageCredit(String author, String licence);

  /// No description provided for @firstAidImageCprCompressions.
  ///
  /// In en, this message translates to:
  /// **'Chest compressions seen from the side: arms straight, one hand on top of the other in the centre of the chest.'**
  String get firstAidImageCprCompressions;

  /// No description provided for @firstAidImageCprHandPosition.
  ///
  /// In en, this message translates to:
  /// **'The hands seen from above: fingers interlocked, in the centre of the chest.'**
  String get firstAidImageCprHandPosition;

  /// No description provided for @firstAidImageAedDevice.
  ///
  /// In en, this message translates to:
  /// **'Defibrillator with an on button, a shock button and two pads, each showing where it goes.'**
  String get firstAidImageAedDevice;

  /// No description provided for @firstAidImageAedElectrodes.
  ///
  /// In en, this message translates to:
  /// **'Where the pads go: one below the right collarbone, one on the side below the left armpit.'**
  String get firstAidImageAedElectrodes;

  /// No description provided for @firstAidImageRecoveryPosition.
  ///
  /// In en, this message translates to:
  /// **'Recovery position: on the side, one hand under the cheek, the upper leg bent at hip and knee.'**
  String get firstAidImageRecoveryPosition;

  /// No description provided for @firstAidImageChoking.
  ///
  /// In en, this message translates to:
  /// **'Two pictures: blows between the shoulder blades with the upper body bent forward, then abdominal thrusts from behind.'**
  String get firstAidImageChoking;

  /// No description provided for @firstAidImageNosebleed.
  ///
  /// In en, this message translates to:
  /// **'The head tilted forward, the soft part of the nose pinched.'**
  String get firstAidImageNosebleed;

  /// No description provided for @firstAidImageTickRemoval.
  ///
  /// In en, this message translates to:
  /// **'Tweezers grip the tick close to the skin and pull it straight out.'**
  String get firstAidImageTickRemoval;

  /// No description provided for @firstAidImageStrokeFace.
  ///
  /// In en, this message translates to:
  /// **'A face with one corner of the mouth drooping.'**
  String get firstAidImageStrokeFace;

  /// No description provided for @firstAidImageHeartAttack.
  ///
  /// In en, this message translates to:
  /// **'Half sitting, supported from behind, the upper body raised.'**
  String get firstAidImageHeartAttack;

  /// No description provided for @firstAidPictogramPhone.
  ///
  /// In en, this message translates to:
  /// **'Symbol: telephone handset'**
  String get firstAidPictogramPhone;

  /// No description provided for @firstAidPictogramRingBuoy.
  ///
  /// In en, this message translates to:
  /// **'Symbol: lifebuoy'**
  String get firstAidPictogramRingBuoy;

  /// No description provided for @firstAidPictogramBurn.
  ///
  /// In en, this message translates to:
  /// **'Symbol: hand with a flame'**
  String get firstAidPictogramBurn;

  /// No description provided for @firstAidPictogramSling.
  ///
  /// In en, this message translates to:
  /// **'Symbol: arm in a sling'**
  String get firstAidPictogramSling;

  /// No description provided for @firstAidPictogramSpine.
  ///
  /// In en, this message translates to:
  /// **'Symbol: spine'**
  String get firstAidPictogramSpine;

  /// No description provided for @firstAidPictogramHead.
  ///
  /// In en, this message translates to:
  /// **'Symbol: head'**
  String get firstAidPictogramHead;

  /// No description provided for @firstAidPictogramPlaster.
  ///
  /// In en, this message translates to:
  /// **'Symbol: plaster'**
  String get firstAidPictogramPlaster;

  /// No description provided for @firstAidPictogramMosquito.
  ///
  /// In en, this message translates to:
  /// **'Symbol: mosquito'**
  String get firstAidPictogramMosquito;

  /// No description provided for @firstAidPictogramSnake.
  ///
  /// In en, this message translates to:
  /// **'Symbol: snake'**
  String get firstAidPictogramSnake;

  /// No description provided for @firstAidPictogramJellyfish.
  ///
  /// In en, this message translates to:
  /// **'Symbol: jellyfish'**
  String get firstAidPictogramJellyfish;

  /// No description provided for @firstAidPictogramTooth.
  ///
  /// In en, this message translates to:
  /// **'Symbol: tooth'**
  String get firstAidPictogramTooth;

  /// No description provided for @firstAidPictogramEye.
  ///
  /// In en, this message translates to:
  /// **'Symbol: eye'**
  String get firstAidPictogramEye;

  /// No description provided for @firstAidPictogramInhaler.
  ///
  /// In en, this message translates to:
  /// **'Symbol: inhaler'**
  String get firstAidPictogramInhaler;

  /// No description provided for @firstAidPictogramSugar.
  ///
  /// In en, this message translates to:
  /// **'Symbol: sugar cubes'**
  String get firstAidPictogramSugar;

  /// No description provided for @firstAidPictogramThermometer.
  ///
  /// In en, this message translates to:
  /// **'Symbol: thermometer'**
  String get firstAidPictogramThermometer;

  /// No description provided for @firstAidPictogramPregnant.
  ///
  /// In en, this message translates to:
  /// **'Symbol: pregnant woman'**
  String get firstAidPictogramPregnant;

  /// No description provided for @firstAidPictogramPoison.
  ///
  /// In en, this message translates to:
  /// **'Symbol: poison bottle'**
  String get firstAidPictogramPoison;

  /// No description provided for @firstAidVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get firstAidVideos;

  /// No description provided for @firstAidVideosNone.
  ///
  /// In en, this message translates to:
  /// **'No video is installed for this guide.'**
  String get firstAidVideosNone;

  /// No description provided for @firstAidVideoManage.
  ///
  /// In en, this message translates to:
  /// **'Manage the video pack'**
  String get firstAidVideoManage;

  /// No description provided for @firstAidVideoMissing.
  ///
  /// In en, this message translates to:
  /// **'The video file is gone. Fetch the pack again.'**
  String get firstAidVideoMissing;

  /// No description provided for @firstAidVideoRestart.
  ///
  /// In en, this message translates to:
  /// **'From the start'**
  String get firstAidVideoRestart;

  /// No description provided for @firstAidVideoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get firstAidVideoPlay;

  /// No description provided for @firstAidVideoPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get firstAidVideoPause;

  /// No description provided for @firstAidVideoSystemPlayer.
  ///
  /// In en, this message translates to:
  /// **'This system cannot play video inside the app. The button below opens the file in the computer\'s own player.'**
  String get firstAidVideoSystemPlayer;

  /// No description provided for @firstAidVideoOpenExternal.
  ///
  /// In en, this message translates to:
  /// **'Open in the system player'**
  String get firstAidVideoOpenExternal;

  /// No description provided for @firstAidVideoNotACourse.
  ///
  /// In en, this message translates to:
  /// **'A video is not a course. The movements only stick once you have done them yourself.'**
  String get firstAidVideoNotACourse;

  /// No description provided for @firstAidVideoPackTitle.
  ///
  /// In en, this message translates to:
  /// **'Video pack'**
  String get firstAidVideoPackTitle;

  /// No description provided for @firstAidVideoPackWhy.
  ///
  /// In en, this message translates to:
  /// **'The guides need no video: the text, the figures and the drawings are complete and always there. Videos are an extra for the evening you sit down to learn the movements properly — and they are a separate download, because ten films weigh more than the whole app.'**
  String get firstAidVideoPackWhy;

  /// No description provided for @firstAidVideoPackWhereTitle.
  ///
  /// In en, this message translates to:
  /// **'Where to get one'**
  String get firstAidVideoPackWhereTitle;

  /// No description provided for @firstAidVideoPackWhereBody.
  ///
  /// In en, this message translates to:
  /// **'There are no ready-made packs, and this app points at none. Every usable German first aid video is somebody’s copyright — the aid organisations’ material entirely. Freely licensed material exists mainly on Wikimedia Commons, but little of it: on 22 September 2026 the category “Videos of cardiopulmonary resuscitation” held eight files, mostly not in German, one of them a dog being resuscitated. Each licence is on its own file page and has to be checked one by one.'**
  String get firstAidVideoPackWhereBody;

  /// No description provided for @firstAidVideoPackWhereHow.
  ///
  /// In en, this message translates to:
  /// **'To build your own pack, see docs/erste-hilfe.md in the source. The credit and licence of each clip are shown under the video later.'**
  String get firstAidVideoPackWhereHow;

  /// No description provided for @firstAidVideoPackFromNetwork.
  ///
  /// In en, this message translates to:
  /// **'Over the network'**
  String get firstAidVideoPackFromNetwork;

  /// No description provided for @firstAidVideoPackUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Address of the pack description'**
  String get firstAidVideoPackUrlLabel;

  /// No description provided for @firstAidVideoPackUrlHelper.
  ///
  /// In en, this message translates to:
  /// **'The address of a paket.json. This app ships none — enter the address where you published your pack.'**
  String get firstAidVideoPackUrlHelper;

  /// No description provided for @firstAidVideoPackFetch.
  ///
  /// In en, this message translates to:
  /// **'Fetch the description'**
  String get firstAidVideoPackFetch;

  /// No description provided for @firstAidVideoPackFromFile.
  ///
  /// In en, this message translates to:
  /// **'From a file'**
  String get firstAidVideoPackFromFile;

  /// No description provided for @firstAidVideoPackFromFileWhy.
  ///
  /// In en, this message translates to:
  /// **'A pack as a zip, from a memory stick or from the shared folder. This is the way that works without a network — that is, in the situation this app is built for.'**
  String get firstAidVideoPackFromFileWhy;

  /// No description provided for @firstAidVideoPackImport.
  ///
  /// In en, this message translates to:
  /// **'Choose a pack file'**
  String get firstAidVideoPackImport;

  /// No description provided for @firstAidVideoPackNone.
  ///
  /// In en, this message translates to:
  /// **'No video pack installed yet.'**
  String get firstAidVideoPackNone;

  /// No description provided for @firstAidVideoPackInstalled.
  ///
  /// In en, this message translates to:
  /// **'{present} of {total} videos present, {size} on disk'**
  String firstAidVideoPackInstalled(int present, int total, String size);

  /// No description provided for @firstAidVideoPackRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete the video pack'**
  String get firstAidVideoPackRemove;

  /// No description provided for @firstAidVideoPackRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The video files and the pack description are removed from the device. The guides themselves are untouched.'**
  String get firstAidVideoPackRemoveBody;

  /// No description provided for @firstAidVideoPackOffer.
  ///
  /// In en, this message translates to:
  /// **'{count} videos, {size} in all'**
  String firstAidVideoPackOffer(int count, String size);

  /// No description provided for @firstAidVideoPackStart.
  ///
  /// In en, this message translates to:
  /// **'Fetch them all'**
  String get firstAidVideoPackStart;

  /// No description provided for @firstAidVideoPackProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} done'**
  String firstAidVideoPackProgress(int done, int total);

  /// No description provided for @firstAidVideoPackDone.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} videos fetched'**
  String firstAidVideoPackDone(int done, int total);

  /// No description provided for @firstAidVideoPackLicenceNote.
  ///
  /// In en, this message translates to:
  /// **'Every video names its author and its licence. Only fetch packs whose films may be passed on.'**
  String get firstAidVideoPackLicenceNote;

  /// No description provided for @firstAidVideoPackBadUrl.
  ///
  /// In en, this message translates to:
  /// **'That is not a complete address.'**
  String get firstAidVideoPackBadUrl;

  /// No description provided for @firstAidVideoPackProblemLine.
  ///
  /// In en, this message translates to:
  /// **'{title}: {problem}'**
  String firstAidVideoPackProblemLine(String title, String problem);

  /// No description provided for @firstAidPackProblemNotAPack.
  ///
  /// In en, this message translates to:
  /// **'That is not a pack description.'**
  String get firstAidPackProblemNotAPack;

  /// No description provided for @firstAidPackProblemNewerFormat.
  ///
  /// In en, this message translates to:
  /// **'This pack needs a newer version of the app.'**
  String get firstAidPackProblemNewerFormat;

  /// No description provided for @firstAidPackProblemNoVideos.
  ///
  /// In en, this message translates to:
  /// **'The pack description lists no videos.'**
  String get firstAidPackProblemNoVideos;

  /// No description provided for @firstAidPackProblemUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The address could not be reached.'**
  String get firstAidPackProblemUnreachable;

  /// No description provided for @firstAidPackProblemServerError.
  ///
  /// In en, this message translates to:
  /// **'The server answered with an error.'**
  String get firstAidPackProblemServerError;

  /// No description provided for @firstAidPackProblemNoAddress.
  ///
  /// In en, this message translates to:
  /// **'The pack gives no address for this video.'**
  String get firstAidPackProblemNoAddress;

  /// No description provided for @firstAidPackProblemFileMissing.
  ///
  /// In en, this message translates to:
  /// **'The file is not there.'**
  String get firstAidPackProblemFileMissing;

  /// No description provided for @firstAidPackProblemWrongSize.
  ///
  /// In en, this message translates to:
  /// **'The file is not the size the pack states.'**
  String get firstAidPackProblemWrongSize;

  /// No description provided for @firstAidPackProblemChecksum.
  ///
  /// In en, this message translates to:
  /// **'The file does not match its checksum.'**
  String get firstAidPackProblemChecksum;

  /// No description provided for @firstAidVideoPackClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get firstAidVideoPackClose;

  /// No description provided for @pacerTitle.
  ///
  /// In en, this message translates to:
  /// **'Pacer'**
  String get pacerTitle;

  /// No description provided for @pacerStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get pacerStart;

  /// No description provided for @pacerStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get pacerStop;

  /// No description provided for @pacerIdle.
  ///
  /// In en, this message translates to:
  /// **'Sets the beat for chest compressions — as a tone, as a flash and, on a phone, as a vibration. The screen stays on while it runs.'**
  String get pacerIdle;

  /// No description provided for @pacerElapsed.
  ///
  /// In en, this message translates to:
  /// **'Running {time}'**
  String pacerElapsed(String time);

  /// No description provided for @pacerDepth.
  ///
  /// In en, this message translates to:
  /// **'5–6 cm deep · vertically from above · let the chest come all the way back up'**
  String get pacerDepth;

  /// No description provided for @pacerNoSound.
  ///
  /// In en, this message translates to:
  /// **'No sound on this device. The beat keeps flashing.'**
  String get pacerNoSound;

  /// No description provided for @pacerPerMinute.
  ///
  /// In en, this message translates to:
  /// **'{rate}/min'**
  String pacerPerMinute(int rate);

  /// No description provided for @pacerOfCycle.
  ///
  /// In en, this message translates to:
  /// **'of {total} · round {cycle}'**
  String pacerOfCycle(int total, int cycle);

  /// No description provided for @pacerBreathe.
  ///
  /// In en, this message translates to:
  /// **'Now 2 breaths'**
  String get pacerBreathe;

  /// No description provided for @pacerBreatheHint.
  ///
  /// In en, this message translates to:
  /// **'Tap when you are done'**
  String get pacerBreatheHint;

  /// No description provided for @pacerSwapNow.
  ///
  /// In en, this message translates to:
  /// **'Swap over if there are two of you'**
  String get pacerSwapNow;

  /// No description provided for @pacerPushOnly.
  ///
  /// In en, this message translates to:
  /// **'Push without stopping'**
  String get pacerPushOnly;

  /// No description provided for @pacerPushOnlyShort.
  ///
  /// In en, this message translates to:
  /// **'Push only'**
  String get pacerPushOnlyShort;

  /// No description provided for @warningSituationMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning situation map'**
  String get warningSituationMapTitle;

  /// No description provided for @warningSituationMapEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no active warnings for this selection.'**
  String get warningSituationMapEmpty;

  /// No description provided for @warningSituationMapEmptyWeather.
  ///
  /// In en, this message translates to:
  /// **'There are no active weather warnings for this selection.'**
  String get warningSituationMapEmptyWeather;

  /// No description provided for @warningSituationMapEmptyVma.
  ///
  /// In en, this message translates to:
  /// **'There are no active weather warnings or VMA for this selection.'**
  String get warningSituationMapEmptyVma;

  /// No description provided for @warningSituationMapNoGeometry.
  ///
  /// In en, this message translates to:
  /// **'The active warnings do not include map areas. Their complete guidance remains available offline in the warning list.'**
  String get warningSituationMapNoGeometry;

  /// No description provided for @warningSituationMapFailed.
  ///
  /// In en, this message translates to:
  /// **'The stored warning situation could not be read.'**
  String get warningSituationMapFailed;

  /// No description provided for @warningSituationMapTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to see what applies at a spot.'**
  String get warningSituationMapTapHint;

  /// No description provided for @warningSituationMapAtPoint.
  ///
  /// In en, this message translates to:
  /// **'At this spot'**
  String get warningSituationMapAtPoint;

  /// No description provided for @warningSituationMapNothingHere.
  ///
  /// In en, this message translates to:
  /// **'None of the areas shown covers this spot.'**
  String get warningSituationMapNothingHere;

  /// No description provided for @knowledgeApolloPackagesTitle.
  ///
  /// In en, this message translates to:
  /// **'APOLLO package status'**
  String get knowledgeApolloPackagesTitle;

  /// No description provided for @knowledgeApolloPackageSummary.
  ///
  /// In en, this message translates to:
  /// **'{installed} of {total} recommended sources available'**
  String knowledgeApolloPackageSummary(int installed, int total);

  /// No description provided for @knowledgeApolloPackageInstalled.
  ///
  /// In en, this message translates to:
  /// **'Downloaded and registered in the library'**
  String get knowledgeApolloPackageInstalled;

  /// No description provided for @knowledgeApolloPackageMissing.
  ///
  /// In en, this message translates to:
  /// **'Not yet in the library'**
  String get knowledgeApolloPackageMissing;

  /// No description provided for @readinessEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment and batteries checked'**
  String get readinessEquipment;

  /// No description provided for @readinessEquipmentOff.
  ///
  /// In en, this message translates to:
  /// **'The check routine is switched off'**
  String get readinessEquipmentOff;

  /// No description provided for @readinessEquipmentNotChecked.
  ///
  /// In en, this message translates to:
  /// **'No check has been confirmed yet'**
  String get readinessEquipmentNotChecked;

  /// No description provided for @readinessEquipmentDue.
  ///
  /// In en, this message translates to:
  /// **'A check is due'**
  String get readinessEquipmentDue;

  /// No description provided for @readinessEquipmentChecked.
  ///
  /// In en, this message translates to:
  /// **'A check was confirmed within the chosen interval'**
  String get readinessEquipmentChecked;

  /// No description provided for @transferNearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Devices on the local network'**
  String get transferNearbyTitle;

  /// No description provided for @transferNearbyHint.
  ///
  /// In en, this message translates to:
  /// **'Only random, short-lived availability signals are searched for. Select a device, then scan its visible QR code; nothing is transferred without that code.'**
  String get transferNearbyHint;

  /// No description provided for @transferNearbyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transfer-ready PreppSuite device has been found on this network yet.'**
  String get transferNearbyEmpty;

  /// No description provided for @transferNearbyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Device discovery is not available on this network right now. You can still scan the QR code directly.'**
  String get transferNearbyUnavailable;

  /// No description provided for @transferNearbyDevice.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite device ready'**
  String get transferNearbyDevice;

  /// No description provided for @transferNearbyScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan this device\'s QR code for the secure handover'**
  String get transferNearbyScanHint;

  /// No description provided for @settingsRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'Label (optional)'**
  String get settingsRegionLabel;

  /// No description provided for @settingsRegionLabelHelper.
  ///
  /// In en, this message translates to:
  /// **'For example home, work or a relative.'**
  String get settingsRegionLabelHelper;

  /// No description provided for @knowledgeCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your knowledge'**
  String get knowledgeCheckTitle;

  /// No description provided for @knowledgeCheckIntro.
  ///
  /// In en, this message translates to:
  /// **'First aid goes quiet without telling you. A few questions show what still holds — and what does not.'**
  String get knowledgeCheckIntro;

  /// No description provided for @knowledgeCheckProgress.
  ///
  /// In en, this message translates to:
  /// **'Question {number} of {total}'**
  String knowledgeCheckProgress(int number, int total);

  /// No description provided for @knowledgeCheckRight.
  ///
  /// In en, this message translates to:
  /// **'Right.'**
  String get knowledgeCheckRight;

  /// No description provided for @knowledgeCheckWrong.
  ///
  /// In en, this message translates to:
  /// **'Not quite.'**
  String get knowledgeCheckWrong;

  /// No description provided for @knowledgeCheckReadGuide.
  ///
  /// In en, this message translates to:
  /// **'Read the guide'**
  String get knowledgeCheckReadGuide;

  /// No description provided for @knowledgeCheckNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get knowledgeCheckNext;

  /// No description provided for @knowledgeCheckFinish.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get knowledgeCheckFinish;

  /// No description provided for @knowledgeCheckResult.
  ///
  /// In en, this message translates to:
  /// **'{right} of {total} right.'**
  String knowledgeCheckResult(int right, int total);

  /// No description provided for @knowledgeCheckHeld.
  ///
  /// In en, this message translates to:
  /// **'{held} of {total} questions hold.'**
  String knowledgeCheckHeld(int held, int total);

  /// No description provided for @knowledgeCheckComeBack.
  ///
  /// In en, this message translates to:
  /// **'Come back in a few months. Not tomorrow — that is not what this is for.'**
  String get knowledgeCheckComeBack;

  /// No description provided for @knowledgeCheckReview.
  ///
  /// In en, this message translates to:
  /// **'Worth reading again'**
  String get knowledgeCheckReview;

  /// No description provided for @knowledgeCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Another round'**
  String get knowledgeCheckAgain;

  /// No description provided for @mapPlacesImport.
  ///
  /// In en, this message translates to:
  /// **'Read places in'**
  String get mapPlacesImport;

  /// No description provided for @mapPlacesExport.
  ///
  /// In en, this message translates to:
  /// **'Hand places over'**
  String get mapPlacesExport;

  /// No description provided for @mapPlacesExportGpx.
  ///
  /// In en, this message translates to:
  /// **'Hand over as GPX'**
  String get mapPlacesExportGpx;

  /// No description provided for @mapPlacesExportKml.
  ///
  /// In en, this message translates to:
  /// **'Hand over as KML'**
  String get mapPlacesExportKml;

  /// No description provided for @mapPlacesExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be written.'**
  String get mapPlacesExportFailed;

  /// No description provided for @mapPlacesImportNothing.
  ///
  /// In en, this message translates to:
  /// **'There is no place in this file that the app can read.'**
  String get mapPlacesImportNothing;

  /// No description provided for @mapPlacesImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Every place was already here.} =1{One place was added.} other{{count} places were added.}}'**
  String mapPlacesImported(int count);

  /// No description provided for @mapPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'My places'**
  String get mapPlacesTitle;

  /// No description provided for @mapPlacesFileName.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-places'**
  String get mapPlacesFileName;

  /// No description provided for @mapPlacesIntro.
  ///
  /// In en, this message translates to:
  /// **'Personal places appear as markers on the map. They stay on this device only.'**
  String get mapPlacesIntro;

  /// No description provided for @mapPlacesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No personal places yet. Save meeting points, distribution points, or important supplies.'**
  String get mapPlacesEmpty;

  /// No description provided for @mapPlaceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add place'**
  String get mapPlaceAdd;

  /// No description provided for @mapPlaceEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get mapPlaceEdit;

  /// No description provided for @mapPlacePrivacy.
  ///
  /// In en, this message translates to:
  /// **'These location details stay local to this device and are not shared with the household.'**
  String get mapPlacePrivacy;

  /// No description provided for @mapPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get mapPlaceLabel;

  /// No description provided for @mapPlaceLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get mapPlaceLatitude;

  /// No description provided for @mapPlaceLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get mapPlaceLongitude;

  /// No description provided for @mapPlaceNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get mapPlaceNote;

  /// No description provided for @mapPlaceNoteHint.
  ///
  /// In en, this message translates to:
  /// **'For example access, supplies, or meeting time'**
  String get mapPlaceNoteHint;

  /// No description provided for @mapPlaceCoordinatesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a label and valid coordinates.'**
  String get mapPlaceCoordinatesInvalid;

  /// No description provided for @mapPlaceDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove “{label}”?'**
  String mapPlaceDeleteConfirm(Object label);

  /// No description provided for @drillsLastCompleted.
  ///
  /// In en, this message translates to:
  /// **'last completed: {date}'**
  String drillsLastCompleted(String date);

  /// No description provided for @hubTitle.
  ///
  /// In en, this message translates to:
  /// **'Crisis organisation'**
  String get hubTitle;

  /// No description provided for @hubPrivacyNote.
  ///
  /// In en, this message translates to:
  /// **'Everything here stays on this device. If you export an incident log, you decide who receives it.'**
  String get hubPrivacyNote;

  /// No description provided for @hubNotCheckedYet.
  ///
  /// In en, this message translates to:
  /// **'not checked yet'**
  String get hubNotCheckedYet;

  /// No description provided for @hubAutonomyTitle.
  ///
  /// In en, this message translates to:
  /// **'Self-sufficiency'**
  String get hubAutonomyTitle;

  /// No description provided for @hubAutonomyHint.
  ///
  /// In en, this message translates to:
  /// **'Range in days, worked out from your stock and your energy plan. The lowest figure is the next bottleneck.'**
  String get hubAutonomyHint;

  /// No description provided for @hubAutonomyIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Self-sufficiency not yet complete. Open: {resources}.'**
  String hubAutonomyIncomplete(String resources);

  /// No description provided for @hubAutonomyKnownSoFar.
  ///
  /// In en, this message translates to:
  /// **'Of what is known: {days} days, bottleneck {resource}.'**
  String hubAutonomyKnownSoFar(int days, String resource);

  /// No description provided for @hubAutonomyRange.
  ///
  /// In en, this message translates to:
  /// **'{days} days on your own – bottleneck: {resource}'**
  String hubAutonomyRange(int days, String resource);

  /// No description provided for @hubAutonomyOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get hubAutonomyOpen;

  /// No description provided for @hubAutonomyDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String hubAutonomyDays(int days);

  /// No description provided for @hubAutonomyAddByHand.
  ///
  /// In en, this message translates to:
  /// **'Fill in by hand'**
  String get hubAutonomyAddByHand;

  /// No description provided for @hubAutonomyDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Range in days'**
  String get hubAutonomyDialogTitle;

  /// No description provided for @hubAutonomyDialogHint.
  ///
  /// In en, this message translates to:
  /// **'What the app can work out from your stock and energy plan is already on the screen. This is only for what it cannot divide.'**
  String get hubAutonomyDialogHint;

  /// No description provided for @hubAutonomyDaysField.
  ///
  /// In en, this message translates to:
  /// **'{label} – days'**
  String hubAutonomyDaysField(String label);

  /// No description provided for @hubAutonomyFromStock.
  ///
  /// In en, this message translates to:
  /// **'Worked out from your stock'**
  String get hubAutonomyFromStock;

  /// No description provided for @hubAutonomyByHandWith.
  ///
  /// In en, this message translates to:
  /// **'Entered by hand – {reason}'**
  String hubAutonomyByHandWith(String reason);

  /// No description provided for @hubAutonomyNotCounted.
  ///
  /// In en, this message translates to:
  /// **'{count,plural,=1{One entry not counted: {reason}}other{{count} entries not counted: {reason}}}'**
  String hubAutonomyNotCounted(int count, String reason);

  /// No description provided for @hubResourceWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get hubResourceWater;

  /// No description provided for @hubResourceFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get hubResourceFood;

  /// No description provided for @hubResourceMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get hubResourceMedicine;

  /// No description provided for @hubResourceEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy'**
  String get hubResourceEnergy;

  /// No description provided for @hubResourceHygiene.
  ///
  /// In en, this message translates to:
  /// **'Hygiene'**
  String get hubResourceHygiene;

  /// No description provided for @hubGapOnlyByHand.
  ///
  /// In en, this message translates to:
  /// **'the app does not count this'**
  String get hubGapOnlyByHand;

  /// No description provided for @hubGapNoEnergyPlan.
  ///
  /// In en, this message translates to:
  /// **'no energy plan yet'**
  String get hubGapNoEnergyPlan;

  /// No description provided for @hubGapNothingRecorded.
  ///
  /// In en, this message translates to:
  /// **'nothing recorded in your stock yet'**
  String get hubGapNothingRecorded;

  /// No description provided for @hubGapNoLiters.
  ///
  /// In en, this message translates to:
  /// **'not recorded in litres'**
  String get hubGapNoLiters;

  /// No description provided for @hubGapNoCalories.
  ///
  /// In en, this message translates to:
  /// **'without a calorie figure'**
  String get hubGapNoCalories;

  /// No description provided for @hubGapNoDose.
  ///
  /// In en, this message translates to:
  /// **'without a daily dose'**
  String get hubGapNoDose;

  /// No description provided for @hubGapNoDraw.
  ///
  /// In en, this message translates to:
  /// **'nothing draws on it'**
  String get hubGapNoDraw;

  /// No description provided for @hubWaterHygieneTitle.
  ///
  /// In en, this message translates to:
  /// **'Water and hygiene'**
  String get hubWaterHygieneTitle;

  /// No description provided for @hubWaterHygieneHint.
  ///
  /// In en, this message translates to:
  /// **'Plan drinking water, service water, treatment, canister rotation, toilet and waste separately.'**
  String get hubWaterHygieneHint;

  /// No description provided for @hubWaterHygieneLabel.
  ///
  /// In en, this message translates to:
  /// **'Water and hygiene plan'**
  String get hubWaterHygieneLabel;

  /// No description provided for @hubWaterHygieneTemplate.
  ///
  /// In en, this message translates to:
  /// **'Drinking water: …\nService water: …\nSources and treatment: …\nCanister rotation: …\nToilet, waste and cleaning supplies: …'**
  String get hubWaterHygieneTemplate;

  /// No description provided for @hubPowerOutageTitle.
  ///
  /// In en, this message translates to:
  /// **'Power cut plan'**
  String get hubPowerOutageTitle;

  /// No description provided for @hubPowerOutageHint.
  ///
  /// In en, this message translates to:
  /// **'Prepare the start time, the cold chain, charging priorities, light, information and safe warmth.'**
  String get hubPowerOutageHint;

  /// No description provided for @hubPowerOutageTemplate.
  ///
  /// In en, this message translates to:
  /// **'Note the start time. Keep fridge and freezer shut. Write down charging priorities, radio, light, safe warmth and who to contact.'**
  String get hubPowerOutageTemplate;

  /// No description provided for @hubCookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Cooking from stock'**
  String get hubCookingTitle;

  /// No description provided for @hubCookingHint.
  ///
  /// In en, this message translates to:
  /// **'Plan meals around the stock, the water and the fuel they need.'**
  String get hubCookingHint;

  /// No description provided for @hubCookingLabel.
  ///
  /// In en, this message translates to:
  /// **'Cooking-from-stock plan'**
  String get hubCookingLabel;

  /// No description provided for @hubCookingTemplate.
  ///
  /// In en, this message translates to:
  /// **'Dish: …\nIngredients from stock: …\nWater: …\nFuel and cooking time: …\nSafe place to cook: …'**
  String get hubCookingTemplate;

  /// No description provided for @hubCookingRecipes.
  ///
  /// In en, this message translates to:
  /// **'Open offline recipes'**
  String get hubCookingRecipes;

  /// No description provided for @hubRedundancyTitle.
  ///
  /// In en, this message translates to:
  /// **'Second ways'**
  String get hubRedundancyTitle;

  /// No description provided for @hubRedundancyHint.
  ///
  /// In en, this message translates to:
  /// **'Write down a second way to get water, light, cooking, information and communication.'**
  String get hubRedundancyHint;

  /// No description provided for @hubRedundancyTemplate.
  ///
  /// In en, this message translates to:
  /// **'Water: main way / fallback\nLight: main way / fallback\nCooking: main way / fallback\nInformation and communication: main way / fallback'**
  String get hubRedundancyTemplate;

  /// No description provided for @hubClimateRoomTitle.
  ///
  /// In en, this message translates to:
  /// **'Room for cold and heat'**
  String get hubClimateRoomTitle;

  /// No description provided for @hubClimateRoomHint.
  ///
  /// In en, this message translates to:
  /// **'Decide in advance which room to use, what to wear, how to ventilate and how to warm or cool it safely.'**
  String get hubClimateRoomHint;

  /// No description provided for @hubClimateRoomLabel.
  ///
  /// In en, this message translates to:
  /// **'Room for cold and heat'**
  String get hubClimateRoomLabel;

  /// No description provided for @hubClimateRoomTemplate.
  ///
  /// In en, this message translates to:
  /// **'Room: …\nWarmth/cooling: …\nBlankets and clothing: …\nVentilation: …\nCO alarm and safe appliances: …'**
  String get hubClimateRoomTemplate;

  /// No description provided for @hubRadioTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio reception plan'**
  String get hubRadioTitle;

  /// No description provided for @hubRadioHint.
  ///
  /// In en, this message translates to:
  /// **'Write down local FM and DAB stations, the receivers and how they are powered.'**
  String get hubRadioHint;

  /// No description provided for @hubRadioAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a station'**
  String get hubRadioAdd;

  /// No description provided for @hubRadioDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add radio reception'**
  String get hubRadioDialogTitle;

  /// No description provided for @hubRadioStation.
  ///
  /// In en, this message translates to:
  /// **'Station'**
  String get hubRadioStation;

  /// No description provided for @hubRadioBand.
  ///
  /// In en, this message translates to:
  /// **'Band'**
  String get hubRadioBand;

  /// No description provided for @hubRadioBandFm.
  ///
  /// In en, this message translates to:
  /// **'FM'**
  String get hubRadioBandFm;

  /// No description provided for @hubRadioFrequency.
  ///
  /// In en, this message translates to:
  /// **'Frequency or channel'**
  String get hubRadioFrequency;

  /// No description provided for @hubRadioReceiver.
  ///
  /// In en, this message translates to:
  /// **'Receiver'**
  String get hubRadioReceiver;

  /// No description provided for @hubRadioPower.
  ///
  /// In en, this message translates to:
  /// **'Power supply'**
  String get hubRadioPower;

  /// No description provided for @hubRadioDetails.
  ///
  /// In en, this message translates to:
  /// **'{band} · {frequency}\n{receiver} · {power}\nTested: {checked}'**
  String hubRadioDetails(
    String band,
    String frequency,
    String receiver,
    String power,
    String checked,
  );

  /// No description provided for @hubFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency folder'**
  String get hubFolderTitle;

  /// No description provided for @hubFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Keep track of the folder itself — no contents and no personal details.'**
  String get hubFolderHint;

  /// No description provided for @hubFolderLocation.
  ///
  /// In en, this message translates to:
  /// **'Where it is kept'**
  String get hubFolderLocation;

  /// No description provided for @hubFolderLocationHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. a lockable cupboard'**
  String get hubFolderLocationHint;

  /// No description provided for @hubFolderNotSet.
  ///
  /// In en, this message translates to:
  /// **'not set'**
  String get hubFolderNotSet;

  /// No description provided for @hubFolderCopies.
  ///
  /// In en, this message translates to:
  /// **'Copies of important papers are ready'**
  String get hubFolderCopies;

  /// No description provided for @hubFolderTakeAlong.
  ///
  /// In en, this message translates to:
  /// **'Take it when evacuating'**
  String get hubFolderTakeAlong;

  /// No description provided for @hubFolderCheckedToday.
  ///
  /// In en, this message translates to:
  /// **'Checked today'**
  String get hubFolderCheckedToday;

  /// No description provided for @hubCommunicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Communication plan'**
  String get hubCommunicationTitle;

  /// No description provided for @hubCommunicationHint.
  ///
  /// In en, this message translates to:
  /// **'Who is contacted in what order, who coordinates from outside, and short status messages for overloaded networks.'**
  String get hubCommunicationHint;

  /// No description provided for @hubCommunicationTemplate.
  ///
  /// In en, this message translates to:
  /// **'Who is contacted, and in what order? Who coordinates from outside?\n\nTemplate: We are safe. Next contact at …'**
  String get hubCommunicationTemplate;

  /// No description provided for @hubStatusSafe.
  ///
  /// In en, this message translates to:
  /// **'We are safe. Next contact at …'**
  String get hubStatusSafe;

  /// No description provided for @hubStatusHelp.
  ///
  /// In en, this message translates to:
  /// **'We need help with … Meeting point: …'**
  String get hubStatusHelp;

  /// No description provided for @hubSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Support plan'**
  String get hubSupportTitle;

  /// No description provided for @hubSupportHint.
  ///
  /// In en, this message translates to:
  /// **'Personal support, medicines, aids and transport during an evacuation.'**
  String get hubSupportHint;

  /// No description provided for @hubSupportTemplate.
  ///
  /// In en, this message translates to:
  /// **'Only what is needed: the help required, medicines, aids, reliable support and transport.'**
  String get hubSupportTemplate;

  /// No description provided for @hubPetsTitle.
  ///
  /// In en, this message translates to:
  /// **'Pet emergency plan'**
  String get hubPetsTitle;

  /// No description provided for @hubPetsHint.
  ///
  /// In en, this message translates to:
  /// **'Prepare transport, food, medicines, care and somewhere else to stay for the animals.'**
  String get hubPetsHint;

  /// No description provided for @hubPetsTemplate.
  ///
  /// In en, this message translates to:
  /// **'Carrier, supplies, vet, care, pet-friendly accommodation and copies of the papers.'**
  String get hubPetsTemplate;

  /// No description provided for @hubMobilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle and getting about'**
  String get hubMobilityTitle;

  /// No description provided for @hubMobilityHint.
  ///
  /// In en, this message translates to:
  /// **'A kit in the vehicle, a fuel or charge reserve, other ways to travel, and who collects whom.'**
  String get hubMobilityHint;

  /// No description provided for @hubMobilityLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobility plan'**
  String get hubMobilityLabel;

  /// No description provided for @hubMobilityTemplate.
  ///
  /// In en, this message translates to:
  /// **'Vehicle, charge or fuel target, kit, alternative route, public transport and collection.'**
  String get hubMobilityTemplate;

  /// No description provided for @hubUtilitiesTitle.
  ///
  /// In en, this message translates to:
  /// **'Utilities cut off'**
  String get hubUtilitiesTitle;

  /// No description provided for @hubUtilitiesHint.
  ///
  /// In en, this message translates to:
  /// **'Where the shut-offs are, and manual alternatives for power, water, gas, heating and telephony.'**
  String get hubUtilitiesHint;

  /// No description provided for @hubUtilitiesLabel.
  ///
  /// In en, this message translates to:
  /// **'Utilities plan'**
  String get hubUtilitiesLabel;

  /// No description provided for @hubUtilitiesTemplate.
  ///
  /// In en, this message translates to:
  /// **'Shut-off points, who to call, backup power, where to draw water, heating and ways to communicate without contact.'**
  String get hubUtilitiesTemplate;

  /// No description provided for @hubMaintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get hubMaintenanceTitle;

  /// No description provided for @hubMaintenanceHint.
  ///
  /// In en, this message translates to:
  /// **'Check regularly, so the equipment that matters works when it is needed.'**
  String get hubMaintenanceHint;

  /// No description provided for @hubMaintenanceLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {date}'**
  String hubMaintenanceLastChecked(String date);

  /// No description provided for @hubEvacuationTitle.
  ///
  /// In en, this message translates to:
  /// **'Evacuation cards'**
  String get hubEvacuationTitle;

  /// No description provided for @hubEvacuationHint.
  ///
  /// In en, this message translates to:
  /// **'Meeting points and safe routes, written down so they can be read offline.'**
  String get hubEvacuationHint;

  /// No description provided for @hubEvacuationAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a card'**
  String get hubEvacuationAdd;

  /// No description provided for @hubEvacuationRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove card'**
  String get hubEvacuationRemove;

  /// No description provided for @hubEvacuationDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Evacuation card'**
  String get hubEvacuationDialogTitle;

  /// No description provided for @hubEvacuationLabel.
  ///
  /// In en, this message translates to:
  /// **'Name, e.g. Home'**
  String get hubEvacuationLabel;

  /// No description provided for @hubEvacuationStart.
  ///
  /// In en, this message translates to:
  /// **'Starting point'**
  String get hubEvacuationStart;

  /// No description provided for @hubEvacuationDestination.
  ///
  /// In en, this message translates to:
  /// **'Meeting point or destination'**
  String get hubEvacuationDestination;

  /// No description provided for @hubEvacuationRoute.
  ///
  /// In en, this message translates to:
  /// **'Route and alternatives'**
  String get hubEvacuationRoute;

  /// No description provided for @hubEvacuationPlaces.
  ///
  /// In en, this message translates to:
  /// **'Important places on the way'**
  String get hubEvacuationPlaces;

  /// No description provided for @hubEvacuationStartOpen.
  ///
  /// In en, this message translates to:
  /// **'Start not set'**
  String get hubEvacuationStartOpen;

  /// No description provided for @hubEvacuationDestinationOpen.
  ///
  /// In en, this message translates to:
  /// **'Destination not set'**
  String get hubEvacuationDestinationOpen;

  /// No description provided for @hubEvacuationSummary.
  ///
  /// In en, this message translates to:
  /// **'{start} → {destination}\nChecked: {checked}'**
  String hubEvacuationSummary(String start, String destination, String checked);

  /// No description provided for @hubEvacuationStartLine.
  ///
  /// In en, this message translates to:
  /// **'Start: {value}'**
  String hubEvacuationStartLine(String value);

  /// No description provided for @hubEvacuationDestinationLine.
  ///
  /// In en, this message translates to:
  /// **'Destination: {value}'**
  String hubEvacuationDestinationLine(String value);

  /// No description provided for @hubEvacuationPlacesLine.
  ///
  /// In en, this message translates to:
  /// **'Important places'**
  String get hubEvacuationPlacesLine;

  /// No description provided for @hubEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'Incident log'**
  String get hubEventsTitle;

  /// No description provided for @hubEventsHint.
  ///
  /// In en, this message translates to:
  /// **'Record observations and what was done, with the time, and export them as a PDF if needed.'**
  String get hubEventsHint;

  /// No description provided for @hubEventsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add an entry'**
  String get hubEventsAdd;

  /// No description provided for @hubEventsExport.
  ///
  /// In en, this message translates to:
  /// **'Export as PDF'**
  String get hubEventsExport;

  /// No description provided for @hubEventsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Record an incident'**
  String get hubEventsDialogTitle;

  /// No description provided for @hubEventsKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get hubEventsKind;

  /// No description provided for @hubEventsKindHint.
  ///
  /// In en, this message translates to:
  /// **'Incident'**
  String get hubEventsKindHint;

  /// No description provided for @hubEventsNote.
  ///
  /// In en, this message translates to:
  /// **'Observation or damage'**
  String get hubEventsNote;

  /// No description provided for @hubEventsAction.
  ///
  /// In en, this message translates to:
  /// **'What was done'**
  String get hubEventsAction;

  /// No description provided for @hubEventsObservationLine.
  ///
  /// In en, this message translates to:
  /// **'Observation: {text}'**
  String hubEventsObservationLine(String text);

  /// No description provided for @hubEventsActionLine.
  ///
  /// In en, this message translates to:
  /// **'Action: {text}'**
  String hubEventsActionLine(String text);

  /// No description provided for @hubEventsPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite – incident log'**
  String get hubEventsPdfTitle;

  /// No description provided for @hubEventsPdfFile.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-incident-log.pdf'**
  String get hubEventsPdfFile;

  /// No description provided for @hubActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'What to do, and when'**
  String get hubActionsTitle;

  /// No description provided for @hubActionsHint.
  ///
  /// In en, this message translates to:
  /// **'Preparation by how much warning there is: right now, within 48 hours, and several days ahead.'**
  String get hubActionsHint;

  /// No description provided for @hubActionNowTitle.
  ///
  /// In en, this message translates to:
  /// **'Right now'**
  String get hubActionNowTitle;

  /// No description provided for @hubActionNowBody.
  ///
  /// In en, this message translates to:
  /// **'Read the official message, keep out of danger, switch the radio on and tell your family briefly.'**
  String get hubActionNowBody;

  /// No description provided for @hubActionTwoDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Within 24–48 hours'**
  String get hubActionTwoDaysTitle;

  /// No description provided for @hubActionTwoDaysBody.
  ///
  /// In en, this message translates to:
  /// **'Check water, stock, medicines, batteries and the vehicle. Get the house and the kit ready.'**
  String get hubActionTwoDaysBody;

  /// No description provided for @hubActionDaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Several days ahead'**
  String get hubActionDaysTitle;

  /// No description provided for @hubActionDaysBody.
  ///
  /// In en, this message translates to:
  /// **'Go over the evacuation card, arrange support, check the pet and utilities plans.'**
  String get hubActionDaysBody;

  /// No description provided for @hubActionDone.
  ///
  /// In en, this message translates to:
  /// **'Done: {date}'**
  String hubActionDone(String date);

  /// No description provided for @hubCrisisTitle.
  ///
  /// In en, this message translates to:
  /// **'Crisis mode and briefing'**
  String get hubCrisisTitle;

  /// No description provided for @hubCrisisHint.
  ///
  /// In en, this message translates to:
  /// **'A larger display throughout the app, and a printable briefing for the household or the kit.'**
  String get hubCrisisHint;

  /// No description provided for @hubCrisisSwitch.
  ///
  /// In en, this message translates to:
  /// **'Crisis mode'**
  String get hubCrisisSwitch;

  /// No description provided for @hubCrisisSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Makes text and controls larger throughout the app and reduces animations – the same switch as in the settings.'**
  String get hubCrisisSwitchHint;

  /// No description provided for @hubBriefingButton.
  ///
  /// In en, this message translates to:
  /// **'Emergency briefing as PDF'**
  String get hubBriefingButton;

  /// No description provided for @hubBriefingPdfTitle.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite – emergency briefing'**
  String get hubBriefingPdfTitle;

  /// No description provided for @hubBriefingCreated.
  ///
  /// In en, this message translates to:
  /// **'Created: {date}'**
  String hubBriefingCreated(String date);

  /// No description provided for @hubBriefingRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio'**
  String get hubBriefingRadio;

  /// No description provided for @hubBriefingRadioLine.
  ///
  /// In en, this message translates to:
  /// **'{station}: {band} {frequency} · {receiver}'**
  String hubBriefingRadioLine(
    String station,
    String band,
    String frequency,
    String receiver,
  );

  /// No description provided for @hubBriefingEvacuation.
  ///
  /// In en, this message translates to:
  /// **'Evacuation'**
  String get hubBriefingEvacuation;

  /// No description provided for @hubBriefingEvacuationLine.
  ///
  /// In en, this message translates to:
  /// **'{label}: {start} -> {destination}'**
  String hubBriefingEvacuationLine(
    String label,
    String start,
    String destination,
  );

  /// No description provided for @hubBriefingPdfFile.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-emergency-briefing.pdf'**
  String get hubBriefingPdfFile;

  /// No description provided for @hubAnalogTitle.
  ///
  /// In en, this message translates to:
  /// **'On paper'**
  String get hubAnalogTitle;

  /// No description provided for @hubAnalogHint.
  ///
  /// In en, this message translates to:
  /// **'Keep printouts, maps, notes and spare keys available without a battery or a network.'**
  String get hubAnalogHint;

  /// No description provided for @hubAnalogTemplate.
  ///
  /// In en, this message translates to:
  /// **'Printed maps, a phone list, instructions, cash, spare keys and where they are kept.'**
  String get hubAnalogTemplate;

  /// No description provided for @hubMutualAidTitle.
  ///
  /// In en, this message translates to:
  /// **'Helping each other'**
  String get hubMutualAidTitle;

  /// No description provided for @hubMutualAidHint.
  ///
  /// In en, this message translates to:
  /// **'Plan skills, equipment and safe ways to get in touch locally. Nothing is published.'**
  String get hubMutualAidHint;

  /// No description provided for @hubMutualAidLabel.
  ///
  /// In en, this message translates to:
  /// **'Help and exchange card'**
  String get hubMutualAidLabel;

  /// No description provided for @hubMutualAidTemplate.
  ///
  /// In en, this message translates to:
  /// **'Your own skills and equipment, the support you need, people you trust, and where to hand things over.'**
  String get hubMutualAidTemplate;

  /// No description provided for @hubPracticeTitle.
  ///
  /// In en, this message translates to:
  /// **'Practice and upkeep'**
  String get hubPracticeTitle;

  /// No description provided for @hubPracticeHint.
  ///
  /// In en, this message translates to:
  /// **'Regularly practise with the water filter, cooking, the radio, the kit and the paper routines.'**
  String get hubPracticeHint;

  /// No description provided for @hubPracticeLabel.
  ///
  /// In en, this message translates to:
  /// **'Practice and upkeep plan'**
  String get hubPracticeLabel;

  /// No description provided for @hubPracticeTemplate.
  ///
  /// In en, this message translates to:
  /// **'Next practice: …\nTest the water filter: …\nCook without power: …\nCheck the radio and the kit: …'**
  String get hubPracticeTemplate;

  /// No description provided for @hubNoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not written down yet.'**
  String get hubNoteEmpty;

  /// No description provided for @hubNoteUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated: {date}'**
  String hubNoteUpdated(String date);

  /// No description provided for @hubNoteCreate.
  ///
  /// In en, this message translates to:
  /// **'Write a plan'**
  String get hubNoteCreate;

  /// No description provided for @hubNoteEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get hubNoteEdit;

  /// No description provided for @hubNoteCopyTemplate.
  ///
  /// In en, this message translates to:
  /// **'Copy template'**
  String get hubNoteCopyTemplate;

  /// No description provided for @hubEntryRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get hubEntryRemove;

  /// No description provided for @hubClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get hubClose;

  /// No description provided for @hubCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get hubCancel;

  /// No description provided for @hubSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get hubSave;

  /// No description provided for @hubDateTime.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time}'**
  String hubDateTime(String date, String time);

  /// No description provided for @hubTaskBatteriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Batteries and power banks'**
  String get hubTaskBatteriesTitle;

  /// No description provided for @hubTaskBatteriesHint.
  ///
  /// In en, this message translates to:
  /// **'Check the charge and the spares'**
  String get hubTaskBatteriesHint;

  /// No description provided for @hubTaskRadioTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio and reception plan'**
  String get hubTaskRadioTitle;

  /// No description provided for @hubTaskRadioHint.
  ///
  /// In en, this message translates to:
  /// **'Test the stations, the aerial and the power supply'**
  String get hubTaskRadioHint;

  /// No description provided for @hubTaskWaterFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Water filter and canisters'**
  String get hubTaskWaterFilterTitle;

  /// No description provided for @hubTaskWaterFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Check the filter, the seals and the stock'**
  String get hubTaskWaterFilterHint;

  /// No description provided for @hubTaskKitTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency kit'**
  String get hubTaskKitTitle;

  /// No description provided for @hubTaskKitHint.
  ///
  /// In en, this message translates to:
  /// **'Check clothing, light and personal needs'**
  String get hubTaskKitHint;

  /// No description provided for @hubTaskMedicineTitle.
  ///
  /// In en, this message translates to:
  /// **'Medicine cabinet'**
  String get hubTaskMedicineTitle;

  /// No description provided for @hubTaskMedicineHint.
  ///
  /// In en, this message translates to:
  /// **'Check expiry dates and personal medicines'**
  String get hubTaskMedicineHint;

  /// No description provided for @hubTaskExtinguisherTitle.
  ///
  /// In en, this message translates to:
  /// **'Extinguisher and smoke alarms'**
  String get hubTaskExtinguisherTitle;

  /// No description provided for @hubTaskExtinguisherHint.
  ///
  /// In en, this message translates to:
  /// **'Check the service date and the batteries'**
  String get hubTaskExtinguisherHint;

  /// No description provided for @hubTaskVehicleTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle and getting about'**
  String get hubTaskVehicleTitle;

  /// No description provided for @hubTaskVehicleHint.
  ///
  /// In en, this message translates to:
  /// **'Check fuel, tyres and alternative routes'**
  String get hubTaskVehicleHint;

  /// No description provided for @hubFolderCheckedTodayWith.
  ///
  /// In en, this message translates to:
  /// **'Checked today · last {date}'**
  String hubFolderCheckedTodayWith(String date);

  /// No description provided for @hubBriefingCommunication.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get hubBriefingCommunication;

  /// No description provided for @hubBriefingSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get hubBriefingSupport;

  /// No description provided for @hubBriefingPets.
  ///
  /// In en, this message translates to:
  /// **'Pets'**
  String get hubBriefingPets;

  /// No description provided for @hubBriefingMobility.
  ///
  /// In en, this message translates to:
  /// **'Getting about'**
  String get hubBriefingMobility;

  /// No description provided for @hubBriefingUtilities.
  ///
  /// In en, this message translates to:
  /// **'Utilities'**
  String get hubBriefingUtilities;

  /// No description provided for @hubBriefingPowerOutage.
  ///
  /// In en, this message translates to:
  /// **'Power cut'**
  String get hubBriefingPowerOutage;

  /// No description provided for @hubBriefingRedundancy.
  ///
  /// In en, this message translates to:
  /// **'Second ways'**
  String get hubBriefingRedundancy;

  /// No description provided for @hubBriefingClimate.
  ///
  /// In en, this message translates to:
  /// **'Cold and heat'**
  String get hubBriefingClimate;

  /// No description provided for @hubRadioPowerExample.
  ///
  /// In en, this message translates to:
  /// **'Batteries'**
  String get hubRadioPowerExample;

  /// No description provided for @hubEventsNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Observation'**
  String get hubEventsNoteHint;

  /// No description provided for @hubEventSummary.
  ///
  /// In en, this message translates to:
  /// **'{when}\n{text}'**
  String hubEventSummary(String when, String text);

  /// No description provided for @hubSituationTitle.
  ///
  /// In en, this message translates to:
  /// **'Something is happening'**
  String get hubSituationTitle;

  /// No description provided for @hubSituationOutage.
  ///
  /// In en, this message translates to:
  /// **'{hours,plural,=0{Power cut, just started}=1{Power cut for an hour}other{Power cut for {hours} hours}}'**
  String hubSituationOutage(int hours);

  /// No description provided for @hubSituationMoreWarnings.
  ///
  /// In en, this message translates to:
  /// **'{count,plural,=1{And one more warning}other{And {count} more warnings}}'**
  String hubSituationMoreWarnings(int count);

  /// No description provided for @hubSituationCrisisMode.
  ///
  /// In en, this message translates to:
  /// **'Switch on crisis mode'**
  String get hubSituationCrisisMode;

  /// No description provided for @hubSituationLog.
  ///
  /// In en, this message translates to:
  /// **'Record it in the log'**
  String get hubSituationLog;

  /// No description provided for @hubSituationOutageKind.
  ///
  /// In en, this message translates to:
  /// **'Power cut'**
  String get hubSituationOutageKind;

  /// No description provided for @hubFolderReportButton.
  ///
  /// In en, this message translates to:
  /// **'Emergency folder as PDF'**
  String get hubFolderReportButton;

  /// No description provided for @hubFolderReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency folder'**
  String get hubFolderReportTitle;

  /// No description provided for @hubFolderReportIntro.
  ///
  /// In en, this message translates to:
  /// **'Print this and keep it away from the home: with relatives, in the vehicle or in the kit. It does not replace the original documents.'**
  String get hubFolderReportIntro;

  /// No description provided for @hubFolderReportFile.
  ///
  /// In en, this message translates to:
  /// **'preppsuite-emergency-folder.pdf'**
  String get hubFolderReportFile;

  /// No description provided for @hubFolderReportRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get hubFolderReportRoute;

  /// No description provided for @hubFolderReportPlaces.
  ///
  /// In en, this message translates to:
  /// **'Important places'**
  String get hubFolderReportPlaces;

  /// No description provided for @hubFolderReportAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Self-sufficiency'**
  String get hubFolderReportAutonomy;

  /// No description provided for @mapWaterTitle.
  ///
  /// In en, this message translates to:
  /// **'Drinking water affected'**
  String get mapWaterTitle;

  /// No description provided for @mapWaterStock.
  ///
  /// In en, this message translates to:
  /// **'Your own drinking water: {value}'**
  String mapWaterStock(String value);

  /// No description provided for @mapWaterStockUnknown.
  ///
  /// In en, this message translates to:
  /// **'How far your own supply reaches is still open: {reason}.'**
  String mapWaterStockUnknown(String reason);

  /// No description provided for @mapWaterNearby.
  ///
  /// In en, this message translates to:
  /// **'Drinking water nearby'**
  String get mapWaterNearby;

  /// No description provided for @mapWaterAdviceNote.
  ///
  /// In en, this message translates to:
  /// **'What to do with the water is in the warning itself. This app publishes no figures of its own on that.'**
  String get mapWaterAdviceNote;

  /// No description provided for @setupChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a household'**
  String get setupChoiceTitle;

  /// No description provided for @setupChoiceIntro.
  ///
  /// In en, this message translates to:
  /// **'Does this household already exist on another device? Then bring it over instead of starting a new one — otherwise you end up with two households side by side that never merge.'**
  String get setupChoiceIntro;

  /// No description provided for @setupChoiceLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'Take over the household on this device'**
  String get setupChoiceLeftTitle;

  /// No description provided for @setupChoiceLeftBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This device still holds 1 entry of a household, changed on {date}.} other{This device still holds {count} entries of a household, last changed on {date}.}} Only its profile is missing. Starting anew leaves them out of sight.'**
  String setupChoiceLeftBody(int count, String date);

  /// No description provided for @setupChoiceNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new household'**
  String get setupChoiceNewTitle;

  /// No description provided for @setupChoiceNewBody.
  ///
  /// In en, this message translates to:
  /// **'The first device. Everything else can be handed over from here later.'**
  String get setupChoiceNewBody;

  /// No description provided for @setupChoiceFolderTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a shared folder'**
  String get setupChoiceFolderTitle;

  /// No description provided for @setupChoiceFolderBody.
  ///
  /// In en, this message translates to:
  /// **'If the household lives in a folder both devices can see — iCloud, Nextcloud, a stick, or a folder some sync app keeps in step — this device joins it and stays up to date by itself.'**
  String get setupChoiceFolderBody;

  /// No description provided for @setupChoiceScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Take it from another device'**
  String get setupChoiceScanTitle;

  /// No description provided for @setupChoiceScanBody.
  ///
  /// In en, this message translates to:
  /// **'The other device shows a QR code and this one reads it. Over the local network the whole household goes across in one go; with no network, as a sequence of images.'**
  String get setupChoiceScanBody;

  /// No description provided for @setupChoiceSafeNote.
  ///
  /// In en, this message translates to:
  /// **'Now is the safest moment for this: this device has no data of its own yet that would have to be re-stamped.'**
  String get setupChoiceSafeNote;

  /// No description provided for @setupChoiceRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from a backup'**
  String get setupChoiceRestoreTitle;

  /// No description provided for @setupChoiceRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'Read a password-protected backup file. The household comes back under the id it had.'**
  String get setupChoiceRestoreBody;

  /// No description provided for @setupRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'{count} records restored.'**
  String setupRestoreDone(int count);

  /// No description provided for @setupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'This file could not be read. Wrong password, or not a PreppSuite backup.'**
  String get setupRestoreFailed;

  /// No description provided for @setupRestoreDefaultName.
  ///
  /// In en, this message translates to:
  /// **'Restored household'**
  String get setupRestoreDefaultName;

  /// No description provided for @setupLeftIntro.
  ///
  /// In en, this message translates to:
  /// **'The entries are still here. The name, the place and the number of people were in the profile and have to be entered again. If the emergency plan or settings are missing afterwards too, a backup brings them back.'**
  String get setupLeftIntro;

  /// No description provided for @setupLeftSubmit.
  ///
  /// In en, this message translates to:
  /// **'Take over household'**
  String get setupLeftSubmit;

  /// No description provided for @setupLeftDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Household with 1 entry taken over.} other{Household with {count} entries taken over.}}'**
  String setupLeftDone(int count);

  /// No description provided for @setupFolderSearching.
  ///
  /// In en, this message translates to:
  /// **'Reading the folder …'**
  String get setupFolderSearching;

  /// No description provided for @setupFolderFound.
  ///
  /// In en, this message translates to:
  /// **'Household found: {name}'**
  String setupFolderFound(String name);

  /// No description provided for @setupFolderFoundSealed.
  ///
  /// In en, this message translates to:
  /// **'This folder holds an encrypted household. This device will join it. It can read the household\'s name only with the passphrase, so the name you enter applies here. The country comes from the folder; region and household size stay with this device.'**
  String get setupFolderFoundSealed;

  /// No description provided for @setupFolderFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This device will join it. Name and country come from the folder; region and household size stay with this device.'**
  String get setupFolderFoundBody;

  /// No description provided for @setupFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no household in this folder yet. A new one will be created and written into it.'**
  String get setupFolderEmpty;

  /// No description provided for @setupFolderOpenHealth.
  ///
  /// In en, this message translates to:
  /// **'Without encryption, emergency cards and medicines in use do not go through the folder. You can switch it on afterwards under Settings → Data and security.'**
  String get setupFolderOpenHealth;

  /// No description provided for @setupScanHint.
  ///
  /// In en, this message translates to:
  /// **'First fill in what belongs to this device. Then read the other device\'s QR code, and the household is taken over.'**
  String get setupScanHint;

  /// No description provided for @setupScanContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to the scan'**
  String get setupScanContinue;

  /// No description provided for @setupJoinFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not join: {reason}'**
  String setupJoinFailed(String reason);

  /// No description provided for @setupDoneFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder connected. The household keeps itself in step from now on.'**
  String get setupDoneFolder;

  /// No description provided for @setupDoneScan.
  ///
  /// In en, this message translates to:
  /// **'Household taken over. {rows, plural, =0{Nothing new was in it.} =1{One entry arrived.} other{{rows} entries arrived.}}'**
  String setupDoneScan(int rows);

  /// No description provided for @setupScanCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled — no household was taken over.'**
  String get setupScanCancelled;

  /// No description provided for @setupAdopted.
  ///
  /// In en, this message translates to:
  /// **'Household “{name}” taken over.'**
  String setupAdopted(String name);

  /// No description provided for @transferAdoptHousehold.
  ///
  /// In en, this message translates to:
  /// **'Take over this code\'s household'**
  String get transferAdoptHousehold;

  /// No description provided for @transferConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Two different households'**
  String get transferConflictTitle;

  /// No description provided for @transferConflictBody.
  ///
  /// In en, this message translates to:
  /// **'This device belongs to “{mine}”, the code belongs to a different household. What happens next cannot be undone: two merged sets of data cannot be separated again.'**
  String transferConflictBody(String mine);

  /// No description provided for @transferConflictMerge.
  ///
  /// In en, this message translates to:
  /// **'Merge them'**
  String get transferConflictMerge;

  /// No description provided for @transferConflictMergeBody.
  ///
  /// In en, this message translates to:
  /// **'{count,plural,=0{This device has nothing to bring and simply joins the other household.}=1{The one entry of its own moves into the other household, and that household\'s data comes here. Nothing is lost.}other{The {count} entries of its own move into the other household, and that household\'s data comes here. Nothing is lost.}}'**
  String transferConflictMergeBody(int count);

  /// No description provided for @transferConflictReplace.
  ///
  /// In en, this message translates to:
  /// **'Discard this device\'s data'**
  String get transferConflictReplace;

  /// No description provided for @transferConflictReplaceBody.
  ///
  /// In en, this message translates to:
  /// **'{count,plural,=0{There are no entries of its own to delete.}=1{The one entry of its own is deleted.}other{The {count} entries of its own are deleted.}} Only the other household remains here afterwards.'**
  String transferConflictReplaceBody(int count);

  /// No description provided for @transferConflictKeep.
  ///
  /// In en, this message translates to:
  /// **'Change nothing'**
  String get transferConflictKeep;

  /// No description provided for @transferConflictKeepBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing is taken over. If the other device should join this one instead, show the code there and read it there.'**
  String get transferConflictKeepBody;

  /// No description provided for @transferConflictCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. Nothing was changed.'**
  String get transferConflictCancelled;

  /// No description provided for @transferConflictReplaced.
  ///
  /// In en, this message translates to:
  /// **'This device\'s data discarded, the other household taken over.'**
  String get transferConflictReplaced;

  /// No description provided for @backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share the backup'**
  String get backupShare;

  /// No description provided for @backupShareHint.
  ///
  /// In en, this message translates to:
  /// **'Hand it to another app — a cloud the file picker cannot reach, for instance. The file is encrypted with your passphrase; whoever gets it without that passphrase can do nothing with it.'**
  String get backupShareHint;

  /// No description provided for @backupShareSubject.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite backup'**
  String get backupShareSubject;

  /// No description provided for @toolsHubTitle.
  ///
  /// In en, this message translates to:
  /// **'Crisis organisation'**
  String get toolsHubTitle;

  /// No description provided for @toolsHubBody.
  ///
  /// In en, this message translates to:
  /// **'Radio, emergency folder, upkeep, evacuation cards and incident log'**
  String get toolsHubBody;

  /// No description provided for @toolsLearnTitle.
  ///
  /// In en, this message translates to:
  /// **'A quick round'**
  String get toolsLearnTitle;

  /// No description provided for @toolsLearnBody.
  ///
  /// In en, this message translates to:
  /// **'Short offline refreshers, alongside the drills and the knowledge archive.'**
  String get toolsLearnBody;

  /// No description provided for @toolsAnswerRight.
  ///
  /// In en, this message translates to:
  /// **'Correct. {explanation}'**
  String toolsAnswerRight(String explanation);

  /// No description provided for @toolsAnswerWrong.
  ///
  /// In en, this message translates to:
  /// **'Have another look: {explanation}'**
  String toolsAnswerWrong(String explanation);

  /// No description provided for @toolsDrillDuration.
  ///
  /// In en, this message translates to:
  /// **'Preparation: {minutes} minutes'**
  String toolsDrillDuration(int minutes);

  /// No description provided for @toolsDrillMeta.
  ///
  /// In en, this message translates to:
  /// **'{duration} · {completed}'**
  String toolsDrillMeta(String duration, String completed);

  /// No description provided for @toolsLessonCommunicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get toolsLessonCommunicationTitle;

  /// No description provided for @toolsLessonCommunicationSummary.
  ///
  /// In en, this message translates to:
  /// **'Take load off the networks and coordinate contacts.'**
  String get toolsLessonCommunicationSummary;

  /// No description provided for @toolsLessonCommunicationQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which way usually works best when the mobile network is overloaded?'**
  String get toolsLessonCommunicationQuestion;

  /// No description provided for @toolsLessonCommunicationAnswerA.
  ///
  /// In en, this message translates to:
  /// **'A long call'**
  String get toolsLessonCommunicationAnswerA;

  /// No description provided for @toolsLessonCommunicationAnswerB.
  ///
  /// In en, this message translates to:
  /// **'A short message naming a time to reply'**
  String get toolsLessonCommunicationAnswerB;

  /// No description provided for @toolsLessonCommunicationAnswerC.
  ///
  /// In en, this message translates to:
  /// **'Redialling over and over'**
  String get toolsLessonCommunicationAnswerC;

  /// No description provided for @toolsLessonCommunicationExplanation.
  ///
  /// In en, this message translates to:
  /// **'Short messages need less network capacity and spare the battery.'**
  String get toolsLessonCommunicationExplanation;

  /// No description provided for @toolsLessonEvacuationTitle.
  ///
  /// In en, this message translates to:
  /// **'Evacuation'**
  String get toolsLessonEvacuationTitle;

  /// No description provided for @toolsLessonEvacuationSummary.
  ///
  /// In en, this message translates to:
  /// **'Keep the plan, the kit and the meeting point ready.'**
  String get toolsLessonEvacuationSummary;

  /// No description provided for @toolsLessonEvacuationQuestion.
  ///
  /// In en, this message translates to:
  /// **'What should be checked before an evacuation?'**
  String get toolsLessonEvacuationQuestion;

  /// No description provided for @toolsLessonEvacuationAnswerA.
  ///
  /// In en, this message translates to:
  /// **'Meeting point, route and the support anyone needs'**
  String get toolsLessonEvacuationAnswerA;

  /// No description provided for @toolsLessonEvacuationAnswerB.
  ///
  /// In en, this message translates to:
  /// **'Only the weather app'**
  String get toolsLessonEvacuationAnswerB;

  /// No description provided for @toolsLessonEvacuationAnswerC.
  ///
  /// In en, this message translates to:
  /// **'Only the fuel gauge'**
  String get toolsLessonEvacuationAnswerC;

  /// No description provided for @toolsLessonEvacuationExplanation.
  ///
  /// In en, this message translates to:
  /// **'A clear meeting point, the route and individual needs prevent stress and bad decisions.'**
  String get toolsLessonEvacuationExplanation;

  /// No description provided for @toolsLessonPowerTitle.
  ///
  /// In en, this message translates to:
  /// **'Power cut'**
  String get toolsLessonPowerTitle;

  /// No description provided for @toolsLessonPowerSummary.
  ///
  /// In en, this message translates to:
  /// **'Secure light, information and energy.'**
  String get toolsLessonPowerSummary;

  /// No description provided for @toolsLessonPowerQuestion.
  ///
  /// In en, this message translates to:
  /// **'What is the battery or wind-up radio for?'**
  String get toolsLessonPowerQuestion;

  /// No description provided for @toolsLessonPowerAnswerA.
  ///
  /// In en, this message translates to:
  /// **'As a replacement for official warnings'**
  String get toolsLessonPowerAnswerA;

  /// No description provided for @toolsLessonPowerAnswerB.
  ///
  /// In en, this message translates to:
  /// **'As an additional channel for information'**
  String get toolsLessonPowerAnswerB;

  /// No description provided for @toolsLessonPowerAnswerC.
  ///
  /// In en, this message translates to:
  /// **'Only for listening to music'**
  String get toolsLessonPowerAnswerC;

  /// No description provided for @toolsLessonPowerExplanation.
  ///
  /// In en, this message translates to:
  /// **'Radio adds to the system\'s warnings and works when the internet does not.'**
  String get toolsLessonPowerExplanation;

  /// No description provided for @toolsDrillPowerTitle.
  ///
  /// In en, this message translates to:
  /// **'72 hours without power'**
  String get toolsDrillPowerTitle;

  /// No description provided for @toolsDrillPowerStepA.
  ///
  /// In en, this message translates to:
  /// **'Put out light, radio and a power bank'**
  String get toolsDrillPowerStepA;

  /// No description provided for @toolsDrillPowerStepB.
  ///
  /// In en, this message translates to:
  /// **'Check water, stove and supplies'**
  String get toolsDrillPowerStepB;

  /// No description provided for @toolsDrillPowerStepC.
  ///
  /// In en, this message translates to:
  /// **'Keep fridge and freezer shut'**
  String get toolsDrillPowerStepC;

  /// No description provided for @toolsDrillEvacuationTitle.
  ///
  /// In en, this message translates to:
  /// **'Evacuation in 15 minutes'**
  String get toolsDrillEvacuationTitle;

  /// No description provided for @toolsDrillEvacuationStepA.
  ///
  /// In en, this message translates to:
  /// **'Pack documents and medicines'**
  String get toolsDrillEvacuationStepA;

  /// No description provided for @toolsDrillEvacuationStepB.
  ///
  /// In en, this message translates to:
  /// **'Check the meeting point and route on the offline map'**
  String get toolsDrillEvacuationStepB;

  /// No description provided for @toolsDrillEvacuationStepC.
  ///
  /// In en, this message translates to:
  /// **'Go over who is in the household and how to reach them'**
  String get toolsDrillEvacuationStepC;

  /// No description provided for @toolsDrillCommunicationTitle.
  ///
  /// In en, this message translates to:
  /// **'Communication is down'**
  String get toolsDrillCommunicationTitle;

  /// No description provided for @toolsDrillCommunicationStepA.
  ///
  /// In en, this message translates to:
  /// **'Check local radio and the warnings'**
  String get toolsDrillCommunicationStepA;

  /// No description provided for @toolsDrillCommunicationStepB.
  ///
  /// In en, this message translates to:
  /// **'Keep nearby contacts and the meeting point at hand'**
  String get toolsDrillCommunicationStepB;

  /// No description provided for @toolsDrillCommunicationStepC.
  ///
  /// In en, this message translates to:
  /// **'Use a radio only on a service you are allowed to use'**
  String get toolsDrillCommunicationStepC;

  /// No description provided for @recipeOnlyInGerman.
  ///
  /// In en, this message translates to:
  /// **'Only available in German'**
  String get recipeOnlyInGerman;

  /// No description provided for @recipeOnlyInEnglish.
  ///
  /// In en, this message translates to:
  /// **'Only available in English'**
  String get recipeOnlyInEnglish;

  /// No description provided for @emergencyMapReady.
  ///
  /// In en, this message translates to:
  /// **'Opened and ready to use'**
  String get emergencyMapReady;

  /// No description provided for @emergencyOfflineMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline map'**
  String get emergencyOfflineMapTitle;

  /// No description provided for @emergencyKnowledgeArchivesTitle.
  ///
  /// In en, this message translates to:
  /// **'Knowledge archives'**
  String get emergencyKnowledgeArchivesTitle;

  /// No description provided for @knowledgeBookmarksTitle.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get knowledgeBookmarksTitle;

  /// No description provided for @emergencyRadioFm.
  ///
  /// In en, this message translates to:
  /// **'FM (VHF)'**
  String get emergencyRadioFm;

  /// No description provided for @emergencyRadioMediumWave.
  ///
  /// In en, this message translates to:
  /// **'Medium wave / AM'**
  String get emergencyRadioMediumWave;

  /// No description provided for @emergencyRadioFreenet.
  ///
  /// In en, this message translates to:
  /// **'Freenet (Germany)'**
  String get emergencyRadioFreenet;

  /// No description provided for @emergencyMapMissing.
  ///
  /// In en, this message translates to:
  /// **'No checked map package yet'**
  String get emergencyMapMissing;

  /// No description provided for @emergencyKnowledgeReady.
  ///
  /// In en, this message translates to:
  /// **'Archive opened and ready to use'**
  String get emergencyKnowledgeReady;

  /// No description provided for @emergencyKnowledgeMissing.
  ///
  /// In en, this message translates to:
  /// **'No checked knowledge archive yet'**
  String get emergencyKnowledgeMissing;

  /// No description provided for @knowledgeNoBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. Open an article and tap the bookmark symbol.'**
  String get knowledgeNoBookmarks;

  /// No description provided for @knowledgeInOpenArchive.
  ///
  /// In en, this message translates to:
  /// **'In the archive that is open'**
  String get knowledgeInOpenArchive;

  /// No description provided for @knowledgeOpenArchiveFirst.
  ///
  /// In en, this message translates to:
  /// **'Open the archive in the library first'**
  String get knowledgeOpenArchiveFirst;

  /// No description provided for @radioCbCallingChannel.
  ///
  /// In en, this message translates to:
  /// **'The usual calling and distress channel on CB radio.'**
  String get radioCbCallingChannel;

  /// No description provided for @radioCbRoadChannel.
  ///
  /// In en, this message translates to:
  /// **'A channel widely used on the road and by lorry drivers.'**
  String get radioCbRoadChannel;

  /// No description provided for @caloriesPer100Label.
  ///
  /// In en, this message translates to:
  /// **'Calories per {basis} (kcal, optional)'**
  String caloriesPer100Label(String basis);

  /// No description provided for @caloriesPer100Implausible.
  ///
  /// In en, this message translates to:
  /// **'No food has more than {limit} kcal per {basis}. Is this the figure for the whole package?'**
  String caloriesPer100Implausible(int limit, String basis);

  /// No description provided for @unitInfoAction.
  ///
  /// In en, this message translates to:
  /// **'Why a measure?'**
  String get unitInfoAction;

  /// No description provided for @unitInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'Why g, kg, ml or l?'**
  String get unitInfoTitle;

  /// No description provided for @unitInfoWhy.
  ///
  /// In en, this message translates to:
  /// **'Nutrition is printed on every packet per 100 g or per 100 ml. A stock only becomes a day’s ration if the amount can be said in grams too — and what six tins weigh is on the tin, not in this app.'**
  String get unitInfoWhy;

  /// No description provided for @unitInfoAccepted.
  ///
  /// In en, this message translates to:
  /// **'These with one tap, and spelled out works as well: gram, kilo, millilitre, litre.'**
  String get unitInfoAccepted;

  /// No description provided for @unitInfoExempt.
  ///
  /// In en, this message translates to:
  /// **'This applies to food and water only. Medicines are still counted in tablets, or the reach per daily dose stops adding up; tools are counted in pieces.'**
  String get unitInfoExempt;

  /// No description provided for @unitInfoKept.
  ///
  /// In en, this message translates to:
  /// **'A stock counted in tins or jars is left exactly as it is. It simply stays out of the supply calculator until the unit names a measure.'**
  String get unitInfoKept;

  /// No description provided for @unitMeasureRequired.
  ///
  /// In en, this message translates to:
  /// **'This needs a measure: g, kg, ml or l.'**
  String get unitMeasureRequired;

  /// No description provided for @nutritionPer100Label.
  ///
  /// In en, this message translates to:
  /// **'{nutrient} per {basis}'**
  String nutritionPer100Label(String nutrient, String basis);

  /// No description provided for @nutrientPer100Implausible.
  ///
  /// In en, this message translates to:
  /// **'{basis} holds at most {limit} g.'**
  String nutrientPer100Implausible(int limit, String basis);

  /// No description provided for @nutrientsSumPer100Implausible.
  ///
  /// In en, this message translates to:
  /// **'More than {limit} g per {basis} together.'**
  String nutrientsSumPer100Implausible(int limit, String basis);

  /// No description provided for @foodWithoutMeasureTitle.
  ///
  /// In en, this message translates to:
  /// **'Not counted: a unit with no measure'**
  String get foodWithoutMeasureTitle;

  /// No description provided for @foodWithoutMeasureBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One food is} other{{count} foods are}} counted in a unit no label can be applied to — a tin, a jar. {count, plural, =1{It does} other{They do}} not count towards the supply calculator until the unit is g, kg, ml or l.'**
  String foodWithoutMeasureBody(int count);

  /// No description provided for @transferInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The connection was made but the transfer did not finish. Keep both devices awake and try again — with a lot of photos it takes a moment.'**
  String get transferInterrupted;

  /// No description provided for @transferHostFailed.
  ///
  /// In en, this message translates to:
  /// **'The other device could not finish the handover. Its screen says why.'**
  String get transferHostFailed;

  /// No description provided for @transferHandoverBroken.
  ///
  /// In en, this message translates to:
  /// **'The handover could not be read. Open the code on the other device again and film it once more.'**
  String get transferHandoverBroken;

  /// No description provided for @transferHandoverFailedHere.
  ///
  /// In en, this message translates to:
  /// **'Handover not completed. {reason}'**
  String transferHandoverFailedHere(String reason);

  /// No description provided for @transferLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last read: frame {frame}'**
  String transferLastSeen(int frame);

  /// No description provided for @transferLastSeenMixed.
  ///
  /// In en, this message translates to:
  /// **'Last read: frame {frame} · {discarded} frames belonged to a different transfer'**
  String transferLastSeenMixed(int frame, int discarded);

  /// No description provided for @operationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Situation now'**
  String get operationsTitle;

  /// No description provided for @operationsWarning.
  ///
  /// In en, this message translates to:
  /// **'Active warning for your places'**
  String get operationsWarning;

  /// No description provided for @operationsQuiet.
  ///
  /// In en, this message translates to:
  /// **'No official warning for your places'**
  String get operationsQuiet;

  /// No description provided for @operationsQuietWeather.
  ///
  /// In en, this message translates to:
  /// **'No weather warning for your country'**
  String get operationsQuietWeather;

  /// No description provided for @operationsQuietVma.
  ///
  /// In en, this message translates to:
  /// **'No weather warning and no VMA for your region'**
  String get operationsQuietVma;

  /// No description provided for @operationsOpenWarnings.
  ///
  /// In en, this message translates to:
  /// **'Check warnings'**
  String get operationsOpenWarnings;

  /// No description provided for @operationsOpenReadiness.
  ///
  /// In en, this message translates to:
  /// **'Open readiness'**
  String get operationsOpenReadiness;

  /// No description provided for @operationsOpenInventory.
  ///
  /// In en, this message translates to:
  /// **'Open inventory'**
  String get operationsOpenInventory;

  /// No description provided for @operationsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get operationsOpenSettings;

  /// No description provided for @operationsNextTask.
  ///
  /// In en, this message translates to:
  /// **'Next: {task}'**
  String operationsNextTask(String task);

  /// No description provided for @operationsChargeDue.
  ///
  /// In en, this message translates to:
  /// **'Check batteries and equipment'**
  String get operationsChargeDue;

  /// No description provided for @operationsInventoryMissing.
  ///
  /// In en, this message translates to:
  /// **'Set up supplies'**
  String get operationsInventoryMissing;

  /// No description provided for @operationsInventoryAttention.
  ///
  /// In en, this message translates to:
  /// **'Replace what has expired or run low'**
  String get operationsInventoryAttention;

  /// No description provided for @operationsSupplyShort.
  ///
  /// In en, this message translates to:
  /// **'Stock up to {days} days'**
  String operationsSupplyShort(int days);

  /// No description provided for @operationsSupplyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Enter water and food with their amounts'**
  String get operationsSupplyUnknown;

  /// No description provided for @operationsReady.
  ///
  /// In en, this message translates to:
  /// **'Core preparation is in place – check details when needed'**
  String get operationsReady;

  /// No description provided for @followedPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'My warning places'**
  String get followedPlacesTitle;

  /// No description provided for @followedPlacesIntro.
  ///
  /// In en, this message translates to:
  /// **'Warnings for home and other important regions. Labels for additional places stay on this device.'**
  String get followedPlacesIntro;

  /// No description provided for @followedPlacesPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary place'**
  String get followedPlacesPrimary;

  /// No description provided for @followedPlacesAdditional.
  ///
  /// In en, this message translates to:
  /// **'Additional places'**
  String get followedPlacesAdditional;

  /// No description provided for @followedPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 additional place} other{{count} additional places}}'**
  String followedPlacesCount(int count);

  /// No description provided for @followedPlacesOpen.
  ///
  /// In en, this message translates to:
  /// **'Manage warning places'**
  String get followedPlacesOpen;

  /// No description provided for @householdPlanShareSafety.
  ///
  /// In en, this message translates to:
  /// **'Share safety message'**
  String get householdPlanShareSafety;

  /// No description provided for @householdPlanSafetyMessage.
  ///
  /// In en, this message translates to:
  /// **'We are safe.\\nMeeting point: {meetingPoint}\\nNext update: …'**
  String householdPlanSafetyMessage(String meetingPoint);

  /// No description provided for @toolsDrillEquipmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Check batteries and equipment'**
  String get toolsDrillEquipmentTitle;

  /// No description provided for @toolsDrillEquipmentStepA.
  ///
  /// In en, this message translates to:
  /// **'Charge and label power banks, lights and spare batteries'**
  String get toolsDrillEquipmentStepA;

  /// No description provided for @toolsDrillEquipmentStepB.
  ///
  /// In en, this message translates to:
  /// **'Test radio, chargers and cables from mains or a power bank'**
  String get toolsDrillEquipmentStepB;

  /// No description provided for @toolsDrillEquipmentStepC.
  ///
  /// In en, this message translates to:
  /// **'Set the due date for the next check'**
  String get toolsDrillEquipmentStepC;

  /// No description provided for @toolsDrillRadioTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio and information check'**
  String get toolsDrillRadioTitle;

  /// No description provided for @toolsDrillRadioStepA.
  ///
  /// In en, this message translates to:
  /// **'Check batteries, antenna and reception on the radio'**
  String get toolsDrillRadioStepA;

  /// No description provided for @toolsDrillRadioStepB.
  ///
  /// In en, this message translates to:
  /// **'Write down local stations, warning channels and agreed frequencies'**
  String get toolsDrillRadioStepB;

  /// No description provided for @toolsDrillRadioStepC.
  ///
  /// In en, this message translates to:
  /// **'Only transmit in an authorised radio service and record a short reception check'**
  String get toolsDrillRadioStepC;

  /// No description provided for @operationsWarningDetail.
  ///
  /// In en, this message translates to:
  /// **'Open details, affected areas and recommended actions'**
  String get operationsWarningDetail;

  /// No description provided for @navGroupNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get navGroupNow;

  /// No description provided for @navGroupPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare'**
  String get navGroupPrepare;

  /// No description provided for @navGroupOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get navGroupOffline;

  /// No description provided for @navGroupProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile and settings'**
  String get navGroupProfile;

  /// No description provided for @emergencyCardCareTitle.
  ///
  /// In en, this message translates to:
  /// **'Support and dependencies'**
  String get emergencyCardCareTitle;

  /// No description provided for @emergencyCardCareHint.
  ///
  /// In en, this message translates to:
  /// **'For power needs, assistive devices, care or transport, write a short concrete note here, for example “wheelchair – spare battery in hall; transport: …”. This information is sensitive.'**
  String get emergencyCardCareHint;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'The share sheet could not be opened.'**
  String get shareFailed;

  /// No description provided for @householdPlanSafetyHint.
  ///
  /// In en, this message translates to:
  /// **'Adjust the message and the time of the next update before sharing.'**
  String get householdPlanSafetyHint;

  /// No description provided for @hubResilienceTitle.
  ///
  /// In en, this message translates to:
  /// **'Warning paths and network'**
  String get hubResilienceTitle;

  /// No description provided for @hubResilienceHint.
  ///
  /// In en, this message translates to:
  /// **'Prepare warning channels, personal support, sources, learning and nearby help locally.'**
  String get hubResilienceHint;

  /// No description provided for @resilienceWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Check warning paths'**
  String get resilienceWarningTitle;

  /// No description provided for @resilienceWarningHint.
  ///
  /// In en, this message translates to:
  /// **'Mark a route successful only after it has actually been tested on this device or in the household.'**
  String get resilienceWarningHint;

  /// No description provided for @resilienceWarningNina.
  ///
  /// In en, this message translates to:
  /// **'NINA warning app set up and tested'**
  String get resilienceWarningNina;

  /// No description provided for @resilienceWarningCell.
  ///
  /// In en, this message translates to:
  /// **'Cell Broadcast checked on this device'**
  String get resilienceWarningCell;

  /// No description provided for @resilienceWarningSiren.
  ///
  /// In en, this message translates to:
  /// **'Siren or municipal warning route clarified'**
  String get resilienceWarningSiren;

  /// No description provided for @resilienceWarningRadio.
  ///
  /// In en, this message translates to:
  /// **'Radio and local warning station tested'**
  String get resilienceWarningRadio;

  /// No description provided for @resilienceSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal support'**
  String get resilienceSupportTitle;

  /// No description provided for @resilienceSupportHint.
  ///
  /// In en, this message translates to:
  /// **'Optional plan for dependencies during an outage or evacuation. Do not store a medical diagnosis.'**
  String get resilienceSupportHint;

  /// No description provided for @resilienceSupportPower.
  ///
  /// In en, this message translates to:
  /// **'Power-dependent aids and backup power reviewed'**
  String get resilienceSupportPower;

  /// No description provided for @resilienceSupportEvacuation.
  ///
  /// In en, this message translates to:
  /// **'Help leaving the home clarified'**
  String get resilienceSupportEvacuation;

  /// No description provided for @resilienceSupportTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport or pickup arranged'**
  String get resilienceSupportTransport;

  /// No description provided for @resilienceSupportMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medication plan and supply reviewed'**
  String get resilienceSupportMedicine;

  /// No description provided for @resilienceSupportAssistance.
  ///
  /// In en, this message translates to:
  /// **'Care, assistance or animal needs clarified'**
  String get resilienceSupportAssistance;

  /// No description provided for @resilienceSupportNote.
  ///
  /// In en, this message translates to:
  /// **'Short personal plan'**
  String get resilienceSupportNote;

  /// No description provided for @resilienceSourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Source compass'**
  String get resilienceSourcesTitle;

  /// No description provided for @resilienceSourcesHint.
  ///
  /// In en, this message translates to:
  /// **'Only record sources whose information you verify yourself. Always add a route without internet.'**
  String get resilienceSourcesHint;

  /// No description provided for @resilienceSourcesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local source recorded yet.'**
  String get resilienceSourcesEmpty;

  /// No description provided for @resilienceSourceAdd.
  ///
  /// In en, this message translates to:
  /// **'Add source'**
  String get resilienceSourceAdd;

  /// No description provided for @resilienceSourceRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove source \"{label}\"'**
  String resilienceSourceRemove(String label);

  /// No description provided for @resilienceSourceRemoved.
  ///
  /// In en, this message translates to:
  /// **'Source \"{label}\" removed.'**
  String resilienceSourceRemoved(String label);

  /// No description provided for @resilienceSourceLabel.
  ///
  /// In en, this message translates to:
  /// **'Organisation or topic'**
  String get resilienceSourceLabel;

  /// No description provided for @resilienceSourceChannel.
  ///
  /// In en, this message translates to:
  /// **'Access route'**
  String get resilienceSourceChannel;

  /// No description provided for @resilienceSourceFallback.
  ///
  /// In en, this message translates to:
  /// **'Offline fallback'**
  String get resilienceSourceFallback;

  /// No description provided for @resilienceLearningTitle.
  ///
  /// In en, this message translates to:
  /// **'APOLLO learning paths'**
  String get resilienceLearningTitle;

  /// No description provided for @resilienceLearningHint.
  ///
  /// In en, this message translates to:
  /// **'Only mark a path after downloading it and doing a short offline test.'**
  String get resilienceLearningHint;

  /// No description provided for @resilienceLearningOpen.
  ///
  /// In en, this message translates to:
  /// **'Open APOLLO'**
  String get resilienceLearningOpen;

  /// No description provided for @resilienceLearningMedical.
  ///
  /// In en, this message translates to:
  /// **'First aid and medical basics'**
  String get resilienceLearningMedical;

  /// No description provided for @resilienceLearningWater.
  ///
  /// In en, this message translates to:
  /// **'Water, hygiene and cooking'**
  String get resilienceLearningWater;

  /// No description provided for @resilienceLearningRepair.
  ///
  /// In en, this message translates to:
  /// **'Repair and energy'**
  String get resilienceLearningRepair;

  /// No description provided for @resilienceLearningNavigation.
  ///
  /// In en, this message translates to:
  /// **'Navigation, radio and communication'**
  String get resilienceLearningNavigation;

  /// No description provided for @resilienceLearningSchool.
  ///
  /// In en, this message translates to:
  /// **'Basics and learning with children'**
  String get resilienceLearningSchool;

  /// No description provided for @resilienceNeighborhoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhood help'**
  String get resilienceNeighborhoodTitle;

  /// No description provided for @resilienceNeighborhoodHint.
  ///
  /// In en, this message translates to:
  /// **'Voluntary skills and safe contact paths. An alias is enough; real names are not needed.'**
  String get resilienceNeighborhoodHint;

  /// No description provided for @resilienceNeighborhoodEmpty.
  ///
  /// In en, this message translates to:
  /// **'No nearby capability recorded yet.'**
  String get resilienceNeighborhoodEmpty;

  /// No description provided for @resilienceNeighborhoodAdd.
  ///
  /// In en, this message translates to:
  /// **'Add capability'**
  String get resilienceNeighborhoodAdd;

  /// No description provided for @resilienceNeighborRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{alias}\"'**
  String resilienceNeighborRemove(String alias);

  /// No description provided for @resilienceNeighborRemoved.
  ///
  /// In en, this message translates to:
  /// **'\"{alias}\" removed.'**
  String resilienceNeighborRemoved(String alias);

  /// No description provided for @resilienceNeighborAlias.
  ///
  /// In en, this message translates to:
  /// **'Alias or role'**
  String get resilienceNeighborAlias;

  /// No description provided for @resilienceNeighborSkill.
  ///
  /// In en, this message translates to:
  /// **'Skill or equipment'**
  String get resilienceNeighborSkill;

  /// No description provided for @resilienceNeighborContact.
  ///
  /// In en, this message translates to:
  /// **'Agreed contact path'**
  String get resilienceNeighborContact;

  /// No description provided for @resilienceNeighborMeeting.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get resilienceNeighborMeeting;

  /// No description provided for @resilienceMaintenanceSchedule.
  ///
  /// In en, this message translates to:
  /// **'Check interval'**
  String get resilienceMaintenanceSchedule;

  /// No description provided for @resilienceMaintenanceOff.
  ///
  /// In en, this message translates to:
  /// **'Not scheduled'**
  String get resilienceMaintenanceOff;

  /// No description provided for @resilienceMaintenanceDue.
  ///
  /// In en, this message translates to:
  /// **'Check due'**
  String get resilienceMaintenanceDue;

  /// No description provided for @resilienceMaintenanceEveryDays.
  ///
  /// In en, this message translates to:
  /// **'Every {days} days'**
  String resilienceMaintenanceEveryDays(int days);

  /// No description provided for @statusSupplyLimitWater.
  ///
  /// In en, this message translates to:
  /// **'Limiting factor: drinking water.'**
  String get statusSupplyLimitWater;

  /// No description provided for @statusSupplyLimitCalories.
  ///
  /// In en, this message translates to:
  /// **'Limiting factor: available calories.'**
  String get statusSupplyLimitCalories;

  /// No description provided for @statusSupplyLimitBoth.
  ///
  /// In en, this message translates to:
  /// **'Limiting factors: drinking water and available calories.'**
  String get statusSupplyLimitBoth;

  /// No description provided for @hubComicTitle.
  ///
  /// In en, this message translates to:
  /// **'Talking to children about emergencies'**
  String get hubComicTitle;

  /// No description provided for @hubComicHint.
  ///
  /// In en, this message translates to:
  /// **'The comic “Mila and Nuss” explains to children in six short chapters what they can do in a power cut, when the siren wails, in a storm, in a fire and when there is talk of war. It comes with the app and needs no internet.'**
  String get hubComicHint;

  /// No description provided for @hubComicOpen.
  ///
  /// In en, this message translates to:
  /// **'Read the comic'**
  String get hubComicOpen;

  /// No description provided for @comicChapterNumber.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String comicChapterNumber(int number);

  /// No description provided for @comicRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'To remember'**
  String get comicRulesTitle;

  /// No description provided for @comicRulesHint.
  ///
  /// In en, this message translates to:
  /// **'All the rules and the emergency numbers at a glance'**
  String get comicRulesHint;

  /// No description provided for @comicNumbersTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency numbers'**
  String get comicNumbersTitle;

  /// No description provided for @comicParentsTitle.
  ///
  /// In en, this message translates to:
  /// **'For parents and carers'**
  String get comicParentsTitle;

  /// No description provided for @comicNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {title}'**
  String comicNext(String title);

  /// No description provided for @knowledgeDocumentReadingProgress.
  ///
  /// In en, this message translates to:
  /// **'Reading the file: {received} of {total}'**
  String knowledgeDocumentReadingProgress(String received, String total);

  /// No description provided for @knowledgeDocumentReadingBytes.
  ///
  /// In en, this message translates to:
  /// **'Reading the file: {received}'**
  String knowledgeDocumentReadingBytes(String received);

  /// No description provided for @knowledgeDocumentPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the text: {done} of {total}'**
  String knowledgeDocumentPreparing(int done, int total);

  /// No description provided for @knowledgeDocumentTooLargeForReader.
  ///
  /// In en, this message translates to:
  /// **'This file is {size}. On this device the built-in reader opens files up to {limit}. Another app can still read it.'**
  String knowledgeDocumentTooLargeForReader(String size, String limit);

  /// No description provided for @knowledgeDocumentTooLargeInside.
  ///
  /// In en, this message translates to:
  /// **'This document holds more than the built-in reader can handle on this device. Another app can still read it.'**
  String get knowledgeDocumentTooLargeInside;

  /// No description provided for @knowledgeDocumentTruncated.
  ///
  /// In en, this message translates to:
  /// **'From here on the document is too long for the built-in reader. Another app shows the rest.'**
  String get knowledgeDocumentTruncated;

  /// No description provided for @emergencyComicHint.
  ///
  /// In en, this message translates to:
  /// **'A comic for children: power cuts, sirens, storms, fire and talk of war.'**
  String get emergencyComicHint;

  /// No description provided for @backupContentsTitle.
  ///
  /// In en, this message translates to:
  /// **'What goes into the backup'**
  String get backupContentsTitle;

  /// No description provided for @backupRestoreContentsTitle.
  ///
  /// In en, this message translates to:
  /// **'What is restored'**
  String get backupRestoreContentsTitle;

  /// No description provided for @backupContentsHousehold.
  ///
  /// In en, this message translates to:
  /// **'Household, settings and emergency plan'**
  String get backupContentsHousehold;

  /// No description provided for @backupContentsAlways.
  ///
  /// In en, this message translates to:
  /// **'always included'**
  String get backupContentsAlways;

  /// No description provided for @backupContentsPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos ({count})'**
  String backupContentsPhotos(int count);

  /// No description provided for @backupContentsDocuments.
  ///
  /// In en, this message translates to:
  /// **'Own documents ({count})'**
  String backupContentsDocuments(int count);

  /// No description provided for @backupContentsMap.
  ///
  /// In en, this message translates to:
  /// **'Offline map'**
  String get backupContentsMap;

  /// No description provided for @backupContentsArchives.
  ///
  /// In en, this message translates to:
  /// **'Knowledge archives'**
  String get backupContentsArchives;

  /// No description provided for @backupContentsPresent.
  ///
  /// In en, this message translates to:
  /// **'already on this device'**
  String get backupContentsPresent;

  /// No description provided for @backupContentsTotal.
  ///
  /// In en, this message translates to:
  /// **'About {size} in total'**
  String backupContentsTotal(String size);

  /// No description provided for @backupContentsSizeUnknown.
  ///
  /// In en, this message translates to:
  /// **'size unknown'**
  String get backupContentsSizeUnknown;

  /// No description provided for @backupContentsLargeHint.
  ///
  /// In en, this message translates to:
  /// **'A large backup cannot be sent by messenger or email. The map and the knowledge archives can also be downloaded again later.'**
  String get backupContentsLargeHint;

  /// No description provided for @backupContentsContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get backupContentsContinue;

  /// No description provided for @backupProgressWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing the backup …'**
  String get backupProgressWriting;

  /// No description provided for @backupProgressRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring files …'**
  String get backupProgressRestoring;

  /// No description provided for @backupProgressPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing …'**
  String get backupProgressPreparing;

  /// No description provided for @backupProgressChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the backup …'**
  String get backupProgressChecking;

  /// No description provided for @backupCheckCancelled.
  ///
  /// In en, this message translates to:
  /// **'Check cancelled. This backup does not count as tested.'**
  String get backupCheckCancelled;

  /// No description provided for @backupCheckSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'The backup is complete'**
  String get backupCheckSoundTitle;

  /// No description provided for @backupCheckDamagedTitle.
  ///
  /// In en, this message translates to:
  /// **'The backup is damaged'**
  String get backupCheckDamagedTitle;

  /// No description provided for @backupCheckRead.
  ///
  /// In en, this message translates to:
  /// **'Backup from {date}. Readable: {rows} records, {files} files.'**
  String backupCheckRead(String date, int rows, int files);

  /// No description provided for @backupCheckBrokenOff.
  ///
  /// In en, this message translates to:
  /// **'From one point on, the file cannot be read any further. It was probably not written or transferred to the end.'**
  String get backupCheckBrokenOff;

  /// No description provided for @backupCheckUnlisted.
  ///
  /// In en, this message translates to:
  /// **'The backup contains a file that is not in its list.'**
  String get backupCheckUnlisted;

  /// No description provided for @backupCheckDamagedFiles.
  ///
  /// In en, this message translates to:
  /// **'Damaged or no longer in it: {files}'**
  String backupCheckDamagedFiles(String files);

  /// No description provided for @backupCheckMore.
  ///
  /// In en, this message translates to:
  /// **'and {count} more'**
  String backupCheckMore(int count);

  /// No description provided for @backupFileListUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The list of files is damaged. Photos, documents, map and archives cannot be brought back from this backup.'**
  String get backupFileListUnreadable;

  /// No description provided for @backupCheckPlanUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The emergency plan in it is damaged.'**
  String get backupCheckPlanUnreadable;

  /// No description provided for @backupCheckSettingsUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The household profile and the settings in it are damaged.'**
  String get backupCheckSettingsUnreadable;

  /// No description provided for @backupCheckAdvice.
  ///
  /// In en, this message translates to:
  /// **'Create a new backup and test it before you delete this one.'**
  String get backupCheckAdvice;

  /// No description provided for @backupCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. No incomplete file was kept.'**
  String get backupCancelled;

  /// No description provided for @backupNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. No backup was saved.'**
  String get backupNotSaved;

  /// No description provided for @backupFilesUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Not in the backup because it could not be read: {files}'**
  String backupFilesUnreadable(String files);

  /// No description provided for @backupFilesRestored.
  ///
  /// In en, this message translates to:
  /// **'{count} files restored.'**
  String backupFilesRestored(int count);

  /// No description provided for @backupFilesFailed.
  ///
  /// In en, this message translates to:
  /// **'Not restored: {files}'**
  String backupFilesFailed(String files);

  /// No description provided for @heavyRainTitle.
  ///
  /// In en, this message translates to:
  /// **'Heavy rain and floods'**
  String get heavyRainTitle;

  /// No description provided for @heavyRainEntryHint.
  ///
  /// In en, this message translates to:
  /// **'How deep water stands at your address after a cloudburst or in a flood.'**
  String get heavyRainEntryHint;

  /// No description provided for @heavyRainIntro.
  ///
  /// In en, this message translates to:
  /// **'The heavy rain hazard map of the German Federal Agency for Cartography and Geodesy (BKG) shows where water collects after a cloudburst and how fast it flows. Checked once with a connection, the result is there without one afterwards. It only goes into a shared folder if that folder is encrypted.'**
  String get heavyRainIntro;

  /// No description provided for @heavyRainUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get heavyRainUseLocation;

  /// No description provided for @heavyRainSearchAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter an address'**
  String get heavyRainSearchAddress;

  /// No description provided for @heavyRainAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Street, number, town'**
  String get heavyRainAddressHint;

  /// No description provided for @heavyRainCheck.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get heavyRainCheck;

  /// No description provided for @heavyRainNotFound.
  ///
  /// In en, this message translates to:
  /// **'This address was not found.'**
  String get heavyRainNotFound;

  /// No description provided for @heavyRainFailed.
  ///
  /// In en, this message translates to:
  /// **'The BKG map service did not answer.'**
  String get heavyRainFailed;

  /// No description provided for @heavyRainScenarioExceptional.
  ///
  /// In en, this message translates to:
  /// **'Exceptional heavy rain'**
  String get heavyRainScenarioExceptional;

  /// No description provided for @heavyRainScenarioExceptionalBody.
  ///
  /// In en, this message translates to:
  /// **'Statistically once in 100 years.'**
  String get heavyRainScenarioExceptionalBody;

  /// No description provided for @heavyRainScenarioExtreme.
  ///
  /// In en, this message translates to:
  /// **'Extreme heavy rain'**
  String get heavyRainScenarioExtreme;

  /// No description provided for @heavyRainScenarioExtremeBody.
  ///
  /// In en, this message translates to:
  /// **'100 mm of rain in one hour, 90 mm in North Rhine-Westphalia.'**
  String get heavyRainScenarioExtremeBody;

  /// No description provided for @heavyRainSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Heavy rain'**
  String get heavyRainSectionTitle;

  /// No description provided for @heavyRainVerdictDry.
  ///
  /// In en, this message translates to:
  /// **'Hardly any water in either case: under 10 cm.'**
  String get heavyRainVerdictDry;

  /// No description provided for @heavyRainVerdictWorst.
  ///
  /// In en, this message translates to:
  /// **'In the worse case {range} of water.'**
  String heavyRainVerdictWorst(String range);

  /// No description provided for @heavyRainDepthOnly.
  ///
  /// In en, this message translates to:
  /// **'Water depth: {range}'**
  String heavyRainDepthOnly(String range);

  /// No description provided for @riverFloodVerdictDry.
  ///
  /// In en, this message translates to:
  /// **'Not flooded in any of the three cases.'**
  String get riverFloodVerdictDry;

  /// No description provided for @riverFloodVerdictWorst.
  ///
  /// In en, this message translates to:
  /// **'In the worst case: {range}.'**
  String riverFloodVerdictWorst(String range);

  /// No description provided for @riverFloodFrequentBody.
  ///
  /// In en, this message translates to:
  /// **'More often than once in 100 years.'**
  String get riverFloodFrequentBody;

  /// No description provided for @riverFloodHundredBody.
  ///
  /// In en, this message translates to:
  /// **'Statistically once in 100 years.'**
  String get riverFloodHundredBody;

  /// No description provided for @riverFloodExtremeBody.
  ///
  /// In en, this message translates to:
  /// **'Less often than once in 100 years.'**
  String get riverFloodExtremeBody;

  /// No description provided for @heavyRainFlow.
  ///
  /// In en, this message translates to:
  /// **'Flow velocity: {range}'**
  String heavyRainFlow(String range);

  /// No description provided for @heavyRainDepthClass0.
  ///
  /// In en, this message translates to:
  /// **'under 10 cm'**
  String get heavyRainDepthClass0;

  /// No description provided for @heavyRainDepthClass1.
  ///
  /// In en, this message translates to:
  /// **'10 to 30 cm'**
  String get heavyRainDepthClass1;

  /// No description provided for @heavyRainDepthClass2.
  ///
  /// In en, this message translates to:
  /// **'30 to 50 cm'**
  String get heavyRainDepthClass2;

  /// No description provided for @heavyRainDepthClass3.
  ///
  /// In en, this message translates to:
  /// **'50 to 100 cm'**
  String get heavyRainDepthClass3;

  /// No description provided for @heavyRainDepthClass4.
  ///
  /// In en, this message translates to:
  /// **'100 to 200 cm'**
  String get heavyRainDepthClass4;

  /// No description provided for @heavyRainDepthClass5.
  ///
  /// In en, this message translates to:
  /// **'200 to 400 cm'**
  String get heavyRainDepthClass5;

  /// No description provided for @heavyRainDepthClass6.
  ///
  /// In en, this message translates to:
  /// **'400 cm or more'**
  String get heavyRainDepthClass6;

  /// No description provided for @heavyRainVelocityClass0.
  ///
  /// In en, this message translates to:
  /// **'under 0.2 m/s'**
  String get heavyRainVelocityClass0;

  /// No description provided for @heavyRainVelocityClass1.
  ///
  /// In en, this message translates to:
  /// **'0.2 to 0.5 m/s'**
  String get heavyRainVelocityClass1;

  /// No description provided for @heavyRainVelocityClass2.
  ///
  /// In en, this message translates to:
  /// **'0.5 to 1.0 m/s'**
  String get heavyRainVelocityClass2;

  /// No description provided for @heavyRainVelocityClass3.
  ///
  /// In en, this message translates to:
  /// **'1.0 to 2.0 m/s'**
  String get heavyRainVelocityClass3;

  /// No description provided for @heavyRainVelocityClass4.
  ///
  /// In en, this message translates to:
  /// **'2.0 m/s or more'**
  String get heavyRainVelocityClass4;

  /// No description provided for @heavyRainNoValue.
  ///
  /// In en, this message translates to:
  /// **'The map holds no value for this spot.'**
  String get heavyRainNoValue;

  /// No description provided for @heavyRainUncovered.
  ///
  /// In en, this message translates to:
  /// **'The nationwide map holds no data for {state}. The state keeps maps of its own.'**
  String heavyRainUncovered(String state);

  /// No description provided for @heavyRainLimits.
  ///
  /// In en, this message translates to:
  /// **'A hazard indication map: the simulation leaves out sewers and infiltration, so all rain runs off on the surface. Under buildings it usually holds no value, which is why the deepest water within 25 m of the point is shown.'**
  String get heavyRainLimits;

  /// No description provided for @heavyRainCheckedAt.
  ///
  /// In en, this message translates to:
  /// **'{place}, checked on {date}'**
  String heavyRainCheckedAt(String place, String date);

  /// No description provided for @heavyRainHerePlace.
  ///
  /// In en, this message translates to:
  /// **'Chosen place'**
  String get heavyRainHerePlace;

  /// No description provided for @heavyRainCellar.
  ///
  /// In en, this message translates to:
  /// **'Supplies stored in the cellar: {count}'**
  String heavyRainCellar(int count);

  /// No description provided for @heavyRainOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection to the map service. Showing the last check.'**
  String get heavyRainOffline;

  /// No description provided for @heavyRainChangePlace.
  ///
  /// In en, this message translates to:
  /// **'Check another place'**
  String get heavyRainChangePlace;

  /// No description provided for @heavyRainRefresh.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get heavyRainRefresh;

  /// No description provided for @heavyRainSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Hinweiskarte Starkregengefahren, © BKG {year}, dl-de/by-2-0'**
  String heavyRainSource(String year);

  /// No description provided for @heavyRainPrivacy.
  ///
  /// In en, this message translates to:
  /// **'For the check, the coordinates go to the BKG map service. For river floods they go to the state in Lower Saxony, Bavaria and North Rhine-Westphalia, and in the other states and as a fallback to the Federal Institute of Hydrology. A position rounded to about a kilometre goes to OpenStreetMap to find the state.'**
  String get heavyRainPrivacy;

  /// No description provided for @checkInTitle.
  ///
  /// In en, this message translates to:
  /// **'Send a sign of life'**
  String get checkInTitle;

  /// No description provided for @checkInEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Say by text that you are all right. A text often gets through when mobile data does not.'**
  String get checkInEntryHint;

  /// No description provided for @checkInStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'What should arrive?'**
  String get checkInStatusLabel;

  /// No description provided for @checkInSafe.
  ///
  /// In en, this message translates to:
  /// **'I am all right.'**
  String get checkInSafe;

  /// No description provided for @checkInNeedHelp.
  ///
  /// In en, this message translates to:
  /// **'I need help.'**
  String get checkInNeedHelp;

  /// No description provided for @checkInOnMyWay.
  ///
  /// In en, this message translates to:
  /// **'I am on my way to the meeting point.'**
  String get checkInOnMyWay;

  /// No description provided for @checkInOnMyWayTo.
  ///
  /// In en, this message translates to:
  /// **'I am on my way to the meeting point: {place}.'**
  String checkInOnMyWayTo(String place);

  /// No description provided for @checkInTime.
  ///
  /// In en, this message translates to:
  /// **'As of {time}'**
  String checkInTime(String time);

  /// No description provided for @checkInPositionFrom.
  ///
  /// In en, this message translates to:
  /// **'Position taken {time}'**
  String checkInPositionFrom(String time);

  /// No description provided for @checkInAttachLocation.
  ///
  /// In en, this message translates to:
  /// **'Attach my location'**
  String get checkInAttachLocation;

  /// No description provided for @checkInLocating.
  ///
  /// In en, this message translates to:
  /// **'Finding my location …'**
  String get checkInLocating;

  /// No description provided for @checkInNote.
  ///
  /// In en, this message translates to:
  /// **'Additional note (optional)'**
  String get checkInNote;

  /// No description provided for @checkInPreview.
  ///
  /// In en, this message translates to:
  /// **'This message will be sent'**
  String get checkInPreview;

  /// No description provided for @checkInRecipients.
  ///
  /// In en, this message translates to:
  /// **'Recipients'**
  String get checkInRecipients;

  /// No description provided for @checkInNoRecipients.
  ///
  /// In en, this message translates to:
  /// **'No recipients yet. Ideally someone outside your own region – local networks are the first to be overloaded in an emergency.'**
  String get checkInNoRecipients;

  /// No description provided for @checkInSendTo.
  ///
  /// In en, this message translates to:
  /// **'Text {name}'**
  String checkInSendTo(String name);

  /// No description provided for @checkInShare.
  ///
  /// In en, this message translates to:
  /// **'Send with another app'**
  String get checkInShare;

  /// No description provided for @checkInCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy text'**
  String get checkInCopy;

  /// No description provided for @checkInCopied.
  ///
  /// In en, this message translates to:
  /// **'Text copied.'**
  String get checkInCopied;

  /// No description provided for @checkInAddContact.
  ///
  /// In en, this message translates to:
  /// **'Add recipient'**
  String get checkInAddContact;

  /// No description provided for @checkInContactName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get checkInContactName;

  /// No description provided for @checkInContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get checkInContactPhone;

  /// No description provided for @checkInContactInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name and a valid phone number.'**
  String get checkInContactInvalid;

  /// No description provided for @checkInRemoveContact.
  ///
  /// In en, this message translates to:
  /// **'Remove recipient'**
  String get checkInRemoveContact;

  /// No description provided for @checkInSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Use suggestion: {name}'**
  String checkInSuggestion(String name);

  /// No description provided for @checkInNoSmsApp.
  ///
  /// In en, this message translates to:
  /// **'No text message app can be opened here. Copy the text or send it with another app.'**
  String get checkInNoSmsApp;

  /// No description provided for @checkInPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The message only goes through the text or messaging app you choose. PreppSuite sends nothing itself.'**
  String get checkInPrivacy;

  /// No description provided for @aedTitle.
  ///
  /// In en, this message translates to:
  /// **'Defibrillators nearby'**
  String get aedTitle;

  /// No description provided for @aedEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Search once with a connection, then also offline.'**
  String get aedEntryHint;

  /// No description provided for @aedCall112First.
  ///
  /// In en, this message translates to:
  /// **'In a cardiac arrest, call 112 first and start chest compressions. Whoever is free fetches the defibrillator.'**
  String get aedCall112First;

  /// No description provided for @aedUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Search here'**
  String get aedUseLocation;

  /// No description provided for @aedSearchAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter an address'**
  String get aedSearchAddress;

  /// No description provided for @aedNone.
  ///
  /// In en, this message translates to:
  /// **'No defibrillator is recorded in OpenStreetMap within {radius} km.'**
  String aedNone(int radius);

  /// No description provided for @aedFound.
  ///
  /// In en, this message translates to:
  /// **'{count} within {radius} km, {place}, as of {date}'**
  String aedFound(int count, int radius, String place, String date);

  /// No description provided for @aedDistance.
  ///
  /// In en, this message translates to:
  /// **'{distance} {direction}'**
  String aedDistance(String distance, String direction);

  /// No description provided for @aedUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Defibrillator'**
  String get aedUnnamed;

  /// No description provided for @aedLevel.
  ///
  /// In en, this message translates to:
  /// **'Floor: {level}'**
  String aedLevel(String level);

  /// No description provided for @aedOpeningHours.
  ///
  /// In en, this message translates to:
  /// **'Accessible: {hours}'**
  String aedOpeningHours(String hours);

  /// No description provided for @aedIndoor.
  ///
  /// In en, this message translates to:
  /// **'indoors'**
  String get aedIndoor;

  /// No description provided for @aedOutdoor.
  ///
  /// In en, this message translates to:
  /// **'outdoors'**
  String get aedOutdoor;

  /// No description provided for @aedRestricted.
  ///
  /// In en, this message translates to:
  /// **'not open to the public'**
  String get aedRestricted;

  /// No description provided for @aedOpenMap.
  ///
  /// In en, this message translates to:
  /// **'Open on the map'**
  String get aedOpenMap;

  /// No description provided for @aedOffline.
  ///
  /// In en, this message translates to:
  /// **'No connection. Showing the saved search from {date}.'**
  String aedOffline(String date);

  /// No description provided for @aedOfflineNothingKept.
  ///
  /// In en, this message translates to:
  /// **'No connection, and no earlier search is saved. Search once with a connection; after that it works offline too. An offline map chosen in the settings keeps the points of its region with it.'**
  String get aedOfflineNothingKept;

  /// No description provided for @aedNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'None of the OpenStreetMap search services returned an answer just now. Please try again later.'**
  String get aedNoAnswer;

  /// No description provided for @aedNoAnswerKept.
  ///
  /// In en, this message translates to:
  /// **'None of the OpenStreetMap search services returned an answer just now. Showing the saved search from {date}.'**
  String aedNoAnswerKept(String date);

  /// No description provided for @aedOfflineMap.
  ///
  /// In en, this message translates to:
  /// **'No connection. Showing the points kept with the offline map, as of {date}.'**
  String aedOfflineMap(String date);

  /// No description provided for @aedNoAnswerMap.
  ///
  /// In en, this message translates to:
  /// **'None of the OpenStreetMap search services returned an answer just now. Showing the points kept with the offline map, as of {date}.'**
  String aedNoAnswerMap(String date);

  /// No description provided for @aedFromOfflineMap.
  ///
  /// In en, this message translates to:
  /// **'{date}, from the offline map'**
  String aedFromOfflineMap(String date);

  /// No description provided for @offlineMapPointsKept.
  ///
  /// In en, this message translates to:
  /// **'Kept for this map’s region: {defibrillators} defibrillators and {points} emergency wells, help points and sirens, as of {date}.'**
  String offlineMapPointsKept(int defibrillators, int points, String date);

  /// No description provided for @offlineMapPointsFetching.
  ///
  /// In en, this message translates to:
  /// **'Fetching the defibrillators, emergency wells, help points and sirens of the map’s region …'**
  String get offlineMapPointsFetching;

  /// No description provided for @offlineMapPointsFailed.
  ///
  /// In en, this message translates to:
  /// **'The defibrillators, emergency wells, help points and sirens of the map’s region could not be fetched.'**
  String get offlineMapPointsFailed;

  /// No description provided for @offlineMapPointsTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The map’s region is too large to keep its defibrillators, emergency wells, help points and sirens with it.'**
  String get offlineMapPointsTooLarge;

  /// No description provided for @offlineMapPointsMissing.
  ///
  /// In en, this message translates to:
  /// **'The defibrillators, emergency wells, help points and sirens of the map’s region are not saved yet.'**
  String get offlineMapPointsMissing;

  /// No description provided for @offlineMapPointsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Update points'**
  String get offlineMapPointsRefresh;

  /// No description provided for @aedIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Volunteers record the locations in OpenStreetMap. The list is not complete, and opening hours can change.'**
  String get aedIncomplete;

  /// No description provided for @aedSource.
  ///
  /// In en, this message translates to:
  /// **'Data: © OpenStreetMap contributors, ODbL'**
  String get aedSource;

  /// No description provided for @aedHere.
  ///
  /// In en, this message translates to:
  /// **'here'**
  String get aedHere;

  /// No description provided for @aedSavedPosition.
  ///
  /// In en, this message translates to:
  /// **'at the saved position'**
  String get aedSavedPosition;

  /// No description provided for @aedPositionFrom.
  ///
  /// In en, this message translates to:
  /// **'at the position taken {time}'**
  String aedPositionFrom(String time);

  /// No description provided for @compassN.
  ///
  /// In en, this message translates to:
  /// **'north'**
  String get compassN;

  /// No description provided for @compassNE.
  ///
  /// In en, this message translates to:
  /// **'north-east'**
  String get compassNE;

  /// No description provided for @compassE.
  ///
  /// In en, this message translates to:
  /// **'east'**
  String get compassE;

  /// No description provided for @compassSE.
  ///
  /// In en, this message translates to:
  /// **'south-east'**
  String get compassSE;

  /// No description provided for @compassS.
  ///
  /// In en, this message translates to:
  /// **'south'**
  String get compassS;

  /// No description provided for @compassSW.
  ///
  /// In en, this message translates to:
  /// **'south-west'**
  String get compassSW;

  /// No description provided for @compassW.
  ///
  /// In en, this message translates to:
  /// **'west'**
  String get compassW;

  /// No description provided for @compassNW.
  ///
  /// In en, this message translates to:
  /// **'north-west'**
  String get compassNW;

  /// No description provided for @backupReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Time for a backup'**
  String get backupReminderTitle;

  /// No description provided for @backupReminderBody.
  ///
  /// In en, this message translates to:
  /// **'The last backup on this device is from {date}. Your own documents and archives only survive a lost device in a backup, photos otherwise only in an encrypted shared folder.'**
  String backupReminderBody(String date);

  /// No description provided for @backupReminderBodyNever.
  ///
  /// In en, this message translates to:
  /// **'No backup has been made on this device yet. Your own documents and archives only survive a lost device in a backup, photos otherwise only in an encrypted shared folder.'**
  String get backupReminderBodyNever;

  /// No description provided for @backupLastNever.
  ///
  /// In en, this message translates to:
  /// **'No backup made on this device yet.'**
  String get backupLastNever;

  /// No description provided for @backupLastAt.
  ///
  /// In en, this message translates to:
  /// **'Last backup: {date} ({age})'**
  String backupLastAt(String date, String age);

  /// No description provided for @backupReminderLabel.
  ///
  /// In en, this message translates to:
  /// **'Remind me of the next backup'**
  String get backupReminderLabel;

  /// No description provided for @readinessBackupMade.
  ///
  /// In en, this message translates to:
  /// **'Backup up to date'**
  String get readinessBackupMade;

  /// No description provided for @readinessBackupMadeNever.
  ///
  /// In en, this message translates to:
  /// **'No backup made on this device yet'**
  String get readinessBackupMadeNever;

  /// No description provided for @readinessBackupMadeAge.
  ///
  /// In en, this message translates to:
  /// **'Last backed up: {age}'**
  String readinessBackupMadeAge(String age);

  /// No description provided for @backupAgeToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get backupAgeToday;

  /// No description provided for @backupAgeYesterday.
  ///
  /// In en, this message translates to:
  /// **'yesterday'**
  String get backupAgeYesterday;

  /// No description provided for @mapShowAeds.
  ///
  /// In en, this message translates to:
  /// **'Show defibrillators'**
  String get mapShowAeds;

  /// No description provided for @mapHideAeds.
  ///
  /// In en, this message translates to:
  /// **'Hide defibrillators'**
  String get mapHideAeds;

  /// No description provided for @riverFloodTitle.
  ///
  /// In en, this message translates to:
  /// **'River floods'**
  String get riverFloodTitle;

  /// No description provided for @riverFloodFrequent.
  ///
  /// In en, this message translates to:
  /// **'Frequent flood (HQhäufig)'**
  String get riverFloodFrequent;

  /// No description provided for @riverFloodHundred.
  ///
  /// In en, this message translates to:
  /// **'Hundred-year flood (HQ100)'**
  String get riverFloodHundred;

  /// No description provided for @riverFloodExtreme.
  ///
  /// In en, this message translates to:
  /// **'Extreme flood (HQextrem)'**
  String get riverFloodExtreme;

  /// No description provided for @riverFloodClass1.
  ///
  /// In en, this message translates to:
  /// **'up to 0.5 m of water'**
  String get riverFloodClass1;

  /// No description provided for @riverFloodClass2.
  ///
  /// In en, this message translates to:
  /// **'0.5 to 1 m of water'**
  String get riverFloodClass2;

  /// No description provided for @riverFloodClass3.
  ///
  /// In en, this message translates to:
  /// **'1 to 2 m of water'**
  String get riverFloodClass3;

  /// No description provided for @riverFloodClass4.
  ///
  /// In en, this message translates to:
  /// **'2 to 4 m of water'**
  String get riverFloodClass4;

  /// No description provided for @riverFloodClass5.
  ///
  /// In en, this message translates to:
  /// **'more than 4 m of water'**
  String get riverFloodClass5;

  /// No description provided for @riverFloodDry.
  ///
  /// In en, this message translates to:
  /// **'not flooded according to the map'**
  String get riverFloodDry;

  /// No description provided for @riverFloodUncovered.
  ///
  /// In en, this message translates to:
  /// **'The flood hazard map of {state} is not included yet.'**
  String riverFloodUncovered(String state);

  /// No description provided for @riverFloodLimits.
  ///
  /// In en, this message translates to:
  /// **'Flood hazard maps under the EU Floods Directive, water depth within 25 m. Areas behind dikes and flood defences are not covered or only roughly estimated. Storm surges on the coast are not included.'**
  String get riverFloodLimits;

  /// No description provided for @riverFloodSource.
  ///
  /// In en, this message translates to:
  /// **'Source: NLWKN, flood hazard maps (Floods Directive, 2nd cycle)'**
  String get riverFloodSource;

  /// No description provided for @riverFloodFailed.
  ///
  /// In en, this message translates to:
  /// **'The state\'s map service gave no usable answer.'**
  String get riverFloodFailed;

  /// No description provided for @riverFloodNoState.
  ///
  /// In en, this message translates to:
  /// **'The state could not be determined just now, so the flood map is missing. Please check again later.'**
  String get riverFloodNoState;

  /// No description provided for @riverFloodOutdated.
  ///
  /// In en, this message translates to:
  /// **'The saved answer is no longer reliable.'**
  String get riverFloodOutdated;

  /// No description provided for @riverFloodOutdatedBody.
  ///
  /// In en, this message translates to:
  /// **'The state’s map service changed its format. For the check on {date} the app may have read that as “not flooded”, even where the map shows water. Please check again with a connection.'**
  String riverFloodOutdatedBody(String date);

  /// No description provided for @riverFloodCheckedAt.
  ///
  /// In en, this message translates to:
  /// **'Flood map checked on {date}.'**
  String riverFloodCheckedAt(String date);

  /// No description provided for @emergencyPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency wells, help points and sirens'**
  String get emergencyPointsTitle;

  /// No description provided for @emergencyPointsEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Water and information in a blackout, and whether a siren is within earshot.'**
  String get emergencyPointsEntryHint;

  /// No description provided for @emergencyPointsIntro.
  ///
  /// In en, this message translates to:
  /// **'In a long blackout, mains water, phone and internet fail one after another. Where the nearest emergency well and help point are can still be looked up now – the search is kept and is there offline afterwards.'**
  String get emergencyPointsIntro;

  /// No description provided for @emergencyPointsPlace.
  ///
  /// In en, this message translates to:
  /// **'{place}, as of {date}'**
  String emergencyPointsPlace(String place, String date);

  /// No description provided for @sirenTitle.
  ///
  /// In en, this message translates to:
  /// **'Siren within earshot?'**
  String get sirenTitle;

  /// No description provided for @sirenLikely.
  ///
  /// In en, this message translates to:
  /// **'The nearest siren is {distance} {direction}. It is very likely to be heard there.'**
  String sirenLikely(String distance, String direction);

  /// No description provided for @sirenLikelyFurther.
  ///
  /// In en, this message translates to:
  /// **'A siren {distance} {direction} is very likely to be heard here, although another one is nearer.'**
  String sirenLikelyFurther(String distance, String direction);

  /// No description provided for @sirenMaybe.
  ///
  /// In en, this message translates to:
  /// **'The nearest siren is {distance} {direction}. That lies between its reach in town and over open land: it may be heard, though hardly with wind and closed windows. The warning app and the radio matter here.'**
  String sirenMaybe(String distance, String direction);

  /// No description provided for @sirenMaybeFurther.
  ///
  /// In en, this message translates to:
  /// **'The siren most likely to be heard is {distance} {direction}; a nearer one reaches less far by its entry. That distance lies between a siren\'s reach in town and over open land: it may be heard, though hardly with wind and closed windows. The warning app and the radio matter here.'**
  String sirenMaybeFurther(String distance, String direction);

  /// No description provided for @sirenUnlikely.
  ///
  /// In en, this message translates to:
  /// **'The nearest mapped siren is {distance} {direction}. That is far for a siren. Here, rely on the warning app and the radio.'**
  String sirenUnlikely(String distance, String direction);

  /// No description provided for @sirenNone.
  ///
  /// In en, this message translates to:
  /// **'No siren is mapped in OpenStreetMap within {radius} km. That does not mean there is none: on Germany\'s nationwide warning day, the second Thursday in September at 11 am, you can hear for yourself, and the municipality knows.'**
  String sirenNone(int radius);

  /// No description provided for @sirenRangeMapped.
  ///
  /// In en, this message translates to:
  /// **'Range as mapped: {range}'**
  String sirenRangeMapped(String range);

  /// No description provided for @sirenRule.
  ///
  /// In en, this message translates to:
  /// **'Rule of thumb for the E57 motor siren, which new electronic sirens are still measured against: about 400 m in town, 600 m in the suburbs and 850 m over open land. Wind, buildings and closed windows shorten that a great deal.'**
  String get sirenRule;

  /// No description provided for @sirenUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Siren'**
  String get sirenUnnamed;

  /// No description provided for @emergencyWellsTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency drinking-water wells'**
  String get emergencyWellsTitle;

  /// No description provided for @emergencyWellsFound.
  ///
  /// In en, this message translates to:
  /// **'The nearest {count} within {radius} km'**
  String emergencyWellsFound(int count, int radius);

  /// No description provided for @emergencyWellsNone.
  ///
  /// In en, this message translates to:
  /// **'No emergency well is mapped within {radius} km.'**
  String emergencyWellsNone(int radius);

  /// No description provided for @emergencyWellsWater.
  ///
  /// In en, this message translates to:
  /// **'Emergency wells draw groundwater that is not always of drinking-water quality. In an emergency the authorities say whether it has to be boiled. Keep canisters or buckets at home for carrying it.'**
  String get emergencyWellsWater;

  /// No description provided for @emergencyWellUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Emergency well'**
  String get emergencyWellUnnamed;

  /// No description provided for @emergencyWellNumber.
  ///
  /// In en, this message translates to:
  /// **'No. {ref}'**
  String emergencyWellNumber(String ref);

  /// No description provided for @emergencyWellOutOfOrder.
  ///
  /// In en, this message translates to:
  /// **'Pump broken or locked when last checked'**
  String get emergencyWellOutOfOrder;

  /// No description provided for @emergencyHelpPointsTitle.
  ///
  /// In en, this message translates to:
  /// **'Disaster help points'**
  String get emergencyHelpPointsTitle;

  /// No description provided for @emergencyHelpPointsHint.
  ///
  /// In en, this message translates to:
  /// **'A building with emergency power that opens in a long blackout: there is information there, and an emergency call still goes out from it when no phone works.'**
  String get emergencyHelpPointsHint;

  /// No description provided for @emergencyHelpPointsFound.
  ///
  /// In en, this message translates to:
  /// **'{count} within {radius} km'**
  String emergencyHelpPointsFound(int count, int radius);

  /// No description provided for @emergencyHelpPointsNone.
  ///
  /// In en, this message translates to:
  /// **'No help point is mapped within {radius} km. Many municipalities have them without their being in OpenStreetMap – the municipality knows where the nearest one is.'**
  String emergencyHelpPointsNone(int radius);

  /// No description provided for @emergencyHelpPointUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Help point'**
  String get emergencyHelpPointUnnamed;

  /// No description provided for @officialRegisterTitleCh.
  ///
  /// In en, this message translates to:
  /// **'Emergency meeting points in Switzerland'**
  String get officialRegisterTitleCh;

  /// No description provided for @officialRegisterTitleNo.
  ///
  /// In en, this message translates to:
  /// **'Public shelters in Norway'**
  String get officialRegisterTitleNo;

  /// No description provided for @officialRegisterAboutCh.
  ///
  /// In en, this message translates to:
  /// **'This is where to go when power or phones are out for long: there is information there, and an emergency call goes out from there. They are staffed only once the authorities open them, which they announce. Liechtenstein is included.'**
  String get officialRegisterAboutCh;

  /// No description provided for @officialRegisterAboutNo.
  ///
  /// In en, this message translates to:
  /// **'These shelters (tilfluktsrom) were built for war. In peacetime many serve another purpose or are locked. They are used only when the authorities order it: an entry does not mean the shelter is open now.'**
  String get officialRegisterAboutNo;

  /// No description provided for @officialRegisterLoadHint.
  ///
  /// In en, this message translates to:
  /// **'The official register is loaded for the whole country (about {size} MB) and is then there without a network too. Your location is not sent.'**
  String officialRegisterLoadHint(String size);

  /// No description provided for @officialRegisterLoad.
  ///
  /// In en, this message translates to:
  /// **'Load register'**
  String get officialRegisterLoad;

  /// No description provided for @officialRegisterReload.
  ///
  /// In en, this message translates to:
  /// **'Load again'**
  String get officialRegisterReload;

  /// No description provided for @officialRegisterRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get officialRegisterRemove;

  /// No description provided for @officialRegisterKept.
  ///
  /// In en, this message translates to:
  /// **'{count} entries, as of {date}, loaded on {fetched}'**
  String officialRegisterKept(int count, String date, String fetched);

  /// No description provided for @officialRegisterFailed.
  ///
  /// In en, this message translates to:
  /// **'The register could not be loaded.'**
  String get officialRegisterFailed;

  /// No description provided for @officialRegisterFailedKept.
  ///
  /// In en, this message translates to:
  /// **'The register could not be loaded again. The stored one stays.'**
  String get officialRegisterFailedKept;

  /// No description provided for @officialRegisterSourceCh.
  ///
  /// In en, this message translates to:
  /// **'Source: Federal Office for Civil Protection (BABS), opendata.swiss'**
  String get officialRegisterSourceCh;

  /// No description provided for @officialRegisterSourceNo.
  ///
  /// In en, this message translates to:
  /// **'Contains data under the Norwegian licence for Open Government data (NLOD) distributed by the Norwegian Directorate for Civil Protection (DSB)'**
  String get officialRegisterSourceNo;

  /// No description provided for @officialMeetingPointUnnamed.
  ///
  /// In en, this message translates to:
  /// **'Emergency meeting point'**
  String get officialMeetingPointUnnamed;

  /// No description provided for @officialMeetingPointMark.
  ///
  /// In en, this message translates to:
  /// **'official emergency meeting point (BABS)'**
  String get officialMeetingPointMark;

  /// No description provided for @officialMeetingPointsNear.
  ///
  /// In en, this message translates to:
  /// **'Emergency meeting points, {place}'**
  String officialMeetingPointsNear(String place);

  /// No description provided for @emergencyPointsIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Volunteers enter the locations in OpenStreetMap. Sirens and help points in particular are still missing in many places.'**
  String get emergencyPointsIncomplete;

  /// No description provided for @mapShowEmergencyPoints.
  ///
  /// In en, this message translates to:
  /// **'Show emergency wells and sirens'**
  String get mapShowEmergencyPoints;

  /// No description provided for @mapHideEmergencyPoints.
  ///
  /// In en, this message translates to:
  /// **'Hide emergency wells and sirens'**
  String get mapHideEmergencyPoints;

  /// No description provided for @measureConvertTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the package size'**
  String get measureConvertTitle;

  /// No description provided for @measureConvertIntro.
  ///
  /// In en, this message translates to:
  /// **'These foods are counted in packages. With what one package holds they count in the supply calculator, and they can still be used up a package at a time.'**
  String get measureConvertIntro;

  /// No description provided for @measureConvertAction.
  ///
  /// In en, this message translates to:
  /// **'Enter size'**
  String get measureConvertAction;

  /// No description provided for @measureConvertPrompt.
  ///
  /// In en, this message translates to:
  /// **'How much does one “{package}” hold?'**
  String measureConvertPrompt(String package);

  /// No description provided for @measureConvertHint.
  ///
  /// In en, this message translates to:
  /// **'On the label, for example 400'**
  String get measureConvertHint;

  /// No description provided for @measureConvertInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter an amount above 0.'**
  String get measureConvertInvalid;

  /// No description provided for @measureConvertDone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” now counts in the supply calculator.'**
  String measureConvertDone(String name);

  /// No description provided for @measureConvertNoneLeft.
  ///
  /// In en, this message translates to:
  /// **'Every food has a measure now.'**
  String get measureConvertNoneLeft;

  /// No description provided for @riverFloodSourceBY.
  ///
  /// In en, this message translates to:
  /// **'Data source: Bavarian Environment Agency, www.lfu.bayern.de'**
  String get riverFloodSourceBY;

  /// No description provided for @riverFloodSourceNW.
  ///
  /// In en, this message translates to:
  /// **'Source: Land NRW (2026), Data licence Germany – attribution – version 2.0 (www.govdata.de/dl-de/by-2-0)'**
  String get riverFloodSourceNW;

  /// No description provided for @callUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This device cannot make calls'**
  String get callUnavailableTitle;

  /// No description provided for @callUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Please dial this number on a phone, mobile or landline.'**
  String get callUnavailableBody;

  /// No description provided for @callUnavailableCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy number'**
  String get callUnavailableCopy;

  /// No description provided for @emergencyAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get emergencyAccessTitle;

  /// No description provided for @emergencyAccessButton.
  ///
  /// In en, this message translates to:
  /// **'Emergency: 112 and first aid'**
  String get emergencyAccessButton;

  /// No description provided for @emergencyAccessCall112.
  ///
  /// In en, this message translates to:
  /// **'Call 112 – fire and ambulance'**
  String get emergencyAccessCall112;

  /// No description provided for @emergencyAccessCall110.
  ///
  /// In en, this message translates to:
  /// **'Call 110 – police in Germany'**
  String get emergencyAccessCall110;

  /// No description provided for @emergencyAccessNote.
  ///
  /// In en, this message translates to:
  /// **'This help is part of the app and needs no stored data. It works even when the app is locked or the household cannot be loaded right now.'**
  String get emergencyAccessNote;

  /// No description provided for @householdLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The household cannot be loaded right now'**
  String get householdLoadFailedTitle;

  /// No description provided for @householdLoadRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get householdLoadRetry;

  /// No description provided for @warningsTimeToday.
  ///
  /// In en, this message translates to:
  /// **'today {time}'**
  String warningsTimeToday(String time);

  /// No description provided for @warningsUpdatedAt.
  ///
  /// In en, this message translates to:
  /// **'As of {time}'**
  String warningsUpdatedAt(String time);

  /// No description provided for @warningsStaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Warnings not up to date'**
  String get warningsStaleTitle;

  /// No description provided for @warningsStaleBody.
  ///
  /// In en, this message translates to:
  /// **'The last complete update was {time}. A warning may have been issued since that is missing here. Listen to the radio, sirens and announcements.'**
  String warningsStaleBody(String time);

  /// No description provided for @warningsClockBody.
  ///
  /// In en, this message translates to:
  /// **'This device\'s clock shows {clock}, but the last complete update was {time}. Check the date and time. Until the next update a warning may be missing here; listen to the radio, sirens and announcements.'**
  String warningsClockBody(String clock, String time);

  /// No description provided for @warningsNeverBody.
  ///
  /// In en, this message translates to:
  /// **'No warnings have been fetched on this device yet; the app needs an internet connection once for that. Until then, listen to the radio, sirens and announcements.'**
  String get warningsNeverBody;

  /// No description provided for @warningsEmptyStale.
  ///
  /// In en, this message translates to:
  /// **'No warnings stored. Whether there are any right now cannot be said without a current update.'**
  String get warningsEmptyStale;

  /// No description provided for @statusSituationStale.
  ///
  /// In en, this message translates to:
  /// **'Out of date'**
  String get statusSituationStale;

  /// No description provided for @statusSituationStaleHint.
  ///
  /// In en, this message translates to:
  /// **'Last update: {time}. Warnings may be missing.'**
  String statusSituationStaleHint(String time);

  /// No description provided for @statusSituationClockHint.
  ///
  /// In en, this message translates to:
  /// **'Last update: {time}, later than this device\'s clock shows. Check the date and time.'**
  String statusSituationClockHint(String time);

  /// No description provided for @statusSituationNever.
  ///
  /// In en, this message translates to:
  /// **'No warnings fetched yet. The app needs the internet once for that.'**
  String get statusSituationNever;

  /// No description provided for @dailyCopyLastAt.
  ///
  /// In en, this message translates to:
  /// **'Last automatic copy: {date} ({age})'**
  String dailyCopyLastAt(String date, String age);

  /// No description provided for @dailyCopyNone.
  ///
  /// In en, this message translates to:
  /// **'No automatic copy yet'**
  String get dailyCopyNone;

  /// No description provided for @dailyCopyHint.
  ///
  /// In en, this message translates to:
  /// **'Once a day the app copies its database and keeps the last seven copies. They are on this device and only help if the database is damaged. They do not replace a backup.'**
  String get dailyCopyHint;

  /// No description provided for @dailyCopyStopped.
  ///
  /// In en, this message translates to:
  /// **'The daily copy of the database no longer succeeds. {reason} Create a backup; the app keeps trying every hour.'**
  String dailyCopyStopped(String reason);

  /// No description provided for @snapshotRestoreAction.
  ///
  /// In en, this message translates to:
  /// **'Restore the automatic copy from {date}'**
  String snapshotRestoreAction(String date);

  /// No description provided for @snapshotRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the automatic copy?'**
  String get snapshotRestoreTitle;

  /// No description provided for @snapshotRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'The household goes back to how it was on {date}. Anything entered after that is missing. The damaged database is not deleted but kept beside it.'**
  String snapshotRestoreBody(String date);

  /// No description provided for @snapshotRestoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get snapshotRestoreConfirm;

  /// No description provided for @snapshotRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'The restore did not work.'**
  String get snapshotRestoreFailed;

  /// No description provided for @errorWidgetText.
  ///
  /// In en, this message translates to:
  /// **'This part of the app could not be shown. What happened is in the error log under Settings → About.'**
  String get errorWidgetText;

  /// No description provided for @errorLogTitle.
  ///
  /// In en, this message translates to:
  /// **'Error log'**
  String get errorLogTitle;

  /// No description provided for @errorLogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No errors recorded.'**
  String get errorLogEmpty;

  /// No description provided for @errorLogCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One entry} other{{count} entries}}. The log stays on this device; it only leaves it if you share it yourself.'**
  String errorLogCount(int count);

  /// No description provided for @errorLogShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get errorLogShow;

  /// No description provided for @errorLogShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get errorLogShare;

  /// No description provided for @errorLogClear.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get errorLogClear;

  /// No description provided for @riverFloodClassUnknown.
  ///
  /// In en, this message translates to:
  /// **'flooded, depth not given'**
  String get riverFloodClassUnknown;

  /// No description provided for @riverFloodNoMap.
  ///
  /// In en, this message translates to:
  /// **'no map for this scenario'**
  String get riverFloodNoMap;

  /// No description provided for @riverFloodUnanswered.
  ///
  /// In en, this message translates to:
  /// **'no answer: the map could not be queried'**
  String get riverFloodUnanswered;

  /// No description provided for @riverFloodSourceNational.
  ///
  /// In en, this message translates to:
  /// **'Source: the Länder\'s flood hazard maps, brought together nationwide by the Federal Institute of Hydrology (geoportal.bafg.de)'**
  String get riverFloodSourceNational;

  /// No description provided for @appLockBiometricTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlock with face or fingerprint'**
  String get appLockBiometricTitle;

  /// No description provided for @appLockBiometricHint.
  ///
  /// In en, this message translates to:
  /// **'Instead of typing the passphrase. It stays, and opens the app when the sensor does not recognise you.'**
  String get appLockBiometricHint;

  /// No description provided for @appLockBiometricReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock PreppSuite'**
  String get appLockBiometricReason;

  /// No description provided for @appLockBiometricButton.
  ///
  /// In en, this message translates to:
  /// **'With face or fingerprint'**
  String get appLockBiometricButton;

  /// No description provided for @appLockBiometricNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Face or fingerprint was not confirmed. The setting stays off.'**
  String get appLockBiometricNotConfirmed;

  /// No description provided for @appLockResetHint.
  ///
  /// In en, this message translates to:
  /// **'If this persists, for example after moving to a new device, the lock can be reset with this device\'s screen lock. The household\'s data is kept.'**
  String get appLockResetHint;

  /// No description provided for @appLockResetButton.
  ///
  /// In en, this message translates to:
  /// **'Reset the lock'**
  String get appLockResetButton;

  /// No description provided for @appLockResetReason.
  ///
  /// In en, this message translates to:
  /// **'Reset the PreppSuite app lock'**
  String get appLockResetReason;

  /// No description provided for @appLockResetConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset the lock without a screen lock?'**
  String get appLockResetConfirmTitle;

  /// No description provided for @appLockResetConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This device has no screen lock that PreppSuite can ask. The app lock will be removed; the household\'s data stays. A new lock can be set up afterwards under Settings → Data and security.'**
  String get appLockResetConfirmBody;

  /// No description provided for @appLockResetConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get appLockResetConfirmAction;

  /// No description provided for @appLockResetRefused.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed. The lock stays in place.'**
  String get appLockResetRefused;

  /// No description provided for @appLockResetFailed.
  ///
  /// In en, this message translates to:
  /// **'The lock could not be reset. Please try again.'**
  String get appLockResetFailed;

  /// No description provided for @appLockResetDone.
  ///
  /// In en, this message translates to:
  /// **'App lock removed. It can be set up again under Settings → Data and security.'**
  String get appLockResetDone;

  /// No description provided for @shoppingListExport.
  ///
  /// In en, this message translates to:
  /// **'Export as a file'**
  String get shoppingListExport;

  /// No description provided for @shoppingListExportDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the shopping list as a file'**
  String get shoppingListExportDialogTitle;

  /// No description provided for @shoppingListExported.
  ///
  /// In en, this message translates to:
  /// **'Shopping list saved as a file.'**
  String get shoppingListExported;

  /// No description provided for @shoppingListBought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get shoppingListBought;

  /// No description provided for @shoppingListBookTicked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 item as bought} other{Add {count} items as bought}}'**
  String shoppingListBookTicked(int count);

  /// No description provided for @shoppingListBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to the stock'**
  String get shoppingListBookTitle;

  /// No description provided for @shoppingListBookHint.
  ///
  /// In en, this message translates to:
  /// **'Suggested is what was missing to the minimum. Enter what you actually bought.'**
  String get shoppingListBookHint;

  /// No description provided for @shoppingListBookConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get shoppingListBookConfirm;

  /// No description provided for @shoppingListBooked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item restocked.} other{{count} items restocked.}}'**
  String shoppingListBooked(int count);

  /// No description provided for @refillReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Get a new prescription'**
  String get refillReminderTitle;

  /// No description provided for @refillReminderBody.
  ///
  /// In en, this message translates to:
  /// **'By your last count, a medicine lasts until {date}.'**
  String refillReminderBody(String date);

  /// No description provided for @inventoryMemberLabel.
  ///
  /// In en, this message translates to:
  /// **'For whom'**
  String get inventoryMemberLabel;

  /// No description provided for @inventoryMemberHelper.
  ///
  /// In en, this message translates to:
  /// **'It then shows on that person’s emergency card, with how long it lasts.'**
  String get inventoryMemberHelper;

  /// No description provided for @inventoryMemberNone.
  ///
  /// In en, this message translates to:
  /// **'For the whole household'**
  String get inventoryMemberNone;

  /// No description provided for @refillLeadLabel.
  ///
  /// In en, this message translates to:
  /// **'Reminder for a new prescription'**
  String get refillLeadLabel;

  /// No description provided for @refillLeadHelper.
  ///
  /// In en, this message translates to:
  /// **'For a pack that is taken from every day. The app then counts from the day you last entered or booked the stock, and reminds you before it runs out.'**
  String get refillLeadHelper;

  /// No description provided for @refillLeadNone.
  ///
  /// In en, this message translates to:
  /// **'None: a reserve nobody takes from'**
  String get refillLeadNone;

  /// No description provided for @refillLeadDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days before it runs out'**
  String refillLeadDays(int days);

  /// No description provided for @emergencyCardStored.
  ///
  /// In en, this message translates to:
  /// **'In the stores'**
  String get emergencyCardStored;

  /// No description provided for @emergencyCardStoredReach.
  ///
  /// In en, this message translates to:
  /// **'{name}: {days}'**
  String emergencyCardStoredReach(String name, String days);

  /// No description provided for @medicationInUse.
  ///
  /// In en, this message translates to:
  /// **'In daily use, counted on {date}: {count} {unit}'**
  String medicationInUse(String date, String count, String unit);

  /// No description provided for @medicationRefillOn.
  ///
  /// In en, this message translates to:
  /// **'Reminder for a new prescription on {date}'**
  String medicationRefillOn(String date);

  /// No description provided for @medicationRefillDue.
  ///
  /// In en, this message translates to:
  /// **'Time for a new prescription'**
  String get medicationRefillDue;

  /// No description provided for @scenarioTitle.
  ///
  /// In en, this message translates to:
  /// **'Without power, water and heating'**
  String get scenarioTitle;

  /// No description provided for @scenarioOpen.
  ///
  /// In en, this message translates to:
  /// **'Work through a scenario'**
  String get scenarioOpen;

  /// No description provided for @scenarioIntro.
  ///
  /// In en, this message translates to:
  /// **'What is missing to get through the chosen time on your own stores. Stock, medicines and energy come from what you entered, the need per person from the supply calculator.'**
  String get scenarioIntro;

  /// No description provided for @scenarioHorizonHours.
  ///
  /// In en, this message translates to:
  /// **'72 hours'**
  String get scenarioHorizonHours;

  /// No description provided for @scenarioHorizonDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String scenarioHorizonDays(int days);

  /// No description provided for @scenarioWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get scenarioWater;

  /// No description provided for @scenarioFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get scenarioFood;

  /// No description provided for @scenarioMedicine.
  ///
  /// In en, this message translates to:
  /// **'Medicines'**
  String get scenarioMedicine;

  /// No description provided for @scenarioEnergy.
  ///
  /// In en, this message translates to:
  /// **'Light, cooking, heat'**
  String get scenarioEnergy;

  /// No description provided for @scenarioNeedHave.
  ///
  /// In en, this message translates to:
  /// **'Needed {needed}, in stock {have}'**
  String scenarioNeedHave(String needed, String have);

  /// No description provided for @scenarioMissing.
  ///
  /// In en, this message translates to:
  /// **'{amount} missing'**
  String scenarioMissing(String amount);

  /// No description provided for @scenarioCovered.
  ///
  /// In en, this message translates to:
  /// **'Covered'**
  String get scenarioCovered;

  /// No description provided for @scenarioNoMedicines.
  ///
  /// In en, this message translates to:
  /// **'No medicine with a daily dose in the stores.'**
  String get scenarioNoMedicines;

  /// No description provided for @scenarioWithoutDose.
  ///
  /// In en, this message translates to:
  /// **'No daily dose, so not worked out: {names}'**
  String scenarioWithoutDose(String names);

  /// No description provided for @scenarioNoEnergyPlan.
  ///
  /// In en, this message translates to:
  /// **'No consumption entered. What your lamp, stove and heater use goes under Energy.'**
  String get scenarioNoEnergyPlan;

  /// No description provided for @scenarioEnergyUses.
  ///
  /// In en, this message translates to:
  /// **'for {uses}'**
  String scenarioEnergyUses(String uses);

  /// No description provided for @scenarioEnergyUnused.
  ///
  /// In en, this message translates to:
  /// **'Stored, but nothing entered that uses it: {kinds}'**
  String scenarioEnergyUnused(String kinds);

  /// No description provided for @scenarioWaterLine.
  ///
  /// In en, this message translates to:
  /// **'Drinking water'**
  String get scenarioWaterLine;

  /// No description provided for @scenarioSource.
  ///
  /// In en, this message translates to:
  /// **'Need per person as in the supply calculator: by the BBK and the BLE where they publish figures, marked there where they do not. Medicines by your daily dose, energy by the consumption you entered for your appliances.'**
  String get scenarioSource;

  /// No description provided for @cardSpeciesDog.
  ///
  /// In en, this message translates to:
  /// **'Dog'**
  String get cardSpeciesDog;

  /// No description provided for @cardSpeciesCat.
  ///
  /// In en, this message translates to:
  /// **'Cat'**
  String get cardSpeciesCat;

  /// No description provided for @cardSpeciesOther.
  ///
  /// In en, this message translates to:
  /// **'Other animal'**
  String get cardSpeciesOther;

  /// No description provided for @categoryPetFood.
  ///
  /// In en, this message translates to:
  /// **'Pet food'**
  String get categoryPetFood;

  /// No description provided for @dailyFoodLabel.
  ///
  /// In en, this message translates to:
  /// **'Food a day'**
  String get dailyFoodLabel;

  /// No description provided for @dailyFoodHelper.
  ///
  /// In en, this message translates to:
  /// **'In the same unit as the stock: for a stock in kilograms and 200 g a day, this says “0.2”. Leave it empty if it is not fed daily.'**
  String get dailyFoodHelper;

  /// No description provided for @inventoryAnimalLabel.
  ///
  /// In en, this message translates to:
  /// **'For which animal'**
  String get inventoryAnimalLabel;

  /// No description provided for @cardSpeciesLabel.
  ///
  /// In en, this message translates to:
  /// **'Card for'**
  String get cardSpeciesLabel;

  /// No description provided for @cardSpeciesPerson.
  ///
  /// In en, this message translates to:
  /// **'A person'**
  String get cardSpeciesPerson;

  /// No description provided for @cardChipNumber.
  ///
  /// In en, this message translates to:
  /// **'Chip or tattoo number'**
  String get cardChipNumber;

  /// No description provided for @cardChipNumberHint.
  ///
  /// In en, this message translates to:
  /// **'It is in the pet passport'**
  String get cardChipNumberHint;

  /// No description provided for @cardVets.
  ///
  /// In en, this message translates to:
  /// **'Vets'**
  String get cardVets;

  /// No description provided for @cardVetHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. regular vet, animal clinic'**
  String get cardVetHint;

  /// No description provided for @cardVetAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a vet'**
  String get cardVetAdd;

  /// No description provided for @cardShelters.
  ///
  /// In en, this message translates to:
  /// **'Who takes the animal in an emergency'**
  String get cardShelters;

  /// No description provided for @cardShelterHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. neighbour, boarding kennel, shelter'**
  String get cardShelterHint;

  /// No description provided for @cardAnimalHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the vaccination record as a PDF under Knowledge → Personal documents, for example with your phone’s scan function. Food and medicines are assigned to this animal in the stores. For drinking water, the number of animals in the household profile still counts.'**
  String get cardAnimalHint;

  /// No description provided for @cardVet.
  ///
  /// In en, this message translates to:
  /// **'Vet'**
  String get cardVet;

  /// No description provided for @checklistFoodGroupsHint.
  ///
  /// In en, this message translates to:
  /// **'The amounts here are per person. The supply groups show how much of them your household already has in its stores.'**
  String get checklistFoodGroupsHint;

  /// No description provided for @knowledgeSuggestionWater.
  ///
  /// In en, this message translates to:
  /// **'Collecting and purifying water.'**
  String get knowledgeSuggestionWater;

  /// No description provided for @knowledgeSuggestionPostDisaster.
  ///
  /// In en, this message translates to:
  /// **'Shelter, sanitation, health and food after a disaster.'**
  String get knowledgeSuggestionPostDisaster;

  /// No description provided for @knowledgeSuggestionAppropedia.
  ///
  /// In en, this message translates to:
  /// **'Appropriate technology for water, sanitation, energy and building with what is at hand.'**
  String get knowledgeSuggestionAppropedia;

  /// No description provided for @kiwixOnDevice.
  ///
  /// In en, this message translates to:
  /// **'This build is already on the device.'**
  String get kiwixOnDevice;

  /// No description provided for @kiwixOtherBuildOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Another build is on the device. Downloading again is worth it if this one is newer.'**
  String get kiwixOtherBuildOnDevice;

  /// No description provided for @kiwixAlreadyHereTitle.
  ///
  /// In en, this message translates to:
  /// **'Already on the device'**
  String get kiwixAlreadyHereTitle;

  /// No description provided for @kiwixAlreadyHereBody.
  ///
  /// In en, this message translates to:
  /// **'“{title}” is already on the device in exactly this build. Download it again, for example because the file is damaged?'**
  String kiwixAlreadyHereBody(String title);

  /// No description provided for @kiwixDownloadAgain.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get kiwixDownloadAgain;

  /// No description provided for @kiwixCrisisShortcuts.
  ///
  /// In en, this message translates to:
  /// **'For an emergency'**
  String get kiwixCrisisShortcuts;

  /// No description provided for @kiwixInEnglish.
  ///
  /// In en, this message translates to:
  /// **'{name}'**
  String kiwixInEnglish(String name);

  /// No description provided for @knowledgeCostsArchives.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 archive, {size} on disk.} other{{count} archives, {size} on disk together.}}'**
  String knowledgeCostsArchives(int count, String size);

  /// No description provided for @knowledgeCostsUnknown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One has no known size until it has been opened once.} other{{count} have no known size until they have been opened once.}}'**
  String knowledgeCostsUnknown(int count);

  /// No description provided for @knowledgeCostsIndexes.
  ///
  /// In en, this message translates to:
  /// **'Search indexes built by the app: {size}.'**
  String knowledgeCostsIndexes(String size);

  /// No description provided for @knowledgeCostsMemory.
  ///
  /// In en, this message translates to:
  /// **'Only one archive is ever open. It unpacks at most {cluster} at a time and keeps up to {cache} in its cache; the others cost only disk space.'**
  String knowledgeCostsMemory(String cluster, String cache);

  /// No description provided for @firstAidVideoPackPublisher.
  ///
  /// In en, this message translates to:
  /// **'Put together by: {who}'**
  String firstAidVideoPackPublisher(String who);

  /// No description provided for @firstAidVideoPackNotStated.
  ///
  /// In en, this message translates to:
  /// **'not stated'**
  String get firstAidVideoPackNotStated;

  /// No description provided for @firstAidVideoPackReviewed.
  ///
  /// In en, this message translates to:
  /// **'Checked, as the pack states: {who}'**
  String firstAidVideoPackReviewed(String who);

  /// No description provided for @firstAidVideoPackNotReviewed.
  ///
  /// In en, this message translates to:
  /// **'Checked by: not stated. The app does not check the films in a pack; the written and drawn guides are what counts.'**
  String get firstAidVideoPackNotReviewed;

  /// No description provided for @knowledgeDownloadsTitle.
  ///
  /// In en, this message translates to:
  /// **'In your Downloads folder'**
  String get knowledgeDownloadsTitle;

  /// No description provided for @knowledgeDownloadsHint.
  ///
  /// In en, this message translates to:
  /// **'Documents not in the library yet, newest first. The app reads only the file names for this; nothing is added until you tap it.'**
  String get knowledgeDownloadsHint;

  /// No description provided for @knowledgeDownloadsTake.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get knowledgeDownloadsTake;

  /// No description provided for @knowledgeDownloadsDismiss.
  ///
  /// In en, this message translates to:
  /// **'Do not suggest again'**
  String get knowledgeDownloadsDismiss;

  /// No description provided for @knowledgeRecognizeAction.
  ///
  /// In en, this message translates to:
  /// **'Recognise text'**
  String get knowledgeRecognizeAction;

  /// No description provided for @knowledgeRecognizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Text recognition'**
  String get knowledgeRecognizeTitle;

  /// No description provided for @knowledgeRecognizeBody.
  ///
  /// In en, this message translates to:
  /// **'The app reads each page of this scan as an image and recognises the text on it, on this device; nothing leaves it. It takes a while, much longer on a phone than on a computer, and many minutes for a long document. Recognised text can have gaps the app does not notice. It is usually enough for searching, not for a transcript.'**
  String get knowledgeRecognizeBody;

  /// No description provided for @knowledgeRecognizeStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting text recognition …'**
  String get knowledgeRecognizeStarting;

  /// No description provided for @knowledgeRecognizeProgress.
  ///
  /// In en, this message translates to:
  /// **'Text recognition: {done} of {total} pages'**
  String knowledgeRecognizeProgress(int done, int total);

  /// No description provided for @knowledgeRecognizeCancel.
  ///
  /// In en, this message translates to:
  /// **'Stop text recognition'**
  String get knowledgeRecognizeCancel;

  /// No description provided for @knowledgeRecognizedNote.
  ///
  /// In en, this message translates to:
  /// **'text recognised from the pages, may have gaps'**
  String get knowledgeRecognizedNote;

  /// No description provided for @knowledgeRecognizeDone.
  ///
  /// In en, this message translates to:
  /// **'{count} characters recognised and searchable.'**
  String knowledgeRecognizeDone(int count);

  /// No description provided for @knowledgeRecognizeNothing.
  ///
  /// In en, this message translates to:
  /// **'No text was recognised on the pages.'**
  String get knowledgeRecognizeNothing;

  /// No description provided for @knowledgeRecognizeFailed.
  ///
  /// In en, this message translates to:
  /// **'Text recognition failed.'**
  String get knowledgeRecognizeFailed;

  /// No description provided for @knowledgeRecognizeNeedsLanguagePack.
  ///
  /// In en, this message translates to:
  /// **'Windows recognises text only in languages whose language pack is installed, and there is none for German or English. One can be added under Settings → Time & language → Language & region.'**
  String get knowledgeRecognizeNeedsLanguagePack;

  /// No description provided for @knowledgeRecognizeNeedsTesseract.
  ///
  /// In en, this message translates to:
  /// **'On Linux the app reads scanned pages with Tesseract, which does not come with it. On Debian and Ubuntu: sudo apt install tesseract-ocr tesseract-ocr-deu'**
  String get knowledgeRecognizeNeedsTesseract;

  /// No description provided for @knowledgeRecognizeUnsupported.
  ///
  /// In en, this message translates to:
  /// **'There is no text recognition on this device.'**
  String get knowledgeRecognizeUnsupported;

  /// No description provided for @neighbourhoodTitle.
  ///
  /// In en, this message translates to:
  /// **'Neighbourhood'**
  String get neighbourhoodTitle;

  /// No description provided for @neighbourhoodEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Offer surplus or help, by QR code'**
  String get neighbourhoodEntryHint;

  /// No description provided for @neighbourhoodCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 offer} other{{count} offers}}'**
  String neighbourhoodCount(int count);

  /// No description provided for @neighbourhoodIntro.
  ///
  /// In en, this message translates to:
  /// **'Offer what you have spare or what you can do, and see what neighbours offer. An offer becomes a QR code holding exactly the text you write: no server, no location, nothing from your stores. Anyone who scans it can read it without PreppSuite.'**
  String get neighbourhoodIntro;

  /// No description provided for @neighbourhoodOwnSection.
  ///
  /// In en, this message translates to:
  /// **'Our offers'**
  String get neighbourhoodOwnSection;

  /// No description provided for @neighbourhoodOwnEmpty.
  ///
  /// In en, this message translates to:
  /// **'No offer yet. What you have spare only helps others if they know about it.'**
  String get neighbourhoodOwnEmpty;

  /// No description provided for @neighbourhoodReceivedSection.
  ///
  /// In en, this message translates to:
  /// **'From neighbours'**
  String get neighbourhoodReceivedSection;

  /// No description provided for @neighbourhoodReceivedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing scanned yet. An offer from next door comes here when you scan its QR code or paste its text.'**
  String get neighbourhoodReceivedEmpty;

  /// No description provided for @neighbourhoodCreate.
  ///
  /// In en, this message translates to:
  /// **'Create an offer'**
  String get neighbourhoodCreate;

  /// No description provided for @neighbourhoodScan.
  ///
  /// In en, this message translates to:
  /// **'Scan an offer'**
  String get neighbourhoodScan;

  /// No description provided for @neighbourhoodPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste text'**
  String get neighbourhoodPaste;

  /// No description provided for @neighbourhoodShowCode.
  ///
  /// In en, this message translates to:
  /// **'Show as QR code'**
  String get neighbourhoodShowCode;

  /// No description provided for @neighbourhoodEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get neighbourhoodEdit;

  /// No description provided for @neighbourhoodDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get neighbourhoodDelete;

  /// No description provided for @neighbourhoodDeleted.
  ///
  /// In en, this message translates to:
  /// **'Offer deleted, on every device of the household.'**
  String get neighbourhoodDeleted;

  /// No description provided for @neighbourhoodOfferedOn.
  ///
  /// In en, this message translates to:
  /// **'offered on {date}'**
  String neighbourhoodOfferedOn(String date);

  /// No description provided for @neighbourhoodKindWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get neighbourhoodKindWater;

  /// No description provided for @neighbourhoodKindFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get neighbourhoodKindFood;

  /// No description provided for @neighbourhoodKindEnergy.
  ///
  /// In en, this message translates to:
  /// **'Power and heat'**
  String get neighbourhoodKindEnergy;

  /// No description provided for @neighbourhoodKindTools.
  ///
  /// In en, this message translates to:
  /// **'Tools and equipment'**
  String get neighbourhoodKindTools;

  /// No description provided for @neighbourhoodKindCare.
  ///
  /// In en, this message translates to:
  /// **'First aid and care'**
  String get neighbourhoodKindCare;

  /// No description provided for @neighbourhoodKindHelp.
  ///
  /// In en, this message translates to:
  /// **'Help and skills'**
  String get neighbourhoodKindHelp;

  /// No description provided for @neighbourhoodKindOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get neighbourhoodKindOther;

  /// No description provided for @neighbourhoodContactLabel.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get neighbourhoodContactLabel;

  /// No description provided for @neighbourhoodFormNew.
  ///
  /// In en, this message translates to:
  /// **'New offer'**
  String get neighbourhoodFormNew;

  /// No description provided for @neighbourhoodFormEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit offer'**
  String get neighbourhoodFormEdit;

  /// No description provided for @neighbourhoodKindField.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get neighbourhoodKindField;

  /// No description provided for @neighbourhoodBodyField.
  ///
  /// In en, this message translates to:
  /// **'What you offer'**
  String get neighbourhoodBodyField;

  /// No description provided for @neighbourhoodBodyHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 20 l of drinking water to spare'**
  String get neighbourhoodBodyHint;

  /// No description provided for @neighbourhoodBodyRequired.
  ///
  /// In en, this message translates to:
  /// **'Say what you are offering.'**
  String get neighbourhoodBodyRequired;

  /// No description provided for @neighbourhoodContactField.
  ///
  /// In en, this message translates to:
  /// **'How to reach you (optional)'**
  String get neighbourhoodContactField;

  /// No description provided for @neighbourhoodContactHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. first name, house number or doorbell – only what you want to share'**
  String get neighbourhoodContactHint;

  /// No description provided for @neighbourhoodFormNote.
  ///
  /// In en, this message translates to:
  /// **'The QR code holds exactly these details and today’s date, nothing else. Anyone who sees or films it has them.'**
  String get neighbourhoodFormNote;

  /// No description provided for @neighbourhoodCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer as QR code'**
  String get neighbourhoodCodeTitle;

  /// No description provided for @neighbourhoodCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Show the code to your neighbours. Any camera app shows its text; PreppSuite adds it to its own list.'**
  String get neighbourhoodCodeHint;

  /// No description provided for @neighbourhoodCodeSemantics.
  ///
  /// In en, this message translates to:
  /// **'QR code holding the offer'**
  String get neighbourhoodCodeSemantics;

  /// No description provided for @neighbourhoodShareText.
  ///
  /// In en, this message translates to:
  /// **'Share as text'**
  String get neighbourhoodShareText;

  /// No description provided for @neighbourhoodScanHint.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the offer’s QR code.'**
  String get neighbourhoodScanHint;

  /// No description provided for @neighbourhoodScanAlternative.
  ///
  /// In en, this message translates to:
  /// **'Without a camera: copy the offer’s text and add it with “Paste text”.'**
  String get neighbourhoodScanAlternative;

  /// No description provided for @neighbourhoodPasteTitle.
  ///
  /// In en, this message translates to:
  /// **'Paste an offer as text'**
  String get neighbourhoodPasteTitle;

  /// No description provided for @neighbourhoodPasteHint.
  ///
  /// In en, this message translates to:
  /// **'The whole text, down to the last line “PreppSuite-Angebot/1 …”'**
  String get neighbourhoodPasteHint;

  /// No description provided for @neighbourhoodPasteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get neighbourhoodPasteConfirm;

  /// No description provided for @neighbourhoodReceiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Add this offer?'**
  String get neighbourhoodReceiveTitle;

  /// No description provided for @neighbourhoodReceiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Add to the list'**
  String get neighbourhoodReceiveConfirm;

  /// No description provided for @neighbourhoodReceived.
  ///
  /// In en, this message translates to:
  /// **'Offer added to the list.'**
  String get neighbourhoodReceived;

  /// No description provided for @neighbourhoodAlreadyKnown.
  ///
  /// In en, this message translates to:
  /// **'This offer is already in the list.'**
  String get neighbourhoodAlreadyKnown;

  /// No description provided for @neighbourhoodNotAnOffer.
  ///
  /// In en, this message translates to:
  /// **'That is not a PreppSuite offer.'**
  String get neighbourhoodNotAnOffer;

  /// No description provided for @neighbourhoodTooNew.
  ///
  /// In en, this message translates to:
  /// **'This offer comes from a newer PreppSuite. Please update the app.'**
  String get neighbourhoodTooNew;

  /// No description provided for @tourOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'A short tour of the app'**
  String get tourOfferTitle;

  /// No description provided for @tourOfferBody.
  ///
  /// In en, this message translates to:
  /// **'{count} stops, about two minutes: where to find help in an emergency and what you can set up beforehand. You can stop at any time and start the tour again later with the question mark at the top or in the settings.'**
  String tourOfferBody(int count);

  /// No description provided for @tourOfferStart.
  ///
  /// In en, this message translates to:
  /// **'Start the tour'**
  String get tourOfferStart;

  /// No description provided for @tourOfferDismiss.
  ///
  /// In en, this message translates to:
  /// **'No, thanks'**
  String get tourOfferDismiss;

  /// No description provided for @tourOpen.
  ///
  /// In en, this message translates to:
  /// **'Tour of the app'**
  String get tourOpen;

  /// No description provided for @tourOpenHint.
  ///
  /// In en, this message translates to:
  /// **'The main areas in {count} steps'**
  String tourOpenHint(int count);

  /// No description provided for @tourProgress.
  ///
  /// In en, this message translates to:
  /// **'Tour, step {step} of {count}'**
  String tourProgress(int step, int count);

  /// No description provided for @tourBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tourBack;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tourDone;

  /// No description provided for @tourEnd.
  ///
  /// In en, this message translates to:
  /// **'End the tour'**
  String get tourEnd;

  /// No description provided for @tourEmergencyBody.
  ///
  /// In en, this message translates to:
  /// **'The emergency numbers are at the top. “{firstAid}” shows step by step what to do, with pictures and a pacer for chest compressions. It works straight away, without internet and without setting anything up. Further down you can see what is still missing for an emergency.'**
  String tourEmergencyBody(String firstAid);

  /// No description provided for @tourWarningsBody.
  ///
  /// In en, this message translates to:
  /// **'Official warnings for your household\'s places, fetched every 15 minutes. The most important current warning appears at the top of every screen, and “{map}” at the top right shows where warnings apply. Which places they cover is set under “{household}”.'**
  String tourWarningsBody(String map, String household);

  /// No description provided for @tourWarningsBodyWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings for your country, fetched every 15 minutes. The most important current warning appears at the top of every screen, and “{map}” at the top right shows where warnings apply. Your country’s official warning service warns of other dangers. The country is set under “{household}”.'**
  String tourWarningsBodyWeather(String map, String household);

  /// No description provided for @tourWarningsBodyVma.
  ///
  /// In en, this message translates to:
  /// **'Weather warnings and VMA, Sweden’s official warnings, fetched every 15 minutes. The most important current warning appears at the top of every screen, and “{map}” at the top right shows where warnings apply. Country and county are set under “{household}”.'**
  String tourWarningsBodyVma(String map, String household);

  /// No description provided for @tourInventoryBody.
  ///
  /// In en, this message translates to:
  /// **'“{add}” records what you keep in store. The app works out how many days your household\'s water and food will last and shows what expires soon.'**
  String tourInventoryBody(String add);

  /// No description provided for @tourChecklistsBody.
  ///
  /// In en, this message translates to:
  /// **'Ready-made lists for being prepared, from the emergency bag to important documents. An item you link to your inventory ticks itself off once there is enough. “{create}” adds lists of your own.'**
  String tourChecklistsBody(String create);

  /// No description provided for @tourMapBody.
  ///
  /// In en, this message translates to:
  /// **'“{download}” at the top right puts a map of your area on the device, so it keeps working when the network fails. “{shelters}” lists shelters and possible places of protection, each marked with whether it is officially confirmed.'**
  String tourMapBody(String download, String shelters);

  /// No description provided for @tourKnowledgeBody.
  ///
  /// In en, this message translates to:
  /// **'Look things up without a network: download an archive such as Wikipedia onto the device. “{documents}” at the top keeps files of your own, manuals as PDFs for example. Both can be searched.'**
  String tourKnowledgeBody(String documents);

  /// No description provided for @tourHouseholdBody.
  ///
  /// In en, this message translates to:
  /// **'What applies to your household in an emergency: the “{plan}” with a meeting point and contacts, the “{cards}” with what the ambulance service needs to know about each of you, and under “{places}” the places you are warned about.'**
  String tourHouseholdBody(String plan, String cards, String places);

  /// No description provided for @tourSettingsBody.
  ///
  /// In en, this message translates to:
  /// **'Under “{data}” you share the household with other devices and make an encrypted backup; under “{appearance}” you choose the language and crisis mode. You will find the tour here again, and behind the question mark on the “{overview}”.'**
  String tourSettingsBody(String data, String appearance, String overview);

  /// No description provided for @warningsRefresh.
  ///
  /// In en, this message translates to:
  /// **'Fetch warnings now'**
  String get warningsRefresh;

  /// No description provided for @warningsRefreshShort.
  ///
  /// In en, this message translates to:
  /// **'Fetch now'**
  String get warningsRefreshShort;

  /// No description provided for @warningsRefreshDone.
  ///
  /// In en, this message translates to:
  /// **'Warnings fetched.'**
  String get warningsRefreshDone;

  /// No description provided for @warningsRefreshIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Not every warning source answered. What arrived is stored, and the next fetch tries again.'**
  String get warningsRefreshIncomplete;

  /// No description provided for @warningsRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Fetch failed: {reason}'**
  String warningsRefreshFailed(String reason);

  /// No description provided for @morseTitle.
  ///
  /// In en, this message translates to:
  /// **'Morse code'**
  String get morseTitle;

  /// No description provided for @morseEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Translate text into Morse and back, send it as a light signal, with a chart of every sign.'**
  String get morseEntryHint;

  /// No description provided for @morseTabTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get morseTabTranslate;

  /// No description provided for @morseTabChart.
  ///
  /// In en, this message translates to:
  /// **'Chart'**
  String get morseTabChart;

  /// No description provided for @morseToMorse.
  ///
  /// In en, this message translates to:
  /// **'Text → Morse'**
  String get morseToMorse;

  /// No description provided for @morseToText.
  ///
  /// In en, this message translates to:
  /// **'Morse → text'**
  String get morseToText;

  /// No description provided for @morseTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get morseTextLabel;

  /// No description provided for @morseCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Morse signals'**
  String get morseCodeLabel;

  /// No description provided for @morseCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Dots and dashes; separate letters with a space and words with /'**
  String get morseCodeHint;

  /// No description provided for @morseResult.
  ///
  /// In en, this message translates to:
  /// **'Result'**
  String get morseResult;

  /// No description provided for @morseCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get morseCopy;

  /// No description provided for @morseCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to the clipboard.'**
  String get morseCopied;

  /// No description provided for @morseCannotSend.
  ///
  /// In en, this message translates to:
  /// **'No Morse signal, left out: {characters}'**
  String morseCannotSend(String characters);

  /// No description provided for @morseUnknownCodes.
  ///
  /// In en, this message translates to:
  /// **'Unknown signals (□): {codes}'**
  String morseUnknownCodes(String codes);

  /// No description provided for @morseSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get morseSpeed;

  /// No description provided for @morseSpeedSlow.
  ///
  /// In en, this message translates to:
  /// **'slow'**
  String get morseSpeedSlow;

  /// No description provided for @morseSpeedMedium.
  ///
  /// In en, this message translates to:
  /// **'medium'**
  String get morseSpeedMedium;

  /// No description provided for @morseSpeedFast.
  ///
  /// In en, this message translates to:
  /// **'fast'**
  String get morseSpeedFast;

  /// No description provided for @morseSend.
  ///
  /// In en, this message translates to:
  /// **'Send as a light signal'**
  String get morseSend;

  /// No description provided for @morseStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get morseStop;

  /// No description provided for @morseLampHint.
  ///
  /// In en, this message translates to:
  /// **'The message repeats, with a long pause at the end. Turn the screen brightness all the way up and hold the screen towards whoever is watching.'**
  String get morseLampHint;

  /// No description provided for @morseLampSending.
  ///
  /// In en, this message translates to:
  /// **'Sign {current} of {total}'**
  String morseLampSending(int current, int total);

  /// No description provided for @morseChartLetters.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get morseChartLetters;

  /// No description provided for @morseChartDigits.
  ///
  /// In en, this message translates to:
  /// **'Figures'**
  String get morseChartDigits;

  /// No description provided for @morseChartPunctuation.
  ///
  /// In en, this message translates to:
  /// **'Punctuation'**
  String get morseChartPunctuation;

  /// No description provided for @morseChartExtensions.
  ///
  /// In en, this message translates to:
  /// **'Language extensions'**
  String get morseChartExtensions;

  /// No description provided for @morseChartExtensionsNote.
  ///
  /// In en, this message translates to:
  /// **'Not part of the international Recommendation; in common use in German and Spanish. CH is only received; text is sent as C and H.'**
  String get morseChartExtensionsNote;

  /// No description provided for @morseChartProsigns.
  ///
  /// In en, this message translates to:
  /// **'Procedure signals'**
  String get morseChartProsigns;

  /// No description provided for @morseProsignSos.
  ///
  /// In en, this message translates to:
  /// **'Distress signal SOS, sent as one sign'**
  String get morseProsignSos;

  /// No description provided for @morseProsignError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get morseProsignError;

  /// No description provided for @morseProsignUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Understood'**
  String get morseProsignUnderstood;

  /// No description provided for @morseProsignWait.
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get morseProsignWait;

  /// No description provided for @morseProsignStart.
  ///
  /// In en, this message translates to:
  /// **'Starting signal'**
  String get morseProsignStart;

  /// No description provided for @morseProsignEndOfMessage.
  ///
  /// In en, this message translates to:
  /// **'End of message'**
  String get morseProsignEndOfMessage;

  /// No description provided for @morseProsignEndOfWork.
  ///
  /// In en, this message translates to:
  /// **'End of work'**
  String get morseProsignEndOfWork;

  /// No description provided for @morseSource.
  ///
  /// In en, this message translates to:
  /// **'Source: Recommendation ITU-R M.1677-1, “International Morse code” (2009).'**
  String get morseSource;

  /// No description provided for @morseDotSpoken.
  ///
  /// In en, this message translates to:
  /// **'short'**
  String get morseDotSpoken;

  /// No description provided for @morseDashSpoken.
  ///
  /// In en, this message translates to:
  /// **'long'**
  String get morseDashSpoken;

  /// No description provided for @deviceChargeLabel.
  ///
  /// In en, this message translates to:
  /// **'Check the battery regularly'**
  String get deviceChargeLabel;

  /// No description provided for @deviceChargeHint.
  ///
  /// In en, this message translates to:
  /// **'Charge and test it. The overview and the list show when it is due again.'**
  String get deviceChargeHint;

  /// No description provided for @deviceChargeEvery.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get deviceChargeEvery;

  /// No description provided for @deviceChargeLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last charged and tested'**
  String get deviceChargeLastChecked;

  /// No description provided for @deviceChargeDueBadge.
  ///
  /// In en, this message translates to:
  /// **'Battery due'**
  String get deviceChargeDueBadge;

  /// No description provided for @deviceChargeStatus.
  ///
  /// In en, this message translates to:
  /// **'Battery · {detail}'**
  String deviceChargeStatus(String detail);

  /// No description provided for @deviceChargeOverviewDue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Battery due: {name}} other{Battery due on {count} devices}}'**
  String deviceChargeOverviewDue(int count, String name);

  /// No description provided for @deviceChargeOverviewNext.
  ///
  /// In en, this message translates to:
  /// **'Battery {name} · {detail}'**
  String deviceChargeOverviewNext(String name, String detail);

  /// No description provided for @deviceChargeReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Check the battery'**
  String get deviceChargeReminderTitle;

  /// No description provided for @deviceChargeReminderBody.
  ///
  /// In en, this message translates to:
  /// **'{name}: charge and test it.'**
  String deviceChargeReminderBody(String name);

  /// No description provided for @phrasebookTitle.
  ///
  /// In en, this message translates to:
  /// **'Phrasebook'**
  String get phrasebookTitle;

  /// No description provided for @phrasebookEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Short sentences for an emergency in ten languages, offline, to show.'**
  String get phrasebookEntryHint;

  /// No description provided for @phrasebookTarget.
  ///
  /// In en, this message translates to:
  /// **'Translate into'**
  String get phrasebookTarget;

  /// No description provided for @phrasebookSearch.
  ///
  /// In en, this message translates to:
  /// **'Find a sentence'**
  String get phrasebookSearch;

  /// No description provided for @phrasebookUnreviewed.
  ///
  /// In en, this message translates to:
  /// **'These translations have not been checked by native speakers. Pick short sentences and, when in doubt, point and use gestures as well.'**
  String get phrasebookUnreviewed;

  /// No description provided for @phrasebookShow.
  ///
  /// In en, this message translates to:
  /// **'Show large'**
  String get phrasebookShow;

  /// No description provided for @phrasebookNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No sentence found.'**
  String get phrasebookNoMatch;

  /// No description provided for @phrasebookGroupBasics.
  ///
  /// In en, this message translates to:
  /// **'Making yourself understood'**
  String get phrasebookGroupBasics;

  /// No description provided for @phrasebookGroupEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get phrasebookGroupEmergency;

  /// No description provided for @phrasebookGroupHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get phrasebookGroupHealth;

  /// No description provided for @phrasebookGroupShelter.
  ///
  /// In en, this message translates to:
  /// **'Shelter and supplies'**
  String get phrasebookGroupShelter;

  /// No description provided for @phrasebookGroupPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get phrasebookGroupPeople;

  /// No description provided for @phrasebookGroupAnswers.
  ///
  /// In en, this message translates to:
  /// **'Answers to point at'**
  String get phrasebookGroupAnswers;

  /// No description provided for @translatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Translator'**
  String get translatorTitle;

  /// No description provided for @translatorEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Free text, translated on this device. Download a language pack once, then offline.'**
  String get translatorEntryHint;

  /// No description provided for @translatorNotInBuild.
  ///
  /// In en, this message translates to:
  /// **'The translator is not part of this build of the app. The phrasebook still works.'**
  String get translatorNotInBuild;

  /// No description provided for @translatorFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get translatorFrom;

  /// No description provided for @translatorTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get translatorTo;

  /// No description provided for @translatorSwap.
  ///
  /// In en, this message translates to:
  /// **'Swap languages'**
  String get translatorSwap;

  /// No description provided for @translatorSameLanguage.
  ///
  /// In en, this message translates to:
  /// **'Both sides are the same language.'**
  String get translatorSameLanguage;

  /// No description provided for @translatorInput.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get translatorInput;

  /// No description provided for @translatorTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translatorTranslate;

  /// No description provided for @translatorFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation failed: {error}'**
  String translatorFailed(String error);

  /// No description provided for @translatorResult.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translatorResult;

  /// No description provided for @translatorMachineNote.
  ///
  /// In en, this message translates to:
  /// **'Machine translation, on this device and offline. It can be wrong: use short sentences, and in an emergency prefer the phrasebook.'**
  String get translatorMachineNote;

  /// No description provided for @translatorSource.
  ///
  /// In en, this message translates to:
  /// **'Language models by Mozilla (Firefox Translations), licence MPL 2.0. They are downloaded from Mozilla\'s server; translating happens only on this device, and no text leaves it.'**
  String get translatorSource;

  /// No description provided for @translatorPacksNeeded.
  ///
  /// In en, this message translates to:
  /// **'A language pack for this direction is missing. Download it once, then it works offline.'**
  String get translatorPacksNeeded;

  /// No description provided for @translatorCatalogueFailed.
  ///
  /// In en, this message translates to:
  /// **'The list of language packs could not be loaded: {error}'**
  String translatorCatalogueFailed(String error);

  /// No description provided for @translatorRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get translatorRetry;

  /// No description provided for @translatorDirection.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String translatorDirection(String from, String to);

  /// No description provided for @translatorPackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{name}: no language pack available at the moment'**
  String translatorPackUnavailable(String name);

  /// No description provided for @translatorDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get translatorDownload;

  /// No description provided for @translatorDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed: {error}'**
  String translatorDownloadFailed(String error);

  /// No description provided for @translatorDownloadAll.
  ///
  /// In en, this message translates to:
  /// **'Download or update all language packs'**
  String get translatorDownloadAll;

  /// No description provided for @translatorDownloadAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Download all language packs?'**
  String get translatorDownloadAllTitle;

  /// No description provided for @translatorUpdateAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Update language packs?'**
  String get translatorUpdateAllTitle;

  /// No description provided for @translatorDownloadAllBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 direction} other{{count} directions}}, {size} in all. They are downloaded one after another, preferably over Wi-Fi. After that PreppSuite translates between all languages without a connection.'**
  String translatorDownloadAllBody(int count, String size);

  /// No description provided for @translatorDownloadAllUpdates.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 of them is a newer version of a pack already here.} other{{count} of them are newer versions of packs already here.}} The old version keeps translating until the new one is downloaded and checked.'**
  String translatorDownloadAllUpdates(int count);

  /// No description provided for @translatorDownloadAllProgress.
  ///
  /// In en, this message translates to:
  /// **'Language packs: {done} of {total} done'**
  String translatorDownloadAllProgress(int done, int total);

  /// No description provided for @translatorDownloadAllStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get translatorDownloadAllStop;

  /// No description provided for @translatorDownloadAllStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping after this pack …'**
  String get translatorDownloadAllStopping;

  /// No description provided for @translatorDownloadAllNothing.
  ///
  /// In en, this message translates to:
  /// **'All language packs are on this device, each in its newest version.'**
  String get translatorDownloadAllNothing;

  /// No description provided for @translatorDownloadAllFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 pack could not be downloaded.} other{{count} packs could not be downloaded.}} Tap again to fetch what is missing.'**
  String translatorDownloadAllFailed(int count);

  /// No description provided for @translatorInstalled.
  ///
  /// In en, this message translates to:
  /// **'On this device ({size})'**
  String translatorInstalled(String size);

  /// No description provided for @translatorRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove language pack'**
  String get translatorRemove;

  /// No description provided for @translatorPackVersion.
  ///
  /// In en, this message translates to:
  /// **'{size} · version {version}'**
  String translatorPackVersion(String size, String version);

  /// No description provided for @phrasebookTranslatorHint.
  ///
  /// In en, this message translates to:
  /// **'Sentence not here? The translator translates free text.'**
  String get phrasebookTranslatorHint;

  /// No description provided for @emergencyCommunicateHeading.
  ///
  /// In en, this message translates to:
  /// **'Communicating without a network'**
  String get emergencyCommunicateHeading;

  /// No description provided for @emergencyOrientationHeading.
  ///
  /// In en, this message translates to:
  /// **'Finding your way without a network'**
  String get emergencyOrientationHeading;

  /// No description provided for @measurementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Readings and hazard maps'**
  String get measurementsTitle;

  /// No description provided for @measurementsHint.
  ///
  /// In en, this message translates to:
  /// **'River levels, radiation, air quality, forest fire, heavy rain and motorway closures'**
  String get measurementsHint;

  /// No description provided for @weatherOutlookTitle.
  ///
  /// In en, this message translates to:
  /// **'Outlook from the weather service'**
  String get weatherOutlookTitle;

  /// No description provided for @weatherOutlookNotAWarning.
  ///
  /// In en, this message translates to:
  /// **'Forecast for {area}, not a warning. Text: Deutscher Wetterdienst, in German.'**
  String weatherOutlookNotAWarning(String area);

  /// No description provided for @weatherOutlookIssued.
  ///
  /// In en, this message translates to:
  /// **'Issued: {when}'**
  String weatherOutlookIssued(String when);

  /// No description provided for @weatherOutlookUntil.
  ///
  /// In en, this message translates to:
  /// **'Until {when}'**
  String weatherOutlookUntil(String when);

  /// No description provided for @weatherOutlookThenUntil.
  ///
  /// In en, this message translates to:
  /// **'After that until {when}'**
  String weatherOutlookThenUntil(String when);

  /// No description provided for @weatherOutlookNoText.
  ///
  /// In en, this message translates to:
  /// **'The weather service sent no text for this period. Whether severe weather is expected is open.'**
  String get weatherOutlookNoText;

  /// No description provided for @weatherOutlookOver.
  ///
  /// In en, this message translates to:
  /// **'This period is over.'**
  String get weatherOutlookOver;

  /// No description provided for @weatherOutlookStale.
  ///
  /// In en, this message translates to:
  /// **'Out of date: what has come up since it was issued is not in it.'**
  String get weatherOutlookStale;

  /// No description provided for @weatherOutlookOffline.
  ///
  /// In en, this message translates to:
  /// **'Cannot be fetched right now. This is the last outlook stored.'**
  String get weatherOutlookOffline;

  /// No description provided for @weatherOutlookFailed.
  ///
  /// In en, this message translates to:
  /// **'The outlook could not be fetched. Whether severe weather is expected is open.'**
  String get weatherOutlookFailed;

  /// No description provided for @weatherOutlookLoading.
  ///
  /// In en, this message translates to:
  /// **'Fetching …'**
  String get weatherOutlookLoading;

  /// No description provided for @weatherOutlookRefresh.
  ///
  /// In en, this message translates to:
  /// **'Reload the outlook'**
  String get weatherOutlookRefresh;

  /// No description provided for @weatherOutlookPrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare: action cards'**
  String get weatherOutlookPrepare;

  /// No description provided for @weatherOutlookTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get weatherOutlookTranslate;

  /// No description provided for @weatherOutlookSource.
  ///
  /// In en, this message translates to:
  /// **'Report at the DWD'**
  String get weatherOutlookSource;

  /// No description provided for @signalToneSwitch.
  ///
  /// In en, this message translates to:
  /// **'Sound as well'**
  String get signalToneSwitch;

  /// No description provided for @signalToneHint.
  ///
  /// In en, this message translates to:
  /// **'Sound carries where light does not: through rubble, round corners, in fog.'**
  String get signalToneHint;

  /// No description provided for @signalToneUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sound is not available on this device. The light still works.'**
  String get signalToneUnavailable;

  /// No description provided for @phraseSpeak.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get phraseSpeak;

  /// No description provided for @phrasebookTranslateQuery.
  ///
  /// In en, this message translates to:
  /// **'Translate “{query}”'**
  String phrasebookTranslateQuery(String query);

  /// No description provided for @morseKey.
  ///
  /// In en, this message translates to:
  /// **'Morse key'**
  String get morseKey;

  /// No description provided for @morseKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Press in time with the light you see: short for a dot, long for a dash. The app learns your speed; the first signs are corrected once there is a short and a long press. With a keyboard, the space bar works too.'**
  String get morseKeyHint;

  /// No description provided for @morseKeyClear.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get morseKeyClear;

  /// No description provided for @translatorPacksTitle.
  ///
  /// In en, this message translates to:
  /// **'Translator language packs'**
  String get translatorPacksTitle;

  /// No description provided for @translatorPacksNone.
  ///
  /// In en, this message translates to:
  /// **'None downloaded yet. The translator fetches a pack as soon as a direction is missing.'**
  String get translatorPacksNone;

  /// No description provided for @translatorPacksSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 direction, {size}} other{{count} directions, {size}}}'**
  String translatorPacksSummary(int count, String size);

  /// No description provided for @translatorPacksOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the translator'**
  String get translatorPacksOpen;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Support PreppSuite'**
  String get supportTitle;

  /// No description provided for @supportBody.
  ///
  /// In en, this message translates to:
  /// **'PreppSuite is free, shows no ads and needs no account. If you would like to support the work on it, you can give something on Ko-fi. The page opens in your browser.'**
  String get supportBody;

  /// No description provided for @supportOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not be opened. The address is {address}.'**
  String supportOpenFailed(String address);

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyCardBody.
  ///
  /// In en, this message translates to:
  /// **'What the app stores and which services it asks, and when'**
  String get privacyPolicyCardBody;

  /// No description provided for @privacyPolicyOnline.
  ///
  /// In en, this message translates to:
  /// **'Online version'**
  String get privacyPolicyOnline;

  /// No description provided for @privacyPolicyOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'The browser could not be opened. The address is {address}.'**
  String privacyPolicyOpenFailed(String address);

  /// No description provided for @privacyPolicyLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'The text could not be loaded.'**
  String get privacyPolicyLoadFailed;

  /// No description provided for @warningEasyGerman.
  ///
  /// In en, this message translates to:
  /// **'Easy German (Leichte Sprache)'**
  String get warningEasyGerman;

  /// No description provided for @warningOfficialTranslation.
  ///
  /// In en, this message translates to:
  /// **'Official translation: {language}'**
  String warningOfficialTranslation(String language);

  /// The title of a warning the publisher has ended, where the title is not the German headline that already says so.
  ///
  /// In en, this message translates to:
  /// **'All clear: {title}'**
  String warningAllClearTitle(String title);

  /// Above the details of a message that ends its warning. The publisher sometimes leaves the old instructions in it.
  ///
  /// In en, this message translates to:
  /// **'All clear: this message ends the warning.'**
  String get warningAllClearNote;

  /// No description provided for @warningGermanOriginal.
  ///
  /// In en, this message translates to:
  /// **'Official text in German'**
  String get warningGermanOriginal;

  /// No description provided for @warningExtraLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Also show warnings in'**
  String get warningExtraLanguageTitle;

  /// No description provided for @warningExtraLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'The official translation where the German Federal Office sends one. The German text remains authoritative.'**
  String get warningExtraLanguageHint;

  /// No description provided for @warningExtraLanguageNone.
  ///
  /// In en, this message translates to:
  /// **'No other language'**
  String get warningExtraLanguageNone;

  /// No description provided for @warningReadAloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get warningReadAloud;

  /// No description provided for @warningStopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get warningStopReading;

  /// No description provided for @translatorConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get translatorConversation;

  /// No description provided for @translatorConversationFlip.
  ///
  /// In en, this message translates to:
  /// **'Turn the upper half round'**
  String get translatorConversationFlip;

  /// No description provided for @translatorConversationNeedsBoth.
  ///
  /// In en, this message translates to:
  /// **'A conversation needs both directions: what you write goes one way, the answer comes back the other.'**
  String get translatorConversationNeedsBoth;

  /// No description provided for @translatorFromPhoto.
  ///
  /// In en, this message translates to:
  /// **'Text from a photo'**
  String get translatorFromPhoto;

  /// No description provided for @translatorPhotoReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the text …'**
  String get translatorPhotoReading;

  /// No description provided for @translatorPhotoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get translatorPhotoCamera;

  /// No description provided for @translatorPhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get translatorPhotoGallery;

  /// No description provided for @translatorPhotoNothing.
  ///
  /// In en, this message translates to:
  /// **'No text was found in the photo.'**
  String get translatorPhotoNothing;

  /// No description provided for @translatorPhotoNote.
  ///
  /// In en, this message translates to:
  /// **'Read from a photo – check it before translating, recognition can miss letters.'**
  String get translatorPhotoNote;

  /// No description provided for @translatorPhotoScript.
  ///
  /// In en, this message translates to:
  /// **'Text recognition on this device cannot read this script yet.'**
  String get translatorPhotoScript;

  /// No description provided for @translatorPhotoNeedsLanguagePack.
  ///
  /// In en, this message translates to:
  /// **'Windows only recognises text in languages whose language pack is installed, and there is none for {language}. It can be added under Settings → Time & language → Language & region.'**
  String translatorPhotoNeedsLanguagePack(String language);

  /// No description provided for @meetingPlaceSet.
  ///
  /// In en, this message translates to:
  /// **'Put it on the map'**
  String get meetingPlaceSet;

  /// No description provided for @meetingPlaceChange.
  ///
  /// In en, this message translates to:
  /// **'Move on the map'**
  String get meetingPlaceChange;

  /// No description provided for @meetingPlaceRemove.
  ///
  /// In en, this message translates to:
  /// **'Take off the map'**
  String get meetingPlaceRemove;

  /// No description provided for @meetingPlaceDeviceOnly.
  ///
  /// In en, this message translates to:
  /// **'Only on this device, like your own places on the map'**
  String get meetingPlaceDeviceOnly;

  /// No description provided for @meetingPlaceWay.
  ///
  /// In en, this message translates to:
  /// **'How far, which way'**
  String get meetingPlaceWay;

  /// No description provided for @meetingPlaceLocating.
  ///
  /// In en, this message translates to:
  /// **'Finding where you are …'**
  String get meetingPlaceLocating;

  /// No description provided for @meetingPlaceOnMap.
  ///
  /// In en, this message translates to:
  /// **'Show on the map'**
  String get meetingPlaceOnMap;

  /// No description provided for @wayStraightLine.
  ///
  /// In en, this message translates to:
  /// **'As the crow flies, not a route.'**
  String get wayStraightLine;

  /// No description provided for @wayCompassAccuracy.
  ///
  /// In en, this message translates to:
  /// **'The arrow is accurate to about {degrees}°.'**
  String wayCompassAccuracy(int degrees);

  /// No description provided for @wayCompassInaccurate.
  ///
  /// In en, this message translates to:
  /// **'The compass is too inaccurate for an arrow right now. Keep away from cars and metal and move the phone in a figure of eight.'**
  String get wayCompassInaccurate;

  /// No description provided for @wayCompassMissing.
  ///
  /// In en, this message translates to:
  /// **'This device has no compass, so there is no arrow.'**
  String get wayCompassMissing;

  /// No description provided for @wayTooClose.
  ///
  /// In en, this message translates to:
  /// **'Your position is only accurate to about {metres} m. This close to the destination an arrow would mislead.'**
  String wayTooClose(int metres);

  /// No description provided for @placePickerHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to set the point. “My location” puts it where you are.'**
  String get placePickerHint;

  /// No description provided for @placePickerUse.
  ///
  /// In en, this message translates to:
  /// **'Use this point'**
  String get placePickerUse;

  /// No description provided for @paperMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Print a map of the area'**
  String get paperMapTitle;

  /// No description provided for @paperMapIntro.
  ///
  /// In en, this message translates to:
  /// **'A sheet with the map around one place, for when no device is running any more. It is made on this device from the offline map.'**
  String get paperMapIntro;

  /// No description provided for @paperMapNoMap.
  ///
  /// In en, this message translates to:
  /// **'The sheet is made from the offline map, and there is none on this device yet.'**
  String get paperMapNoMap;

  /// No description provided for @paperMapNotPrintable.
  ///
  /// In en, this message translates to:
  /// **'The offline map on this device comes from MapTiler. Printing is only part of its paid plans, so the app does not print it. It works with a map from OpenFreeMap: choose OpenFreeMap as the source when downloading.'**
  String get paperMapNotPrintable;

  /// No description provided for @paperMapCentre.
  ///
  /// In en, this message translates to:
  /// **'Centre of the sheet'**
  String get paperMapCentre;

  /// No description provided for @paperMapCentreMissing.
  ///
  /// In en, this message translates to:
  /// **'First choose a place for the centre.'**
  String get paperMapCentreMissing;

  /// No description provided for @paperMapPick.
  ///
  /// In en, this message translates to:
  /// **'Choose on the map'**
  String get paperMapPick;

  /// No description provided for @paperMapPicked.
  ///
  /// In en, this message translates to:
  /// **'Chosen point'**
  String get paperMapPicked;

  /// No description provided for @paperMapScale.
  ///
  /// In en, this message translates to:
  /// **'Scale'**
  String get paperMapScale;

  /// No description provided for @paperMapScaleOnFoot.
  ///
  /// In en, this message translates to:
  /// **'On foot'**
  String get paperMapScaleOnFoot;

  /// No description provided for @paperMapScaleDistrict.
  ///
  /// In en, this message translates to:
  /// **'Village or district'**
  String get paperMapScaleDistrict;

  /// No description provided for @paperMapScaleSurroundings.
  ///
  /// In en, this message translates to:
  /// **'Surroundings'**
  String get paperMapScaleSurroundings;

  /// No description provided for @paperMapCovers.
  ///
  /// In en, this message translates to:
  /// **'The sheet shows about {width} × {height} km.'**
  String paperMapCovers(String width, String height);

  /// No description provided for @paperMapPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places numbered on the sheet'**
  String get paperMapPlaces;

  /// No description provided for @paperMapPlacesNone.
  ///
  /// In en, this message translates to:
  /// **'No places yet. Meeting points are set in the emergency plan, others under “My places” on the map.'**
  String get paperMapPlacesNone;

  /// No description provided for @paperMapPlacesFull.
  ///
  /// In en, this message translates to:
  /// **'No more than {count} numbers fit on one sheet.'**
  String paperMapPlacesFull(int count);

  /// No description provided for @paperMapPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Whoever gets hold of the sheet sees these places and the centre of the map. In the app they stay on this device.'**
  String get paperMapPrivacy;

  /// No description provided for @paperMapNotCovered.
  ///
  /// In en, this message translates to:
  /// **'The offline map does not reach this place.'**
  String get paperMapNotCovered;

  /// No description provided for @paperMapPartly.
  ///
  /// In en, this message translates to:
  /// **'The offline map covers only part of the sheet. The rest is coarser or stays white.'**
  String get paperMapPartly;

  /// No description provided for @paperMapCoarse.
  ///
  /// In en, this message translates to:
  /// **'The offline map is coarser than this scale, small streets are missing. Choose a larger area or download the region in more detail.'**
  String get paperMapCoarse;

  /// No description provided for @paperMapPrint.
  ///
  /// In en, this message translates to:
  /// **'Print or save as PDF'**
  String get paperMapPrint;

  /// No description provided for @paperMapDrawing.
  ///
  /// In en, this message translates to:
  /// **'Drawing the map …'**
  String get paperMapDrawing;

  /// No description provided for @paperMapFailed.
  ///
  /// In en, this message translates to:
  /// **'The sheet could not be made.'**
  String get paperMapFailed;

  /// No description provided for @paperMapSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Map of the area'**
  String get paperMapSheetTitle;

  /// No description provided for @paperMapSheetTitleAround.
  ///
  /// In en, this message translates to:
  /// **'Map of the area: {label}'**
  String paperMapSheetTitleAround(String label);

  /// No description provided for @paperMapSheetScale.
  ///
  /// In en, this message translates to:
  /// **'Scale 1:{ratio}, 1 cm is {metres} m. This holds only when printed at actual size (100%), the bar always does.'**
  String paperMapSheetScale(String ratio, String metres);

  /// No description provided for @paperMapOffSheet.
  ///
  /// In en, this message translates to:
  /// **'{label} (not on the sheet: {way})'**
  String paperMapOffSheet(String label, String way);

  /// No description provided for @translatorPhotoDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data for text recognition'**
  String get translatorPhotoDataTitle;

  /// No description provided for @translatorPhotoDataNeeded.
  ///
  /// In en, this message translates to:
  /// **'To read {language} from a photo, text recognition needs data for that language: {size}, fetched once, then without a network.'**
  String translatorPhotoDataNeeded(String language, String size);

  /// No description provided for @translatorPhotoDataBetter.
  ///
  /// In en, this message translates to:
  /// **'Text recognition reads {language} without data of its own too, but letters such as ł, ş or ñ are often lost. With the data for {language} ({size}, fetched once) it reads them properly.'**
  String translatorPhotoDataBetter(String language, String size);

  /// No description provided for @translatorPhotoDataFetch.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get translatorPhotoDataFetch;

  /// No description provided for @translatorPhotoDataWithout.
  ///
  /// In en, this message translates to:
  /// **'Read without'**
  String get translatorPhotoDataWithout;

  /// No description provided for @translatorPhotoDataLoading.
  ///
  /// In en, this message translates to:
  /// **'Fetching the data for {language} …'**
  String translatorPhotoDataLoading(String language);

  /// No description provided for @translatorPhotoDataFailed.
  ///
  /// In en, this message translates to:
  /// **'The data could not be fetched: {error}'**
  String translatorPhotoDataFailed(String error);

  /// No description provided for @translatorPhotoNeedsTesseractLanguage.
  ///
  /// In en, this message translates to:
  /// **'On Linux the app reads photos with Tesseract, which has no data for {language} here. On Debian and Ubuntu: sudo apt install {package}'**
  String translatorPhotoNeedsTesseractLanguage(String language, String package);

  /// No description provided for @translatorOcrDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Text recognition for photos'**
  String get translatorOcrDataTitle;

  /// No description provided for @translatorOcrDataSummary.
  ///
  /// In en, this message translates to:
  /// **'{languages} · {size}'**
  String translatorOcrDataSummary(String languages, String size);

  /// No description provided for @firstAidVideoPackInvalidImport.
  ///
  /// In en, this message translates to:
  /// **'The video pack is incomplete, damaged or exceeds the allowed size.'**
  String get firstAidVideoPackInvalidImport;

  /// No description provided for @documentDeadlineEdit.
  ///
  /// In en, this message translates to:
  /// **'Dates and original'**
  String get documentDeadlineEdit;

  /// No description provided for @documentValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get documentValidUntil;

  /// No description provided for @documentRemindOn.
  ///
  /// In en, this message translates to:
  /// **'Remind on'**
  String get documentRemindOn;

  /// No description provided for @documentReviewedOn.
  ///
  /// In en, this message translates to:
  /// **'Last reviewed'**
  String get documentReviewedOn;

  /// No description provided for @documentOriginalLocation.
  ///
  /// In en, this message translates to:
  /// **'Where the original is kept'**
  String get documentOriginalLocation;

  /// No description provided for @documentDateUnset.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get documentDateUnset;

  /// No description provided for @documentDateClear.
  ///
  /// In en, this message translates to:
  /// **'Clear {field}'**
  String documentDateClear(String field);

  /// No description provided for @documentReviewedToday.
  ///
  /// In en, this message translates to:
  /// **'Reviewed today'**
  String get documentReviewedToday;

  /// No description provided for @documentReminderAfterExpiry.
  ///
  /// In en, this message translates to:
  /// **'The reminder must be on or before the expiry date.'**
  String get documentReminderAfterExpiry;

  /// No description provided for @documentReminderHint.
  ///
  /// In en, this message translates to:
  /// **'When notifications are enabled, a reminder is scheduled for 9 am. Only a general message appears on the lock screen.'**
  String get documentReminderHint;

  /// No description provided for @documentReminderInAppOnly.
  ///
  /// In en, this message translates to:
  /// **'On this platform, due dates are shown in the app.'**
  String get documentReminderInAppOnly;

  /// No description provided for @documentDeadlineSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get documentDeadlineSave;

  /// No description provided for @documentDeadlineSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The dates could not be saved. Please try again.'**
  String get documentDeadlineSaveFailed;

  /// No description provided for @documentReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Document reminder'**
  String get documentReminderTitle;

  /// No description provided for @documentReminderBody.
  ///
  /// In en, this message translates to:
  /// **'A document is due for review. You will find it under Knowledge → “Personal documents”.'**
  String get documentReminderBody;

  /// No description provided for @documentExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired: {date}'**
  String documentExpired(String date);

  /// No description provided for @documentExpiresToday.
  ///
  /// In en, this message translates to:
  /// **'Expires today'**
  String get documentExpiresToday;

  /// No description provided for @documentReminderDue.
  ///
  /// In en, this message translates to:
  /// **'Review due'**
  String get documentReminderDue;

  /// No description provided for @documentValidUntilValue.
  ///
  /// In en, this message translates to:
  /// **'Valid until: {date}'**
  String documentValidUntilValue(String date);

  /// No description provided for @documentRemindOnValue.
  ///
  /// In en, this message translates to:
  /// **'Reminder: {date}'**
  String documentRemindOnValue(String date);

  /// No description provided for @documentReviewedOnValue.
  ///
  /// In en, this message translates to:
  /// **'Last reviewed: {date}'**
  String documentReviewedOnValue(String date);

  /// No description provided for @documentOriginalLocationValue.
  ///
  /// In en, this message translates to:
  /// **'Original: {location}'**
  String documentOriginalLocationValue(String location);

  /// No description provided for @documentShowAll.
  ///
  /// In en, this message translates to:
  /// **'All documents'**
  String get documentShowAll;

  /// No description provided for @documentDueCount.
  ///
  /// In en, this message translates to:
  /// **'Due dates: {count}'**
  String documentDueCount(int count);

  /// No description provided for @documentActions.
  ///
  /// In en, this message translates to:
  /// **'Document actions'**
  String get documentActions;

  /// No description provided for @offlineProbeTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline trial'**
  String get offlineProbeTitle;

  /// No description provided for @offlineProbeIntro.
  ///
  /// In en, this message translates to:
  /// **'Reads samples from saved maps, knowledge archives, documents and language packs. Up to 100 items, documents up to 32 MB.'**
  String get offlineProbeIntro;

  /// No description provided for @offlineProbeNetworkHint.
  ///
  /// In en, this message translates to:
  /// **'The app does not contact online services during this check. File providers may still fetch content. Disconnect the network first for a true offline trial; the app does not change your network settings.'**
  String get offlineProbeNetworkHint;

  /// No description provided for @offlineProbeNetworkDisconnected.
  ///
  /// In en, this message translates to:
  /// **'I have disconnected the network for this test.'**
  String get offlineProbeNetworkDisconnected;

  /// No description provided for @offlineProbeStart.
  ///
  /// In en, this message translates to:
  /// **'Start offline trial'**
  String get offlineProbeStart;

  /// No description provided for @offlineProbeReadTest.
  ///
  /// In en, this message translates to:
  /// **'Start read test'**
  String get offlineProbeReadTest;

  /// No description provided for @offlineProbeRunning.
  ///
  /// In en, this message translates to:
  /// **'Checking saved content one item at a time…'**
  String get offlineProbeRunning;

  /// No description provided for @offlineProbeStopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping the check…'**
  String get offlineProbeStopping;

  /// No description provided for @offlineProbeStop.
  ///
  /// In en, this message translates to:
  /// **'Stop check'**
  String get offlineProbeStop;

  /// No description provided for @offlineProbeAt.
  ///
  /// In en, this message translates to:
  /// **'{mode} · {date}'**
  String offlineProbeAt(String mode, String date);

  /// No description provided for @offlineProbeSummary.
  ///
  /// In en, this message translates to:
  /// **'{passed} readable · {failed} failed · {unchecked} not checked'**
  String offlineProbeSummary(int passed, int failed, int unchecked);

  /// No description provided for @offlineProbeFailed.
  ///
  /// In en, this message translates to:
  /// **'The check could not be loaded completely. Please try again.'**
  String get offlineProbeFailed;

  /// No description provided for @offlineProbeReadable.
  ///
  /// In en, this message translates to:
  /// **'Sample read successfully'**
  String get offlineProbeReadable;

  /// No description provided for @offlineProbeMissing.
  ///
  /// In en, this message translates to:
  /// **'No content configured'**
  String get offlineProbeMissing;

  /// No description provided for @offlineProbeUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Cannot be checked on this device'**
  String get offlineProbeUnsupported;

  /// No description provided for @offlineProbeUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unreadable or damaged; check it in its section.'**
  String get offlineProbeUnreadable;

  /// No description provided for @offlineProbeLimit.
  ///
  /// In en, this message translates to:
  /// **'Check limit reached; open the content directly.'**
  String get offlineProbeLimit;

  /// No description provided for @offlineProbeTimeout.
  ///
  /// In en, this message translates to:
  /// **'Time limit reached; open the content directly.'**
  String get offlineProbeTimeout;

  /// No description provided for @offlineProbeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Check cancelled'**
  String get offlineProbeCancelled;

  /// No description provided for @offlineProbeNoSample.
  ///
  /// In en, this message translates to:
  /// **'No suitable sample found; open the content directly.'**
  String get offlineProbeNoSample;

  /// No description provided for @offlineProbeMap.
  ///
  /// In en, this message translates to:
  /// **'Offline map'**
  String get offlineProbeMap;

  /// No description provided for @offlineProbeArchive.
  ///
  /// In en, this message translates to:
  /// **'Knowledge archive'**
  String get offlineProbeArchive;

  /// No description provided for @offlineProbeDocument.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get offlineProbeDocument;

  /// No description provided for @offlineProbeTranslation.
  ///
  /// In en, this message translates to:
  /// **'Language pack'**
  String get offlineProbeTranslation;

  /// No description provided for @offlineProbeOther.
  ///
  /// In en, this message translates to:
  /// **'Further content'**
  String get offlineProbeOther;

  /// No description provided for @documentNoDeadlinesDue.
  ///
  /// In en, this message translates to:
  /// **'No document deadlines are currently due.'**
  String get documentNoDeadlinesDue;

  /// No description provided for @offlineProbeReadMode.
  ///
  /// In en, this message translates to:
  /// **'Read test'**
  String get offlineProbeReadMode;

  /// No description provided for @inventoryInvalidNumbers.
  ///
  /// In en, this message translates to:
  /// **'Invalid stock values: please correct the amounts and nutrition of the affected items. They are not counted as available supplies.'**
  String get inventoryInvalidNumbers;

  /// Like inventoryInvalidNumbers, naming the items concerned.
  ///
  /// In en, this message translates to:
  /// **'Invalid stock values in: {names}. Please correct the amounts and nutrition there. They are not counted as available supplies.'**
  String inventoryInvalidNumbersIn(String names);

  /// No description provided for @errorInputLimit.
  ///
  /// In en, this message translates to:
  /// **'The file exceeds the supported size or processing limits. Please use a smaller file.'**
  String get errorInputLimit;

  /// No description provided for @broadcastRadioTitle.
  ///
  /// In en, this message translates to:
  /// **'Radio without internet'**
  String get broadcastRadioTitle;

  /// No description provided for @broadcastRadioEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Which stations inform here, and your FM frequencies'**
  String get broadcastRadioEntryHint;

  /// No description provided for @broadcastRadioIntro.
  ///
  /// In en, this message translates to:
  /// **'When the internet and mobile network fail, the radio remains. Official warnings also go to the broadcasters through the federal Modular Warning System. A battery or crank radio receives them without a network.'**
  String get broadcastRadioIntro;

  /// No description provided for @broadcastRadioState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get broadcastRadioState;

  /// No description provided for @broadcastRadioChooseState.
  ///
  /// In en, this message translates to:
  /// **'Choose a state'**
  String get broadcastRadioChooseState;

  /// No description provided for @broadcastRadioRoleState.
  ///
  /// In en, this message translates to:
  /// **'Programme for {state}'**
  String broadcastRadioRoleState(String state);

  /// No description provided for @broadcastRadioRoleNews.
  ///
  /// In en, this message translates to:
  /// **'News and information'**
  String get broadcastRadioRoleNews;

  /// No description provided for @broadcastRadioRoleNational.
  ///
  /// In en, this message translates to:
  /// **'Nationwide'**
  String get broadcastRadioRoleNational;

  /// No description provided for @broadcastRadioUkwAndDab.
  ///
  /// In en, this message translates to:
  /// **'FM and DAB+'**
  String get broadcastRadioUkwAndDab;

  /// No description provided for @broadcastRadioDabUkwOnlyIn.
  ///
  /// In en, this message translates to:
  /// **'DAB+, on FM only in {place}'**
  String broadcastRadioDabUkwOnlyIn(String place);

  /// No description provided for @broadcastRadioFrequencyHere.
  ///
  /// In en, this message translates to:
  /// **'Here: {mhz} MHz'**
  String broadcastRadioFrequencyHere(String mhz);

  /// No description provided for @broadcastRadioFrequencyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add frequency'**
  String get broadcastRadioFrequencyAdd;

  /// No description provided for @broadcastRadioFrequencyTitle.
  ///
  /// In en, this message translates to:
  /// **'FM frequency of {name}'**
  String broadcastRadioFrequencyTitle(String name);

  /// No description provided for @broadcastRadioFrequencyHint.
  ///
  /// In en, this message translates to:
  /// **'The frequency where you live, for example 95.6. Leave empty to remove it.'**
  String get broadcastRadioFrequencyHint;

  /// No description provided for @broadcastRadioFrequencyInvalid.
  ///
  /// In en, this message translates to:
  /// **'An FM frequency lies between 87.5 and 108 MHz, in steps of 0.05.'**
  String get broadcastRadioFrequencyInvalid;

  /// No description provided for @broadcastRadioTuneTitle.
  ///
  /// In en, this message translates to:
  /// **'How to find the station'**
  String get broadcastRadioTuneTitle;

  /// No description provided for @broadcastRadioTuneUkw.
  ///
  /// In en, this message translates to:
  /// **'FM: start a station scan. Most radios show the programme\'s name (RDS).'**
  String get broadcastRadioTuneUkw;

  /// No description provided for @broadcastRadioTuneDab.
  ///
  /// In en, this message translates to:
  /// **'DAB+: start a scan and choose the programme from the list.'**
  String get broadcastRadioTuneDab;

  /// No description provided for @broadcastRadioTuneNow.
  ///
  /// In en, this message translates to:
  /// **'Add the frequency for where you live now, while the network works. The broadcasters list it on their sites under reception, or you read it off the radio. Frequencies added here count for the whole household.'**
  String get broadcastRadioTuneNow;

  /// No description provided for @broadcastRadioLockedNote.
  ///
  /// In en, this message translates to:
  /// **'This page shows the frequencies the household wrote down only once the app is unlocked.'**
  String get broadcastRadioLockedNote;

  /// No description provided for @broadcastRadioLookUp.
  ///
  /// In en, this message translates to:
  /// **'Frequencies on {host}'**
  String broadcastRadioLookUp(String host);

  /// No description provided for @broadcastRadioSource.
  ///
  /// In en, this message translates to:
  /// **'Programme names and distribution as in the official publication of the radio programmes of the ARD state broadcasters and Deutschlandradio (§ 29 (4) Medienstaatsvertrag), as of 1 February 2022. This page names no frequencies itself: every programme has many transmitters, and a wrong one would be a radio searching for nothing.'**
  String get broadcastRadioSource;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Without access to the location the position cannot be found. Access can be allowed in the system settings.'**
  String get locationDenied;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The location cannot be found right now. It works better outdoors or by a window.'**
  String get locationUnavailable;

  /// No description provided for @transferWorking.
  ///
  /// In en, this message translates to:
  /// **'Transferring … Keep both devices awake and close together. With many photos this takes a while.'**
  String get transferWorking;

  /// No description provided for @transferWorkingStay.
  ///
  /// In en, this message translates to:
  /// **'The transfer is still running. Please wait until it has finished.'**
  String get transferWorkingStay;

  /// No description provided for @lockScreenCardFileName.
  ///
  /// In en, this message translates to:
  /// **'emergency-card-lock-screen'**
  String get lockScreenCardFileName;

  /// No description provided for @articleBookmarkAdd.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get articleBookmarkAdd;

  /// No description provided for @articleBookmarkRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get articleBookmarkRemove;

  /// No description provided for @supplyCalculatorNotesAction.
  ///
  /// In en, this message translates to:
  /// **'Notes on this calculation'**
  String get supplyCalculatorNotesAction;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
