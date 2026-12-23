import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_database_providers.dart';
import '../../../local_db/database.dart';
import '../../checklists/application/checklist_seeder.dart';

/// A household whose entries are on this device while no profile names it
/// (#480).
class LeftHousehold {
  const LeftHousehold({
    required this.id,
    required this.entries,
    required this.lastChange,
  });

  final String id;

  /// What somebody entered or changed. Neither deleted rows nor the
  /// built-in lists as they came.
  final int entries;
  final DateTime lastChange;
}

/// The households [db] holds entries of, the fullest first and then the one
/// changed last.
///
/// Every query of the app selects by the profile's household id. When the
/// settings are lost and the database is not, all of it is still there and
/// none of it can be seen, and a household set up anew gets another id.
Future<List<LeftHousehold>> findLeftHouseholds(AppDatabase db) async {
  // What counts as an entry is what `countOwnEntries` counts.
  const tables = {
    'inventory_items': '1',
    'checklist_templates': 'is_built_in = 0 OR updated_at != ?1',
    'checklist_items': 'updated_at != ?1',
    'budget_entries': '1',
    'household_plans': '1',
    'household_members': '1',
    'possessions': '1',
    'neighbour_offers': '1',
  };
  final rows = await db
      .customSelect(
        'SELECT household_id, count(*) AS entries, '
        'max(updated_at) AS last_change FROM ('
        '${[for (final MapEntry(key: table, value: counts) in tables.entries) 'SELECT household_id, updated_at FROM $table '
              'WHERE deleted_at IS NULL AND household_id IS NOT NULL '
              'AND ($counts)'].join(' UNION ALL ')}'
        ') GROUP BY household_id '
        'ORDER BY entries DESC, last_change DESC, household_id',
        variables: [Variable(ChecklistSeeder.seededAt)],
      )
      .get();
  return [
    for (final row in rows)
      LeftHousehold(
        id: row.read<String>('household_id'),
        entries: row.read<int>('entries'),
        lastChange: row.read<DateTime>('last_change'),
      ),
  ];
}

/// [findLeftHouseholds] for the setup screen. Looked up anew each time that
/// screen appears.
final leftHouseholdsProvider = FutureProvider.autoDispose<List<LeftHousehold>>(
  (ref) => findLeftHouseholds(ref.watch(appDatabaseProvider)),
  retry: (_, _) => null,
);
