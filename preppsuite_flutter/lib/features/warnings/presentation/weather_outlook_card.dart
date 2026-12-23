import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_theme.dart';
import '../../../core/app_ui.dart';
import '../../../core/feature_activity.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model/household_profile.dart';
import '../../phrasebook/application/phrasebook.dart';
import '../../preparedness/presentation/preparedness_hub_screen.dart';
import '../../translator/application/translator_providers.dart';
import '../../translator/presentation/translator_screen.dart';
import '../application/warning_freshness.dart';
import '../application/weather_outlook.dart';
import '../application/weather_outlook_client.dart';
import '../application/weather_outlook_store.dart';

/// What the DWD expects over the next four days, in its own words, under
/// the warnings (#484).
///
/// The one thing on this tab that comes days before a warning does, and
/// for that reason the one thing here that must not look like one: no
/// colour, no level, no notification, and the word forecast under the
/// title. What it is for is the button below it, the preparations that
/// take a day or more.
class WeatherOutlookCard extends ConsumerStatefulWidget {
  const WeatherOutlookCard({
    super.key,
    required this.profile,
    required this.areas,
    this.now,
  });

  /// The card for [profile], or null where the DWD writes nothing for it:
  /// outside Germany, or before a region is set.
  static Widget? forHousehold(HouseholdProfile profile, {DateTime? now}) {
    final areas = outlookAreasFor(profile.warningFilter);
    return areas.isEmpty
        ? null
        : WeatherOutlookCard(profile: profile, areas: areas, now: now);
  }

  final HouseholdProfile profile;

  /// Never empty.
  final List<OutlookArea> areas;

  /// Stands in for the clock in tests.
  final DateTime? now;

  @override
  ConsumerState<WeatherOutlookCard> createState() => _WeatherOutlookCardState();
}

class _WeatherOutlookCardState extends ConsumerState<WeatherOutlookCard> {
  /// How long an answer is good enough not to ask again on coming back to
  /// the tab. The DWD writes a new text every few hours.
  static const _askAgainAfter = Duration(hours: 1);

  static const _store = WeatherOutlookStore();

  late final AppLifecycleListener _lifecycle;
  var _outlooks = <String, WeatherOutlook>{};
  String? _chosen;
  var _restored = false;
  var _active = true;

  /// The area being asked for, and those whose last question failed.
  String? _asking;
  final _failed = <String>{};

  DateTime get _now => widget.now ?? DateTime.now();

  OutlookArea get _area => widget.areas.firstWhere(
    (area) => area.file == _chosen,
    orElse: () => widget.areas.first,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _comeBack);
    unawaited(_restore());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = FeatureActivity.of(context);
    if (active && !_active) scheduleMicrotask(_comeBack);
    _active = active;
  }

  @override
  void didUpdateWidget(WeatherOutlookCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another region was set: the first area may be a new one.
    if (oldWidget.profile.warningFilter != widget.profile.warningFilter) {
      scheduleMicrotask(_comeBack);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      final kept = await _store.load();
      if (!mounted) return;
      _outlooks = {...kept.outlooks};
      _chosen = kept.chosen;
    } on Object {
      // Nothing kept that can be opened. The DWD is asked all the same.
    }
    if (!mounted) return;
    setState(() => _restored = true);
    _comeBack();
  }

  /// Asks if it is time to, and has the ages on the card worked out again
  /// either way.
  void _comeBack() {
    if (!mounted || !_restored) return;
    setState(() {});
    final kept = _outlooks[_area.file];
    final due =
        kept == null ||
        _failed.contains(_area.file) ||
        _now.difference(kept.checkedAt).abs() >= _askAgainAfter;
    if (_active && due) unawaited(_ask());
  }

  Future<void> _ask() async {
    final area = _area.file;
    if (_asking == area) return;
    setState(() => _asking = area);
    WeatherOutlook? outlook;
    try {
      outlook = await ref
          .read(weatherOutlookClientProvider)
          .fetch(area, now: _now, kept: _outlooks[area]);
    } on Object {
      // Said on the card: what is kept stays, with its age.
    }
    if (mounted) {
      setState(() {
        if (_asking == area) _asking = null;
        if (outlook == null) {
          _failed.add(area);
        } else {
          _failed.remove(area);
          _outlooks[area] = outlook;
        }
      });
    }
    if (outlook == null) return;
    try {
      await _store.save(
        outlook,
        areas: [for (final area in widget.areas) area.file],
      );
    } on Object {
      // On the screen now, and asked for again next time.
    }
  }

  void _choose(OutlookArea area) {
    setState(() => _chosen = area.file);
    unawaited(_store.choose(area.file).catchError((Object _) {}));
    _comeBack();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final area = _area;
    final outlook = _outlooks[area.file];
    final asking = !_restored || _asking == area.file;
    final failed = _failed.contains(area.file) && !asking;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.sm,
          children: [
            Row(
              children: [
                const IconBadge(Icons.wb_cloudy_outlined),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.weatherOutlookTitle,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        l10n.weatherOutlookNotAWarning(area.name),
                        style: small,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.weatherOutlookRefresh,
                  icon: const Icon(Icons.refresh),
                  onPressed: asking ? null : _ask,
                ),
              ],
            ),
            if (widget.areas.length > 1)
              Wrap(
                spacing: AppSpace.sm,
                children: [
                  for (final option in widget.areas)
                    ChoiceChip(
                      label: Text(option.name),
                      selected: option == area,
                      onSelected: (_) => _choose(option),
                    ),
                ],
              ),
            if (outlook == null)
              Text(
                failed ? l10n.weatherOutlookFailed : l10n.weatherOutlookLoading,
              )
            else ...[
              Text(
                l10n.weatherOutlookIssued(
                  formatWarningTime(l10n, outlook.issued, _now),
                ),
                style: small,
              ),
              if (outlook.isStale(_now)) _Notice(l10n.weatherOutlookStale),
              if (failed) Text(l10n.weatherOutlookOffline, style: small),
              _section(
                l10n,
                outlook.shortRange,
                l10n.weatherOutlookUntil,
              ),
              _section(
                l10n,
                outlook.mediumRange,
                l10n.weatherOutlookThenUntil,
              ),
            ],
            Wrap(
              spacing: AppSpace.sm,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.timer_outlined),
                  label: Text(l10n.weatherOutlookPrepare),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PreparednessHubScreen(
                        householdId: widget.profile.id,
                        actionsFirst: true,
                      ),
                    ),
                  ),
                ),
                if (outlook != null) ?_translate(l10n, outlook),
                TextButton.icon(
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l10n.weatherOutlookSource),
                  onPressed: () => launchUrl(
                    _reportUri,
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The DWD's own page of the same reports.
  static final _reportUri = Uri.https(
    'www.dwd.de',
    '/DE/wetter/warnungen_aktuell/warnlagebericht/warnlagebericht_node.html',
  );

  Widget _section(
    AppLocalizations l10n,
    OutlookSection section,
    String Function(String when) heading,
  ) {
    final theme = Theme.of(context);
    final until = DateFormat.MMMEd(
      l10n.localeName,
    ).add_Hm().format(section.until.toLocal());
    // What was expected for a time that is over is not shown as expected.
    final over = !section.until.isAfter(_now);
    final text = over ? null : section.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(heading(until), style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpace.xs),
        if (text != null)
          // German whatever the app speaks, and read out as such.
          Text(text, locale: const Locale('de'))
        else
          Text(
            over ? l10n.weatherOutlookOver : l10n.weatherOutlookNoText,
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }

  /// The text handed to the translator on this device, for an app that
  /// does not speak German.
  Widget? _translate(AppLocalizations l10n, WeatherOutlook outlook) {
    final own = PhraseLanguage.forLocale(l10n.localeName);
    if (own == PhraseLanguage.de || !ref.watch(translatorAvailableProvider)) {
      return null;
    }
    final text = [
      for (final section in [outlook.shortRange, outlook.mediumRange])
        if (section.until.isAfter(_now)) ?section.text,
    ].join('\n\n');
    if (text.isEmpty) return null;
    return TextButton.icon(
      icon: const Icon(Icons.translate),
      label: Text(l10n.weatherOutlookTranslate),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TranslatorScreen(
            initialText: text,
            initialFrom: PhraseLanguage.de,
            initialTo: own,
          ),
        ),
      ),
    );
  }
}

/// The way to the outlook from above a long list of warnings.
///
/// The card stands under the list, so that a forecast never pushes a
/// warning down. On the day of a storm that is below dozens of them --
/// 81 for one household in Niedersachsen on 23 December 2026 -- and that
/// is the day it matters. One line, and only then.
class WeatherOutlookLink extends StatelessWidget {
  const WeatherOutlookLink({super.key, required this.card});

  final Widget card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        icon: const Icon(Icons.wb_cloudy_outlined),
        label: Text(l10n.weatherOutlookTitle),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(l10n.weatherOutlookTitle)),
              body: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpace.lg),
                  children: [card],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// That the text is old, where it cannot be read past.
class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final colours = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colours.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.history, color: colours.onErrorContainer),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: colours.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
