import 'package:flutter/material.dart';

import '../../../core/content_swap.dart';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../model/categories.dart';
import '../../../model/household_profile.dart';

import '../../../core/adaptive_columns.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../local_db/database.dart';
import '../../checklists/application/checklist_providers.dart';
import '../../checklists/application/hazard_response_lists.dart';
import '../../checklists/presentation/checklist_detail_screen.dart';
import '../../household/application/household_providers.dart';
import '../../preparedness/application/water_reach.dart';
import '../application/drinking_water_warning.dart';
import '../application/krisinformation_client.dart' show krisinformationPage;
import '../application/warning_coverage.dart';
import '../application/warning_filter.dart';
import '../application/warning_language_provider.dart';
import '../application/warning_translations.dart';
import 'warning_translation_sections.dart';
import '../application/warning_polygon_codec.dart';
import '../application/warning_relevance.dart';
import '../application/warning_region_filter.dart';
import 'hazard_release_screen.dart';
import 'measurements_screen.dart';
import 'warning_situation_map_screen.dart';
import 'warning_day_notice.dart';
import '../application/warning_providers.dart';
import '../application/warning_order.dart';
import '../application/warning_severity_l10n.dart';
import '../../../core/error_text.dart';
import '../../maps/presentation/base_map_layer.dart';
import '../application/warning_freshness.dart';
import '../application/warning_sync_controller.dart';
import 'warning_freshness_notice.dart';
import 'weather_outlook_card.dart';
import 'warning_speech.dart';
import '../../../core/app_ui.dart';
import '../../../core/app_theme.dart';

class WarningListScreen extends ConsumerStatefulWidget {
  const WarningListScreen({super.key, required this.profile, this.now});

  final HouseholdProfile profile;

  /// Stands in for the clock the warning-day notice reads.
  ///
  /// Injectable only so tests can pin a date. Without it, whether this
  /// screen carries the notice depends on the day the suite happens to
  /// run -- which would make the layout tests below pass for fifty-one
  /// weeks a year and fail in the fifty-second.
  final DateTime? now;

  @override
  ConsumerState<WarningListScreen> createState() => _WarningListScreenState();
}

class _WarningListScreenState extends ConsumerState<WarningListScreen> {
  // The BBK map feeds cover the whole country. Showing that whole feed by
  // default made the dedicated warning screen contradict both its banner
  // and its notifications: a household in one state opened the screen and
  // saw alerts from the others. The chip stays reversible for deliberately
  // browsing the national picture, but the safe everyday view is the places
  // this household follows.
  var _filter = const WarningFilter(onlyMyRegions: true);
  final _searchController = TextEditingController();

  HouseholdProfile get profile => widget.profile;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilter() {
    _searchController.clear();
    // "Clear" returns to the normal, region-scoped view; it must not quietly
    // re-enable every warning in the country.
    setState(() => _filter = const WarningFilter(onlyMyRegions: true));
  }

  /// Asks the feeds now and says how it went (#178).
  ///
  /// What it says comes from the poll itself: every source answered, some
  /// did not, or the run failed with a reason. "Check your connection"
  /// would be a guess, and a wrong one whenever a single feed is down.
  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = ref.read(
      warningSyncControllerProvider(profile.warningFilter).notifier,
    );
    final result = await controller.syncNow();
    if (!mounted) return;
    final error = ref
        .read(warningSyncControllerProvider(profile.warningFilter))
        .error;
    final message = result == null
        ? l10n.warningsRefreshFailed(
            error == null ? '' : describeError(l10n, error),
          )
        : result.complete
        ? l10n.warningsRefreshDone
        : l10n.warningsRefreshIncomplete;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final warningsAsync = ref.watch(allWarningsProvider);
    final fetching = ref
        .watch(warningSyncControllerProvider(profile.warningFilter))
        .isLoading;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.warningsTitle),
        actions: [
          // A spinner in the button's place while any fetch runs, the
          // timer's included, so a second tap cannot look like it did
          // nothing.
          fetching
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Semantics(
                    label: l10n.warningsRefresh,
                    child: const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                  ),
                )
              : IconButton(
                  tooltip: l10n.warningsRefresh,
                  icon: const Icon(Icons.refresh),
                  onPressed: _refresh,
                ),
          IconButton(
            tooltip: l10n.warningSituationMapTitle,
            icon: const Icon(Icons.map_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => WarningSituationMapScreen(profile: profile),
              ),
            ),
          ),
          // The readings belong beside the warnings (#187); the card at
          // the end of the list says the same in words.
          IconButton(
            tooltip: l10n.measurementsTitle,
            icon: const Icon(Icons.sensors_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const MeasurementsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _FilterBar(
            filter: _filter,
            searchController: _searchController,
            onChanged: (filter) => setState(() => _filter = filter),
          ),
          Expanded(child: _buildList(context, l10n, warningsAsync)),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    AppLocalizations l10n,
    AsyncValue<List<Warning>> warningsAsync,
  ) {
    // NINA is the BBK's app and only covers Germany — recommending it to
    // an Austrian household would be wrong. Elsewhere the card in its place
    // says that only the weather is asked for, and who warns of the rest
    // (#524).
    //
    // It scrolls with the list rather than sitting pinned below it. Pinned,
    // it and the filter bar together took the whole screen at twice the
    // system font size: the list got nothing and the card overflowed by 62
    // pixels. The filter bar has to stay — a warning list that is quietly
    // filtered is dangerous — so the advisory is the one that gives way.
    final coverage = warningCoverage(profile.countryCode);
    final hint = switch (coverage) {
      WarningCoverage.official => _NinaHint(l10n: l10n),
      WarningCoverage.weatherAndVma => _CoverageHint(
        title: l10n.warningsVmaTitle,
        body: l10n.warningsVmaBody,
        l10n: l10n,
        service: nationalWarningService(profile.countryCode),
      ),
      WarningCoverage.weather => _CoverageHint(
        title: l10n.warningsWeatherOnlyTitle,
        body: l10n.warningsWeatherOnlyBody,
        l10n: l10n,
        service: nationalWarningService(profile.countryCode),
      ),
    };

    // Only where the day applies. The warning day is a German exercise,
    // and announcing it to a household in Austria would be noise on the
    // one screen that must not carry any.
    final warningDay = profile.countryCode == 'DE'
        ? WarningDayNotice.forList(l10n, now: widget.now)
        : null;

    // What may become a warning in the next days, after what is one (#484).
    final outlook = WeatherOutlookCard.forHousehold(profile, now: widget.now);

    /// A message with the advisory under it, scrollable as a pair.
    ///
    /// Not vertically centred any more: centring means filling the
    /// viewport, which pushed the card below the fold — and a hint nobody
    /// scrolls to is a hint nobody reads.
    // How old all of this is (#138). Read from the poll's own
    // bookkeeping; while that is still loading nothing is claimed.
    final clock = widget.now ?? DateTime.now();
    final status = ref.watch(warningPollStatusProvider).value;
    final fresh = status == null
        ? null
        : warningFreshness(
            status,
            countryCode: profile.countryCode,
            now: clock,
          );
    final notice = fresh == null
        ? null
        : WarningFreshnessNotice(
            freshness: fresh.freshness,
            at: fresh.at,
            now: clock,
            clockBehind: fresh.clockBehind,
            onRetry:
                ref
                    .watch(warningSyncControllerProvider(profile.warningFilter))
                    .isLoading
                ? null
                : _refresh,
          );
    final current =
        fresh == null || fresh.freshness == WarningFreshness.current;

    // One gutter and one gap, set here rather than by each block. They
    // brought their own margins, which added up to the 24 between the
    // blocks into gaps of up to 40, and one card stood wider than the rest.
    Widget messageWithHint(Widget message) => AdaptiveColumns(
      padding: _pagePadding,
      spacing: AppSpace.md,
      maxColumns: 1,
      blocks: [
        ?notice,
        ?warningDay,
        message,
        hint,
        ?outlook,
        const MeasurementsCard(),
      ],
    );

    return ContentSwap(
      child: warningsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text(describeError(l10n, error))),
        data: (all) {
          if (all.isEmpty) {
            return messageWithHint(
              Padding(
                padding: const EdgeInsets.all(32),
                // "No warnings" is only said when it is known (#138).
                child: Text(
                  current ? coverage.emptyList(l10n) : l10n.warningsEmptyStale,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            );
          }

          final warnings = applyWarningFilter(
            all,
            filter: _filter,
            regions: profile.warningFilter,
          );

          if (warnings.isEmpty) {
            // Distinct from "nothing has come in": one is the feeds being
            // quiet, the other is this screen hiding what did arrive, and a
            // list that cannot tell them apart looks broken.
            return messageWithHint(
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.warningsEmptyFiltered(all.length),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _clearFilter,
                      child: Text(l10n.warningFilterClear),
                    ),
                  ],
                ),
              ),
            );
          }

          // Region first, then what is still running; see
          // [compareWarningsForList]. Unlike the banner, which only ever
          // shows one warning and therefore leads with severity.
          final now = DateTime.now();
          final sorted = [...warnings]
            ..sort(
              (a, b) => compareWarningsForList(
                a,
                b,
                filter: profile.warningFilter,
                now: now,
              ),
            );

          // Both are context for the whole list rather than entries in it,
          // and the notice goes first: it explains what the list may be
          // about to contain, while the count is about the filter.
          final leading = <Widget>[
            ?notice,
            ?warningDay,
            // WarningFilter has isEmpty and no isNotEmpty.
            if (!_filter.isEmpty)
              _ResultCount(
                shown: sorted.length,
                total: all.length,
                onClear: _clearFilter,
              ),
            if (outlook != null && sorted.length > _fewWarnings)
              WeatherOutlookLink(card: outlook),
          ];

          // Columns rather than one stretched list: a warning tile at
          // desktop width puts its headline at one edge and its time at the
          // other. Columns build every block rather than what is on screen,
          // which a few dozen warnings can afford and a nationwide frost
          // cannot: MeteoAlarm had 808 out on 2026-11-06, and with no region
          // chosen that was 722 ms and 67,930 elements per rebuild, for
          // every key typed into the search field, against 17 ms in one
          // column (#300). So a long list stays one column.
          return AdaptiveColumns(
            padding: _pagePadding,
            spacing: AppSpace.md,
            maxColumns: sorted.length > _mostWarningsInColumns ? 1 : 3,
            blocks: [
              ...leading,
              for (final warning in sorted)
                _WarningTile(
                  warning: warning,
                  l10n: l10n,
                  regions: profile.warningFilter,
                ),
              hint,
              ?outlook,
              const MeasurementsCard(),
            ],
          );
        },
      ),
    );
  }
}

/// The page's gutter, for every block of the list.
/// Up to this many warnings, the outlook under them is in sight or one
/// swipe away. Past it, a line above the list leads there.
const _fewWarnings = 3;

/// Past this many the warning list stops laying itself out in columns.
const _mostWarningsInColumns = 40;

const _pagePadding = EdgeInsets.fromLTRB(
  AppSpace.lg,
  AppSpace.sm,
  AppSpace.lg,
  AppSpace.xl,
);

/// Search field plus the four conditions the list can be narrowed by.
///
/// Always on screen rather than behind a button: a warning list that is
/// quietly filtered is dangerous, so what is being hidden has to be
/// visible at a glance.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filter,
    required this.searchController,
    required this.onChanged,
  });

  final WarningFilter filter;
  final TextEditingController searchController;
  final ValueChanged<WarningFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: const Icon(Icons.search),
              hintText: l10n.warningFilterSearchHint,
              border: const OutlineInputBorder(),
              suffixIcon: filter.query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      tooltip: l10n.warningFilterSearchClear,
                      onPressed: () {
                        searchController.clear();
                        onChanged(filter.copyWith(query: ''));
                      },
                    ),
            ),
            onChanged: (value) => onChanged(filter.copyWith(query: value)),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                // Active and expired are one either/or rather than two
                // switches: picking both would mean "everything", which is
                // what picking neither already means.
                FilterChip(
                  label: Text(l10n.warningFilterActive),
                  selected: filter.status == WarningStatus.active,
                  onSelected: (selected) => onChanged(
                    filter.copyWith(
                      status: selected
                          ? WarningStatus.active
                          : WarningStatus.any,
                    ),
                  ),
                ),
                FilterChip(
                  label: Text(l10n.warningFilterExpired),
                  selected: filter.status == WarningStatus.expired,
                  onSelected: (selected) => onChanged(
                    filter.copyWith(
                      status: selected
                          ? WarningStatus.expired
                          : WarningStatus.any,
                    ),
                  ),
                ),
                FilterChip(
                  label: Text(l10n.warningFilterMyRegions),
                  selected: filter.onlyMyRegions,
                  onSelected: (selected) =>
                      onChanged(filter.copyWith(onlyMyRegions: selected)),
                ),
                FilterChip(
                  label: Text(l10n.warningFilterSevere),
                  selected: filter.onlySevere,
                  onSelected: (selected) =>
                      onChanged(filter.copyWith(onlySevere: selected)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Says how much of the list is being hidden, and offers the way back.
class _ResultCount extends StatelessWidget {
  const _ResultCount({
    required this.shown,
    required this.total,
    required this.onClear,
  });

  final int shown;
  final int total;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.only(start: AppSpace.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.warningFilterResultCount(shown, total),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(
            onPressed: onClear,
            child: Text(l10n.warningFilterClear),
          ),
        ],
      ),
    );
  }
}

/// Points at NINA for the job PreppSuite deliberately does not do.
///
/// The 15-minute poll is the honest reason: even with push, a warning here
/// would be minutes behind the BBK's own app, which delivers in about 30
/// seconds. Saying so is more useful than quietly being slower.
class _NinaHint extends StatelessWidget {
  const _NinaHint({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => _HintCard(
    icon: Icons.notifications_active_outlined,
    title: l10n.warningsNinaHintTitle,
    body: l10n.warningsNinaHintBody,
  );
}

/// Outside Germany: what is asked for here and what is not, and the page
/// of the country's own service where one is known (#524).
class _CoverageHint extends StatelessWidget {
  const _CoverageHint({
    required this.title,
    required this.body,
    required this.l10n,
    required this.service,
  });

  final String title;
  final String body;
  final AppLocalizations l10n;
  final NationalWarningService? service;

  @override
  Widget build(BuildContext context) => _HintCard(
    icon: Icons.info_outline,
    title: title,
    body: body,
    action: switch (service) {
      final service? => TextButton.icon(
        onPressed: () => launchUrl(
          Uri.parse(service.address),
          mode: LaunchMode.externalApplication,
        ),
        icon: const Icon(Icons.open_in_new),
        label: Text(l10n.warningsOfficialServiceOpen(service.name)),
      ),
      null => null,
    },
  );
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              size: 20,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: theme.textTheme.bodySmall,
                  ),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WarningTile extends StatelessWidget {
  const _WarningTile({
    required this.warning,
    required this.l10n,
    required this.regions,
  });

  final Warning warning;
  final AppLocalizations l10n;
  final WarningRegionFilter regions;

  @override
  Widget build(BuildContext context) {
    final severity = warningSeverityFromName(warning.severity);
    final source = WarningSource.fromName(warning.source);
    final isExpired =
        warning.expires != null && warning.expires!.isBefore(DateTime.now());

    final colors = warningSeverityColors(context, severity);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: IconBadge(
          Icons.warning_amber_rounded,
          background: colors.background,
          foreground: colors.foreground,
        ),
        title: Text(warningTitle(warning, l10n)),
        subtitle: Text(
          [
            localizeWarningSeverity(l10n, severity),
            if (isExpired) l10n.warningExpiredLabel,
          ].join(' · '),
        ),
        children: [
          _WarningDetails(
            warning: warning,
            severity: severity,
            colors: colors,
            source: source,
            l10n: l10n,
            regions: regions,
          ),
        ],
      ),
    );
  }
}

/// The complete, locally cached CAP message. This deliberately lives in the
/// expansion rather than behind a network request: when a warning is already
/// visible, its area, instructions and publisher must remain readable offline.
class _WarningDetails extends ConsumerWidget {
  const _WarningDetails({
    required this.warning,
    required this.severity,
    required this.colors,
    required this.source,
    required this.l10n,
    required this.regions,
  });

  final Warning warning;
  final WarningSeverity severity;
  final WarningSeverityColors colors;
  final WarningSource source;
  final AppLocalizations l10n;
  final WarningRegionFilter regions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final material = MaterialLocalizations.of(context);
    final polygons = warningPolygons(warning);
    // The app's language where the BBK translated into it, German
    // otherwise, and a second language on request (#357).
    final language = l10n.localeName;
    final text = warning.textIn(language);
    final extraLanguage = ref.watch(warningExtraLanguageProvider);
    final extra =
        extraLanguage == null || normalizeCapLanguage(extraLanguage) == language
        ? null
        : warning.translationIn(extraLanguage);
    final end = warning.expires == null
        ? l10n.warningDetailsUntilFurtherNotice
        : _formatDateTime(material, warning.expires!);
    final period = l10n.warningDetailsPeriod(
      _formatDateTime(material, warning.effective),
      end,
    );
    final sourceName = switch (source) {
      WarningSource.bbk => l10n.warningSourceBbk,
      WarningSource.meteoalarm => l10n.warningSourceMeteoalarm,
      WarningSource.krisinformation => l10n.warningSourceKrisinformation,
    };

    final recommendation = _DetailSection(
      icon: Icons.accessibility_new_outlined,
      title: l10n.warningInstructionsTitle,
      body: text.instruction ?? l10n.warningDetailsNoInstructions,
    );
    final area = _DetailSection(
      icon: Icons.map_outlined,
      title: l10n.warningDetailsAffectedRegions,
      body: warning.areaDescription ?? l10n.warningDetailsNoArea,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (polygons.isNotEmpty) ...[
            _WarningMapPreview(
              title: warningTitle(warning, l10n),
              polygons: polygons,
              colors: colors,
              expandLabel: l10n.warningShowMap,
            ),
            const SizedBox(height: 16),
          ],
          Text(period, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            warningTitle(warning, l10n),
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Chip(
                avatar: Icon(
                  Icons.warning_amber_rounded,
                  color: colors.foreground,
                ),
                label: Text(
                  l10n.warningDetailsLevel(
                    localizeWarningSeverity(l10n, severity),
                  ),
                ),
                // The pair, not half of it. The label fell to the theme's
                // `onSurface`, which on the extreme background comes to
                // 1.3:1 in the dark and 2.6:1 in the light: the one level
                // that has to be read was the one that could not be.
                labelStyle: TextStyle(color: colors.foreground),
                backgroundColor: colors.background,
                side: BorderSide.none,
              ),
              SpeakWarningButton(warning: warning, source: source),
            ],
          ),
          if (warning.isAllClear) ...[
            const SizedBox(height: 12),
            WarningAllClearNote(words: l10n),
          ],
          if (text.description case final description?) ...[
            const SizedBox(height: 12),
            Text(description, style: theme.textTheme.bodyLarge),
          ],
          if (extra != null) ...[
            const SizedBox(height: 20),
            WarningTranslationSection(
              language: normalizeCapLanguage(extraLanguage!),
              text: extra,
              l10n: l10n,
              allClear: warning.isAllClear,
            ),
          ],
          if (warning.isTranslatedFor(language)) ...[
            const SizedBox(height: 12),
            WarningGermanOriginal(text: warning.germanText, l10n: l10n),
          ],
          const SizedBox(height: 24),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth >= 620
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: recommendation),
                      const SizedBox(width: 24),
                      Expanded(child: area),
                    ],
                  )
                : Column(
                    children: [
                      recommendation,
                      const SizedBox(height: 20),
                      area,
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          _DetailSection(
            icon: Icons.my_location_outlined,
            title: l10n.warningDetailsRelevance,
            body: _relevanceText(
              l10n,
              warningRelevance(warning: warning, filter: regions),
              countryCode: regions.countryCode,
            ),
          ),
          const SizedBox(height: 24),
          _DetailSection(
            icon: Icons.info_outline,
            title: l10n.warningDetailsSource,
            body: [
              sourceName,
              if (warning.senderContact != null) warning.senderContact!,
              l10n.warningDetailsPublished(
                _formatDateTime(material, warning.sent),
              ),
            ].join('\n'),
          ),
          const SizedBox(height: 12),
          // Before the link to the official page, which needs a browser
          // and a network. This one is the app's own answer to the
          // question the warning raises, and it works with neither.
          if (!warning.isAllClear &&
              (isDrinkingWaterWarning(warning) || isBoilWaterNotice(warning)))
            _OwnWater(l10n: l10n),
          _ResponseStepsButton(warning: warning, l10n: l10n),
          Text(
            l10n.warningDetailsOfflineHint,
            style: theme.textTheme.bodySmall,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => launchUrl(
                switch (source) {
                  WarningSource.bbk => Uri.https(
                    'warnung.bund.de',
                    '/meldungen/${warning.externalId}',
                  ),
                  // In the app's language, which the site has all three
                  // of; it opened in German for everybody (#344).
                  WarningSource.meteoalarm => Uri.https(
                    'meteoalarm.org',
                    '/${meteoalarmLanguage(l10n.localeName)}/live/',
                  ),
                  WarningSource.krisinformation => krisinformationPage(
                    warning.externalId,
                  ),
                },
                mode: LaunchMode.externalApplication,
              ),
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.warningMoreInformation),
            ),
          ),
        ],
      ),
    );
  }
}

String _relevanceText(
  AppLocalizations l10n,
  WarningRelevance relevance, {
  required String countryCode,
}) => switch (relevance) {
  WarningRelevance.ownDistrict => l10n.warningRelevanceOwnDistrict,
  WarningRelevance.followedDistrict => l10n.warningRelevanceFollowedDistrict,
  WarningRelevance.ownState => l10n.warningRelevanceOwnState,
  WarningRelevance.ownCounty => l10n.warningRelevanceOwnCounty,
  WarningRelevance.followedState => l10n.warningRelevanceFollowedState,
  WarningRelevance.nationwide =>
    countryCode == 'DE'
        ? l10n.warningRelevanceNationwide
        : l10n.warningRelevanceWholeCountry,
  WarningRelevance.noPlacesSelected =>
    countryCode == 'SE'
        ? l10n.warningRelevanceNoCounty
        : l10n.warningRelevanceNoPlaces,
  WarningRelevance.otherRegion => l10n.warningRelevanceOtherRegion,
};

String _formatDateTime(MaterialLocalizations material, DateTime value) =>
    '${material.formatMediumDate(value)} · '
    '${material.formatTimeOfDay(TimeOfDay.fromDateTime(value))}';

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
          ],
        ),
        const SizedBox(height: 8),
        Text(body, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _WarningMapPreview extends StatefulWidget {
  const _WarningMapPreview({
    required this.title,
    required this.polygons,
    required this.colors,
    required this.expandLabel,
  });

  final String title;
  final List<List<LatLng>> polygons;
  final WarningSeverityColors colors;
  final String expandLabel;

  @override
  State<_WarningMapPreview> createState() => _WarningMapPreviewState();
}

class _WarningMapPreviewState extends State<_WarningMapPreview> {
  final _controller = MapController();

  void _fitArea() {
    final all = widget.polygons.expand((polygon) => polygon).toList();
    if (all.isEmpty) return;
    _controller.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(all),
        padding: const EdgeInsets.all(24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.expandLabel,
    child: AspectRatio(
      aspectRatio: 16 / 8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: widget.polygons.first.first,
                  initialZoom: 8,
                  onMapReady: _fitArea,
                ),
                children: [
                  const BaseMapLayer(),
                  _WarningPolygons(
                    polygons: widget.polygons,
                    colors: widget.colors,
                  ),
                ],
              ),
            ),
            // The map's credit, which the preview had none of: its tiles
            // are OpenStreetMap's, or the downloaded archive's (#427).
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: BaseMapAttribution(
                        l10n: AppLocalizations.of(context)!,
                        compact: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => _WarningAreaMap(
                          title: widget.title,
                          polygons: widget.polygons,
                          colors: widget.colors,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.fullscreen),
                    label: Text(widget.expandLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WarningPolygons extends StatelessWidget {
  const _WarningPolygons({required this.polygons, required this.colors});

  final List<List<LatLng>> polygons;
  final WarningSeverityColors colors;

  @override
  Widget build(BuildContext context) => PolygonLayer(
    polygons: [
      for (final points in polygons)
        Polygon(
          points: points,
          color: colors.background.withValues(alpha: .45),
          borderColor: colors.foreground,
          borderStrokeWidth: 3,
        ),
    ],
  );
}

class _WarningAreaMap extends StatelessWidget {
  const _WarningAreaMap({
    required this.title,
    required this.polygons,
    required this.colors,
  });

  final String title;
  final List<List<LatLng>> polygons;
  final WarningSeverityColors colors;

  @override
  Widget build(BuildContext context) {
    final all = polygons.expand((polygon) => polygon).toList();
    final center = LatLng(
      all.fold<double>(0, (sum, point) => sum + point.latitude) / all.length,
      all.fold<double>(0, (sum, point) => sum + point.longitude) / all.length,
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FlutterMap(
        options: MapOptions(initialCenter: center, initialZoom: 9),
        children: [
          const BaseMapLayer(),
          _WarningPolygons(polygons: polygons, colors: colors),
          BaseMapAttribution(l10n: AppLocalizations.of(context)!),
        ],
      ),
    );
  }
}

/// How far the household's own water lasts, under a drinking water warning
/// (#485). The warning cannot know it, and it decides whether anybody has
/// to go for water today. The same figure as on the situation map.
class _OwnWater extends ConsumerWidget {
  const _OwnWater({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(householdProfileProvider).value;
    final reach = profile == null
        ? null
        : ref.watch(waterReachProvider(profile));
    if (reach == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(
            Icons.water_drop_outlined,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(waterReachText(l10n, reach))),
        ],
      ),
    );
  }
}

/// The way from a warning to the steps for it: one of the household's
/// lists, or the screen about a substance in the air (#526).
///
/// Renders nothing at all when the app has none — most warnings have
/// none, and an offer that does not fit is worse than none on a screen
/// somebody is reading in a hurry. See `hazard_response_lists`.
class _ResponseStepsButton extends ConsumerWidget {
  const _ResponseStepsButton({required this.warning, required this.l10n});

  final Warning warning;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final steps = stepsForWarning(warning);
    if (steps == null) return const SizedBox.shrink();

    final screen = switch (steps.templateId) {
      final templateId? => _list(ref, templateId),
      null => const HazardReleaseScreen(),
    };
    if (screen == null) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: FilledButton.tonalIcon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => screen),
          ),
          icon: const Icon(Icons.checklist_rtl),
          label: Text(l10n.warningWhatToDoNow),
        ),
      ),
    );
  }

  /// The household's own copy of the list, or null.
  ///
  /// Absent on a household seeded before the list existed and not yet
  /// relaunched, or deleted. Nothing to offer rather than a button that
  /// opens nothing.
  Widget? _list(WidgetRef ref, String templateId) {
    final profile = ref.watch(householdProfileProvider).value;
    if (profile == null) return null;
    final template =
        (ref.watch(checklistTemplatesProvider(profile.id)).value ?? const [])
            .where((candidate) => candidate.clientId == templateId)
            .firstOrNull;
    return template == null
        ? null
        : ChecklistDetailScreen(template: template, householdId: profile.id);
  }
}

/// The language of MeteoAlarm's own page for [localeName]. The site has
/// all three of the app's; anything else gets English, which it has too.
@visibleForTesting
String meteoalarmLanguage(String localeName) =>
    switch (localeName.split(RegExp('[_-]')).first) {
      'de' => 'de',
      'es' => 'es',
      _ => 'en',
    };
