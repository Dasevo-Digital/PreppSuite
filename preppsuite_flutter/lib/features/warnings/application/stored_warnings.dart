import '../../../local_db/database.dart';
import 'warning_poll_status_store.dart';
import 'warning_region_store.dart';

/// Forgets every warning on this device, for a household that is deleted
/// (#535).
///
/// The table holds the whole country's, but the ended ones of the
/// household's own district stay thirty days and everybody else's one, so
/// what is left says where it lived.
///
/// With them goes the record of when they were fetched, and first: rows
/// that go while it stays are "no warnings, as of just now" to the next
/// household. Its first poll would not have put that right either. It
/// skips a feed that carries the stamp it was last read with, for up to an
/// hour.
Future<void> forgetStoredWarnings(AppDatabase database) async {
  await const WarningPollStatusStore().clear();
  await database.deleteAllWarnings();
}

/// The same for a poll that ends after its household was deleted, and
/// whether it was.
///
/// A poll can take more than a minute on a bad network, and one in the
/// background runs in an isolate of its own: neither can be waited for
/// while somebody deletes the household. So each looks once it is through.
Future<bool> forgetWarningsOfDeletedHousehold(
  AppDatabase database, {
  WarningRegionStore regionStore = const WarningRegionStore(),
}) async {
  if (await regionStore.isStillConfigured()) return false;
  await forgetStoredWarnings(database);
  return true;
}
