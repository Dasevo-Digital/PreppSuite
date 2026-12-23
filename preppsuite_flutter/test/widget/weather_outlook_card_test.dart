import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:preppsuite_flutter/core/feature_activity.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/translator/application/translator_providers.dart';
import 'package:preppsuite_flutter/features/translator/presentation/translator_screen.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_sync_controller.dart';
import 'package:preppsuite_flutter/features/warnings/application/weather_outlook_client.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/warning_list_screen.dart';
import 'package:preppsuite_flutter/features/warnings/presentation/weather_outlook_card.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';
import 'fake_warning_sync.dart';

/// The DWD, up or down, answering with a fixture per area.
class _Dwd {
  _Dwd(this.files);

  final Map<String, String> files;
  var up = true;
  final asked = <String>[];

  http.Client get client => MockClient((request) async {
    final area = request.url.pathSegments.last.split('_')[1];
    asked.add(area);
    final file = files[area];
    if (!up || file == null) return http.Response('', 503);
    return http.Response.bytes(
      utf8.encode(
        File('test/fixtures/dwd_outlook_$file.json').readAsStringSync(),
      ),
      200,
    );
  });
}

Warning _warning(int number, DateTime at) => Warning(
  source: 'nina_dwd',
  externalId: 'w$number',
  countryCode: 'DE',
  regionKey: '110000000000',
  severity: 'moderate',
  eventType: 'STURM',
  headline: 'Warnung $number',
  effective: at,
  sent: at,
  updatedAt: at,
  notified: false,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // The quiet one was issued on 23 December at 09:27 UTC.
  final now = DateTime.utc(2026, 12, 23, 13);

  Future<void> show(
    WidgetTester tester,
    _Dwd dwd, {
    String country = 'DE',
    String? region = '11000',
    DateTime? at,
    Locale locale = const Locale('de'),
    bool translator = true,
    bool active = true,
    int warnings = 0,
  }) async {
    tester.view.physicalSize = const Size(420, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          warningSyncControllerProvider.overrideWith2(FakeWarningSync.new),
          allWarningsProvider.overrideWith(
            (ref) => Stream.value([
              for (var i = 0; i < warnings; i++) _warning(i, at ?? now),
            ]),
          ),
          activeWarningsProvider.overrideWith((ref) => Stream.value(const [])),
          checklistTemplatesProvider('household-1').overrideWith(
            (ref) => Stream.value(const <ChecklistTemplate>[]),
          ),
          allChecklistItemsProvider(
            'household-1',
          ).overrideWith((ref) => Stream.value([])),
          translatorAvailableProvider.overrideWithValue(translator),
          translatorCatalogueProvider.overrideWith(
            (ref) async => throw const FormatException('no network here'),
          ),
          weatherOutlookClientProvider.overrideWithValue(
            WeatherOutlookClient(httpClient: dwd.client),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: FeatureActivity(
            active: active,
            child: WarningListScreen(
              key: const Key('list'),
              profile: HouseholdProfile(
                id: 'household-1',
                name: 'Testhaushalt',
                countryCode: country,
                regionKey: region,
              ),
              now: at ?? now,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Away and back, as after a restart.
  Future<void> close(WidgetTester tester) =>
      tester.pumpWidget(const SizedBox());

  testWidgets('the DWD\'s words, when it wrote them, and that it is a '
      'forecast', (tester) async {
    await show(tester, _Dwd({'Berlin': 'quiet'}));

    expect(find.text('Ausblick des Wetterdienstes'), findsOneWidget);
    expect(
      find.textContaining('Vorhersage für Berlin, keine Warnung'),
      findsOneWidget,
    );
    expect(find.textContaining('Deutscher Wetterdienst'), findsOneWidget);
    expect(find.textContaining('WIND: Ab Donnerstag'), findsOneWidget);
    expect(
      find.textContaining('keine warnrelevanten Wettererscheinungen'),
      findsOneWidget,
    );
    expect(find.textContaining('Ausgegeben: heute'), findsOneWidget);
    expect(find.textContaining('Bis Fr., 25. Dez.'), findsOneWidget);
    expect(find.textContaining('Danach bis So., 27. Dez.'), findsOneWidget);
    expect(find.textContaining('Veraltet'), findsNothing);
    // German is this app's language here.
    expect(find.text('Übersetzen'), findsNothing);
    // The list above still says what it says.
    expect(find.textContaining('NINA'), findsOneWidget);
  });

  testWidgets('a stretch without a text is open, not quiet', (tester) async {
    await show(tester, _Dwd({'Berlin': 'gap'}));
    expect(
      find.textContaining('hat zu diesem Zeitraum keinen Text geschickt'),
      findsOneWidget,
    );
    expect(find.text('/'), findsNothing);
  });

  testWidgets('without a network the last one stays, with its age', (
    tester,
  ) async {
    final dwd = _Dwd({'Berlin': 'quiet'});
    await show(tester, dwd);
    await close(tester);
    dwd.up = false;

    // Three hours on: still good, and said to be the stored one.
    await show(tester, dwd, at: now.add(const Duration(hours: 3)));
    expect(find.textContaining('WIND: Ab Donnerstag'), findsOneWidget);
    expect(find.textContaining('zuletzt gespeicherte'), findsOneWidget);
    expect(find.textContaining('Veraltet'), findsNothing);
    await close(tester);

    // The next day: out of date, before anything else is read.
    await show(tester, dwd, at: now.add(const Duration(hours: 24)));
    expect(find.textContaining('Veraltet'), findsOneWidget);
    expect(find.textContaining('Ausgegeben: 23. Dez. 2026'), findsOneWidget);
    await close(tester);

    // Past the first stretch its text goes, past both every one does.
    await show(tester, dwd, at: now.add(const Duration(days: 3)));
    expect(find.textContaining('WIND: Ab Donnerstag'), findsNothing);
    expect(find.text('Dieser Zeitraum ist vorbei.'), findsOneWidget);
    expect(find.textContaining('keine warnrelevanten'), findsOneWidget);
    await close(tester);
    await show(tester, dwd, at: now.add(const Duration(days: 9)));
    expect(find.text('Dieser Zeitraum ist vorbei.'), findsNWidgets(2));
    expect(find.textContaining('keine warnrelevanten'), findsNothing);
  });

  testWidgets('an old one from the DWD itself is old too', (tester) async {
    await show(
      tester,
      _Dwd({'Berlin': 'quiet'}),
      at: now.add(const Duration(hours: 20)),
    );
    expect(find.textContaining('Veraltet'), findsOneWidget);
    expect(find.textContaining('zuletzt gespeicherte'), findsNothing);
  });

  testWidgets('nothing kept and no answer is said as open', (tester) async {
    final dwd = _Dwd({'Berlin': 'quiet'})..up = false;
    await show(tester, dwd);
    expect(find.textContaining('ist damit offen'), findsOneWidget);

    dwd.up = true;
    await tester.tap(find.byTooltip('Ausblick neu laden'));
    await tester.pumpAndSettle();
    expect(find.textContaining('WIND: Ab Donnerstag'), findsOneWidget);
    expect(find.textContaining('ist damit offen'), findsNothing);
  });

  testWidgets('asked once an hour at most, and not from another tab', (
    tester,
  ) async {
    final dwd = _Dwd({'Berlin': 'quiet'});
    await show(tester, dwd, active: false);
    expect(dwd.asked, isEmpty);
    await show(tester, dwd);
    expect(dwd.asked, hasLength(1));

    await show(tester, dwd, active: false);
    await show(tester, dwd, at: now.add(const Duration(minutes: 30)));
    expect(dwd.asked, hasLength(1));
    await show(tester, dwd, active: false);
    await show(tester, dwd, at: now.add(const Duration(minutes: 90)));
    expect(dwd.asked, hasLength(2));
  });

  testWidgets('Bayern offers both, and remembers which', (tester) async {
    final dwd = _Dwd({'Nordbayern': 'quiet', 'Suedbayern': 'severe'});
    await show(tester, dwd, region: '09162');
    expect(dwd.asked, ['Nordbayern']);
    expect(find.textContaining('Vorhersage für Nordbayern'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Südbayern'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Vorhersage für Südbayern'), findsOneWidget);
    expect(find.textContaining('ERGIEBIGER DAUERREGEN'), findsOneWidget);

    await close(tester);
    await show(tester, dwd, region: '09162');
    expect(find.textContaining('Vorhersage für Südbayern'), findsOneWidget);
  });

  testWidgets('an app in English hands the text to the translator', (
    tester,
  ) async {
    const english = Locale('en');
    await show(tester, _Dwd({'Berlin': 'quiet'}), locale: english);
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();
    final screen = tester.widget<TranslatorScreen>(
      find.byType(TranslatorScreen),
    );
    expect(screen.initialText, contains('WIND: Ab Donnerstag'));
    expect(screen.initialText, contains('keine warnrelevanten'));
    expect(screen.initialFrom!.name, 'de');
    expect(screen.initialTo!.name, 'en');

    // A build without the library does not offer it.
    await close(tester);
    await show(
      tester,
      _Dwd({'Berlin': 'quiet'}),
      locale: english,
      translator: false,
    );
    expect(find.text('Translate'), findsNothing);
  });

  testWidgets('leads to the action cards, which stand first there', (
    tester,
  ) async {
    await show(tester, _Dwd({'Berlin': 'severe'}));
    await tester.ensureVisible(find.text('Vorbereiten: Handlungskarten'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vorbereiten: Handlungskarten'));
    await tester.pumpAndSettle();

    final actions = tester.getTopLeft(find.text('Handlungskarten')).dy;
    expect(actions, lessThan(400));
    expect(find.text('Innerhalb von 24–48 Stunden'), findsOneWidget);
    expect(find.text('Mehrere Tage vorher'), findsOneWidget);
  });

  testWidgets('above a long list of warnings a line leads to it, and not '
      'above a short one', (tester) async {
    final link = find.byType(WeatherOutlookLink);
    await show(tester, _Dwd({'Berlin': 'severe'}), warnings: 3);
    expect(link, findsNothing);
    expect(find.byType(WeatherOutlookCard), findsOneWidget);
    await close(tester);

    await show(tester, _Dwd({'Berlin': 'severe'}), warnings: 60);
    expect(
      tester.getTopLeft(link).dy,
      lessThan(tester.getTopLeft(find.textContaining('Warnung ').first).dy),
    );
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(WeatherOutlookCard), findsOneWidget);
    expect(find.textContaining('Vorhersage für Berlin'), findsOneWidget);
    await close(tester);

    await show(tester, _Dwd({}), country: 'AT', warnings: 60);
    expect(link, findsNothing);
  });

  testWidgets('no card without a German region', (tester) async {
    final dwd = _Dwd({'Berlin': 'quiet'});
    await show(tester, dwd, region: null);
    expect(find.byType(WeatherOutlookCard), findsNothing);
    await close(tester);
    await show(tester, dwd, country: 'AT');
    expect(find.byType(WeatherOutlookCard), findsNothing);
    expect(dwd.asked, isEmpty);
  });

  testWidgets('meets the accessibility guidelines, at twice the size too', (
    tester,
  ) async {
    await show(tester, _Dwd({'Nordbayern': 'severe'}), region: '09162');
    await expectAccessible(tester);
    await close(tester);
    useLargeText(tester);
    await show(tester, _Dwd({'Nordbayern': 'severe'}), region: '09162');
  });
}
