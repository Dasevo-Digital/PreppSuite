import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:preppsuite_flutter/core/app_lock_gate.dart';
import 'package:preppsuite_flutter/core/app_lock_provider.dart';
import 'package:preppsuite_flutter/core/biometric_unlock.dart';
import 'package:preppsuite_flutter/core/mac_menu_bar.dart';
import 'package:preppsuite_flutter/l10n/generated/app_localizations.dart';

/// The Mac's menu bar (#525): English in every language and with a
/// "Preferences…" that did nothing, until it was connected.

class _Locked extends AppLockController {
  @override
  Future<bool> build() async => true;
}

class _BiometricOn extends AppLockBiometricController {
  @override
  Future<bool> build() async => true;
}

class _Sensor implements BiometricAuth {
  bool recognises = false;

  @override
  Future<bool> available() async => true;

  @override
  Future<bool> authenticate(String reason) async => recognises;
}

void main() {
  /// What Dart told the menu, in order.
  late List<MethodCall> sent;
  late String? clipboard;

  setUp(() {
    sent = [];
    clipboard = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger
      ..setMockMethodCallHandler(MacMenuBar.channel, (call) async {
        sent.add(call);
        return null;
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        switch (call.method) {
          case 'Clipboard.setData':
            clipboard = (call.arguments as Map)['text'] as String?;
          case 'Clipboard.getData':
            return {'text': clipboard};
          case 'Clipboard.hasStrings':
            return {'value': clipboard != null};
        }
        return null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(MacMenuBar.channel, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
  });

  /// A click in the menu.
  Future<void> choose(WidgetTester tester, String method, [String? argument]) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        MacMenuBar.channel.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, argument),
        ),
        (_) {},
      );

  Widget app({Locale locale = const Locale('de'), required Widget home}) =>
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (_, child) => MacMenuTitles(enabled: true, child: child!),
        home: Scaffold(body: home),
      );

  Map<Object?, Object?> titles() =>
      sent.lastWhere((call) => call.method == 'setTitles').arguments
          as Map<Object?, Object?>;

  /// The items `MainMenu.xib` holds: identifier to action.
  final menu = File(
    'macos/Runner/Base.lproj/MainMenu.xib',
  ).readAsStringSync();
  final items = RegExp(
    r'<menuItem (?![^>]*isSeparatorItem)([^>]*?)(/?)>(.*?)(?=<menuItem |</items>)',
    dotAll: true,
  ).allMatches(menu).toList();

  testWidgets('the titles follow the language of the app, not the system\'s', (
    tester,
  ) async {
    await tester.pumpWidget(app(home: const SizedBox()));
    expect(titles()['menuSettings'], 'Einstellungen…');
    expect(titles()['menuPaste'], 'Einsetzen');

    await tester.pumpWidget(
      app(locale: const Locale('es'), home: const SizedBox()),
    );
    await tester.pumpAndSettle();
    expect(titles()['menuSettings'], 'Ajustes…');

    await tester.pumpWidget(
      app(locale: const Locale('en'), home: const SizedBox()),
    );
    await tester.pumpAndSettle();
    expect(titles()['menuSettings'], 'Settings…');

    // Every item of the menu gets a title, and none is sent for nothing.
    // The app's own menu carries its name, which FlutterAppDelegate sets.
    final identifiers = {
      for (final item in items)
        ?RegExp('identifier="(.+?)"').firstMatch(item.group(1)!)?.group(1),
    };
    expect(items, hasLength(identifiers.length + 1));
    expect(
      titles().keys,
      unorderedEquals([
        ...identifiers,
        'menuExitFullScreen',
      ]),
    );
  });

  test('every item of the menu does something', () {
    for (final item in items) {
      final content = item.group(3)!;
      expect(
        content.contains('<action selector=') || content.contains('<menu '),
        isTrue,
        reason: item.group(1),
      );
    }
    expect(menu, contains('<action selector="openSettings:"'));
    // Templates for a text editor, which this app is not.
    for (final selector in [
      'performFindPanelAction:',
      'showGuessPanel:',
      'orderFrontSubstitutionsPanel:',
      'uppercaseWord:',
    ]) {
      expect(menu, isNot(contains(selector)));
    }
    // What a Mac user takes for granted.
    for (final selector in [
      'undo:', 'redo:', 'cut:', 'copy:', 'paste:', 'selectAll:', //
      'performMiniaturize:', 'hide:', 'terminate:',
    ]) {
      expect(menu, contains('<action selector="$selector"'));
    }
    expect(menu, contains('systemMenu="services"'));
    expect(menu, contains('systemMenu="window"'));
  });

  testWidgets('Settings opens nothing while the app is locked', (tester) async {
    final sensor = _Sensor();
    var opened = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appLockProvider.overrideWith(_Locked.new),
          appLockBiometricProvider.overrideWith(_BiometricOn.new),
          biometricAuthProvider.overrideWithValue(sensor),
        ],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (_, child) => MacMenuTitles(
            enabled: true,
            child: AppLockGate(child: child!),
          ),
          home: MacMenuSettings(enabled: true, onOpen: () => opened++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    List<Object?> available() => [
      for (final call in sent)
        if (call.method == 'setSettingsAvailable') call.arguments,
    ];

    // Locked since the start: the menu was never told that it may.
    expect(find.text('PreppSuite entsperren'), findsOneWidget);
    expect(available(), isEmpty);
    await choose(tester, 'openSettings');
    expect(opened, 0);

    sensor.recognises = true;
    await tester.tap(find.text('Mit Gesicht oder Fingerabdruck'));
    await tester.pumpAndSettle();
    expect(available(), [true]);
    await choose(tester, 'openSettings');
    expect(opened, 1);

    // Locked again: the page behind the lock is still there, and the menu
    // must not reach it.
    sensor.recognises = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('PreppSuite entsperren'), findsOneWidget);
    expect(available(), [true, false]);
    await choose(tester, 'openSettings');
    expect(opened, 1);
  });

  testWidgets('the edit commands reach the field that has the focus', (
    tester,
  ) async {
    final text = TextEditingController(text: 'Reis');
    final hidden = TextEditingController(text: 'geheim');
    addTearDown(text.dispose);
    addTearDown(hidden.dispose);
    await tester.pumpWidget(
      app(
        home: Column(
          children: [
            TextField(controller: text),
            TextField(controller: hidden, obscureText: true),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TextField).first);
    await tester.pump();

    await choose(tester, 'edit', 'selectAll');
    await tester.pump();
    await choose(tester, 'edit', 'copy');
    await tester.pump();
    expect(clipboard, 'Reis');
    await choose(tester, 'edit', 'cut');
    await tester.pump();
    expect(text.text, isEmpty);
    await choose(tester, 'edit', 'paste');
    await tester.pumpAndSettle();
    await choose(tester, 'edit', 'paste');
    await tester.pumpAndSettle();
    expect(text.text, 'ReisReis');

    // A passphrase does not go to the clipboard, by the menu either.
    await tester.tap(find.byType(TextField).last);
    await tester.pump();
    await choose(tester, 'edit', 'selectAll');
    await choose(tester, 'edit', 'copy');
    await tester.pump();
    expect(clipboard, 'Reis');
  });

  testWidgets('text selected on a page can be copied from the menu', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(home: const SelectionArea(child: Text('44 Liter'))),
    );
    await tester.tapAt(
      tester.getTopLeft(find.text('44 Liter')) + const Offset(4, 4),
    );
    await tester.pump();
    await choose(tester, 'edit', 'selectAll');
    await tester.pump();
    await choose(tester, 'edit', 'copy');
    await tester.pump();
    expect(clipboard, '44 Liter');
  });
}
