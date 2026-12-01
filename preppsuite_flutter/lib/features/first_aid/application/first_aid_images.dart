/// The pictures beside the first aid guides that are somebody else's work
/// (#172).
///
/// The drawn charts that stood here were rejected as a whole; these are
/// free-licensed pictures instead, chosen one by one and each looked at
/// against its guide's steps before it went in. A picture that showed a
/// different posture or technique than the text stayed out, which is why
/// some guides have none: the steps are what was checked against the
/// guidelines, and a picture only repeats one of them.
///
/// Two kinds, shown differently. An action picture shows what the hands
/// do and stands above the steps where the line drawing would; a
/// pictogram only names the topic, small, beside the opening line. The
/// pictures carry no words, so the German and the English guides share
/// them.
///
/// Each one names who made it, where it was taken from and under which
/// licence, and those three are what the licence page lists
/// (`assets/licenses/first-aid-images.txt`) and what
/// `assets/first_aid/SOURCES.md` records with the original file. A picture
/// under a share-alike licence is shown as it was published: scaled down
/// and stored as WebP, never cropped, recoloured or written on.
library;

/// Under which terms a picture is shown.
enum FirstAidImageLicence {
  cc0('CC0 1.0', 'https://creativecommons.org/publicdomain/zero/1.0/'),
  publicDomain('Public domain', null),
  ccBySa30('CC BY-SA 3.0', 'https://creativecommons.org/licenses/by-sa/3.0/'),
  ccBySa40('CC BY-SA 4.0', 'https://creativecommons.org/licenses/by-sa/4.0/');

  const FirstAidImageLicence(this.label, this.url);

  /// How the licence is named on the screen and the licence page.
  final String label;

  /// Where its terms are, or null for a work nobody holds rights in.
  final String? url;

  /// Whether the picture may only be shown as published, with its author
  /// named. A share-alike picture is never tinted in the app's colours.
  bool get shareAlike => this == ccBySa30 || this == ccBySa40;
}

enum FirstAidImageKind {
  /// What the hands do: above the steps, tappable to enlarge.
  action,

  /// Which topic this is: small, beside the guide's opening line.
  pictogram,
}

const _moretti = 'Francesca Moretti';
const _healthIcons = 'Resolve to Save Lives (Health Icons)';
const _openMoji = 'OpenMoji – the open-source emoji and icon project';
const _tenarAiuola = 'TenarAiuola';
const _commons = 'https://commons.wikimedia.org/wiki/File:';
const _healthIconsSource =
    'https://github.com/resolvetosavelives/healthicons/blob/main/public/icons/svg/filled/';
const _openMojiSource =
    'https://github.com/hfg-gmuend/openmoji/blob/master/color/618x618/';

/// Every picture the guides show: the action pictures, then the
/// pictograms, each in the order of the guides.
enum FirstAidImage {
  cprCompressions(
    file: 'cpr-compressions.webp',
    width: 1200,
    height: 1200,
    author: _moretti,
    source: '${_commons}CPR_10.png',
    licence: FirstAidImageLicence.cc0,
  ),
  cprHandPosition(
    file: 'cpr-hand-position.webp',
    width: 1200,
    height: 1200,
    author: _moretti,
    source: '${_commons}CPR_5.png',
    licence: FirstAidImageLicence.cc0,
  ),
  aedDevice(
    file: 'aed-device.webp',
    width: 1200,
    height: 1200,
    author: _moretti,
    source: '${_commons}AED_1.png',
    licence: FirstAidImageLicence.cc0,
  ),
  aedElectrodes(
    file: 'aed-electrodes.webp',
    width: 1200,
    height: 1200,
    author: 'Hariadhi',
    source: '${_commons}Defibrilation_electrode_position_svg_hariadhi.svg',
    licence: FirstAidImageLicence.ccBySa40,
  ),
  recoveryPosition(
    file: 'recovery-position.webp',
    width: 911,
    height: 383,
    author: 'Laboratoires Servier (Servier Medical Art)',
    source: '${_commons}People_-_Recovery_position_--_Smart-Servier.png',
    licence: FirstAidImageLicence.ccBySa30,
  ),
  choking(
    file: 'choking.webp',
    width: 1200,
    height: 872,
    author: _tenarAiuola,
    source: '${_commons}AbdominalThrust_HeimlichManoeuvre.jpg',
    licence: FirstAidImageLicence.ccBySa30,
  ),
  nosebleed(
    file: 'nosebleed.webp',
    width: 1200,
    height: 1181,
    author: _tenarAiuola,
    source: '${_commons}BleedingNose.jpg',
    licence: FirstAidImageLicence.ccBySa30,
  ),
  tickRemoval(
    file: 'tick-removal.webp',
    width: 1200,
    height: 660,
    author: 'CDC; vector version by Pixelsquid after Doc James',
    source: '${_commons}Tickremoval.svg',
    licence: FirstAidImageLicence.publicDomain,
  ),
  strokeFace(
    file: 'stroke-facial-droop.webp',
    width: 1200,
    height: 1200,
    author: 'Another-anon-artist-234',
    source: '${_commons}Stroke-facial-droop.jpg',
    licence: FirstAidImageLicence.cc0,
  ),
  heartAttack(
    file: 'heart-attack.webp',
    width: 1200,
    height: 890,
    author: _tenarAiuola,
    source: '${_commons}HeartAttack.jpg',
    licence: FirstAidImageLicence.ccBySa30,
  ),
  phone.pictogram(
    file: 'phone.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}objects/phone.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  ringBuoy.pictogram(
    file: 'ring-buoy.webp',
    author: _openMoji,
    source: '${_openMojiSource}1F6DF.png',
    licence: FirstAidImageLicence.ccBySa40,
  ),
  burn.pictogram(
    file: 'burn.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}conditions/burn.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  sling.pictogram(
    file: 'sling.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}devices/sling.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  spine.pictogram(
    file: 'spine.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}body/spine.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  head.pictogram(
    file: 'head.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}body/head.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  plaster.pictogram(
    file: 'bandage-adhesive.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}objects/bandage-adhesive.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  mosquito.pictogram(
    file: 'mosquito.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}zoonoses/mosquito.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  snake.pictogram(
    file: 'animal-snake.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}zoonoses/animal-snake.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  jellyfish.pictogram(
    file: 'jellyfish.webp',
    author: _openMoji,
    source: '${_openMojiSource}1FABC.png',
    licence: FirstAidImageLicence.ccBySa40,
  ),
  tooth.pictogram(
    file: 'tooth.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}body/tooth.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  eye.pictogram(
    file: 'eye.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}body/eye.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  inhaler.pictogram(
    file: 'asthma-inhaler.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}devices/asthma-inhaler.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  sugar.pictogram(
    file: 'sugar.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}nutrition/sugar.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  thermometer.pictogram(
    file: 'thermometer.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}devices/thermometer.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  pregnant.pictogram(
    file: 'pregnant.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}people/pregnant.svg',
    licence: FirstAidImageLicence.cc0,
  ),
  poison.pictogram(
    file: 'poison.webp',
    author: _healthIcons,
    source: '${_healthIconsSource}symbols/poison.svg',
    licence: FirstAidImageLicence.cc0,
  );

  const FirstAidImage({
    required this.file,
    required this.width,
    required this.height,
    required this.author,
    required this.source,
    required this.licence,
  }) : kind = FirstAidImageKind.action;

  /// A square pictogram, 192 pixels: four times the size it is shown at.
  const FirstAidImage.pictogram({
    required this.file,
    required this.author,
    required this.source,
    required this.licence,
  }) : kind = FirstAidImageKind.pictogram,
       width = 192,
       height = 192;

  /// The file name in the kind's asset folder.
  final String file;

  final FirstAidImageKind kind;

  /// The size the file has, so the screen can keep the picture's place
  /// before it has loaded and the steps below do not jump.
  final int width;
  final int height;

  /// Who made it: a person, an account name or an organisation, as the
  /// source itself names them.
  final String author;

  /// The page the original file was taken from.
  final String source;

  final FirstAidImageLicence licence;

  String get asset => switch (kind) {
    FirstAidImageKind.action => 'assets/first_aid/images/$file',
    FirstAidImageKind.pictogram => 'assets/first_aid/pictograms/$file',
  };

  /// Whether the app may draw it in its own colours. Only a pictogram that
  /// is a single-colour shape and in the public domain: the dark theme
  /// needs it light, and a share-alike picture is shown as published.
  bool get tintable =>
      kind == FirstAidImageKind.pictogram &&
      licence == FirstAidImageLicence.cc0;
}

/// The action pictures of each guide, in the order they are shown.
///
/// Not every guide has one, deliberately. cpr-child has none: no free
/// picture shows the two-thumb grip on an infant that the guide teaches.
/// severe-bleeding has none: there is no free drawing of a tourniquet, and
/// the pictograms that show pressure points teach something the guide
/// does not. shock has none: the one free picture lifts the thighs upright
/// with the knees bent and nothing under them, where the guide raises the
/// legs about 30 cm.
const firstAidActionImages = <String, List<FirstAidImage>>{
  'cpr-adult': [FirstAidImage.cprCompressions, FirstAidImage.cprHandPosition],
  'aed': [FirstAidImage.aedDevice, FirstAidImage.aedElectrodes],
  'recovery-position': [FirstAidImage.recoveryPosition],
  'choking': [FirstAidImage.choking],
  'nosebleed': [FirstAidImage.nosebleed],
  'tick': [FirstAidImage.tickRemoval],
  'stroke': [FirstAidImage.strokeFace],
  'heart-attack': [FirstAidImage.heartAttack],
};

/// The pictogram that names a guide's topic.
///
/// None for the guides on mental distress, on purpose, and none that
/// carries a red cross or a red crescent: those are protected emblems, not
/// symbols for first aid.
const firstAidPictograms = <String, FirstAidImage>{
  'emergency-call': FirstAidImage.phone,
  'drowning': FirstAidImage.ringBuoy,
  'burns': FirstAidImage.burn,
  'fracture': FirstAidImage.sling,
  'spinal-injury': FirstAidImage.spine,
  'head-injury': FirstAidImage.head,
  'cuts-and-grazes': FirstAidImage.plaster,
  'insect-bite': FirstAidImage.mosquito,
  'snakebite': FirstAidImage.snake,
  'jellyfish': FirstAidImage.jellyfish,
  'dental-avulsion': FirstAidImage.tooth,
  'flash-eye': FirstAidImage.eye,
  'asthma': FirstAidImage.inhaler,
  'hypoglycaemia': FirstAidImage.sugar,
  'fever': FirstAidImage.thermometer,
  'childbirth': FirstAidImage.pregnant,
  'poisoning': FirstAidImage.poison,
};

/// The action pictures of guide [id], or none.
List<FirstAidImage> firstAidActionImagesFor(String id) =>
    firstAidActionImages[id] ?? const [];

/// The pictogram of guide [id], or null.
FirstAidImage? firstAidPictogramFor(String id) => firstAidPictograms[id];
