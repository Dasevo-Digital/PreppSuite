import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/adaptive_columns.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/first_aid_guides.dart';
import '../application/first_aid_images.dart';
import '../application/step_speech.dart';
import '../application/first_aid_providers.dart';
import '../application/first_aid_video_pack.dart';
import 'compression_pacer_screen.dart';
import 'first_aid_drawings.dart';
import 'first_aid_pictures.dart';
import 'first_aid_screen.dart' show EmergencyCallBar;
import 'first_aid_video_screen.dart';
import 'first_aid_videos_screen.dart';
import '../../../core/phone_call.dart';

/// One instruction, top to bottom.
///
/// The order on the page is the order somebody needs it in: the call, the
/// picture, the numbers worth having in front of you, then the steps.
/// The things not to do come after the steps and are visually separate —
/// mixed into the list, a "never" reads as a "do" to somebody skimming,
/// and skimming is what happens here.
class FirstAidGuideScreen extends ConsumerWidget {
  const FirstAidGuideScreen({super.key, required this.guideId});

  final String guideId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final guide = firstAidGuide(l10n.localeName, guideId);

    if (guide == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.firstAidTitle)),
        body: Center(child: Text(l10n.firstAidSearchEmpty)),
      );
    }

    final videos =
        ref.watch(installedFirstAidPackProvider).value?.forGuide(guide.id) ??
        const <FirstAidVideo>[];
    final images = firstAidActionImagesFor(guide.id);
    final pictogram = firstAidPictogramFor(guide.id);

    return Scaffold(
      appBar: AppBar(title: Text(guide.title)),
      body: Column(
        children: [
          const EmergencyCallBar(),
          Expanded(
            child: AdaptiveColumns(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              blocks: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (pictogram != null)
                      Row(
                        children: [
                          FirstAidPictogramView(image: pictogram),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              guide.when,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        ],
                      )
                    else
                      Text(guide.when, style: theme.textTheme.titleMedium),
                    if (guide.callFirst) ...[
                      const SizedBox(height: 12),
                      _CallFirstBanner(l10n: l10n),
                    ],
                    // The pictures, where a guide has them, take the
                    // drawing's place: they show the same thing.
                    if (images.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      FirstAidImageStrip(images: images, title: guide.title),
                    ] else if (guide.drawing case final drawing?) ...[
                      const SizedBox(height: 16),
                      FirstAidDrawingView(drawing: drawing),
                    ],
                  ],
                ),
                if (guide.facts.isNotEmpty) _Facts(guide: guide),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.firstAidSteps,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        _ReadAloudButton(guide: guide, l10n: l10n),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < guide.steps.length; i++)
                      _StepTile(number: i + 1, step: guide.steps[i]),
                    if (guide.hasPacer) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              // 30:2 for every guide, the child's included:
                              // since the 2025 guidelines 15:2 is for
                              // helpers trained in resuscitating children,
                              // who switch to it on the pacer itself.
                              builder: (_) => const CompressionPacerScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.graphic_eq),
                          label: Text(l10n.firstAidOpenPacer),
                        ),
                      ),
                    ],
                  ],
                ),
                if (guide.cautions.isNotEmpty)
                  _Cautions(guide: guide, l10n: l10n),
                _Videos(guide: guide, videos: videos, l10n: l10n),
                Text(
                  l10n.firstAidSource(guide.source),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CallFirstBanner extends StatelessWidget {
  const _CallFirstBanner({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.priority_high, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.firstAidCallFirst,
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.number, required this.step});

  final int number;
  final FirstAidStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A fixed-width badge rather than a ListView's leading, so the
          // step text of every row starts on the same vertical line even
          // when a number goes from one digit to two.
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.text, style: theme.textTheme.titleMedium),
                if (step.detail case final detail?) ...[
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.guide});

  final FirstAidGuide guide;

  /// A value that is only digits, spaces and the usual punctuation is a
  /// telephone number, and worth making tappable. Everything else — a
  /// depth, a rate — is just text.
  static final _dialable = RegExp(r'^[0-9][0-9 /+()-]{2,}$');

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (final (index, fact) in guide.facts.indexed) ...[
            if (index > 0) const Divider(height: 1),
            _FactRow(fact: fact, dialable: _dialable.hasMatch(fact.value)),
          ],
        ],
      ),
    );
  }
}

/// One labelled figure.
///
/// Deliberately not a `ListTile` with a `trailing`. At twice the system
/// font size "100–120 pro Minute" as a trailing widget consumes the whole
/// tile and the tile asserts rather than wrapping — which is exactly what
/// `large_text_test` caught. A [Wrap] puts the two beside each other while
/// they fit and underneath each other when they do not.
class _FactRow extends StatelessWidget {
  const _FactRow({required this.fact, required this.dialable});

  final FirstAidFact fact;
  final bool dialable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = Text(
      fact.value,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: dialable ? theme.colorScheme.primary : null,
      ),
    );

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 4,
        children: [
          Text(fact.label),
          if (dialable)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.call, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                // Flexible, not a bare child: at twice the font size a
                // nine-digit number plus the handset is wider than a
                // phone, and a Row with a bare Text overflows instead of
                // letting it wrap.
                Flexible(child: value),
              ],
            )
          else
            value,
        ],
      ),
    );

    if (!dialable) return row;
    return InkWell(
      onTap: () => callNumber(context, fact.value),
      child: row,
    );
  }
}

class _Cautions extends StatelessWidget {
  const _Cautions({required this.guide, required this.l10n});

  final FirstAidGuide guide;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.firstAidCautions, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        for (final caution in guide.cautions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.do_not_disturb_on_outlined, color: scheme.error),
                const SizedBox(width: 12),
                Expanded(child: Text(caution)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Videos extends StatelessWidget {
  const _Videos({
    required this.guide,
    required this.videos,
    required this.l10n,
  });

  final FirstAidGuide guide;
  final List<FirstAidVideo> videos;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.firstAidVideos, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (videos.isEmpty)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.video_library_outlined),
            title: Text(l10n.firstAidVideosNone),
            subtitle: Text(l10n.firstAidVideoManage),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const FirstAidVideosScreen(),
              ),
            ),
          )
        else
          for (final video in videos)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(Icons.play_circle_outline),
                title: Text(video.title),
                subtitle: Text(
                  [
                    if (video.credit.isNotEmpty) video.credit,
                    if (video.licence.isNotEmpty) video.licence,
                  ].join(' · '),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FirstAidVideoScreen(video: video),
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

/// Reads the steps out loud, for the case both hands are busy.
///
/// Absent rather than disabled where the device cannot speak: Linux has
/// no implementation at all, and a phone that has never downloaded a
/// German voice has nothing to say the words with. Asking the engine is
/// the only way to know, so the button appears a frame late — which is
/// better than a button that turns out to do nothing.
///
/// It goes back to "read aloud" when the voice ends. It used to stay on
/// "stop" for good: `speak` returned as soon as the engine began, and
/// nothing told the button that it had finished (#412).
class _ReadAloudButton extends ConsumerStatefulWidget {
  const _ReadAloudButton({required this.guide, required this.l10n});

  final FirstAidGuide guide;
  final AppLocalizations l10n;

  @override
  ConsumerState<_ReadAloudButton> createState() => _ReadAloudButtonState();
}

class _ReadAloudButtonState extends ConsumerState<_ReadAloudButton> {
  // Kept, not read again: leaving the guide stops the voice, and by then
  // the widget may no longer ask anything of the container.
  late final StepSpeech _speech;
  bool _available = false;
  bool _speaking = false;

  /// Which reading is the current one, so that the end of one that was
  /// stopped cannot reset the button for the next.
  var _reading = 0;

  @override
  void initState() {
    super.initState();
    _speech = ref.read(firstAidSpeechProvider);
    unawaited(_ask());
  }

  @override
  void dispose() {
    if (_speaking) unawaited(_speech.stop());
    super.dispose();
  }

  Future<void> _ask() async {
    final available = await _speech.isAvailable(_language);
    if (mounted) setState(() => _available = available);
  }

  /// The guide's own language, which is German for a Spanish reader.
  String get _language => firstAidGuideVoice(widget.l10n.localeName);

  /// The steps as one utterance rather than one call per step: a pause
  /// between them is what the engine's own punctuation gives, and
  /// speaking them separately would need a queue the plugin does not
  /// promise on every platform.
  String get _text => [
    widget.guide.when,
    for (var i = 0; i < widget.guide.steps.length; i++)
      [
        '${i + 1}. ${widget.guide.steps[i].text}',
        ?widget.guide.steps[i].detail,
      ].join(' '),
  ].join('\n');

  Future<void> _toggle() async {
    if (_speaking) {
      _reading++;
      setState(() => _speaking = false);
      await _speech.stop();
      return;
    }
    final reading = ++_reading;
    setState(() => _speaking = true);
    await _speech.speak(_text, languageCode: _language);
    // Said to the end, or failed: offered again.
    if (mounted && reading == _reading) setState(() => _speaking = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_available) return const SizedBox.shrink();
    return IconButton(
      tooltip: _speaking
          ? widget.l10n.firstAidStopReading
          : widget.l10n.firstAidReadAloud,
      icon: Icon(_speaking ? Icons.stop_circle_outlined : Icons.volume_up),
      onPressed: _toggle,
    );
  }
}
