import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/error_text.dart';
import '../../../core/geolocation_service.dart';
import '../../../core/settings_arrival.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../household/application/german_states.dart';
import '../../household/application/household_providers.dart';
import '../../inventory/application/inventory_providers.dart';
import '../application/heavy_rain_hazard.dart';
import '../application/river_flood.dart';
import '../../../core/adaptive_columns.dart';
import 'address_dialog.dart';

/// Water after a cloudburst, at one address (#115).
///
/// Asked once with a network and kept: the day this matters is a day the
/// network may not be there. What it shows is the BKG's legend and
/// nothing beyond it -- the depth class, the flow class, what the map
/// leaves out -- and one fact of the household's own: how many supplies
/// it keeps in the cellar.
class HeavyRainScreen extends ConsumerStatefulWidget {
  const HeavyRainScreen({
    super.key,
    this.client,
    this.riverClient,
    this.geolocation,
    this.store = const HeavyRainStore(),
  });

  /// Injectable for tests.
  final HeavyRainClient? client;
  final RiverFloodClient? riverClient;
  final GeolocationService? geolocation;
  final HeavyRainStore store;

  @override
  ConsumerState<HeavyRainScreen> createState() => _HeavyRainScreenState();
}

class _HeavyRainScreenState extends ConsumerState<HeavyRainScreen>
    with RereadOnSettingsArrival {
  late final HeavyRainClient _client = widget.client ?? HeavyRainClient();
  late final RiverFloodClient _river = widget.riverClient ?? RiverFloodClient();
  late final GeolocationService _geolocation =
      widget.geolocation ?? GeolocationService();

  HeavyRainHazard? _hazard;
  var _restoring = true;
  var _busy = false;
  var _offline = false;

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  @override
  void dispose() {
    if (widget.geolocation == null) _geolocation.close();
    super.dispose();
  }

  /// An address checked on another device is the household's answer
  /// here too (#258). Not while a check of its own is running: that one
  /// writes its answer when it is done.
  @override
  void settingsArrived() {
    if (!_busy) unawaited(_restore());
  }

  Future<void> _restore() async {
    final kept = await widget.store.load();
    if (!mounted) return;
    setState(() {
      _hazard = kept;
      _restoring = false;
    });
    if (kept != null && (kept.river?.outdated ?? false)) {
      await _askRiverAgain(kept);
    }
  }

  /// Asks the river map again for a kept answer that is no longer to be
  /// believed (#489), without waiting to be told to. Only that map, and
  /// only with what it was sent before: the point and its Land. Where it
  /// does not answer, the card keeps saying that the answer is no good.
  Future<void> _askRiverAgain(HeavyRainHazard kept) async {
    setState(() => _busy = true);
    try {
      final river = await _river.check(
        kept.latitude,
        kept.longitude,
        stateCode: kept.river?.stateCode,
      );
      // Another device's answer may have arrived meanwhile, and is not
      // this one's to overwrite.
      final now = await widget.store.load();
      if (now == null ||
          now.latitude != kept.latitude ||
          now.longitude != kept.longitude ||
          !(now.river?.outdated ?? false)) {
        if (mounted) setState(() => _hazard = now);
        return;
      }
      final hazard = now.withRiver(river.at(DateTime.now()));
      await widget.store.save(hazard);
      if (mounted) setState(() => _hazard = hazard);
    } on Object {
      // Offline, most likely. The card says what that leaves.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _useLocation() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    try {
      final position = await _geolocation.getCurrentLatLng();
      await _check(position.latitude, position.longitude, null);
    } on LocationUnavailableException catch (error) {
      _say(describeError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _enterAddress() async {
    final l10n = AppLocalizations.of(context)!;
    final query = await askAddress(context, title: l10n.heavyRainSearchAddress);
    if (query == null || query.trim().isEmpty || !mounted) return;

    setState(() => _busy = true);
    try {
      final found = await _geolocation.searchPlace(query.trim());
      if (found == null) {
        _say(l10n.heavyRainNotFound);
        return;
      }
      await _check(found.latitude, found.longitude, query.trim());
    } on Object catch (error) {
      _say(describeError(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() async {
    final hazard = _hazard;
    if (hazard == null) return;
    setState(() => _busy = true);
    try {
      await _check(hazard.latitude, hazard.longitude, hazard.placeName);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check(double latitude, double longitude, String? name) async {
    final l10n = AppLocalizations.of(context)!;
    // The state first: two of them have no layer, and a neighbour's layer
    // answers "dry" well past its border. A lookup that fails is not a
    // reason to stop -- the state may be known from the last time, and
    // water in the samples is water without it.
    final last = switch (_hazard) {
      final kept?
          when kept.latitude == latitude && kept.longitude == longitude =>
        kept,
      _ => null,
    };
    GermanState? state;
    var stateUnknown = false;
    try {
      state = await _geolocation.stateAt(latitude, longitude);
    } on Object {
      state = germanStateByName(last?.stateName ?? '');
      stateUnknown = state == null;
    }
    final stateName = state?.nameDe;
    final stateCode = state?.bbkCode;

    final covered =
        stateCode == null ||
        !HeavyRainClient.uncoveredStates.contains(stateCode);
    Map<HeavyRainScenario, HeavyRainScenarioResult> results = const {};
    if (covered) {
      try {
        results = await _client.check(
          latitude,
          longitude,
          stateCode: stateCode,
        );
      } on Object {
        if (!mounted) return;
        setState(() => _offline = true);
        _say(l10n.heavyRainFailed);
        return;
      }
    }

    // The river map is a second source, not a condition: one that does
    // not answer costs its own card, not the heavy rain one (#124).
    // Which map to ask is the state's to say; without it there is no
    // answer, rather than "this state has none".
    RiverFloodResult? river;
    try {
      river = stateUnknown
          ? null
          : await _river.check(latitude, longitude, stateCode: stateCode);
    } on Object {
      river = null;
    }
    // Nor does it cost what it said about this very place before, under
    // the date it said it. The national map is known to lose a scenario
    // for weeks (#261).
    final before = last?.river?.at(last.checkedAt);
    final keepsBefore =
        before != null &&
        (river == null ||
            river.unanswered.any(before.classes.containsKey) &&
                before.classes.length > river.classes.length);
    if (river == null || keepsBefore) {
      _say(stateUnknown ? l10n.riverFloodNoState : l10n.riverFloodFailed);
    }
    if (keepsBefore) river = before;

    final hazard = HeavyRainHazard(
      latitude: latitude,
      longitude: longitude,
      placeName: name,
      stateName: stateName,
      checkedAt: DateTime.now(),
      covered: covered,
      results: results,
      river: river,
    );
    await widget.store.save(hazard);
    if (!mounted) return;
    setState(() {
      _hazard = hazard;
      _offline = false;
    });
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hazard = _hazard;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.heavyRainTitle),
        actions: [
          if (hazard != null)
            IconButton(
              tooltip: l10n.heavyRainRefresh,
              icon: const Icon(Icons.refresh),
              onPressed: _busy ? null : _refresh,
            ),
        ],
      ),
      body: _restoring
          ? const Center(child: CircularProgressIndicator())
          : hazard == null
          ? AdaptiveColumns(
              padding: const EdgeInsets.all(16),
              columnWidth: 480,
              spacing: 12,
              blocks: [
                if (_busy) const LinearProgressIndicator(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _empty(l10n),
                ),
              ],
            )
          : _result(l10n, hazard),
    );
  }

  List<Widget> _choices(AppLocalizations l10n) => [
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _busy ? null : _useLocation,
          icon: const Icon(Icons.my_location),
          label: Text(l10n.heavyRainUseLocation),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _enterAddress,
          icon: const Icon(Icons.search),
          label: Text(l10n.heavyRainSearchAddress),
        ),
      ],
    ),
  ];

  List<Widget> _empty(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return [
      Text(l10n.heavyRainIntro),
      const SizedBox(height: 16),
      ..._choices(l10n),
      const SizedBox(height: 16),
      Text(l10n.heavyRainPrivacy, style: theme.textTheme.bodySmall),
      const SizedBox(height: 8),
      Text(
        l10n.heavyRainSource('${DateTime.now().year}'),
        style: theme.textTheme.bodySmall,
      ),
    ];
  }

  /// One answer, read from the top: where and when, with the ways to ask
  /// for another place; the rain card and the river card, each saying
  /// first what its scenarios come to; the cellar; and what goes where.
  ///
  /// Not [AdaptiveColumns]: it deals blocks into its columns in turn, and
  /// with five blocks in two columns the first rain scenario stood at the
  /// top right, the second under the address at the left, and the buttons
  /// to ask again between the second and the small print. On a wide
  /// window only the two cards stand side by side, which is the
  /// comparison they invite (#47, #209).
  Widget _result(AppLocalizations l10n, HeavyRainHazard hazard) {
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.yMMMd(locale).format(hazard.checkedAt.toLocal());
    final place =
        hazard.placeName ??
        '${l10n.heavyRainHerePlace} '
            '(${hazard.latitude.toStringAsFixed(4)}, '
            '${hazard.longitude.toStringAsFixed(4)})';
    final cellar = _cellarCount();

    final rain = _RainCard(l10n: l10n, hazard: hazard);
    final river = switch (hazard.river) {
      final river? => _RiverCard(
        l10n: l10n,
        river: river,
        stateName: hazard.stateName,
        checkedAt: hazard.checkedAt,
        onRetry: _busy ? null : _refresh,
      ),
      null => null,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final wide =
            river != null &&
            AdaptiveColumns.columnsFor(
                  constraints.maxWidth - 32,
                  columnWidth: 480,
                  spacing: spacing,
                ) >=
                2;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_busy) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: spacing),
                    ],
                    Text(
                      l10n.heavyRainCheckedAt(place, date),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (_offline) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.heavyRainOffline,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: spacing),
                    ..._choices(l10n),
                    const SizedBox(height: spacing),
                    if (wide)
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: rain),
                            const SizedBox(width: spacing),
                            Expanded(child: river),
                          ],
                        ),
                      )
                    else ...[
                      rain,
                      if (river != null) ...[
                        const SizedBox(height: spacing),
                        river,
                      ],
                    ],
                    if (hazard.anyWater && cellar > 0) ...[
                      const SizedBox(height: spacing),
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.inventory_2_outlined),
                          title: Text(l10n.heavyRainCellar(cellar)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      l10n.heavyRainPrivacy,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Supplies whose storage place names a cellar, in any of the app's
  /// languages. The storage place is free text, so this is a word match
  /// and nothing more.
  int _cellarCount() {
    final profile = ref.watch(householdProfileProvider).value;
    if (profile == null) return 0;
    final items = ref.watch(inventoryItemsProvider(profile.id)).value;
    if (items == null) return 0;
    return items.where((item) => isCellar(item.storageLocation)).length;
  }
}

/// Whether a storage place is a cellar.
bool isCellar(String storageLocation) {
  final place = storageLocation.toLowerCase();
  return const [
    'keller',
    'untergeschoss',
    'souterrain',
    'cellar',
    'basement',
    'sótano',
    'sotano',
  ].any(place.contains);
}

/// The BKG's two scenarios in one card, the more frequent first, under a
/// sentence that says what they come to (#115).
class _RainCard extends StatelessWidget {
  const _RainCard({required this.l10n, required this.hazard});

  final AppLocalizations l10n;
  final HeavyRainHazard hazard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final classes = [
      for (final scenario in HeavyRainScenario.values)
        ?hazard.results[scenario]?.depthClass,
    ];
    // What both come to, and only where both have said something: the
    // Saarland is mapped for the more frequent one alone.
    final worst = classes.length < HeavyRainScenario.values.length
        ? null
        : classes.reduce(math.max);
    return _HazardCard(
      title: l10n.heavyRainSectionTitle,
      verdict: switch (worst) {
        _ when !hazard.covered => null,
        null => null,
        0 => l10n.heavyRainVerdictDry,
        final depth => l10n.heavyRainVerdictWorst(
          depthClassLabel(l10n, depth),
        ),
      },
      rows: [
        if (!hazard.covered)
          Text(l10n.heavyRainUncovered(hazard.stateName ?? ''))
        else
          for (final scenario in HeavyRainScenario.values)
            _rainRow(
              theme,
              scenario,
              hazard.results[scenario] ?? const HeavyRainScenarioResult(),
            ),
      ],
      notes: [
        if (hazard.covered) l10n.heavyRainLimits,
        l10n.heavyRainSource('${hazard.checkedAt.year}'),
      ],
    );
  }

  Widget _rainRow(
    ThemeData theme,
    HeavyRainScenario scenario,
    HeavyRainScenarioResult result,
  ) {
    final depthClass = result.depthClass;
    final velocityClass = result.velocityClass;
    return _ScenarioRow(
      mark: switch (depthClass) {
        null => const _WaterMark.unknown(),
        0 => const _WaterMark.none(),
        final depth => _WaterMark(depthClassColour(depth)),
      },
      title: switch (scenario) {
        HeavyRainScenario.exceptional => l10n.heavyRainScenarioExceptional,
        HeavyRainScenario.extreme => l10n.heavyRainScenarioExtreme,
      },
      body: switch (scenario) {
        HeavyRainScenario.exceptional => l10n.heavyRainScenarioExceptionalBody,
        HeavyRainScenario.extreme => l10n.heavyRainScenarioExtremeBody,
      },
      values: [
        if (depthClass == null)
          l10n.heavyRainNoValue
        else
          l10n.heavyRainDepthOnly(depthClassLabel(l10n, depthClass)),
        if (depthClass != null && velocityClass != null)
          l10n.heavyRainFlow(velocityClassLabel(l10n, velocityClass)),
      ],
    );
  }
}

/// A card for one map: its name, what its scenarios come to, one row per
/// scenario, and its small print at the foot.
class _HazardCard extends StatelessWidget {
  const _HazardCard({
    required this.title,
    required this.verdict,
    required this.rows,
    required this.notes,
  });

  final String title;
  final String? verdict;
  final List<Widget> rows;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            if (verdict case final verdict?) ...[
              const SizedBox(height: 4),
              Text(
                verdict,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            for (final row in rows) ...[row, const SizedBox(height: 12)],
            for (final note in notes) ...[
              Text(note, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
            ],
          ],
        ),
      ),
    );
  }
}

/// One scenario: a drop, its name and what it means, and what the map
/// says for it.
class _ScenarioRow extends StatelessWidget {
  const _ScenarioRow({
    required this.mark,
    required this.title,
    required this.body,
    required this.values,
  });

  final _WaterMark mark;
  final String title;
  final String body;
  final List<String> values;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: mark),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              Text(body, style: theme.textTheme.bodySmall),
              for (final value in values) Text(value),
            ],
          ),
        ),
      ],
    );
  }
}

/// A drop in the legend's colour where the map shows water, an empty one
/// where it shows none, a question mark where it has nothing to say.
///
/// Not a square: the legend's first class has no colour, and a square
/// with nothing in it is a checkbox nobody has ticked.
class _WaterMark extends StatelessWidget {
  const _WaterMark(Color this.colour) : unknown = false;
  const _WaterMark.none() : colour = null, unknown = false;
  const _WaterMark.unknown() : colour = null, unknown = true;

  final Color? colour;
  final bool unknown;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    const size = 22.0;
    return ExcludeSemantics(
      child: switch (colour) {
        _ when unknown => Icon(Icons.help_outline, size: size, color: outline),
        null => Icon(Icons.water_drop_outlined, size: size, color: outline),
        // Outlined over filled, so the lightest blue still has an edge
        // on a white card.
        final colour => Stack(
          children: [
            Icon(Icons.water_drop, size: size, color: colour),
            Icon(Icons.water_drop_outlined, size: size, color: outline),
          ],
        ),
      },
    );
  }
}

String depthClassLabel(AppLocalizations l10n, int depthClass) =>
    switch (depthClass) {
      0 => l10n.heavyRainDepthClass0,
      1 => l10n.heavyRainDepthClass1,
      2 => l10n.heavyRainDepthClass2,
      3 => l10n.heavyRainDepthClass3,
      4 => l10n.heavyRainDepthClass4,
      5 => l10n.heavyRainDepthClass5,
      _ => l10n.heavyRainDepthClass6,
    };

String velocityClassLabel(AppLocalizations l10n, int velocityClass) =>
    switch (velocityClass) {
      0 => l10n.heavyRainVelocityClass0,
      1 => l10n.heavyRainVelocityClass1,
      2 => l10n.heavyRainVelocityClass2,
      3 => l10n.heavyRainVelocityClass3,
      _ => l10n.heavyRainVelocityClass4,
    };

/// The legend's own blues, light to dark, read off the service's
/// `GetLegendGraphic`. Below the first class the legend draws nothing,
/// and neither does this.
Color depthClassColour(int depthClass) => switch (depthClass) {
  0 => Colors.transparent,
  1 => const Color(0xFFCCECFF),
  2 => const Color(0xFF99CCFF),
  3 => const Color(0xFF6E99FF),
  4 => const Color(0xFF3D66FF),
  5 => const Color(0xFF0033CC),
  _ => const Color(0xFF08306B),
};

/// The Land's river flood map for the place (#124): three floods, each in
/// the LAWA's five depth classes, or a sentence saying the Land is not
/// in yet -- or that what is kept is not to be believed (#489).
class _RiverCard extends StatelessWidget {
  const _RiverCard({
    required this.l10n,
    required this.river,
    required this.stateName,
    required this.checkedAt,
    required this.onRetry,
  });

  final AppLocalizations l10n;
  final RiverFloodResult river;
  final String? stateName;

  /// When the place as a whole was checked, which the screen says above.
  final DateTime checkedAt;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    String day(DateTime when) =>
        DateFormat.yMMMd(locale).format(when.toLocal());
    final asked = day(river.checkedAt ?? checkedAt);
    if (river.outdated) {
      return _HazardCard(
        title: l10n.riverFloodTitle,
        verdict: l10n.riverFloodOutdated,
        rows: [
          Text(l10n.riverFloodOutdatedBody(asked)),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: Text(l10n.heavyRainRefresh),
          ),
        ],
        notes: const [],
      );
    }
    final classes = river.classes;
    final known = classes.values.where((depth) => depth >= 1 && depth <= 5);
    final worst = known.isNotEmpty
        ? known.reduce(math.max)
        : classes.values.contains(floodDepthUnknown)
        ? floodDepthUnknown
        : null;
    return _HazardCard(
      title: l10n.riverFloodTitle,
      verdict: switch (worst) {
        _ when !river.covered => null,
        final depth? => l10n.riverFloodVerdictWorst(
          riverClassLabel(l10n, depth),
        ),
        // Dry only where all three were mapped: a flood nobody mapped
        // here is not one that stays away (#148).
        null when RiverFloodScenario.values.every(classes.containsKey) =>
          l10n.riverFloodVerdictDry,
        null => null,
      },
      rows: [
        if (!river.covered)
          Text(l10n.riverFloodUncovered(stateName ?? ''))
        else
          for (final scenario in RiverFloodScenario.values)
            _ScenarioRow(
              mark: switch (classes[scenario]) {
                null => const _WaterMark.unknown(),
                0 => const _WaterMark.none(),
                final depth => _WaterMark(riverClassColour(depth)),
              },
              title: switch (scenario) {
                RiverFloodScenario.frequent => l10n.riverFloodFrequent,
                RiverFloodScenario.hundred => l10n.riverFloodHundred,
                RiverFloodScenario.extreme => l10n.riverFloodExtreme,
              },
              body: switch (scenario) {
                RiverFloodScenario.frequent => l10n.riverFloodFrequentBody,
                RiverFloodScenario.hundred => l10n.riverFloodHundredBody,
                RiverFloodScenario.extreme => l10n.riverFloodExtremeBody,
              },
              values: [
                switch (classes[scenario]) {
                  // Not dry: its map could not be asked (#489), or
                  // nobody has mapped it here (#148).
                  null when river.unanswered.contains(scenario) =>
                    l10n.riverFloodUnanswered,
                  null => l10n.riverFloodNoMap,
                  final depth => riverClassLabel(l10n, depth),
                },
              ],
            ),
      ],
      notes: [
        if (river.covered) ...[
          if (asked != day(checkedAt)) l10n.riverFloodCheckedAt(asked),
          l10n.riverFloodLimits,
          switch (river.stateCode) {
            // Checked first: a Land's own service that did not answer
            // was replaced by the national map.
            _ when river.national => l10n.riverFloodSourceNational,
            'BY' => l10n.riverFloodSourceBY,
            'NW' => l10n.riverFloodSourceNW,
            _ => l10n.riverFloodSource,
          },
        ],
      ],
    );
  }
}

String riverClassLabel(AppLocalizations l10n, int depthClass) =>
    switch (depthClass) {
      1 => l10n.riverFloodClass1,
      2 => l10n.riverFloodClass2,
      3 => l10n.riverFloodClass3,
      4 => l10n.riverFloodClass4,
      5 => l10n.riverFloodClass5,
      floodDepthUnknown => l10n.riverFloodClassUnknown,
      _ => l10n.riverFloodDry,
    };

/// The NLWKN legend's blues, read off its own legend swatches.
Color riverClassColour(int depthClass) => switch (depthClass) {
  1 => const Color(0xFFCCECFF),
  2 => const Color(0xFF98CCFF),
  3 => const Color(0xFF6798FF),
  4 => const Color(0xFF3D67FF),
  5 => const Color(0xFF0033CC),
  // Water, depth not given: the lightest blue, hatched would be better.
  floodDepthUnknown => const Color(0xFFB3D9F2),
  _ => Colors.transparent,
};
