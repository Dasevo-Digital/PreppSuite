import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local_db/database.dart';

/// App-wide singleton: the local SQLite database is the UI's source of
/// truth, independent of network/auth state. Shared by every feature
/// (inventory, checklists, budget, ...).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

/// Whether the household database opens: done once the first query has
/// read its schema, an error when the file does not open (#316).
///
/// The household screen used to load only the profile, which lives in the
/// preferences. A damaged database never failed it, so the offer of the
/// day's copy (#140) never appeared for the one failure it was made for;
/// every tab showed its own error instead. The gate watches this beside
/// the profile.
///
/// Not retried by itself: a damaged file does not heal, and each attempt
/// would write the same failure to the error log once more. "Try again"
/// opens a new connection.
final appDatabaseOpensProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  await db.customSelect('SELECT count(*) FROM sqlite_master').get();
}, retry: (_, _) => null);
