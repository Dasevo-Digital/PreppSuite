import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show PredictiveBackEvent, SystemNavigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'core/app_theme.dart';
import 'core/app_lock_gate.dart';
import 'core/crisis_mode_provider.dart';
import 'core/local_data_gate.dart';
import 'core/locale_provider.dart';
import 'core/mac_menu_bar.dart';
import 'core/selectable_everywhere.dart';
import 'core/theme_provider.dart';
import 'features/household/presentation/household_gate.dart';
import 'features/incoming_files/presentation/file_drop_area.dart';
import 'l10n/generated/app_localizations.dart';

class PreppSuiteApp extends ConsumerStatefulWidget {
  const PreppSuiteApp({super.key});

  @override
  ConsumerState<PreppSuiteApp> createState() => _PreppSuiteAppState();
}

class _PreppSuiteAppState extends ConsumerState<PreppSuiteApp>
    with WidgetsBindingObserver {
  final _dataGate = GlobalKey<NavigatorState>();
  final _lockGate = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Registered before WidgetsApp: system back must reach public help,
    // never a route in the hidden household navigator.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  NavigatorState? get _publicNavigator =>
      _dataGate.currentState ?? _lockGate.currentState;

  @override
  Future<bool> didPopRoute() async {
    final navigator = _publicNavigator;
    if (navigator == null) return false;
    // A closed gate keeps system back to itself: handed on, it would reach
    // WidgetsApp and pop the hidden household navigator. Public help pops
    // back to the gate. On the gate's own page there is nothing to go back
    // to, and back does what it does on any first page -- the app goes to
    // the background. It did nothing from 2.7.3 on, which left the lock
    // screen with no way out but the home button (#224).
    if (!await navigator.maybePop()) await SystemNavigator.pop();
    return true;
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      _publicNavigator != null;

  @override
  void handleCommitBackGesture() => unawaited(didPopRoute());

  @override
  Widget build(BuildContext context) {
    final crisisMode = ref.watch(crisisModeProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      locale: ref.watch(localeOverrideProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: appLightTheme,
      darkTheme: appDarkTheme,
      themeMode: ref.watch(themeModeProvider),
      // Nothing in this app was selectable. A Flutter `Text` is not, on
      // its own, and there are 667 of them against no `SelectableText` and
      // no `SelectionArea` at all — so right-click-copy worked inside
      // input fields and nowhere else, which reads as "it works sometimes"
      // rather than "it is missing".
      //
      // It matters more here than in most apps: the numbers people want to
      // pass on are all read-only labels. How many litres are still
      // needed, the Kreisschlüssel, a shelter's name and distance, the
      // wording of an official warning.
      //
      // Made selectable everywhere rather than screen by screen, having
      // measured that it takes nothing away: a map still pans, a list
      // still scrolls and a slider still drags inside an area, because
      // those recognizers win the gesture arena. See selection_test.dart,
      // which keeps that true. Every screen gets its area from the page
      // transition in app_theme.dart, dialogs and sheets from this one
      // around the navigator (#39); selectable_everywhere.dart says why
      // it takes both.
      builder: (context, child) {
        // The language every date and number is written in when a screen
        // does not name one (#294). Flutter's localisations do not set it,
        // so `intl` stayed on en_US: "11/5/2026" for the fifth of
        // November, and "44,000 kcal" -- forty-four to a German reader.
        // Set here, under the Localizations the app resolved, on every
        // build: a change of language rebuilds this, and the assignment
        // costs nothing when it is the same.
        Intl.defaultLocale = AppLocalizations.of(context)!.localeName;
        final media = MediaQuery.of(context);
        // Outside the app lock: a device that cannot open its databases
        // cannot check the lock either, and the passphrase prompt would
        // be asking for something that leads nowhere.
        final surface = LocalDataGate(
          gateNavigatorKey: _dataGate,
          child: AppLockGate(
            gateNavigatorKey: _lockGate,
            child: SelectableEverywhere(child: child!),
          ),
        );
        return MacMenuTitles(
          child: FileDropArea(
            child: !crisisMode
                ? surface
                : MediaQuery(
                    data: media.copyWith(
                      textScaler: crisisTextScaler(media.textScaler),
                      disableAnimations: true,
                    ),
                    child: surface,
                  ),
          ),
        );
      },
      home: const HouseholdGate(),
    );
  }
}
