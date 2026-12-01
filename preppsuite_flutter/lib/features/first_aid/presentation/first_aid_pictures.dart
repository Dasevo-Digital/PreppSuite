import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/first_aid_images.dart';

/// What a picture shows, for somebody who cannot see it (#172).
///
/// A switch over every picture, so a picture added without a description
/// does not compile. The description says what is in the picture, not what
/// to do: the steps beside it are the instruction.
String firstAidImageLabel(AppLocalizations l10n, FirstAidImage image) =>
    switch (image) {
      FirstAidImage.cprCompressions => l10n.firstAidImageCprCompressions,
      FirstAidImage.cprHandPosition => l10n.firstAidImageCprHandPosition,
      FirstAidImage.aedDevice => l10n.firstAidImageAedDevice,
      FirstAidImage.aedElectrodes => l10n.firstAidImageAedElectrodes,
      FirstAidImage.recoveryPosition => l10n.firstAidImageRecoveryPosition,
      FirstAidImage.choking => l10n.firstAidImageChoking,
      FirstAidImage.nosebleed => l10n.firstAidImageNosebleed,
      FirstAidImage.tickRemoval => l10n.firstAidImageTickRemoval,
      FirstAidImage.strokeFace => l10n.firstAidImageStrokeFace,
      FirstAidImage.heartAttack => l10n.firstAidImageHeartAttack,
      FirstAidImage.phone => l10n.firstAidPictogramPhone,
      FirstAidImage.ringBuoy => l10n.firstAidPictogramRingBuoy,
      FirstAidImage.burn => l10n.firstAidPictogramBurn,
      FirstAidImage.sling => l10n.firstAidPictogramSling,
      FirstAidImage.spine => l10n.firstAidPictogramSpine,
      FirstAidImage.head => l10n.firstAidPictogramHead,
      FirstAidImage.plaster => l10n.firstAidPictogramPlaster,
      FirstAidImage.mosquito => l10n.firstAidPictogramMosquito,
      FirstAidImage.snake => l10n.firstAidPictogramSnake,
      FirstAidImage.jellyfish => l10n.firstAidPictogramJellyfish,
      FirstAidImage.tooth => l10n.firstAidPictogramTooth,
      FirstAidImage.eye => l10n.firstAidPictogramEye,
      FirstAidImage.inhaler => l10n.firstAidPictogramInhaler,
      FirstAidImage.sugar => l10n.firstAidPictogramSugar,
      FirstAidImage.thermometer => l10n.firstAidPictogramThermometer,
      FirstAidImage.pregnant => l10n.firstAidPictogramPregnant,
      FirstAidImage.poison => l10n.firstAidPictogramPoison,
    };

/// A guide's action pictures, side by side, each opening full size.
///
/// They share one row at one height -- as high as the width allows, up to
/// [maxHeight] -- so two square pictures on a telephone sit next to each
/// other instead of one under the other. Each keeps its place before it has
/// loaded, so the steps below do not jump down when it arrives.
///
/// The pictures stand on white whatever the theme: they were drawn for
/// paper, with dark outlines, and on the dark theme's surface those
/// outlines would disappear.
class FirstAidImageStrip extends StatelessWidget {
  const FirstAidImageStrip({
    super.key,
    required this.images,
    required this.title,
    this.maxHeight = 220,
  });

  final List<FirstAidImage> images;

  /// The guide's title, for the full-size view.
  final String title;

  final double maxHeight;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final ratios = [for (final image in images) image.width / image.height];
        final total = ratios.fold<double>(0, (sum, ratio) => sum + ratio);
        final room = constraints.maxWidth - _gap * (images.length - 1);
        final height = room.isFinite
            ? math.min(maxHeight, room / total)
            : maxHeight;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < images.length; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              SizedBox(
                width: height * ratios[i],
                height: height,
                child: _Thumbnail(
                  image: images[i],
                  title: title,
                  width: height * ratios[i],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.image,
    required this.title,
    required this.width,
  });

  final FirstAidImage image;
  final String title;

  /// The width it is drawn at, in logical pixels.
  final double width;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final label = firstAidImageLabel(l10n, image);
    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FirstAidImageScreen(title: title, image: image),
      ),
    );

    // One node for a screen reader: what the picture shows, and that a
    // tap opens it. The magnifier is only the visible half of that.
    return Semantics(
      container: true,
      image: true,
      button: true,
      label: label,
      onTapHint: l10n.firstAidImageOpen,
      onTap: open,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.small),
          child: Material(
            color: Colors.white,
            child: InkWell(
              onTap: open,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    image.asset,
                    fit: BoxFit.contain,
                    // Decoded at the width it is shown, not at its full
                    // size: that is for the full screen.
                    cacheWidth: math.max(
                      1,
                      (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
                    ),
                    errorBuilder: (context, _, _) => const SizedBox.expand(),
                  ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.zoom_in,
                          size: 20,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A guide's pictogram: which topic this is, at a glance (#172).
///
/// Small, on the soft square the app's row icons sit on. A single-colour
/// pictogram in the public domain takes the app's colour, so it is light
/// on the dark theme; a share-alike one keeps its own colours.
class FirstAidPictogramView extends StatelessWidget {
  const FirstAidPictogramView({super.key, required this.image, this.size = 48});

  final FirstAidImage image;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final inner = size * 0.75;
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Center(
          child: Image.asset(
            image.asset,
            width: inner,
            height: inner,
            fit: BoxFit.contain,
            semanticLabel: firstAidImageLabel(l10n, image),
            color: image.tintable ? scheme.onSecondaryContainer : null,
            colorBlendMode: image.tintable ? BlendMode.srcIn : null,
            cacheWidth: (inner * MediaQuery.devicePixelRatioOf(context)).ceil(),
            errorBuilder: (context, _, _) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// One picture on its own, as large as the screen allows, to be zoomed
/// into, with whose it is and under which licence underneath.
class FirstAidImageScreen extends StatelessWidget {
  const FirstAidImageScreen({
    super.key,
    required this.title,
    required this.image,
  });

  final String title;
  final FirstAidImage image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                minScale: 1,
                maxScale: 6,
                child: Center(
                  child: ColoredBox(
                    color: Colors.white,
                    child: Image.asset(
                      image.asset,
                      fit: BoxFit.contain,
                      semanticLabel: firstAidImageLabel(l10n, image),
                      errorBuilder: (context, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                l10n.firstAidImageCredit(image.author, image.licence.label),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
