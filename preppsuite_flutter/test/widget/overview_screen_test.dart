import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/calendar_day.dart';
import 'package:preppsuite_flutter/features/checklists/application/checklist_providers.dart';
import 'package:preppsuite_flutter/features/home/application/shell_layout.dart';
import 'package:preppsuite_flutter/features/home/presentation/overview_screen.dart';
import 'package:preppsuite_flutter/features/home/presentation/readiness_screen.dart';
import 'package:preppsuite_flutter/features/household/application/household_member_controller.dart';
import 'package:preppsuite_flutter/features/household/application/household_plan_controller.dart';
import 'package:preppsuite_flutter/features/household/application/review_items.dart';
import 'package:preppsuite_flutter/features/household/application/review_providers.dart';
import 'package:preppsuite_flutter/features/household/presentation/review_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/charge_reminder_provider.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_freshness.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_poll_status_store.dart';
import 'package:preppsuite_flutter/features/warnings/application/warning_providers.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'accessibility.dart';

/// The counting is settled in `test/features/home/home_overview_test.dart`.
/// What is left here is whether the cards show it, and whether tapping one
/// leads where it says it does.
/// The calendar day as it is, held still.
class _Today extends CalendarDay {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }
}

void main() {
  const householdId = 'household-1';
  final now = DateTime.now();

  InventoryItem item({
    String clientId = 'a',
    String category = 'food',
    double quantity = 5,
    String unit = 'Packung',
    double? minQuantity,
    DateTime? expirationDate,
    double? calories,
  }) => InventoryItem(
    clientId: clientId,
    householdId: householdId,
    name: 'Vorrat',
    category: category,
    quantity: quantity,
    unit: unit,
    storageLocation: 'Keller',
    minQuantity: minQuantity,
    expirationDate: expirationDate,
    calories: calories,
    updatedAt: now,
    dirty: false,
  );

  Warning warning({
    String headline = 'Hochwasser',
    String? regionKey,
    String severity = 'severe',
    DateTime? sent,
  }) => Warning(
    source: 'bbk',
    externalId: headline,
    countryCode: 'DE',
    regionKey: regionKey,
    severity: severity,
    eventType: 'Flood',
    headline: headline,
    effective: now,
    sent: sent ?? now,
    updatedAt: now,
    notified: false,
  );

  Future<List<ShellDestination>> pumpOverview(
    WidgetTester tester, {
    List<InventoryItem> items = const [],
    List<Warning> warnings = const [],
    List<ChecklistTemplate> templates = const [],
    List<ChecklistItem> checklistItems = const [],
    int adults = 2,
    Size size = const Size(900, 1600),
    WarningPollStatus? polled,
    Review? review,
    String countryCode = 'DE',
  }) async {
    final navigated = <ShellDestination>[];

    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reviewProvider(householdId).overrideWithValue(review),
          inventoryItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(items)),
          activeWarningsProvider.overrideWith((ref) => Stream.value(warnings)),
          checklistTemplatesProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(templates)),
          allChecklistItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(checklistItems)),
          // For the readiness overview the briefing opens.
          householdPlanProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(null)),
          householdMembersProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(const [])),
          // Heard from the feeds a minute ago unless a test says otherwise.
          warningPollStatusProvider.overrideWith(
            (ref) async =>
                polled ??
                WarningPollStatus(
                  lastComplete: DateTime.now().subtract(
                    const Duration(minutes: 1),
                  ),
                ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OverviewScreen(
            profile: HouseholdProfile(
              id: householdId,
              name: 'Testhaushalt',
              countryCode: countryCode,
              regionKey: countryCode == 'DE' ? '03241' : null,
              personCount: adults,
            ),
            onNavigate: navigated.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return navigated;
  }

  testWidgets('an empty household says so instead of looking ready', (
    tester,
  ) async {
    await pumpOverview(tester);

    expect(find.textContaining('noch nichts eingetragen'), findsOneWidget);
    expect(
      find.text('Zurzeit keine Warnung für deine Regionen.'),
      findsOneWidget,
    );
  });

  testWidgets('a missing offline package is not called available', (
    tester,
  ) async {
    // On a phone with no knowledge file at all the card read
    // "Offline-Wissen verfuegbar". The chip carried the same words in
    // both states and left the difference to a grey icon instead of a
    // green tick — a sentence that says the opposite of the truth.
    await pumpOverview(tester);

    expect(find.text('Offline-Wissen fehlt'), findsOneWidget);
    expect(find.text('Offline-Karte fehlt'), findsOneWidget);
    expect(find.text('Offline-Wissen verfügbar'), findsNothing);
    expect(find.text('Offline-Karte verfügbar'), findsNothing);
  });

  testWidgets('the supply card counts water and calories for ten days', (
    tester,
  ) async {
    // Two adults, ten days: 40 litres and 44,000 kcal.
    //
    // The food line is five packets at 2,200 kcal each, written out
    // rather than left to the helper's defaults: the stored figure is
    // per unit and the calculator multiplies by the quantity. This test
    // used to pass with one packet's worth of calories on a shelf of
    // five, because the multiplication was missing on both sides.
    await pumpOverview(
      tester,
      items: [
        item(clientId: 'w', category: 'water', quantity: 10, unit: 'L'),
        // Five kilograms at 220 kcal per 100 g is 11,000 -- five times
        // one kilogram, so the multiplication is still visible here.
        item(clientId: 'f', quantity: 5, unit: 'kg', calories: 220),
      ],
    );

    expect(find.text('Versorgung für 10 Tage'), findsOneWidget);
    expect(find.text('10,0 von 40,0 L'), findsOneWidget);
    expect(find.text('11.000 von 44.000 kcal'), findsOneWidget);
  });

  testWidgets('expired and low stock are shown apart', (tester) async {
    await pumpOverview(
      tester,
      items: [
        item(
          clientId: 'old',
          expirationDate: now.subtract(const Duration(days: 2)),
        ),
        item(clientId: 'low', quantity: 1, minQuantity: 5),
      ],
    );

    expect(find.text('abgelaufen'), findsOneWidget);
    expect(find.text('unter Mindestmenge'), findsOneWidget);
    expect(find.text('läuft in den nächsten 30 Tagen ab'), findsOneWidget);
  });

  testWidgets('details due for a review are named, and only then (#486)', (
    tester,
  ) async {
    // On Linux, which plans no notification, this line is all there is.
    Review review({required int since}) => Review(
      items: const [ReviewItem(kind: ReviewKind.region, subject: 'region')],
      everyDays: 365,
      since: DateTime(now.year, now.month, now.day - since),
      today: now,
    );
    await pumpOverview(tester, review: review(since: 364));
    expect(find.byIcon(Icons.fact_check_outlined), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpOverview(tester, review: review(since: 365));
    await tester.tap(
      find.descendant(
        of: find
            .ancestor(
              of: find.byIcon(Icons.fact_check_outlined),
              matching: find.byType(Row),
            )
            .first,
        matching: find.byType(TextButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ReviewScreen), findsOneWidget);
  });

  testWidgets('a warning for this region is named on the card', (tester) async {
    await pumpOverview(
      tester,
      warnings: [warning(headline: 'Hochwasser Leine', regionKey: '03241')],
    );

    expect(find.text('Hochwasser Leine'), findsOneWidget);
  });

  testWidgets('the card names the most severe, as the banner does (#394)', (
    tester,
  ) async {
    // Newest first from the database: the banner said "Extrem: Orkan",
    // the card under it the minor frost sent a minute later.
    await pumpOverview(
      tester,
      warnings: [
        warning(headline: 'Frost', regionKey: '03241', severity: 'minor'),
        warning(
          headline: 'Orkan',
          regionKey: '03241',
          severity: 'extreme',
          sent: now.subtract(const Duration(minutes: 1)),
        ),
      ],
    );

    expect(find.text('Orkan'), findsOneWidget);
    expect(find.text('Frost'), findsNothing);
  });

  testWidgets('a warning somewhere else is not counted here', (tester) async {
    // The card uses the same relevance rule as the banner, so it cannot
    // report calm while the banner above it is red.
    await pumpOverview(
      tester,
      warnings: [warning(headline: 'Sturm Bayern', regionKey: '09162')],
    );

    expect(find.text('Sturm Bayern'), findsNothing);
    expect(
      find.text('Zurzeit keine Warnung für deine Regionen.'),
      findsOneWidget,
    );
  });

  group('how old "no warning" is (#394)', () {
    // A device a day offline: the lamp said "out of date", and above and
    // below it the briefing said "quiet" in green and the warning card
    // "no warning". With nothing recorded the lamps are not even shown.
    final yesterday = WarningPollStatus(
      lastComplete: DateTime.now().subtract(const Duration(days: 1)),
    );

    testWidgets('out of date, no card says there is no warning', (
      tester,
    ) async {
      await pumpOverview(tester, polled: yesterday);

      expect(
        find.text('Zurzeit keine Warnung für deine Regionen.'),
        findsNothing,
      );
      expect(find.text('Keine amtliche Warnung für deine Orte'), findsNothing);
      expect(find.text('Warnungen nicht aktuell'), findsOneWidget);
      // The briefing and the warning card, with the lamps hidden.
      expect(
        find.textContaining('Es können Warnungen fehlen.'),
        findsNWidgets(2),
      );
    });

    testWidgets('never fetched, it says that', (tester) async {
      await pumpOverview(tester, polled: const WarningPollStatus());

      expect(
        find.text('Zurzeit keine Warnung für deine Regionen.'),
        findsNothing,
      );
      expect(
        find.text(
          'Noch keine Warnungen abgerufen. Dafür braucht die App einmal '
          'Internet.',
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('a warning in force is named all the same', (tester) async {
      await pumpOverview(
        tester,
        polled: yesterday,
        warnings: [warning(headline: 'Hochwasser Leine', regionKey: '03241')],
      );

      expect(find.text('Hochwasser Leine'), findsOneWidget);
      expect(find.text('Aktive Warnung für deine Orte'), findsOneWidget);
    });

    testWidgets('current, the card says when it was', (tester) async {
      await pumpOverview(tester);

      expect(
        find.text('Zurzeit keine Warnung für deine Regionen.'),
        findsOneWidget,
      );
      expect(find.textContaining('Stand: heute'), findsOneWidget);
    });

    // Only the weather is asked for there (#524).
    testWidgets('outside Germany every card says "weather"', (tester) async {
      await pumpOverview(tester, items: [item()], countryCode: 'CH');

      expect(find.text('Keine Wetterwarnung für dein Land'), findsOneWidget);
      expect(
        find.text('Zurzeit keine Wetterwarnung für dein Land.'),
        findsOneWidget,
      );
      expect(find.text('Keine Wetterwarnung'), findsOneWidget);
      expect(find.textContaining('Keine amtliche Warnung'), findsNothing);
      expect(
        find.text('Zurzeit keine Warnung für deine Regionen.'),
        findsNothing,
      );
    });

    testWidgets('the briefing is neither green nor ticked', (tester) async {
      // "Zwei Ampeln ... hier gibt es kein Grün": no official warning is
      // not an all-clear, and the card has no source for one.
      await pumpOverview(tester, items: [item()]);

      final title = find.text('Keine amtliche Warnung für deine Orte');
      expect(title, findsOneWidget);
      final card = tester.widget<Card>(
        find.ancestor(of: title, matching: find.byType(Card)).first,
      );
      final scheme = Theme.of(tester.element(title)).colorScheme;
      expect(card.color, isNot(scheme.primaryContainer));
      expect(card.color, isNot(scheme.secondaryContainer));
      expect(find.byIcon(Icons.verified_outlined), findsNothing);
    });
  });

  group('"Grundlagen angelegt" (#394)', () {
    const ready = 'Grundlagen angelegt – Details bei Bedarf prüfen';

    // Two adults, ten days: 40 litres and 44,000 kcal.
    final covered = [
      item(clientId: 'w', category: 'water', quantity: 40, unit: 'L'),
      item(clientId: 'f', quantity: 20, unit: 'kg', calories: 220),
    ];

    testWidgets('one candle is not the basics', (tester) async {
      // It read "basics in place" above "lasts 0 of 10 days".
      final navigated = await pumpOverview(
        tester,
        items: [item(clientId: 'candle', category: 'tools', unit: 'Stück')],
      );

      expect(find.text(ready), findsNothing);
      expect(
        find.text('Als Nächstes: Wasser und Lebensmittel mit Menge eintragen'),
        findsOneWidget,
      );
      await tester.tap(find.text('Vorrat öffnen'));
      await tester.pumpAndSettle();
      expect(navigated, [ShellDestination.inventory]);
    });

    testWidgets('a supply short of the ten days says what is next', (
      tester,
    ) async {
      await pumpOverview(
        tester,
        items: [
          item(clientId: 'w', category: 'water', quantity: 10, unit: 'L'),
        ],
      );

      expect(find.text(ready), findsNothing);
      expect(
        find.text('Als Nächstes: Vorrat auf 10 Tage ergänzen'),
        findsOneWidget,
      );
    });

    testWidgets('expired stock is not the basics either', (tester) async {
      await pumpOverview(
        tester,
        items: [
          ...covered,
          item(
            clientId: 'old',
            expirationDate: now.subtract(const Duration(days: 3)),
          ),
        ],
      );

      expect(find.text(ready), findsNothing);
      expect(
        find.text(
          'Als Nächstes: Abgelaufenes und Fehlendes im Vorrat ersetzen',
        ),
        findsOneWidget,
      );
    });

    testWidgets('earned, and the button opens the readiness overview', (
      tester,
    ) async {
      // The equipment check switched off, so nothing else is due.
      SharedPreferences.setMockInitialValues({'chargeReminderDays': 0});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      final navigated = await pumpOverview(tester, items: covered);

      expect(find.text(ready), findsOneWidget);
      await tester.tap(find.text('Bereitschaft öffnen'));
      await tester.pumpAndSettle();

      expect(find.byType(ReadinessScreen), findsOneWidget);
      expect(navigated, isEmpty, reason: 'no tab of its own, a page');
    });
  });

  testWidgets('every category is listed, including the empty ones', (
    tester,
  ) async {
    await pumpOverview(tester, items: [item(category: 'water')]);

    expect(find.text('Wasser · 1'), findsOneWidget);
    expect(find.text('Dokumente · 0'), findsOneWidget);
  });

  testWidgets('the short card on the right leaves no gap under it', (
    tester,
  ) async {
    // Der Wrap davor legte zeilenweise aus, und eine Zeile war so hoch wie
    // ihre hoechste Karte. Neben "Braucht Aufmerksamkeit" liess die kurze
    // "Warnungen" darunter Leere stehen, bis die naechste Zeile begann --
    // auf einem Haushalt ohne Warnung der groesste leere Fleck des
    // Bildschirms. Gemessen statt angesehen, weil genau das im Bild
    // auffaellt und in keinem Test.
    await pumpOverview(tester, size: const Size(1400, 1600));

    Rect boxOf(String title) => tester.getRect(
      find.ancestor(of: find.text(title), matching: find.byType(Card)).first,
    );

    final attention = boxOf('Braucht Aufmerksamkeit');
    final warning = boxOf('Warnungen');
    final checklists = boxOf('Checklisten');
    final resources = boxOf('Ressourcen');

    // Zwei Spalten, dieselbe Verteilung wie zuvor.
    expect(attention.left, lessThan(warning.left));
    expect(checklists.left, closeTo(attention.left, 0.5));
    expect(resources.left, closeTo(warning.left, 0.5));

    // Und beide Spalten stapeln dicht: genau der Zwischenraum, kein Rest
    // einer Zeilenhoehe. Die kurze Karte ist dabei wirklich kuerzer, sonst
    // wuerde dieser Test auch ueber einem Wrap gruen.
    expect(warning.height, lessThan(attention.height));
    expect(resources.top - warning.bottom, closeTo(12, 0.5));
    expect(checklists.top - attention.bottom, closeTo(12, 0.5));
  });

  testWidgets('narrow, the cards stay in one column', (tester) async {
    await pumpOverview(tester, size: const Size(600, 1600));

    Rect boxOf(String title) => tester.getRect(
      find.ancestor(of: find.text(title), matching: find.byType(Card)).first,
    );

    final attention = boxOf('Braucht Aufmerksamkeit');
    final warning = boxOf('Warnungen');

    expect(warning.left, closeTo(attention.left, 0.5));
    expect(warning.top, greaterThan(attention.bottom - 1));
  });

  testWidgets('a card leads to the screen that can act on it', (tester) async {
    final navigated = await pumpOverview(
      tester,
      warnings: [warning(regionKey: '03241')],
    );

    await tester.tap(find.text('Warnungen'));
    await tester.pumpAndSettle();
    expect(navigated, [ShellDestination.warnings]);

    await tester.tap(find.text('Ressourcen'));
    await tester.pumpAndSettle();
    expect(navigated.last, ShellDestination.inventory);
  });

  testWidgets('the overview meets the accessibility guidelines', (
    tester,
  ) async {
    await pumpOverview(
      tester,
      items: [item()],
      warnings: [warning(regionKey: '03241')],
    );
    await expectAccessible(tester);
  });

  testWidgets('the overview survives twice the font size', (
    tester,
  ) async {
    useLargeText(tester);
    await pumpOverview(
      tester,
      items: [item()],
      warnings: [warning(regionKey: '03241')],
    );
  });

  testWidgets('a supply gauge is read out as one thing, not three', (
    tester,
  ) async {
    // Name, figure and bar only mean anything together. Without merging,
    // a screen reader stops three times and the percentage arrives
    // detached from what it is a percentage of.
    final handle = tester.ensureSemantics();
    await pumpOverview(
      tester,
      items: [item(clientId: 'w', category: 'water', quantity: 10, unit: 'L')],
    );

    final water = tester.getSemantics(
      find.byType(LinearProgressIndicator).first,
    );
    // Flutter joins the labels it merges with newlines.
    final spoken = water.label.replaceAll('\n', ' ');
    expect(spoken, 'Trinkwasser 10,0 von 40,0 L');
    expect(water.value, '25 %');
    handle.dispose();
  });

  group('the equipment check on the attention card', () {
    // It used to live only in a notification: it arrived, it was
    // dismissed, and the overview said nothing about it. Two places
    // answering "what wants doing" means one of them stops being read.
    Future<ProviderContainer> pumpWithCheck(
      WidgetTester tester, {
      required int everyDays,
      DateTime? lastChecked,
    }) async {
      SharedPreferences.setMockInitialValues({
        'chargeReminderDays': everyDays,
        if (lastChecked != null)
          'chargeReminderLastChecked': lastChecked.toIso8601String(),
      });
      final container = ProviderContainer(
        overrides: [
          // Today without the midnight timer: this container outlives the
          // widget tree, and a timer still pending then fails the test.
          calendarDayProvider.overrideWith(_Today.new),
          inventoryItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value([item()])),
          activeWarningsProvider.overrideWith((ref) => Stream.value(const [])),
          checklistTemplatesProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(const [])),
          allChecklistItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      await tester.binding.setSurfaceSize(const Size(900, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('de'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: OverviewScreen(
              profile: const HouseholdProfile(
                id: householdId,
                name: 'Testhaushalt',
                countryCode: 'DE',
                regionKey: '03241',
                personCount: 2,
              ),
              onNavigate: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('switched off, the card says nothing about it', (tester) async {
      await pumpWithCheck(tester, everyDays: 0);

      expect(find.textContaining('Akkugeräte prüfen'), findsNothing);
    });

    testWidgets('never confirmed reads as that, not as overdue', (
      tester,
    ) async {
      await pumpWithCheck(tester, everyDays: 90);

      expect(find.textContaining('Noch nicht bestätigt'), findsOneWidget);
      expect(find.textContaining('überfällig'), findsNothing);
    });

    testWidgets('a check long past reads as overdue', (tester) async {
      await pumpWithCheck(
        tester,
        everyDays: 14,
        lastChecked: DateTime.now().toUtc().subtract(const Duration(days: 20)),
      );

      expect(find.textContaining('überfällig'), findsOneWidget);
    });

    testWidgets('a recent check reads as the days remaining', (tester) async {
      await pumpWithCheck(
        tester,
        everyDays: 14,
        lastChecked: DateTime.now().toUtc().subtract(const Duration(days: 4)),
      );

      expect(find.textContaining('Nächste Prüfung in'), findsOneWidget);
      expect(find.textContaining('überfällig'), findsNothing);
    });

    testWidgets('confirming it there and then clears the overdue state', (
      tester,
    ) async {
      final container = await pumpWithCheck(
        tester,
        everyDays: 14,
        lastChecked: DateTime.now().toUtc().subtract(const Duration(days: 20)),
      );

      await tester.tap(find.widgetWithText(TextButton, 'Geprüft'));
      await tester.pumpAndSettle();

      expect(container.read(chargeCheckProvider).isDue(), isFalse);
      expect(find.textContaining('überfällig'), findsNothing);
      expect(find.textContaining('Nächste Prüfung in'), findsOneWidget);
    });
  });
}
