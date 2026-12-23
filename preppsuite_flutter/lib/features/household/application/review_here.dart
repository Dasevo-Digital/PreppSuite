import 'dart:async';
import 'dart:convert';

import '../../../core/private_preferences.dart';

/// What the review keeps on this device alone (#486).
///
/// Two of its cards are about the profile, and the profile is not in the
/// shared folder: each device has its own warning region. A confirmation
/// of it is this device's as well. Sent along with the others it would
/// also have told every device which places this one follows, as readably
/// as a district number hashes.
class ReviewHere {
  const ReviewHere({this.since, this.confirmed = const {}});

  /// When this device first counted towards a review.
  final DateTime? since;

  /// What was found right, by subject.
  final Map<String, ({String state, DateTime at})> confirmed;

  ReviewHere copyWith({
    DateTime? since,
    Map<String, ({String state, DateTime at})>? confirmed,
  }) => ReviewHere(
    since: since ?? this.since,
    confirmed: confirmed ?? this.confirmed,
  );

  String encode() => jsonEncode({
    if (since case final at?) 'since': at.toUtc().toIso8601String(),
    'confirmed': {
      for (final MapEntry(:key, :value) in confirmed.entries)
        key: {
          'state': value.state,
          'at': value.at.toUtc().toIso8601String(),
        },
    },
  });

  /// Anything unreadable counts as never written.
  static ReviewHere decode(String? raw) {
    if (raw == null) return const ReviewHere();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const ReviewHere();
      DateTime? date(Object? value) =>
          value is String ? DateTime.tryParse(value)?.toLocal() : null;
      final confirmed = <String, ({String state, DateTime at})>{};
      if (json['confirmed'] case final Map<Object?, Object?> entries) {
        for (final MapEntry(:key, :value) in entries.entries) {
          if (key is! String || value is! Map) continue;
          final state = value['state'];
          final at = date(value['at']);
          if (state is String && at != null) {
            confirmed[key] = (state: state, at: at);
          }
        }
      }
      return ReviewHere(since: date(json['since']), confirmed: confirmed);
    } on FormatException {
      return const ReviewHere();
    }
  }
}

/// Keeps [ReviewHere], encrypted like everything else that says something
/// about the household. In this device's backup and nowhere else, see
/// `carriedSettings`.
class ReviewHereStore {
  const ReviewHereStore();

  static const _key = 'reviewHere.v1';

  static final _changes = StreamController<void>.broadcast();

  /// After every write.
  static Stream<void> get changes => _changes.stream;

  Future<ReviewHere> load() async =>
      ReviewHere.decode(await const PrivatePreferences().getString(_key));

  /// Starts counting, unless this device already does.
  Future<void> startCounting(DateTime now) async {
    if ((await load()).since != null) return;
    await _update((here) => here.copyWith(since: here.since ?? now));
  }

  Future<void> confirm(String subject, String state, DateTime at) => _update(
    (here) => here.copyWith(
      confirmed: {...here.confirmed, subject: (state: state, at: at)},
    ),
  );

  Future<void> _update(ReviewHere Function(ReviewHere here) change) async {
    await const PrivatePreferences().updateString(
      _key,
      (raw) => change(ReviewHere.decode(raw)).encode(),
    );
    _changes.add(null);
  }
}
