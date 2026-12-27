import '../../../l10n/generated/app_localizations.dart';

/// What the feeds of a household's country can speak about, and so what
/// their silence means (#524).
///
/// The BBK's sources carry every official warning in Germany: fire and
/// smoke, hazardous substances, drinking water, floods, the weather. For
/// every other country the app asks MeteoAlarm, and that is the weather
/// alone; in Sweden the messages to the public come with it (#531). The
/// lamp, the home screen widget and the empty list said "no official
/// warning" there all the same, about dangers nobody had asked after.
/// Every sentence that states there is none takes its words from here, so
/// that a new one cannot forget to ask.
enum WarningCoverage {
  /// Every official warning.
  official,

  /// The weather, and Sweden's messages to the public (VMA).
  weatherAndVma,

  /// The weather, and nothing else.
  weather,
}

/// What the feeds for [countryCode] cover.
///
/// Whether they have answered is not asked here. That is for whoever says
/// these words, by the age of the state, and in Sweden it takes both feeds
/// to be current (`WarningPollStatus.currentAt`).
WarningCoverage warningCoverage(String countryCode) => switch (countryCode) {
  'DE' => WarningCoverage.official,
  'SE' => WarningCoverage.weatherAndVma,
  _ => WarningCoverage.weather,
};

/// "There is none", in as many words as the place has room for.
extension QuietWarningWords on WarningCoverage {
  /// The situation lamp and the home screen widget.
  String quiet(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.statusSituationQuiet,
    WarningCoverage.weatherAndVma => l10n.statusSituationQuietVma,
    WarningCoverage.weather => l10n.statusSituationQuietWeather,
  };

  /// The line under [quiet] on the lamp.
  String quietHint(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.statusSituationQuietHint,
    WarningCoverage.weatherAndVma => l10n.statusSituationQuietVmaHint,
    WarningCoverage.weather => l10n.statusSituationQuietWeatherHint,
  };

  /// The warning list with nothing in it.
  String emptyList(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.warningsEmpty,
    WarningCoverage.weatherAndVma => l10n.warningsEmptyVma,
    WarningCoverage.weather => l10n.warningsEmptyWeather,
  };

  /// The briefing at the top of the overview.
  String quietBriefing(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.operationsQuiet,
    WarningCoverage.weatherAndVma => l10n.operationsQuietVma,
    WarningCoverage.weather => l10n.operationsQuietWeather,
  };

  /// The overview's warning card.
  String quietCard(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.overviewNoWarnings,
    WarningCoverage.weatherAndVma => l10n.overviewNoWarningsVma,
    WarningCoverage.weather => l10n.overviewNoWarningsWeather,
  };

  /// The emergency screen.
  String quietEmergency(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.emergencyNoWarnings,
    WarningCoverage.weatherAndVma => l10n.emergencyNoWarningsVma,
    WarningCoverage.weather => l10n.emergencyNoWarningsWeather,
  };

  /// The situation map with nothing to draw.
  String emptyMap(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.warningSituationMapEmpty,
    WarningCoverage.weatherAndVma => l10n.warningSituationMapEmptyVma,
    WarningCoverage.weather => l10n.warningSituationMapEmptyWeather,
  };

  /// The tour, at the warnings.
  String tourBody(
    AppLocalizations l10n, {
    required String map,
    required String household,
  }) => switch (this) {
    WarningCoverage.official => l10n.tourWarningsBody(map, household),
    WarningCoverage.weatherAndVma => l10n.tourWarningsBodyVma(map, household),
    WarningCoverage.weather => l10n.tourWarningsBodyWeather(map, household),
  };

  /// What the readiness screen calls the feeds.
  String dataTitle(AppLocalizations l10n) => switch (this) {
    WarningCoverage.official => l10n.readinessWarningData,
    WarningCoverage.weatherAndVma => l10n.readinessWarningDataVma,
    WarningCoverage.weather => l10n.readinessWarningDataWeather,
  };
}

/// The official service that warns of everything else in a country, or
/// whose messages the app shows (Sweden).
class NationalWarningService {
  const NationalWarningService(this.name, this.address);

  /// Its own name, which no language translates.
  final String name;

  /// Its page: where warnings are shown if it has such a page, where the
  /// service is explained if not.
  final String address;
}

/// The service for [countryCode], or null where none is known for sure.
///
/// Every address was opened on 2026-12-27 and belongs to the authority
/// that runs the service. Three countries have none here. Poland's
/// government site and that of the Czech fire service did not let
/// themselves be opened, so theirs would have been guesses; Ireland has no
/// public warning page, and its warnings to phones are still being built.
NationalWarningService? nationalWarningService(String countryCode) =>
    _services[countryCode];

const _services = <String, NationalWarningService>{
  'AT': NationalWarningService('AT-Alert', 'https://warnungen.at-alert.at/'),
  'BE': NationalWarningService('BE-Alert', 'https://www.be-alert.be/'),
  'CH': NationalWarningService('Alertswiss', 'https://www.alert.swiss/'),
  'DK': NationalWarningService('S!RENEN', 'https://www.brs.dk/da/sirenen/'),
  'ES': NationalWarningService(
    'Protección Civil',
    'https://www.proteccioncivil.es/',
  ),
  'FI': NationalWarningService(
    '112.fi',
    'https://112.fi/en/emergency-warnings',
  ),
  'FR': NationalWarningService('FR-Alert', 'https://fr-alert.gouv.fr/'),
  'GB': NationalWarningService(
    'Emergency Alerts',
    'https://www.gov.uk/alerts',
  ),
  'IT': NationalWarningService('IT-alert', 'https://www.it-alert.gov.it/it/'),
  'LU': NationalWarningService('LU-Alert', 'https://lu-alert.lu/'),
  'NL': NationalWarningService('NL-Alert', 'https://www.nl-alert.nl/'),
  'NO': NationalWarningService('Nødvarsel', 'https://www.nodvarsel.no/'),
  'PT': NationalWarningService(
    'Proteção Civil',
    'https://prociv.gov.pt/pt/avisos-a-populacao/',
  ),
  'SE': NationalWarningService(
    'Krisinformation.se',
    'https://www.krisinformation.se/',
  ),
};
