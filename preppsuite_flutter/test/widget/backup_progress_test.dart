import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/keep_screen_on.dart';
import 'package:preppsuite_flutter/features/settings/application/backup_container.dart';
import 'package:preppsuite_flutter/features/settings/presentation/backup_flow.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// The display stays on while a backup is written or read back (#501), and
/// no longer than that.
void main() {
  late List<bool> asked;

  setUp(() {
    asked = [];
    final before = screenAwakeToggle;
    screenAwakeToggle = (on) async => asked.add(on);
    addTearDown(() => screenAwakeToggle = before);
  });

  /// Starts [job] behind the progress dialog and answers its outcome.
  Future<Future<Object?>> start(
    WidgetTester tester,
    Future<Object?> Function(BackupProgress progress) job,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('de'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (inner) {
            context = inner;
            return const Scaffold();
          },
        ),
      ),
    );
    final outcome = runWithBackupProgress<Object?>(
      context,
      title: 'Sicherung',
      job: job,
    ).then<Object?>((value) => value, onError: (Object error) => error);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    return outcome;
  }

  testWidgets('until it is done', (tester) async {
    final work = Completer<void>();
    final outcome = await start(tester, (_) async {
      await work.future;
      return 'fertig';
    });
    expect(find.text('Sicherung'), findsOneWidget);
    expect(asked, [true]);

    work.complete();
    await tester.pumpAndSettle();
    expect(await outcome, 'fertig');
    expect(find.text('Sicherung'), findsNothing);
    expect(asked, [true, false]);
  });

  testWidgets('until it fails', (tester) async {
    final work = Completer<void>();
    final outcome = await start(tester, (_) => work.future);
    work.completeError(StateError('disk full'));
    await tester.pumpAndSettle();
    expect(await outcome, isStateError);
    expect(asked, [true, false]);
  });

  testWidgets('until it is cancelled', (tester) async {
    final outcome = await start(tester, (progress) async {
      while (true) {
        progress.cancellation.check();
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    });
    expect(asked, [true]);
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle(const Duration(milliseconds: 20));
    expect(await outcome, isA<BackupCancelled>());
    expect(asked, [true, false]);
  });
}
