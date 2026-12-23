import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/features/household/application/household_providers.dart';
import 'package:preppsuite_flutter/features/household/application/review_here.dart';
import 'package:preppsuite_flutter/features/household/presentation/review_reminder_scheduler.dart';
import 'package:preppsuite_flutter/features/household/presentation/review_screen.dart';
import 'package:preppsuite_flutter/features/inventory/application/inventory_providers.dart';
import 'package:preppsuite_flutter/features/sharing/presentation/folder_encryption_section.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations_de.dart';
import 'package:preppsuite_flutter/local_db/database.dart';
import 'package:preppsuite_flutter/model/household_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedProfile extends HouseholdProfileController {
  _FixedProfile(this.profile);

  final HouseholdProfile profile;

  @override
  Future<HouseholdProfile?> build() async => profile;
}

/// Going through the household's details card by card, and what reminds of
/// it (#486).
void main() {
  const householdId = 'household-1';
  const profile = HouseholdProfile(
    id: householdId,
    name: 'Familie',
    countryCode: 'DE',
    regionKey: '03101',
    personCount: 2,
  );
  final l10n = AppLocalizationsDe();

  late AppDatabase db;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  DateTime daysAgo(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - days, 12);
  }

  Future<void> writeHousehold(DateTime at) async {
    await db.upsertHouseholdPlan(
      HouseholdPlansCompanion.insert(
        clientId: householdId,
        householdId: householdId,
        contactName: const Value('Tante Inge'),
        contactPhone: const Value('0170 1'),
        meetingPointNear: const Value('Ecke'),
        updatedAt: at,
      ),
    );
    await db.upsertHouseholdMember(
      HouseholdMembersCompanion.insert(
        clientId: 'lena',
        householdId: householdId,
        name: 'Lena',
        allergies: const Value('Penicillin'),
        updatedAt: at,
      ),
    );
  }

  Future<void> pump(WidgetTester tester, Widget home) async {
    await tester.binding.setSurfaceSize(const Size(500, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          inventoryItemsProvider(
            householdId,
          ).overrideWith((ref) => Stream.value(const [])),
          householdProfileProvider.overrideWith(() => _FixedProfile(profile)),
          folderEncryptedProvider.overrideWith((ref) async => null),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Takes the tree down while the clock still runs, so the database's
  /// streams can end.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('stopping half way and carrying on where it stopped', (
    tester,
  ) async {
    await const ReviewHereStore().startCounting(daysAgo(400));
    await writeHousehold(daysAgo(400));
    await pump(tester, const ReviewScreen(householdId: householdId));

    // People, the card, contact, meeting points, region, kit, printout.
    expect(find.text(l10n.reviewDue), findsOneWidget);
    await tester.tap(find.text(l10n.reviewGoOpen(7)));
    await tester.pumpAndSettle();

    expect(find.text(l10n.reviewProgress(1, 7)), findsOneWidget);
    expect(find.text(l10n.reviewPeopleTitle), findsOneWidget);
    await tester.tap(find.text(l10n.reviewConfirm));
    await tester.pumpAndSettle();

    expect(find.text('Lena'), findsOneWidget);
    expect(find.text('Penicillin'), findsOneWidget);
    await tester.tap(find.text(l10n.reviewConfirm));
    await tester.pumpAndSettle();

    expect(find.text('Tante Inge'), findsOneWidget);
    expect(find.text(l10n.reviewContactCall), findsOneWidget);
    // Enough for today.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await leave(tester);

    // Another start of the app: two are done, and stay done.
    await pump(tester, const ReviewScreen(householdId: householdId));
    await tester.tap(find.text(l10n.reviewGoOpen(5)));
    await tester.pumpAndSettle();
    expect(find.text(l10n.reviewProgress(1, 5)), findsOneWidget);
    expect(find.text('Tante Inge'), findsOneWidget);

    await tester.tap(find.text(l10n.reviewLater));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text(l10n.reviewConfirm));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(l10n.reviewPrintFine));
    await tester.pumpAndSettle();
    expect(find.text(l10n.reviewDoneOpen(1)), findsOneWidget);
    await tester.tap(find.text(l10n.tourDone));
    await tester.pumpAndSettle();
    expect(find.text(l10n.reviewGoOpen(1)), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a card changed on the way counts as gone through', (
    tester,
  ) async {
    await const ReviewHereStore().startCounting(daysAgo(400));
    await writeHousehold(daysAgo(400));
    await pump(
      tester,
      const ReviewRunScreen(
        householdId: householdId,
        subjects: ['contact', 'meetingPoints'],
      ),
    );

    // Opened and left as it was: still the same card.
    await tester.tap(find.text(l10n.reviewChange));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text(l10n.reviewProgress(1, 2)), findsOneWidget);

    await tester.tap(find.text(l10n.reviewChange));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, l10n.householdPlanContactPhone),
      '0170 2',
    );
    await tester.tap(find.text(l10n.saveButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text(l10n.reviewProgress(2, 2)), findsOneWidget);
    final rows = await db.reviewConfirmationsForSync(householdId);
    expect(rows.single.subject, 'contact');
    await leave(tester);
  });

  testWidgets('a system that cannot plan says that it is due in the app', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await const ReviewHereStore().startCounting(daysAgo(400));
      await writeHousehold(daysAgo(400));
      await pump(tester, const ReviewScreen(householdId: householdId));
      expect(find.text(l10n.reviewDue), findsOneWidget);
      expect(find.text(l10n.reviewReminderUnsupported), findsOneWidget);
      await leave(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  group('the reminder', () {
    const id = 90410;

    /// Starts the scheduler as a start of the app does, and answers what
    /// it left pending.
    Future<Map<String, Object?>?> onStart(WidgetTester tester) async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      Map<String, Object?>? pending;
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'zonedSchedule':
            final arguments = Map<String, Object?>.from(call.arguments as Map);
            if (arguments['id'] == id) pending = arguments;
          case 'cancel':
            if ((call.arguments as Map)['id'] == id) pending = null;
          case 'pendingNotificationRequests':
            return const <Object>[];
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await pump(
        tester,
        const Scaffold(body: ReviewReminderScheduler(householdId: householdId)),
      );
      await leave(tester);
      return pending;
    }

    DateTime fireAt(Map<String, Object?> pending) => DateTime.parse(
      pending['scheduledDateTimeISO8601']! as String,
    ).toLocal();

    testWidgets('leaves a household from years ago alone for a month', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
      await writeHousehold(DateTime(2023));

      final pending = await onStart(tester);

      final now = DateTime.now();
      expect(
        fireAt(pending!),
        DateTime(now.year, now.month, now.day + 30, 10),
      );
      // Counted from here on, not from each start anew.
      expect((await const ReviewHereStore().load()).since, isNotNull);
    });

    testWidgets('names nobody and nothing', (tester) async {
      SharedPreferences.setMockInitialValues({'notificationsEnabled': true});
      await const ReviewHereStore().startCounting(daysAgo(10));
      await writeHousehold(daysAgo(10));

      final pending = (await onStart(tester))!;

      final said =
          '${pending['title']} ${pending['body']} '
          '${pending['payload']}';
      for (final word in ['Lena', 'Inge', 'Penicillin', 'Familie']) {
        expect(said, isNot(contains(word)));
      }
      final due = daysAgo(10 - 365);
      expect(fireAt(pending), DateTime(due.year, due.month, due.day, 10));
    });

    testWidgets('is taken back when nobody wants it', (tester) async {
      SharedPreferences.setMockInitialValues({
        'notificationsEnabled': true,
        'reviewReminderDays': 0,
      });
      await const ReviewHereStore().startCounting(daysAgo(400));
      await writeHousehold(daysAgo(400));
      expect(await onStart(tester), isNull);
    });
  });
}
