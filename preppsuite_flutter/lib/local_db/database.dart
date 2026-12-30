import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/local_database_encryption.dart';
import '../core/name_order.dart';
import '../core/open_databases.dart';
import '../core/photo_hashes.dart';

import 'tables/budget_entries_table.dart';
import 'tables/checklist_items_table.dart';
import 'tables/checklist_templates_table.dart';
import 'tables/household_members_table.dart';
import 'tables/household_plans_table.dart';
import 'tables/inventory_items_table.dart';
import 'tables/neighbour_offers_table.dart';
import 'tables/possessions_table.dart';
import 'tables/review_confirmations_table.dart';
import 'tables/sync_state_table.dart';
import 'tables/warnings_table.dart';

part 'database.g.dart';

@DriftDatabase(
  tables: [
    InventoryItems,
    ChecklistTemplates,
    ChecklistItems,
    BudgetEntries,
    HouseholdMembers,
    HouseholdPlans,
    Possessions,
    NeighbourOffers,
    ReviewConfirmations,
    Warnings,
    SyncState,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Shown in the settings version information without opening the database.
  static const currentSchemaVersion = 35;

  AppDatabase() : super(_openConnection()) {
    OpenDatabases.track(this);
  }
  AppDatabase.forTesting(super.executor);

  /// Writes a consistent copy of this database to [path], under the same
  /// key (#140). SQLite's own `VACUUM INTO`: a copy of the file bytes
  /// taken while a write is half done would be a damaged database, and
  /// this cannot be. [path] must not exist yet.
  Future<void> snapshotTo(String path) =>
      customStatement('VACUUM INTO ?', [path]);

  @override
  Future<void> close() {
    OpenDatabases.untrack(this);
    return super.close();
  }

  @override
  int get schemaVersion => currentSchemaVersion;

  /// The tables whose rows travel through a shared folder, i.e. the ones
  /// with a `dirty` column.
  /// The tables that existed at schema 6, for the repair below.
  ///
  /// Deliberately not "every syncable table": this list is read by the
  /// `from < 6` migration, which runs before the later branches create
  /// anything. Adding `household_plans` here would issue an UPDATE
  /// against a table that does not exist yet and take the migration down
  /// on every install older than 6.
  static const _syncableTableNames = [
    'inventory_items',
    'checklist_templates',
    'checklist_items',
    'budget_entries',
  ];

  /// Whether the database really holds this table.
  ///
  /// Asked rather than deduced from the version. See [_addColumnOnce].
  Future<bool> _hasTable(String table) async {
    final row = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable<String>(table)],
    ).getSingleOrNull();
    return row != null;
  }

  /// Adds a column unless the table already has it.
  ///
  /// Every `addColumn` in the migration goes through here, because a
  /// migration that assumes a column is missing can brick the app for
  /// good. Drift runs `onUpgrade` and then, as a separate write, records
  /// the new version -- there is no transaction around the pair (see
  /// `engines.dart`: "set version now, after migrations ran
  /// successfully"). So a process that dies between the two -- a force
  /// quit, a crash, the bundle being replaced under a running app --
  /// leaves the column added and the version unchanged. The next launch
  /// runs the same ALTER again, SQLite answers "duplicate column name",
  /// and the app cannot open at all: the failure is in the code that runs
  /// before there is a screen to explain it, and it repeats on every
  /// single launch. It happened here, to the real household database,
  /// between 1.7.4 and 1.8.0.
  ///
  /// Asking costs one `PRAGMA table_info` per column at upgrade time,
  /// which happens once per install per version.
  Future<void> _addColumnOnce(
    Migrator m,
    TableInfo table,
    GeneratedColumn column,
  ) async {
    final columns = await customSelect(
      'PRAGMA table_info(${table.actualTableName})',
    ).get();
    final present = columns.any(
      (row) => row.read<String>('name') == column.name,
    );
    if (present) return;
    await m.addColumn(table, column);
  }

  /// Steps that change values rather than shape, and have already run.
  ///
  /// A shape change can be asked about -- [_addColumnOnce] looks at
  /// `PRAGMA table_info` and steps over a column that is there. A value
  /// change cannot: nothing in `calories = 213` says whether it was 2.13
  /// a moment ago. So such a step writes its name down, and a replay
  /// reads it.
  static const _migrationMarks = 'migration_marks';

  /// Every value conversion the history holds, by the name it writes down.
  static const _valueMigrations = ['nutrition_per_100'];

  Future<void> _ensureMigrationMarks() => customStatement(
    'CREATE TABLE IF NOT EXISTS $_migrationMarks ('
    'name TEXT NOT NULL PRIMARY KEY)',
  );

  Future<bool> _migrationDone(String name) async {
    await _ensureMigrationMarks();
    final rows = await customSelect(
      'SELECT 1 FROM $_migrationMarks WHERE name = ?',
      variables: [Variable<String>(name)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<void> _markMigrationDone(String name) async {
    await _ensureMigrationMarks();
    await customStatement(
      "INSERT OR IGNORE INTO $_migrationMarks (name) VALUES ('$name')",
    );
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      // A database born at today's schema has today's meanings already,
      // so every value conversion in the history below is vacuously done.
      // Without this it would be a fresh install that a replayed upgrade
      // could still convert -- and converting correct values is exactly
      // the damage the marks exist to prevent.
      for (final mark in _valueMigrations) {
        await _markMigrationDone(mark);
      }
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(checklistTemplates);
        await m.createTable(checklistItems);
        await m.createTable(budgetEntries);
      }
      if (from < 3) {
        await m.createTable(warnings);
      }
      if (from < 4) {
        await _addColumnOnce(m, inventoryItems, inventoryItems.photoPath);
      }
      if (from < 5) {
        await _addColumnOnce(m, inventoryItems, inventoryItems.calories);
      }
      if (from < 6) {
        // Repairs data left behind by a bug that kept `dirty` at false when
        // an already-synced row was edited, so the change never went out
        // (see the note in ARCHITEKTUR.md). Fixing the writes only helps
        // edits; what was already lost needs re-offering.
        //
        // Safe to do wholesale: a row is only ever accepted elsewhere if
        // its `updatedAt` is newer than what the other side holds, so rows
        // that are genuinely stale are ignored rather than overwriting
        // anything.
        for (final table in _syncableTableNames) {
          await customStatement('UPDATE $table SET dirty = 1');
        }
      }
      if (from < 7) {
        // Warnings are now fetched by the app itself, so the row identity
        // changed from the old server-assigned id to `(source, externalId)`
        // — which SQLite cannot express as an ALTER. Dropping the table is
        // the honest move rather than the destructive-sounding one: every
        // row here is a cache entry that the next poll refills within
        // minutes, and none of it is data the user created.
        await m.deleteTable('warnings');
        await m.createTable(warnings);
        await customStatement(
          "DELETE FROM sync_state WHERE entity = 'warning'",
        );
      }
      if (from < 8) {
        // `serverId` held the id a server had assigned to a row. There is
        // no server, so the column has been dropped rather than left as an
        // always-null invitation to use it again. SQLite cannot drop a
        // column in place; `alterTable` recreates each table from the
        // current definition and copies the columns that still exist.
        //
        // "Current definition" is the trap here: the rebuild copies every
        // column the table has *today*, so a column added in a later
        // schema is one this SELECT reads out of a version-7 table that
        // never had it. Every such column therefore has to be named in
        // `newColumns` below — and its own branch has to skip installs
        // older than 8, which already got it here -- or, where the
        // column's own step goes through [_addColumnOnce], simply find
        // it already there.
        await m.alterTable(
          TableMigration(
            inventoryItems,
            newColumns: [
              inventoryItems.proteinGrams,
              inventoryItems.carbohydrateGrams,
              inventoryItems.fatGrams,
              inventoryItems.fiberGrams,
              inventoryItems.dailyDose,
              inventoryItems.expiryLeadDays,
              inventoryItems.foodGroup,
              inventoryItems.packageName,
              inventoryItems.packageSize,
              inventoryItems.memberId,
              inventoryItems.refillLeadDays,
              inventoryItems.stockCountedAt,
              inventoryItems.chargeEveryDays,
              inventoryItems.chargeCheckedAt,
              inventoryItems.secondPhotoPath,
              inventoryItems.thirdPhotoPath,
              inventoryItems.photoHashes,
            ],
          ),
        );
        await m.alterTable(
          TableMigration(
            checklistTemplates,
            newColumns: [checklistTemplates.kind],
          ),
        );
        await m.alterTable(TableMigration(checklistItems));
        await m.alterTable(TableMigration(budgetEntries));
      }
      if (from == 8) {
        // Macronutrients off a scanned label. Added rather than derived:
        // Open Food Facts states them per 100 g and the package size in
        // free text, so the conversion happens once, at scan time, and an
        // item whose label said nothing keeps four nulls forever.
        //
        // `== 8` and not `< 9`: anything older came through the rebuild
        // above, which already created these columns.
        await _addColumnOnce(m, inventoryItems, inventoryItems.proteinGrams);
        await _addColumnOnce(
          m,
          inventoryItems,
          inventoryItems.carbohydrateGrams,
        );
        await _addColumnOnce(m, inventoryItems, inventoryItems.fatGrams);
        await _addColumnOnce(m, inventoryItems, inventoryItems.fiberGrams);
      }
      if (from < 10) {
        // A new table, so nothing to convert: an install that never had a
        // plan simply has none, and the screen says so.
        await m.createTable(householdPlans);
      }
      if (from < 11) {
        // Likewise. A household that never wrote a card has no cards, and
        // the head counts in the profile keep working on their own.
        await m.createTable(householdMembers);
      }
      if (from < 12) {
        // Installs older than 7 recreated the warning cache above from the
        // current definition, so its detail columns already exist. Some old
        // or partially repaired databases can lack the cache altogether;
        // recreate it in that case because warnings are fetched again anyway.
        if (from >= 7) {
          if (!await _hasTable('warnings')) {
            await m.createTable(warnings);
          } else {
            await _addColumnOnce(m, warnings, warnings.instruction);
            await _addColumnOnce(m, warnings, warnings.areaDescription);
            await _addColumnOnce(m, warnings, warnings.senderContact);
            await _addColumnOnce(m, warnings, warnings.polygonsJson);
          }
        }
      }
      if (from >= 10 && from < 13) {
        // The municipality's contact point on the household plan.
        //
        // `from >= 10` and not plain `from < 13`: anything older than 10
        // has no `household_plans` table yet and gets one created above
        // from the current definition, which already carries this column.
        //
        // Neither the table nor the column is assumed here, both are
        // looked for -- see [_addColumnOnce] for what assuming them cost.
        // A migration is the one piece of code that runs before the app
        // can say anything: if it throws, the app does not open at all
        // and there is no screen left to explain why.
        if (!await _hasTable('household_plans')) {
          await m.createTable(householdPlans);
        } else {
          await _addColumnOnce(
            m,
            householdPlans,
            householdPlans.localContactPoint,
          );
        }
      }
      if (from < 14) {
        // The household's possessions, for an insurer rather than for the
        // supply calculator. A new table, so nothing to convert.
        await m.createTable(possessions);
      }
      if (from >= 8 && from < 14) {
        // A medicine's daily dose, which is what turns a stock into a
        // number of days.
        //
        // `from >= 8` for the reason spelled out in the schema-8 branch:
        // anything older is rebuilt from today's definition there and
        // already has the column, so adding it again would be a second
        // `ALTER TABLE` on a table that has it.
        //
        // The table is looked for rather than assumed, like the warnings
        // cache above: a database repaired by hand or half-migrated can
        // be at version 10 with no `inventory_items` at all, and
        // `PRAGMA table_info` on a table that is not there answers the
        // same empty list as a table without the column -- so
        // [_addColumnOnce] would go ahead and the ALTER would take the
        // whole migration down.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(m, inventoryItems, inventoryItems.dailyDose);
        }
      }
      if (from >= 8 && from < 15) {
        // `calories` was an integer and is now a real, so that a household
        // counting in grams can say 2.13 rather than 2.
        //
        // Nothing to convert: SQLite stores what it is given and every
        // existing value is a whole number that reads back as one. The
        // rebuild is only there so the column's declared type matches what
        // the generated code now expects to read.
        //
        // `from >= 8` for the reason the two branches above give: anything
        // older is rebuilt from today's definition in the schema-8 branch,
        // which already declares this column as a real.
        //
        // **`newColumns` has to name every column added after 15.** The
        // rebuild copies the table into one built from today's
        // definition, so drift writes a `SELECT` naming today's columns
        // against a table that predates them, and the upgrade dies on
        // "no such column". This comment used to say the opposite -- that
        // at version 8 and later the table has every column it has today
        // -- which was true when it was written and stopped being true
        // the moment schema 19 added one. `migration_to_15_test` is what
        // caught it.
        //
        // Nothing has to be filled in: the column is nullable and null is
        // its meaning ("follow the household"). The later `from < 19`
        // branch then finds it already there and steps over, which is
        // what [_addColumnOnce] is for.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await m.alterTable(
            TableMigration(
              inventoryItems,
              newColumns: [
                inventoryItems.expiryLeadDays,
                inventoryItems.foodGroup,
                inventoryItems.packageName,
                inventoryItems.packageSize,
                inventoryItems.memberId,
                inventoryItems.refillLeadDays,
                inventoryItems.stockCountedAt,
                inventoryItems.chargeEveryDays,
                inventoryItems.chargeCheckedAt,
                inventoryItems.secondPhotoPath,
                inventoryItems.thirdPhotoPath,
                inventoryItems.photoHashes,
              ],
            ),
          );
        }
      }
      if (from < 16) {
        // Nutrition moves from "per stored unit" to "per 100 g / 100 ml",
        // which is what a label prints and therefore what nothing has to
        // convert on the way in.
        //
        // For energy the conversion is exact for every row the new rule
        // accepts, and that is the whole reason it is done here rather
        // than left to the household: a row counted in grams held
        // kilocalories per gram, so per 100 is a hundred times that; one
        // counted in kilograms held them per kilogram, so per 100 g is a
        // tenth. No rounding, no guessing, no package size involved.
        //
        // Rows counted in tins and jars are left exactly as they are.
        // There is no honest factor for them — what a tin of a particular
        // thing weighs is on the tin — and they are the rows the new rule
        // excludes from the calculator until somebody restates the unit.
        // Converting them by a guessed factor is the one thing that would
        // turn a visible gap into an invisible wrong number.
        //
        // **This one cannot simply be replayed**, which every migration
        // before it could. Drift writes the new version as a separate
        // statement after `onUpgrade` returns, so a process that dies in
        // between leaves the schema changed and the version where it was,
        // and the next launch runs these steps again -- see
        // `migration_rerun_test.dart`, which is where this was caught.
        // Adding a column twice throws and is at least loud; multiplying
        // a figure by a hundred twice is silent and wrong. So the step
        // records that it ran, and a replay steps over it.
        if (await _hasTable('inventory_items') &&
            !await _migrationDone('nutrition_per_100')) {
          for (final (factor, units) in const [
            (100.0, ['g', 'gr', 'gramm', 'gramme', 'gram', 'grams']),
            (0.1, ['kg', 'kilo', 'kilogramm', 'kilogram']),
            (100.0, ['ml', 'milliliter', 'millilitre']),
            (10.0, ['cl']),
            (1.0, ['dl']),
            (0.1, ['l', 'ltr', 'liter', 'litre', 'liters', 'litres']),
          ]) {
            final list = units.map((u) => "'$u'").join(', ');
            // Single quotes: SQLite reads a double-quoted token as an
            // identifier, so "." asked for a column called ".".
            await customStatement(
              'UPDATE inventory_items SET calories = calories * $factor '
              "WHERE calories IS NOT NULL AND category = 'food' "
              "AND lower(trim(replace(unit, '.', ''))) IN ($list)",
            );
          }
          await _markMigrationDone('nutrition_per_100');
        }
        // The macronutrients are deliberately **not** touched. They were
        // per package, and no package size was ever stored, so there is
        // no factor to apply. They are shown on the item and summed
        // nowhere, so a stale one is a wrong label rather than a wrong
        // plan — and one barcode scan replaces all four.
      }
      if (from < 17) {
        // A checklist now says whether it is about having things ready or
        // about acting while something happens. Shape only: the column
        // arrives defaulted to `preparation`, and nothing here guesses
        // which of the existing rows are really response lists.
        //
        // The built-in ones are set by `ChecklistSeeder` on the next
        // launch instead, from the same declaration new installs are
        // seeded with. That is not a shortcut — it is the one way the
        // assignment can still be corrected later, because the seeder
        // runs every time and a migration runs once. It is also why this
        // needs no entry in [_valueMigrations]: writing a fixed value
        // from a fixed list is the same operation however often it runs.
        // Asked rather than deduced, like every other step here: a
        // database that never had the table cannot have the column
        // either, and `ALTER TABLE` on a table that is not there fails
        // the whole upgrade.
        if (!await _hasTable('checklist_templates')) {
          await m.createTable(checklistTemplates);
        } else {
          await _addColumnOnce(m, checklistTemplates, checklistTemplates.kind);
        }
      }
      if (from >= 11 && from < 18) {
        // Emergency cards existed from schema 11 onward. A separate field
        // avoids burying power, care and transport dependencies in notes,
        // while preserving every existing card unchanged on upgrade.
        if (!await _hasTable('household_members')) {
          await m.createTable(householdMembers);
        } else {
          await _addColumnOnce(
            m,
            householdMembers,
            householdMembers.careNeeds,
          );
        }
      }
      if (from < 19) {
        // An item may now carry its own expiry lead times instead of the
        // household's. Shape only: the column arrives null everywhere,
        // which means "follow the household setting" -- so every
        // existing row keeps exactly the reminders it had.
        //
        // Nothing to record in [_valueMigrations]: adding a null column
        // is the same operation however often it runs, and
        // `_addColumnOnce` steps over a replay anyway.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.expiryLeadDays,
          );
        }
      }
      if (from < 20) {
        // A row may now say which of the BLE's supply groups it counts
        // towards. Null everywhere, and null means "not stated" -- the
        // group screen names those rows rather than guessing at them, so
        // an upgrade adds a question, never an answer.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(m, inventoryItems, inventoryItems.foodGroup);
        }
      }
      if (from < 21) {
        // A row may now name its package ("Glas", 370) so that consuming
        // can be counted in jars. Null everywhere after the upgrade: the
        // size is on the jar, not in the database, and an upgrade that
        // guessed it would deduct the wrong amount on the first tap.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(m, inventoryItems, inventoryItems.packageName);
          await _addColumnOnce(m, inventoryItems, inventoryItems.packageSize);
        }
      }
      if (from < 22) {
        // Indexes on the partition key (#99). Every screen and every sync
        // selects by `household_id`, and none of it had an index -- a full
        // scan per query, harmless at a few hundred rows and the first
        // thing to show once a household keeps years of history.
        //
        // Last on purpose, and by name with IF NOT EXISTS rather than
        // through `m.createIndex`: the rebuilds above recreate tables and
        // take their indexes with them, a table created in a branch above
        // may or may not have got them, and a replayed upgrade (see
        // [_addColumnOnce]) must step over what is already there. The
        // names match the `@TableIndex` annotations, which is what gives
        // a fresh install the same ones.
        for (final (name, table, column) in _indexes) {
          if (await _hasTable(table)) {
            await customStatement(
              'CREATE INDEX IF NOT EXISTS $name ON $table ($column)',
            );
          }
        }
      }
      if (from < 23) {
        // A medicine may now name whose it is, ask for a reminder before
        // it runs out, and remember when it was last counted (#150). Null
        // everywhere after the upgrade, and each null is a real answer:
        // nobody in particular, no reminder, count from `updated_at`.
        //
        // After the indexes above rather than before them: adding a
        // column leaves a table's indexes where they are, so nothing
        // here undoes that branch.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(m, inventoryItems, inventoryItems.memberId);
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.refillLeadDays,
          );
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.stockCountedAt,
          );
        }
      }
      if (from < 24) {
        // A card may now be an animal's, with its chip number (#151). Null
        // everywhere after the upgrade, and null is a person -- which is
        // what every card written so far is.
        if (!await _hasTable('household_members')) {
          await m.createTable(householdMembers);
        } else {
          await _addColumnOnce(m, householdMembers, householdMembers.species);
          await _addColumnOnce(
            m,
            householdMembers,
            householdMembers.chipNumber,
          );
        }
      }
      if (from < 25) {
        // Offers to and from the neighbours (#152). A new table, so
        // nothing to convert -- looked for all the same, because a
        // replayed upgrade (see [_addColumnOnce]) finds it already there.
        // Its index by name, like the schema-22 ones: `createTable` does
        // not make the `@TableIndex` a fresh install gets.
        if (!await _hasTable('neighbour_offers')) {
          await m.createTable(neighbourOffers);
        }
        await customStatement(
          'CREATE INDEX IF NOT EXISTS neighbour_offers_household '
          'ON neighbour_offers (household_id)',
        );
      }
      if (from < 26) {
        // A battery to look after, per device (#179). Null everywhere
        // after the upgrade, and null is "no battery here", which is what
        // every row so far has been treated as.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.chargeEveryDays,
          );
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.chargeCheckedAt,
          );
        }
      }
      if (from < 27) {
        // A second and third photo per item (#211). Null after the
        // upgrade, which is "no further photo" -- what every row had.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.secondPhotoPath,
          );
          await _addColumnOnce(
            m,
            inventoryItems,
            inventoryItems.thirdPhotoPath,
          );
        }
      }
      if (from < 28) {
        // The official translations of a warning (#357). Null afterwards,
        // which the next polls fill in for the warnings still in force.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        } else {
          await _addColumnOnce(m, warnings, warnings.translationsJson);
        }
      }
      if (from < 29) {
        // Whether a version ends its warning (#357), filled in by the next
        // poll. And the translations of 2.9.6 let go: they were kept whole,
        // eight times the German text, with the event's name of a MoWaS
        // warning taken for its headline. The polls read them again, in
        // the form kept now; a cache, and until then the German shows.
        // Run a second time, it only lets go of them again.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        } else {
          await _addColumnOnce(m, warnings, warnings.messageType);
          await customStatement(
            'UPDATE warnings SET translations_json = NULL',
          );
        }
      }
      if (from < 30) {
        // Which pictures a row has, for every device (#376). Null after
        // the upgrade, which is "not known yet": the next folder sync
        // reads the photos this device holds and fills it in, and an
        // unknown list never clears a known one on another device.
        if (!await _hasTable('inventory_items')) {
          await m.createTable(inventoryItems);
        } else {
          await _addColumnOnce(m, inventoryItems, inventoryItems.photoHashes);
        }
        if (!await _hasTable('possessions')) {
          await m.createTable(possessions);
        } else {
          await _addColumnOnce(m, possessions, possessions.photoHashes);
        }
      }
      if (from < 31) {
        // Indexes on when a warning ends and when it was sent (#301). The
        // table had only its key: every poll, the banner and the list read
        // it whole, and measured with 40,000 rows the poll's own lookup
        // took 118 ms. By name with IF NOT EXISTS, like the schema-22 ones,
        // so that a replayed upgrade steps over them; the names match the
        // `@TableIndex` annotations a fresh install gets.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        }
        for (final (name, column) in _warningIndexes) {
          await customStatement(
            'CREATE INDEX IF NOT EXISTS $name ON warnings ($column)',
          );
        }
      }
      if (from < 32) {
        // When a poll set out to announce a warning (#479). Null for every
        // row, which is "nobody is announcing it"; what was announced
        // before keeps its `notified`.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        } else {
          await _addColumnOnce(m, warnings, warnings.claimedAt);
        }
      }
      if (from < 33) {
        // When the household's own details were last found to be right
        // (#486). A new table, so nothing to convert, and looked for all
        // the same, with its index by name, for the reasons the schema-25
        // branch gives.
        if (!await _hasTable('review_confirmations')) {
          await m.createTable(reviewConfirmations);
        }
        await customStatement(
          'CREATE INDEX IF NOT EXISTS review_confirmations_household '
          'ON review_confirmations (household_id)',
        );
      }
      if (from < 34) {
        // The official code of a warning's event (#526). Null for every
        // row, and filled in by the next poll for those still in force.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        } else {
          await _addColumnOnce(m, warnings, warnings.eventCode);
        }
      }
      if (from < 35) {
        // Which messages a warning updates or ends (#555). Null for every
        // row: an all-clear that is here already stays as quiet as it was.
        if (!await _hasTable('warnings')) {
          await m.createTable(warnings);
        } else {
          await _addColumnOnce(m, warnings, warnings.predecessors);
        }
      }
    },
  );

  /// The indexes schema 31 added to `warnings`, as `(name, column)`, in
  /// step with the `@TableIndex` annotations on [Warnings]
  /// (`migration_to_31_test`).
  static const _warningIndexes = [
    ('warnings_expires', 'expires'),
    ('warnings_sent', 'sent'),
  ];

  /// The indexes schema 22 added, as `(name, table, column)`. Kept in step
  /// with the `@TableIndex` annotations on the tables by
  /// `migration_to_22_test`, which compares this list with a fresh install.
  static const _indexes = [
    ('budget_entries_household', 'budget_entries', 'household_id'),
    ('checklist_items_household', 'checklist_items', 'household_id'),
    ('checklist_items_template', 'checklist_items', 'template_client_id'),
    ('checklist_templates_household', 'checklist_templates', 'household_id'),
    ('household_members_household', 'household_members', 'household_id'),
    ('household_plans_household', 'household_plans', 'household_id'),
    ('inventory_items_household', 'inventory_items', 'household_id'),
    ('possessions_household', 'possessions', 'household_id'),
  ];

  /// Permanently removes data owned by one local household. Used only by
  /// the explicit factory-reset action after its confirmation dialog.
  Future<void> deleteHouseholdData(String householdId) => transaction(() async {
    await (delete(
      checklistItems,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      checklistTemplates,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      inventoryItems,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      budgetEntries,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      householdPlans,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      householdMembers,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      possessions,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      neighbourOffers,
    )..where((t) => t.householdId.equals(householdId))).go();
    await (delete(
      reviewConfirmations,
    )..where((t) => t.householdId.equals(householdId))).go();
    // The record that this database wrote its device file in the folder.
    // Left behind it outlived the rows, and joining the same folder again
    // skipped reading that file and replaced it with the empty household:
    // for a device alone in the folder, the only copy (#336).
    //
    // Every household's, not only this one's (#397): a mark left from a
    // household this device moved out of says the same about a file it no
    // longer holds the rows of. Without a mark the next run in that
    // folder reads the file first, which costs one read and loses nothing.
    await _forgetPublishedFiles();
  });

  /// Drops the marks that this database wrote its file in a shared folder
  /// (`sharedFolderVersion2:<household>:<device>`), for [householdId] or,
  /// without one, for every household.
  ///
  /// A mark lets a run skip this device's own file, on the grounds that it
  /// holds nothing the database does not. That stops being true the moment
  /// the rows leave the household -- deleted, or re-stamped onto another
  /// one -- and a run that skips the file then writes what is left over
  /// it (#311, #336, #397).
  Future<void> _forgetPublishedFiles([String? householdId]) =>
      (delete(syncState)..where(
            (t) => t.entity.like(
              householdId == null
                  ? 'sharedFolderVersion2:%'
                  : 'sharedFolderVersion2:$householdId:%',
            ),
          ))
          .go();

  // --- Household members ------------------------------------------------

  /// The household's people, in the order they were put in.
  Stream<List<HouseholdMember>> watchHouseholdMembers(String householdId) =>
      _householdMembersQuery(householdId).watch();

  /// The same cards once, for a form that only offers them as choices.
  Future<List<HouseholdMember>> householdMembersOnce(String householdId) =>
      _householdMembersQuery(householdId).get();

  SimpleSelectStatement<$HouseholdMembersTable, HouseholdMember>
  _householdMembersQuery(String householdId) => select(householdMembers)
    ..where((t) => t.householdId.equals(householdId) & t.deletedAt.isNull())
    ..orderBy([
      (t) => OrderingTerm.asc(t.sortOrder),
      (t) => OrderingTerm.asc(t.name),
    ]);

  Future<void> upsertHouseholdMember(HouseholdMembersCompanion member) {
    return _writeLocal(
      householdMembers,
      member.clientId.value,
      member.updatedAt.value,
      (timestamp) => member.copyWith(updatedAt: Value(timestamp)),
    );
  }

  Future<List<HouseholdMember>> dirtyHouseholdMembers(String householdId) {
    return (select(householdMembers)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  Future<List<HouseholdMember>> householdMembersForSync(String householdId) {
    return (select(
      householdMembers,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  // --- Possessions -----------------------------------------------------

  /// What the household owns, grouped by room in the screen and ordered
  /// here so that rows from the same room arrive together.
  ///
  /// Ordered in Dart, not by SQLite: its comparison put "Wohnzimmer"
  /// before "arbeitszimmer" and "Übertopf" after "Zange" (#283; see
  /// `name_order.dart`). Entries without a room come first, as they did.
  Stream<List<Possession>> watchPossessions(String householdId) {
    return (select(possessions)..where(
          (t) => t.householdId.equals(householdId) & t.deletedAt.isNull(),
        ))
        .watch()
        .map(_byRoomAndName);
  }

  static List<Possession> _byRoomAndName(List<Possession> rows) {
    final keyed = [
      for (final row in rows)
        (
          row: row,
          room: row.room == null ? null : nameSortKey(row.room!),
          name: nameSortKey(row.name),
        ),
    ];
    keyed.sort((a, b) {
      final ra = a.room, rb = b.room;
      if (ra == null || rb == null) {
        if (ra != rb) return ra == null ? -1 : 1;
      } else {
        final byRoom = ra.compareTo(rb);
        if (byRoom != 0) return byRoom;
        // Two spellings of one room, "Küche" and "küche": side by side,
        // and each in one piece.
        final byText = a.row.room!.compareTo(b.row.room!);
        if (byText != 0) return byText;
      }
      final byName = a.name.compareTo(b.name);
      return byName != 0 ? byName : a.row.name.compareTo(b.row.name);
    });
    return [for (final entry in keyed) entry.row];
  }

  Future<void> upsertPossession(PossessionsCompanion possession) {
    return transaction(() async {
      var guarded = possession;
      if (!possession.photoHashes.present && possession.photoPath.present) {
        final stored =
            await (select(possessions)..where(
                  (t) => t.clientId.equals(possession.clientId.value),
                ))
                .getSingleOrNull();
        if (stored?.photoPath != possession.photoPath.value) {
          guarded = possession.copyWith(photoHashes: const Value(null));
        }
      }
      await _writeLocal(
        possessions,
        guarded.clientId.value,
        guarded.updatedAt.value,
        (timestamp) => guarded.copyWith(updatedAt: Value(timestamp)),
      );
    });
  }

  Future<List<Possession>> dirtyPossessions(String householdId) {
    return (select(possessions)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  Future<List<Possession>> possessionsForSync(String householdId) {
    return (select(
      possessions,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  // --- Neighbour offers --------------------------------------------------

  /// The household's own offers and the ones it has scanned, newest
  /// first within each.
  Stream<List<NeighbourOffer>> watchNeighbourOffers(String householdId) {
    return (select(neighbourOffers)
          ..where(
            (t) => t.householdId.equals(householdId) & t.deletedAt.isNull(),
          )
          ..orderBy([
            (t) => OrderingTerm.asc(t.received),
            (t) => OrderingTerm.desc(t.offeredOn),
            (t) => OrderingTerm.asc(t.body),
          ]))
        .watch();
  }

  Future<void> upsertNeighbourOffer(NeighbourOffersCompanion offer) {
    return _writeLocal(
      neighbourOffers,
      offer.clientId.value,
      offer.updatedAt.value,
      (timestamp) => offer.copyWith(updatedAt: Value(timestamp)),
    );
  }

  Future<List<NeighbourOffer>> dirtyNeighbourOffers(String householdId) {
    return (select(neighbourOffers)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  Future<List<NeighbourOffer>> neighbourOffersForSync(String householdId) {
    return (select(
      neighbourOffers,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  // --- Review confirmations ----------------------------------------------

  /// When which part of the household's details was last found right.
  Stream<List<ReviewConfirmation>> watchReviewConfirmations(
    String householdId,
  ) => (select(
    reviewConfirmations,
  )..where((t) => t.householdId.equals(householdId))).watch();

  Future<void> upsertReviewConfirmation(
    ReviewConfirmationsCompanion confirmation,
  ) => _writeLocal(
    reviewConfirmations,
    confirmation.clientId.value,
    confirmation.updatedAt.value,
    (timestamp) => confirmation.copyWith(updatedAt: Value(timestamp)),
  );

  Future<List<ReviewConfirmation>> dirtyReviewConfirmations(
    String householdId,
  ) =>
      (select(reviewConfirmations)..where(
            (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
          ))
          .get();

  Future<List<ReviewConfirmation>> reviewConfirmationsForSync(
    String householdId,
  ) => (select(
    reviewConfirmations,
  )..where((t) => t.householdId.equals(householdId))).get();

  /// Points one row at a picture that has just arrived from another device.
  ///
  /// Deliberately **not** an upsert: the stored path is local to this
  /// machine and belongs to no other device, so writing it must not touch
  /// `updatedAt` or raise `dirty`. If it did, taking in a photo would look
  /// to every other device like an edit and push the row straight back
  /// out again, with a path that means nothing over there.
  ///
  /// [slot] is the photo's place on the item, 0 to 2 (#211); 0 is
  /// [InventoryItems.photoPath], the one the list shows.
  ///
  /// A null [photoPath] empties the place: the row's list says another
  /// device took the picture out (#376).
  ///
  /// With [onlyIf] the place is written only while it still holds that
  /// path: a folder sync works from what it read at its start, and a
  /// picture somebody saved in the meantime must not be written over.
  Future<int> setInventoryPhotoPath({
    required String householdId,
    required String clientId,
    required String? photoPath,
    int slot = 0,
    Value<String?> onlyIf = const Value.absent(),
  }) {
    final path = Value<String?>(photoPath);
    return (update(inventoryItems)..where((t) {
          final column = switch (slot) {
            0 => t.photoPath,
            1 => t.secondPhotoPath,
            2 => t.thirdPhotoPath,
            _ => throw RangeError.range(slot, 0, 2, 'slot'),
          };
          final row =
              t.householdId.equals(householdId) & t.clientId.equals(clientId);
          if (!onlyIf.present) return row;
          final expected = onlyIf.value;
          return row &
              (expected == null ? column.isNull() : column.equals(expected));
        }))
        .write(switch (slot) {
          0 => InventoryItemsCompanion(photoPath: path),
          1 => InventoryItemsCompanion(secondPhotoPath: path),
          2 => InventoryItemsCompanion(thirdPhotoPath: path),
          _ => throw RangeError.range(slot, 0, 2, 'slot'),
        });
  }

  /// The same for the possessions list. See [setInventoryPhotoPath].
  Future<int> setPossessionPhotoPath({
    required String householdId,
    required String clientId,
    required String? photoPath,
    Value<String?> onlyIf = const Value.absent(),
  }) {
    return (update(possessions)..where((t) {
          final row =
              t.householdId.equals(householdId) & t.clientId.equals(clientId);
          if (!onlyIf.present) return row;
          final expected = onlyIf.value;
          return row &
              (expected == null
                  ? t.photoPath.isNull()
                  : t.photoPath.equals(expected));
        }))
        .write(PossessionsCompanion(photoPath: Value(photoPath)));
  }

  /// Writes down which pictures this device holds for a row, as a list
  /// seen here (#376). Not an edit, for the reason [setInventoryPhotoPath]
  /// is not one: neither `updatedAt` nor `dirty` moves. Only while the list
  /// is still [expected]: one set by an edit that arrived in the meantime
  /// knows more than this device's files.
  Future<int> replaceInventoryPhotoHashes({
    required String householdId,
    required String clientId,
    required String? expected,
    required String hashes,
  }) {
    return (update(inventoryItems)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.clientId.equals(clientId) &
              (expected == null
                  ? t.photoHashes.isNull()
                  : t.photoHashes.equals(expected)),
        ))
        .write(InventoryItemsCompanion(photoHashes: Value(hashes)));
  }

  /// The same for the possessions list. See [replaceInventoryPhotoHashes].
  Future<int> replacePossessionPhotoHashes({
    required String householdId,
    required String clientId,
    required String? expected,
    required String hashes,
  }) {
    return (update(possessions)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.clientId.equals(clientId) &
              (expected == null
                  ? t.photoHashes.isNull()
                  : t.photoHashes.equals(expected)),
        ))
        .write(PossessionsCompanion(photoHashes: Value(hashes)));
  }

  // --- Household plan --------------------------------------------------

  /// The household's plan, or null while there is none.
  ///
  /// Selected by [clientId] rather than by household, because for this one
  /// table they are the same value — see [HouseholdPlans]. A tombstoned
  /// plan reads as absent, which is what "we deleted it" should look like.
  Stream<HouseholdPlan?> watchHouseholdPlan(String householdId) =>
      _householdPlanQuery(householdId).watchSingleOrNull();

  /// The same plan once.
  Future<HouseholdPlan?> householdPlanOnce(String householdId) =>
      _householdPlanQuery(householdId).getSingleOrNull();

  SimpleSelectStatement<$HouseholdPlansTable, HouseholdPlan>
  _householdPlanQuery(String householdId) =>
      select(householdPlans)
        ..where((t) => t.clientId.equals(householdId) & t.deletedAt.isNull());

  Future<void> upsertHouseholdPlan(HouseholdPlansCompanion plan) {
    return _writeLocal(
      householdPlans,
      plan.clientId.value,
      plan.updatedAt.value,
      (timestamp) => plan.copyWith(updatedAt: Value(timestamp)),
    );
  }

  Future<List<HouseholdPlan>> dirtyHouseholdPlans(String householdId) {
    return (select(householdPlans)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  Future<List<HouseholdPlan>> householdPlansForSync(String householdId) {
    return (select(
      householdPlans,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  // --- Inventory ------------------------------------------------------

  /// The household's stores, by name in the order a person reads them
  /// (#283). Every screen that lists them without a sort of its own --
  /// the medicines, the pickers, the search -- shows them in this order,
  /// so it is made here, and in Dart: SQLite's comparison would put every
  /// capital first and "Äpfel" after "Zucker".
  Stream<List<InventoryItem>> watchInventoryItems(String householdId) {
    return (select(inventoryItems)..where(
          (t) => t.householdId.equals(householdId) & t.deletedAt.isNull(),
        ))
        .watch()
        .map((rows) => sortedByName(rows, (row) => row.name));
  }

  /// The item this household keeps under [barcode], or null.
  ///
  /// For booking a consumption by scanning: the same code that adds a tin
  /// is the one that takes it out again. Deleted rows are excluded — a
  /// tombstone still carries its barcode, and reviving one silently
  /// through a scan would undo a deliberate delete.
  ///
  /// The newest match wins if a household has the same code on two rows,
  /// which happens when a second pack is entered as its own item rather
  /// than added to the first.
  Future<InventoryItem?> findInventoryItemByBarcode(
    String householdId,
    String barcode,
  ) {
    return (select(inventoryItems)
          ..where(
            (t) =>
                t.householdId.equals(householdId) &
                t.deletedAt.isNull() &
                t.barcode.equals(barcode),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Items with a minimum, for the "missing equipment" PDF report to
  /// pick those below it from.
  ///
  /// Not compared here: whether a pack in daily use is below its minimum
  /// depends on the days since it was counted, which SQL does not know
  /// (`stock_today.dart`, #268).
  Future<List<InventoryItem>> inventoryItemsWithMinimum(String householdId) {
    return (select(inventoryItems)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.deletedAt.isNull() &
              t.minQuantity.isNotNull(),
        ))
        .get();
  }

  Future<void> upsertInventoryItem(InventoryItemsCompanion item) {
    return transaction(() async {
      final guarded = await _forgettingMovedPhotos(item);
      await _writeLocal(
        inventoryItems,
        guarded.clientId.value,
        guarded.updatedAt.value,
        (timestamp) => guarded.copyWith(updatedAt: Value(timestamp)),
      );
    });
  }

  /// [item], with its list of pictures marked unknown when it moves a
  /// picture and does not say which pictures the row now has (#376).
  ///
  /// The editing screens say it, from the files they keep. Anything else
  /// that writes a place -- now or later -- would otherwise leave the old
  /// list beside new pictures, and that list would go out as the truth
  /// about this version. Unknown is safe: it clears nothing anywhere, and
  /// the next folder sync reads the pictures this device holds.
  Future<InventoryItemsCompanion> _forgettingMovedPhotos(
    InventoryItemsCompanion item,
  ) async {
    if (item.photoHashes.present) return item;
    final places = [item.photoPath, item.secondPhotoPath, item.thirdPhotoPath];
    if (!places.any((place) => place.present)) return item;
    final stored = await (select(
      inventoryItems,
    )..where((t) => t.clientId.equals(item.clientId.value))).getSingleOrNull();
    final before = [
      stored?.photoPath,
      stored?.secondPhotoPath,
      stored?.thirdPhotoPath,
    ];
    for (final (index, place) in places.indexed) {
      if (place.present && place.value != before[index]) {
        return item.copyWith(photoHashes: const Value(null));
      }
    }
    return item;
  }

  /// Used by CSV import so hundreds of rows commit as a single batch
  /// instead of one write (and one sync nudge) per row.
  Future<void> upsertInventoryItems(List<InventoryItemsCompanion> items) {
    return transaction(() async {
      for (final item in items) {
        await upsertInventoryItem(item);
      }
    });
  }

  Future<List<InventoryItem>> dirtyInventoryItems(String householdId) {
    return (select(inventoryItems)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  // --- Checklists -------------------------------------------------------

  /// A household's own templates plus every built-in one.
  Stream<List<ChecklistTemplate>> watchChecklistTemplates(String householdId) {
    return (select(checklistTemplates)
          ..where(
            (t) =>
                (t.householdId.equals(householdId) | t.isBuiltIn.equals(true)) &
                t.deletedAt.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.title)]))
        .watch();
  }

  /// One-off (non-streaming) version of [watchChecklistTemplates], for the
  /// PDF report which needs a single snapshot rather than a live view.
  Future<List<ChecklistTemplate>> allChecklistTemplates(String householdId) {
    return (select(checklistTemplates)..where(
          (t) =>
              (t.householdId.equals(householdId) | t.isBuiltIn.equals(true)) &
              t.deletedAt.isNull(),
        ))
        .get();
  }

  /// Unchecked items across every template — used by the "missing
  /// equipment" PDF report.
  Future<List<ChecklistItem>> uncheckedChecklistItems(String householdId) {
    return (select(checklistItems)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.isChecked.equals(false) &
              t.deletedAt.isNull(),
        ))
        .get();
  }

  /// Every item of every list this household has, for the overview's
  /// "x of y done".
  ///
  /// Not the same as watching each template's items and adding them up:
  /// that is one stream per list, and the overview would rebuild ten
  /// times for one tick.
  Stream<List<ChecklistItem>> watchAllChecklistItems(String householdId) {
    return (select(checklistItems)..where(
          (t) => t.householdId.equals(householdId) & t.deletedAt.isNull(),
        ))
        .watch();
  }

  Stream<List<ChecklistItem>> watchChecklistItems(String templateClientId) {
    return (select(checklistItems)
          ..where(
            (t) =>
                t.templateClientId.equals(templateClientId) &
                t.deletedAt.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .watch();
  }

  Future<void> upsertChecklistTemplate(ChecklistTemplatesCompanion template) {
    return _writeLocal(
      checklistTemplates,
      template.clientId.value,
      template.updatedAt.value,
      (timestamp) => template.copyWith(updatedAt: Value(timestamp)),
    );
  }

  Future<void> upsertChecklistItem(ChecklistItemsCompanion item) {
    return _writeLocal(
      checklistItems,
      item.clientId.value,
      item.updatedAt.value,
      (timestamp) => item.copyWith(updatedAt: Value(timestamp)),
    );
  }

  /// Hides a seeded checklist row that the product no longer ships.
  ///
  /// A tombstone is synced so an older device cannot restore the row. A
  /// missing row is left missing, which keeps this safe on fresh installs.
  Future<void> retireChecklistItem(String clientId) async {
    final existing = await (select(
      checklistItems,
    )..where((t) => t.clientId.equals(clientId))).getSingleOrNull();
    if (existing == null || existing.deletedAt != null) return;

    final now = DateTime.now().toUtc();
    await upsertChecklistItem(
      existing
          .toCompanion(true)
          .copyWith(
            deletedAt: Value(now),
            updatedAt: Value(now),
            dirty: const Value(true),
          ),
    );
  }

  /// Files a built-in template under [kind] without touching anything
  /// else about it.
  ///
  /// Deliberately not an edit: `updatedAt` and `dirty` stay as they are,
  /// so this never travels as a change and never wins a merge against a
  /// device that ticked something off. It does not need to — every
  /// device runs the seeder and reaches the same answer from the same
  /// declaration.
  Future<void> setChecklistTemplateKind(String clientId, String kind) {
    return (update(checklistTemplates)..where(
          (t) => t.clientId.equals(clientId) & t.kind.equals(kind).not(),
        ))
        .write(ChecklistTemplatesCompanion(kind: Value(kind)));
  }

  Future<ChecklistTemplate?> checklistTemplateByClientId(String clientId) {
    return (select(
      checklistTemplates,
    )..where((t) => t.clientId.equals(clientId))).getSingleOrNull();
  }

  Future<List<ChecklistTemplate>> dirtyChecklistTemplates(String householdId) {
    return (select(checklistTemplates)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  Future<List<ChecklistItem>> dirtyChecklistItems(String householdId) {
    return (select(checklistItems)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  // --- Budget -------------------------------------------------------

  Stream<List<BudgetEntry>> watchBudgetEntries(String householdId) {
    return (select(budgetEntries)
          ..where(
            (t) => t.householdId.equals(householdId) & t.deletedAt.isNull(),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.purchaseDate)]))
        .watch();
  }

  Future<void> upsertBudgetEntry(BudgetEntriesCompanion entry) {
    return _writeLocal(
      budgetEntries,
      entry.clientId.value,
      entry.updatedAt.value,
      (timestamp) => entry.copyWith(updatedAt: Value(timestamp)),
    );
  }

  Future<List<BudgetEntry>> dirtyBudgetEntries(String householdId) {
    return (select(budgetEntries)..where(
          (t) => t.householdId.equals(householdId) & t.dirty.equals(true),
        ))
        .get();
  }

  // --- Warnings (fetched locally, never pushed) -------------------------

  /// Warnings not yet expired when the stream was opened, most recent
  /// first. The moment is bound once and kept for every later run of the
  /// query, so what ends after that stays in: read it through
  /// `warningsInForce`, never directly (#248). [severity] is stored as
  /// plain text, so it isn't sorted correctly by SQL (alphabetical, not
  /// severity rank) — pick the most severe one in Dart at the display site
  /// instead (see `warning_severity_l10n.dart`).
  Stream<List<Warning>> watchActiveWarnings() {
    return (select(warnings)
          ..where(
            (t) =>
                t.expires.isNull() |
                t.expires.isBiggerThanValue(DateTime.now()),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.sent)]))
        .watch();
  }

  /// Full history, including expired warnings, most recent first.
  Stream<List<Warning>> watchAllWarnings() {
    return (select(
      warnings,
    )..orderBy([(t) => OrderingTerm.desc(t.sent)])).watch();
  }

  /// Every stored warning, for a household that is deleted. See
  /// `forgetStoredWarnings`, which is what to call: rows that go without
  /// the record of when they were fetched read as "no warnings, just now".
  Future<void> deleteAllWarnings() => delete(warnings).go();

  Future<void> upsertWarning(WarningsCompanion warning) {
    return into(warnings).insertOnConflictUpdate(warning);
  }

  /// The same thing for many, in one transaction.
  ///
  /// A poll used to write each row on its own, and every one of those was
  /// its own transaction — a journal write and an fsync apiece. This runs
  /// four times a day in a background isolate on a phone on battery, so
  /// 130 of them is not free.
  ///
  /// A row that is already here at the same level keeps having been
  /// announced, and keeps being announced right now, whatever [rows] says.
  /// The caller decided that from what it read a moment ago, and another
  /// poll in another isolate may have announced the warning since: written
  /// as it came, the row was pending again and the warning rang twice
  /// (#479). A different level is taken as it comes, and nobody is
  /// announcing that one yet. So is an all-clear under the id of the
  /// warning it ends (#555).
  Future<void> upsertWarnings(List<WarningsCompanion> rows) async {
    if (rows.isEmpty) return;
    await batch((b) {
      for (final row in rows) {
        b.insert(
          warnings,
          row,
          onConflict: DoUpdate<$WarningsTable, Warning>.withExcluded((
            old,
            excluded,
          ) {
            final sameLevel =
                old.severity.equalsExp(excluded.severity) &
                old.messageType
                    .isValue('Cancel')
                    .equalsExp(excluded.messageType.isValue('Cancel'));
            return RawValuesInsertable({
              ...row.toColumns(true),
              warnings.notified.name: CaseWhenExpression<bool>(
                cases: [
                  CaseWhen(
                    sameLevel,
                    then: old.notified | excluded.notified,
                  ),
                ],
                orElse: excluded.notified,
              ),
              warnings.claimedAt.name: CaseWhenExpression<DateTime>(
                cases: [CaseWhen(sameLevel, then: old.claimedAt)],
              ),
            });
          }),
        );
      }
    });
  }

  /// Runs every watcher of the warnings again.
  ///
  /// Drift knows of the writes made through this connection and of no
  /// others, and the background worker has its own (#332). What it stored
  /// reached the person as a notification and then was nowhere in the
  /// open app: not in the banner, not in the list, not even after the next
  /// poll in the foreground, because to that poll the row was unchanged.
  void refreshWarningWatchers() =>
      notifyUpdates({TableUpdate.onTable(warnings, kind: UpdateKind.update)});

  /// The warning stored under [source]/[externalId], or null.
  ///
  /// The poll needs the previous row to decide whether anything worth
  /// telling the user about actually changed — a feed reissuing the same
  /// warning with corrected wording must not notify twice.
  Future<Warning?> findWarning(String source, String externalId) {
    return (select(warnings)..where(
          (t) => t.source.equals(source) & t.externalId.equals(externalId),
        ))
        .getSingleOrNull();
  }

  /// Every warning of [source], keyed by the feed's own id.
  ///
  /// One query instead of one per warning. A German poll brings back
  /// upwards of 130 of them, and each was looked up twice: once to decide
  /// whether its full text needed fetching, once again to decide whether
  /// the row had moved. That is 260 round trips to answer a question about
  /// a table that fits in a page or two.
  Future<Map<String, Warning>> warningsBySource(String source) async {
    final rows = await (select(
      warnings,
    )..where((t) => t.source.equals(source))).get();
    return {for (final row in rows) row.externalId: row};
  }

  /// Whether anything from [source] is stored for [countryCode].
  Future<bool> hasWarnings({
    required String source,
    required String countryCode,
  }) async {
    final row =
        await (select(warnings)
              ..where(
                (t) =>
                    t.source.equals(source) & t.countryCode.equals(countryCode),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  /// How long a poll that set out to announce a warning has it to itself
  /// ([claimWarningsForNotification]).
  ///
  /// Far longer than a notification takes to go up, so that two polls at
  /// once never show one twice, and shorter than the time between two
  /// polls, so that the next one announces what a poll that was ended
  /// did not (#479).
  static const warningClaimHoldsFor = Duration(minutes: 2);

  /// Not announced, and nobody announcing it at [now].
  ///
  /// A claim from the future is measured like one from the past: the clock
  /// was set back since, and a claim that only ended once the clock had
  /// caught up again would keep the warning quiet for as long as that.
  Expression<bool> _openForAnnouncement($WarningsTable t, DateTime now) =>
      t.notified.equals(false) &
      (t.claimedAt.isNull() |
          t.claimedAt.isSmallerOrEqualValue(
            now.subtract(warningClaimHoldsFor),
          ) |
          t.claimedAt.isBiggerOrEqualValue(now.add(warningClaimHoldsFor)));

  /// Warnings that have not been announced yet, and that no other poll is
  /// announcing right now.
  Future<List<Warning>> unnotifiedWarnings({DateTime? now}) {
    final at = now ?? DateTime.now();
    return (select(
      warnings,
    )..where((t) => _openForAnnouncement(t, at))).get();
  }

  Future<void> markWarningsNotified(
    List<Warning> announced,
  ) async {
    await transaction(() async {
      for (final warning in announced) {
        final current =
            await (select(warnings)..where(
                  (t) =>
                      t.source.equals(warning.source) &
                      t.externalId.equals(warning.externalId),
                ))
                .getSingleOrNull();
        // Compare the whole stored version, even if a source reused its
        // timestamp. A concurrent poll must not acknowledge an escalation
        // that was never handed to the notification service.
        if (current != warning) continue;
        await (update(warnings)..where(
              (t) =>
                  t.source.equals(warning.source) &
                  t.externalId.equals(warning.externalId),
            ))
            .write(
              const WarningsCompanion(notified: Value(true)),
            );
      }
    });
  }

  /// Takes [pending] for announcement right before it is shown, and
  /// returns the rows this caller got (#463).
  ///
  /// A foreground poll and the background worker can run at once, each in
  /// its own isolate with its own connection. Both read the unannounced
  /// rows before either marked them, both showed the same warning, and on
  /// Android it rang twice -- for an extreme one in the channel that
  /// breaks through "Do not disturb" (#264). Each row is claimed by a
  /// single UPDATE that only matches while it is unannounced, unclaimed
  /// and still the version that was read, so SQLite's own write lock
  /// decides, and only the caller whose UPDATE hit a row shows it. The
  /// version is its severity, its `sent` and when it was written: an
  /// escalation, even one that reuses its timestamp, is a newer version
  /// and stays pending.
  ///
  /// The claim is for [warningClaimHoldsFor] from [now], and `notified`
  /// stays as it is until [confirmWarningNotifications]. In 3.1.0 the
  /// claim was `notified` itself, set for everything pending before the
  /// first of it was shown: a poll that was ended in between -- the app
  /// swiped away, iOS taking the time back, an empty battery -- left the
  /// rest booked as told, and no later poll announced them (#479).
  Future<List<Warning>> claimWarningsForNotification(
    List<Warning> pending, {
    required DateTime now,
  }) {
    return transaction(() async {
      final claimed = <Warning>[];
      for (final warning in pending) {
        final hit =
            await (update(warnings)..where(
                  (t) =>
                      t.source.equals(warning.source) &
                      t.externalId.equals(warning.externalId) &
                      _openForAnnouncement(t, now) &
                      t.severity.equals(warning.severity) &
                      t.sent.equals(warning.sent) &
                      t.updatedAt.equals(warning.updatedAt),
                ))
                .write(WarningsCompanion(claimedAt: Value(now)));
        if (hit > 0) claimed.add(warning);
      }
      return claimed;
    });
  }

  /// Books rows [claimWarningsForNotification] took at [claimedAt] as
  /// told, now that their notification is up.
  ///
  /// Only rows still under that claim and at that level. An escalation
  /// written since is another warning to whoever reads it, and nobody has
  /// been told of it ([upsertWarnings] takes the claim off it).
  Future<void> confirmWarningNotifications(
    List<Warning> claimed, {
    required DateTime claimedAt,
  }) => _endClaim(claimed, claimedAt: claimedAt, told: true);

  /// Gives back rows [claimWarningsForNotification] took at [claimedAt]
  /// and that were not shown after all, so that the next poll announces
  /// them without waiting for the claim to run out (#463).
  Future<void> releaseWarningNotifications(
    List<Warning> claimed, {
    required DateTime claimedAt,
  }) => _endClaim(claimed, claimedAt: claimedAt, told: false);

  Future<void> _endClaim(
    List<Warning> claimed, {
    required DateTime claimedAt,
    required bool told,
  }) {
    return transaction(() async {
      for (final warning in claimed) {
        await (update(warnings)..where(
              (t) =>
                  t.source.equals(warning.source) &
                  t.externalId.equals(warning.externalId) &
                  t.claimedAt.equals(claimedAt) &
                  t.severity.equals(warning.severity),
            ))
            .write(
              WarningsCompanion(
                notified: told ? const Value(true) : const Value.absent(),
                claimedAt: const Value(null),
              ),
            );
      }
    });
  }

  /// Stamps [expires] on warnings of [source] still in force that the feed
  /// no longer lists. Mirrors the rule the server used: the BBK sources
  /// carry no end time, so a warning is over once it drops out of a
  /// complete poll. MeteoAlarm's rows carry one, and the version of a
  /// warning that a newer one replaced leaves the feed long before it
  /// (#395); a row that has already ended keeps its end.
  Future<int> expireMissingWarnings({
    required String source,
    required Set<String> seenExternalIds,

    /// Districts that did not answer this poll: their rows stay as they
    /// are, because their absence proves nothing (#250).
    Set<String> keepRegionKeys = const {},

    /// Only this country's rows, for a feed that is one country's.
    String? countryCode,
  }) async {
    final now = DateTime.now().toUtc();
    final active =
        await (select(warnings)..where((t) {
              final inForce =
                  t.source.equals(source) &
                  (t.expires.isNull() | t.expires.isBiggerThanValue(now));
              return countryCode == null
                  ? inForce
                  : inForce & t.countryCode.equals(countryCode);
            }))
            .get();

    final gone = active
        .where(
          (w) =>
              !seenExternalIds.contains(w.externalId) &&
              !keepRegionKeys.contains(w.regionKey),
        )
        .toList();
    if (gone.isEmpty) return 0;

    // One transaction for the sweep. Written one row at a time it was one
    // transaction per retired warning, and a feed that quietens down after
    // a storm retires them by the dozen.
    await batch((b) {
      for (final warning in gone) {
        b.update(
          warnings,
          WarningsCompanion(expires: Value(now), updatedAt: Value(now)),
          where: (t) =>
              t.source.equals(warning.source) &
              t.externalId.equals(warning.externalId),
        );
      }
    });
    return gone.length;
  }

  /// Keeps the local cache from growing forever — long-expired warnings
  /// aren't useful history for a household to scroll through.
  ///
  /// [retention] for the household's own; what [isOwn] says is somebody
  /// else's goes after [otherRetention] (#301). The app keeps every
  /// warning in the country, and MeteoAlarm alone brings some 800 rows at
  /// once: thirty days of all of it is tens of thousands of rows of other
  /// people's weather, read on every poll. Without [isOwn] everything is
  /// kept for [retention], as before.
  Future<void> pruneExpiredWarnings({
    Duration retention = const Duration(days: 30),
    Duration otherRetention = const Duration(days: 1),
    bool Function(Warning warning)? isOwn,
  }) async {
    final now = DateTime.now();
    await (delete(warnings)..where(
          (t) => t.expires.isSmallerThanValue(now.subtract(retention)),
        ))
        .go();
    if (isOwn == null) return;

    final ended =
        await (select(warnings)..where(
              (t) => t.expires.isSmallerThanValue(now.subtract(otherRetention)),
            ))
            .get();
    final others = [
      for (final warning in ended)
        if (!isOwn(warning)) warning,
    ];
    if (others.isEmpty) return;
    await batch((b) {
      for (final warning in others) {
        b.deleteWhere(
          warnings,
          (t) =>
              t.source.equals(warning.source) &
              t.externalId.equals(warning.externalId),
        );
      }
    });
  }

  // --- Shared-folder sync ----------------------------------------------

  /// Every row of the household, tombstones included.
  ///
  /// Deliberately unlike [watchInventoryItems], which hides deleted rows:
  /// a deletion has to travel to the other devices, and the only thing
  /// carrying it is the tombstone. Dropping them from the snapshot would
  /// make every delete undo itself on the next merge.
  Future<List<InventoryItem>> inventoryItemsForSync(String householdId) {
    return (select(
      inventoryItems,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  /// The household's live rows that name a picture, for
  /// `fillSeenPhotoLists` (#317).
  ///
  /// That runs with every folder run, every two minutes, and read every
  /// row with every deletion mark to find the few with a picture: a third
  /// of a run that found nothing new.
  Future<List<InventoryItem>> inventoryItemsWithPhotos(String householdId) {
    return (select(inventoryItems)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.deletedAt.isNull() &
              (_names(t.photoPath) |
                  _names(t.secondPhotoPath) |
                  _names(t.thirdPhotoPath)),
        ))
        .get();
  }

  /// [possessionsForSync], only the live rows with a picture; see
  /// [inventoryItemsWithPhotos].
  Future<List<Possession>> possessionsWithPhotos(String householdId) {
    return (select(possessions)..where(
          (t) =>
              t.householdId.equals(householdId) &
              t.deletedAt.isNull() &
              _names(t.photoPath),
        ))
        .get();
  }

  static Expression<bool> _names(GeneratedColumn<String> path) =>
      path.isNotNull() & path.equals('').not();

  Future<List<ChecklistTemplate>> checklistTemplatesForSync(
    String householdId,
  ) {
    return (select(
      checklistTemplates,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  Future<List<ChecklistItem>> checklistItemsForSync(String householdId) {
    return (select(
      checklistItems,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  Future<List<BudgetEntry>> budgetEntriesForSync(String householdId) {
    return (select(
      budgetEntries,
    )..where((t) => t.householdId.equals(householdId))).get();
  }

  /// Gives the household's id to checklist rows that have none.
  ///
  /// Installs from before the seeder set it wrote built-in templates with
  /// a null household — a column a server used to own. Those rows are
  /// invisible to [checklistTemplatesForSync], which selects by
  /// household, so a ticked-off item on one device would quietly un-tick
  /// itself on the other. Runs with the seeder, on every launch, and does
  /// nothing once there is nothing left to claim.
  Future<void> claimOrphanChecklistRows(String householdId) {
    return transaction(() async {
      await (update(
        checklistTemplates,
      )..where((t) => t.householdId.isNull())).write(
        ChecklistTemplatesCompanion(
          householdId: Value(householdId),
          dirty: const Value(true),
        ),
      );
      await (update(
        checklistItems,
      )..where((t) => t.householdId.isNull())).write(
        ChecklistItemsCompanion(
          householdId: Value(householdId),
          dirty: const Value(true),
        ),
      );
    });
  }

  /// Deletes the built-in checklist rows of [householdId] that nobody has
  /// touched -- still at [seededAt], the seeder's own stamp -- for a
  /// household that is being forgotten (#397).
  ///
  /// [templates] and [items] are the built-in client ids. A line that was
  /// changed stays, and so does its list, with every other line of it:
  /// the seeder writes a list's lines only when the list is missing, and
  /// it writes them over whatever has their id. Only lists none of whose
  /// lines are left go. What stays is the next household's to take over.
  Future<void> deleteUntouchedChecklistRows(
    String householdId, {
    required Set<String> templates,
    required Set<String> items,
    required DateTime seededAt,
  }) {
    final stamp = Variable(seededAt.millisecondsSinceEpoch ~/ 1000);
    return transaction(() async {
      final keptLists = {
        for (final row in await customSelect(
          'SELECT DISTINCT template_client_id FROM checklist_items '
          'WHERE household_id IS ? AND updated_at != ?',
          variables: [Variable(householdId), stamp],
          readsFrom: {checklistItems},
        ).get())
          row.read<String>('template_client_id'),
      };
      final lists = templates.difference(keptLists);
      for (final chunk in _chunks(items)) {
        await customUpdate(
          'DELETE FROM checklist_items '
          'WHERE household_id IS ? AND updated_at = ? '
          'AND client_id IN (${_marks(chunk.length)})'
          '${keptLists.isEmpty ? '' : ' AND template_client_id NOT IN (${_marks(keptLists.length)})'}',
          variables: [
            Variable(householdId),
            stamp,
            for (final id in chunk) Variable(id),
            for (final id in keptLists) Variable(id),
          ],
          updates: {checklistItems},
          updateKind: UpdateKind.delete,
        );
      }
      for (final chunk in _chunks(lists)) {
        await customUpdate(
          'DELETE FROM checklist_templates '
          'WHERE household_id IS ? AND updated_at = ? '
          'AND client_id IN (${_marks(chunk.length)}) '
          'AND NOT EXISTS (SELECT 1 FROM checklist_items AS line '
          'WHERE line.template_client_id = checklist_templates.client_id)',
          variables: [
            Variable(householdId),
            stamp,
            for (final id in chunk) Variable(id),
          ],
          updates: {checklistTemplates},
          updateKind: UpdateKind.delete,
        );
      }
    });
  }

  /// Moves the built-in checklist rows that lie under any household but
  /// [householdId] into it (#397), and answers how many moved.
  ///
  /// [templates] and [items] are the built-in client ids, the same in
  /// every household, so a database holds each of them once. One under
  /// another id is left over: written by the seeder beside a move, or
  /// for a profile that was then forgotten, by versions before those were
  /// fixed. It was shown all the same, as built-in lists are, but its
  /// ticks went out under that id to nobody, "x of y" did not count it and
  /// "delete household" left it. Only the household is written, and
  /// `dirty`: `updatedAt` stays, so the copy goes out with the version it
  /// has -- a tick made on it wins as the edit it is, an untouched one
  /// loses to every edit elsewhere. Rows already here are not touched, so
  /// running this again changes nothing.
  Future<int> adoptChecklistRows(
    String householdId, {
    required Set<String> templates,
    required Set<String> items,
  }) {
    return transaction(() async {
      var moved = 0;
      for (final (table, ids) in <(TableInfo<Table, Object?>, Set<String>)>[
        (checklistTemplates, templates),
        (checklistItems, items),
      ]) {
        for (final chunk in _chunks(ids)) {
          moved += await customUpdate(
            'UPDATE "${table.actualTableName}" '
            'SET household_id = ?, dirty = 1 '
            'WHERE household_id IS NOT ? '
            'AND client_id IN (${_marks(chunk.length)})',
            variables: [
              Variable(householdId),
              Variable(householdId),
              for (final id in chunk) Variable(id),
            ],
            updates: {table},
          );
        }
      }
      return moved;
    });
  }

  /// [ids] in pieces small enough for one statement's variables.
  static Iterable<List<String>> _chunks(Set<String> ids) sync* {
    final all = ids.toList();
    for (var start = 0; start < all.length; start += 400) {
      final end = start + 400 < all.length ? start + 400 : all.length;
      yield all.sublist(start, end);
    }
  }

  /// [count] placeholders for an `IN (…)`.
  static String _marks(int count) => List.filled(count, '?').join(', ');

  /// Acknowledges exactly the row versions present in the published file.
  /// A wall-clock cutoff is insufficient: edits can share a second, and
  /// logical timestamps may lead the clock after several rapid edits.
  Future<void> markHouseholdPublished(
    String householdId, {
    List<PublishedRow> inventory = const [],
    List<PublishedRow> templates = const [],
    List<PublishedRow> items = const [],
    List<PublishedRow> budget = const [],
    List<PublishedRow> plans = const [],
    List<PublishedRow> members = const [],
    List<PublishedRow> owned = const [],
    List<PublishedRow> offers = const [],
    List<PublishedRow> reviews = const [],
  }) {
    return transaction(() async {
      for (final (table, rows)
          in <(TableInfo<Table, Object?>, List<PublishedRow>)>[
            (inventoryItems, inventory),
            (checklistTemplates, templates),
            (checklistItems, items),
            (budgetEntries, budget),
            (householdPlans, plans),
            (householdMembers, members),
            (possessions, owned),
            (neighbourOffers, offers),
            (reviewConfirmations, reviews),
          ]) {
        for (final row in rows) {
          await customUpdate(
            'UPDATE "${table.actualTableName}" SET dirty = 0 '
            'WHERE household_id = ? AND client_id = ? AND updated_at = ?',
            variables: [
              Variable(householdId),
              Variable(row.clientId),
              Variable(row.updatedAt.millisecondsSinceEpoch ~/ 1000),
            ],
            updates: {table},
          );
        }
      }
    });
  }

  /// `updatedAt` doubles as a logical version at SQLite's second precision.
  /// Local edits always advance beyond the version actually stored, even
  /// after a rapid second edit or a clock correction. The transaction
  /// serializes competing local writers. Remote merges bypass this path.
  Future<void> _writeLocal<T extends Table, R>(
    TableInfo<T, R> table,
    String clientId,
    DateTime requested,
    Insertable<R> Function(DateTime) companion,
  ) {
    return transaction(() async {
      final existing = await customSelect(
        'SELECT updated_at FROM "${table.actualTableName}" WHERE client_id = ?',
        variables: [Variable(clientId)],
        readsFrom: {table},
      ).getSingleOrNull();
      var seconds = requested.millisecondsSinceEpoch ~/ 1000;
      final previous = existing?.read<int>('updated_at');
      if (previous != null && seconds <= previous) seconds = previous + 1;
      await into(table).insertOnConflictUpdate(
        companion(
          DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
        ),
      );
    });
  }

  /// Moves every row from one household id to another.
  ///
  /// Runs once, when this device joins a folder that already has a
  /// household in it: the rows it created before joining carry its own
  /// generated id, and without this they would simply stop being visible.
  /// They are marked dirty so the next push offers them to the others.
  Future<void> adoptHouseholdId({
    required String from,
    required String to,
  }) {
    if (from == to) return Future.value();

    return transaction(() async {
      await (update(
        inventoryItems,
      )..where((t) => t.householdId.equals(from))).write(
        InventoryItemsCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );
      await (update(
        checklistTemplates,
      )..where((t) => t.householdId.equals(from))).write(
        ChecklistTemplatesCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );
      await (update(
        checklistItems,
      )..where((t) => t.householdId.equals(from))).write(
        ChecklistItemsCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );
      await (update(
        budgetEntries,
      )..where((t) => t.householdId.equals(from))).write(
        BudgetEntriesCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );

      await (update(
        householdMembers,
      )..where((t) => t.householdId.equals(from))).write(
        HouseholdMembersCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );

      await (update(
        possessions,
      )..where((t) => t.householdId.equals(from))).write(
        PossessionsCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );

      await (update(
        neighbourOffers,
      )..where((t) => t.householdId.equals(from))).write(
        NeighbourOffersCompanion(
          householdId: Value(to),
          dirty: const Value(true),
        ),
      );

      // The plan cannot be re-stamped like the rest. Its `clientId` *is*
      // the household id — that is what makes two devices edit one record
      // instead of one each — so a plan left under the old key would stop
      // being the household's plan and start being an orphan that syncs
      // forever without ever being shown. It is moved to the new key,
      // keeping its `updatedAt` so the folder's own plan can still win.
      //
      // And only if it does not lose. A QR chain applies the other
      // household's rows first and moves afterwards, so the other plan
      // can already be under the new key -- and it was simply written
      // over, newer or not, and marked to go out again (#287). The same
      // comparison as [_mergeInto]: the later stamp, and on a tie the
      // contents, so both devices settle on one plan.
      final plan = await (select(
        householdPlans,
      )..where((t) => t.clientId.equals(from))).getSingleOrNull();
      if (plan != null) {
        await (delete(
          householdPlans,
        )..where((t) => t.clientId.equals(from))).go();
        final moved = plan
            .toCompanion(false)
            .copyWith(
              clientId: Value(to),
              householdId: Value(to),
              dirty: const Value(true),
            );
        final there = await (select(
          householdPlans,
        )..where((t) => t.clientId.equals(to))).getSingleOrNull();
        if (there == null ||
            _wins(
              moved,
              plan.updatedAt,
              there.toCompanion(false),
              there.updatedAt,
            )) {
          await into(householdPlans).insertOnConflictUpdate(moved);
        }
      }

      // The confirmations of a review name their household in their id as
      // the plan does (#486), and move by the same rule: under the new id,
      // and only where they win over one already there.
      final reviews = await (select(
        reviewConfirmations,
      )..where((t) => t.householdId.equals(from))).get();
      for (final review in reviews) {
        await (delete(
          reviewConfirmations,
        )..where((t) => t.clientId.equals(review.clientId))).go();
        final id = reviewConfirmationId(to, review.subject);
        final moved = review
            .toCompanion(false)
            .copyWith(
              clientId: Value(id),
              householdId: Value(to),
              dirty: const Value(true),
            );
        final there = await (select(
          reviewConfirmations,
        )..where((t) => t.clientId.equals(id))).getSingleOrNull();
        if (there == null ||
            _wins(
              moved,
              review.updatedAt,
              there.toCompanion(false),
              there.updatedAt,
            )) {
          await into(reviewConfirmations).insertOnConflictUpdate(moved);
        }
      }

      // The marks that this database wrote its file in a folder of either
      // household (#397). Under [from] the rows are gone from the file's
      // household: a device alone in a folder that merged into another
      // household and later came back found its mark, skipped its own
      // file and wrote the nearly empty household over the only copy. And
      // a mark under [to] is from an earlier stay, about a file whose rows
      // this database may long have lost. Without a mark the next run
      // reads the file first; a run already under way for [from] finds its
      // mark gone and writes nothing (#336).
      await _forgetPublishedFiles(from);
      await _forgetPublishedFiles(to);
    });
  }

  /// Deletes the rows, of any household but [householdId], whose client
  /// ids [householdId] is about to bring, table by table (#341).
  ///
  /// For "replace" on the QR and handover roads, which merge the other
  /// household's rows in before this device's own are discarded. The
  /// merge goes by client id across households, and some rows share one:
  /// every built-in checklist list and line, in every household. This
  /// device's own copy then won whenever it was newer -- a tick, a
  /// deletion -- or won the tie, and was deleted a moment later with the
  /// rest, leaving neither; the seeder does not write a line into a list
  /// that exists. Out of the way first, the other household's version is
  /// the one that stays. Rows under a third id, or none, are left from
  /// an older version and are this device's as well.
  ///
  /// The confirmations of a review are not among them: their ids name
  /// their household, so no two households share one.
  Future<void> deleteRowsGivingWay(
    String householdId, {
    Set<String> inventory = const {},
    Set<String> templates = const {},
    Set<String> items = const {},
    Set<String> budget = const {},
    Set<String> plans = const {},
    Set<String> members = const {},
    Set<String> owned = const {},
    Set<String> offers = const {},
  }) {
    return transaction(() async {
      for (final (table, clientIds)
          in <(TableInfo<Table, Object?>, Set<String>)>[
            (inventoryItems, inventory),
            (checklistTemplates, templates),
            (checklistItems, items),
            (budgetEntries, budget),
            (householdPlans, plans),
            (householdMembers, members),
            (possessions, owned),
            (neighbourOffers, offers),
          ]) {
        for (final clientId in clientIds) {
          await customUpdate(
            'DELETE FROM "${table.actualTableName}" '
            'WHERE household_id IS NOT ? AND client_id = ?',
            variables: [Variable(householdId), Variable(clientId)],
            updates: {table},
            updateKind: UpdateKind.delete,
          );
        }
      }
    });
  }

  /// Applies rows that came from another device, each one only if it is
  /// newer than what is stored here.
  ///
  /// Returns how many rows actually changed, which is what tells the
  /// caller whether this device has learned anything worth republishing.
  Future<int> mergeIncomingRows({
    List<IncomingRow<InventoryItemsCompanion>> inventory = const [],
    List<IncomingRow<ChecklistTemplatesCompanion>> templates = const [],
    List<IncomingRow<ChecklistItemsCompanion>> items = const [],
    List<IncomingRow<BudgetEntriesCompanion>> budget = const [],
    List<IncomingRow<HouseholdPlansCompanion>> plans = const [],
    List<IncomingRow<HouseholdMembersCompanion>> members = const [],
    List<IncomingRow<PossessionsCompanion>> owned = const [],
    List<IncomingRow<NeighbourOffersCompanion>> offers = const [],
    List<IncomingRow<ReviewConfirmationsCompanion>> reviews = const [],
  }) {
    return transaction(() async {
      var changed = 0;
      changed += await _mergeInto(
        inventoryItems,
        inventory,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
        photoHashesOf: (row) => row.photoHashes,
        photoPlaces: inventoryPhotoPlaces,
      );
      changed += await _mergeInto(
        checklistTemplates,
        templates,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        checklistItems,
        items,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        budgetEntries,
        budget,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        householdPlans,
        plans,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        householdMembers,
        members,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        possessions,
        owned,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
        photoHashesOf: (row) => row.photoHashes,
        photoPlaces: possessionPhotoPlaces,
      );
      changed += await _mergeInto(
        neighbourOffers,
        offers,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      changed += await _mergeInto(
        reviewConfirmations,
        reviews,
        (row) => (clientId: row.clientId, updatedAt: row.updatedAt),
        (row) => row.toCompanion(false),
      );
      return changed;
    });
  }

  /// Orders versions by timestamp, then by the canonical shared contents.
  /// Equal timestamps do not imply equal contents: two devices can edit a
  /// shared clientId independently. Tombstones win ties over live rows.
  /// Local-only columns never participate, and identical replays are free.
  ///
  /// [photoHashesOf] names the list of pictures a table's rows carry
  /// (#376), with [photoPlaces] places, which follows a rule of its own
  /// (`photo_hashes.dart`): a newer version's list stands when it was set
  /// by an edit, a list only seen on some device adds to what was only
  /// seen, and a version that brings none keeps the stored one. A device
  /// that edits a row without knowing its pictures says nothing about
  /// them. None of that raises `dirty` or moves `updatedAt`, and a list
  /// never wins a row.
  Future<int> _mergeInto<T extends Table, R, C extends UpdateCompanion<R>>(
    TableInfo<T, R> table,
    List<IncomingRow<C>> incoming,
    ({String clientId, DateTime updatedAt}) Function(R) identify,
    C Function(R) companionOf, {
    String? Function(R)? photoHashesOf,
    int photoPlaces = 0,
  }) async {
    if (incoming.isEmpty) return 0;
    final stored = {
      for (final row in await select(table).get())
        identify(row).clientId: (
          seconds: identify(row).updatedAt.millisecondsSinceEpoch ~/ 1000,
          contents: _sharedContents(companionOf(row)),
          photos: photoHashesOf?.call(row),
        ),
    };
    Future<void> keepPhotos(String clientId, String? photos) => customUpdate(
      'UPDATE "${table.actualTableName}" SET photo_hashes = ? '
      'WHERE client_id = ?',
      variables: [Variable(photos), Variable(clientId)],
      updates: {table},
    );
    PhotoList? listOf(String? encoded) =>
        decodePhotoList(encoded, places: photoPlaces);
    String? encoded(PhotoList? list) =>
        list == null ? null : encodePhotoList(list);
    var changed = 0;
    for (final candidate in incoming) {
      final photos = photoHashesOf == null
          ? null
          : _photoHashesIn(candidate.companion);
      final version = (
        seconds: candidate.updatedAt.millisecondsSinceEpoch ~/ 1000,
        contents: _sharedContents(candidate.companion),
        photos: photos,
      );
      final previous = stored[candidate.clientId];
      final sameSecond =
          previous != null && version.seconds == previous.seconds;
      final previousPhotos = previous?.photos;
      if (previous != null &&
          (version.seconds < previous.seconds ||
              (sameSecond &&
                  version.contents.compareTo(previous.contents) <= 0))) {
        // The row stays, and it can still learn which pictures it has.
        if (sameSecond && photos != null) {
          final kept = encoded(
            photoListForSameVersion(
              stored: listOf(previousPhotos),
              incoming: listOf(photos),
            ),
          );
          if (kept != previousPhotos) {
            await keepPhotos(candidate.clientId, kept);
            stored[candidate.clientId] = (
              seconds: previous.seconds,
              contents: previous.contents,
              photos: kept,
            );
            changed++;
          }
        }
        continue;
      }
      await into(table).insertOnConflictUpdate(candidate.companion);
      // What the write left in place -- the incoming list where it brought
      // one -- and what the rule keeps. A seen list never overwrites a set
      // one, and a sibling of the same second that wins on its contents
      // does not also win on its list.
      final written = photos ?? previousPhotos;
      final kept = photoHashesOf == null
          ? null
          : encoded(
              sameSecond
                  ? photoListForSameVersion(
                      stored: listOf(previousPhotos),
                      incoming: listOf(photos),
                    )
                  : photoListForNewer(
                      stored: listOf(previousPhotos),
                      incoming: listOf(photos),
                    ),
            );
      if (photoHashesOf != null && kept != written) {
        await keepPhotos(candidate.clientId, kept);
      }
      // Also compare against rows accepted earlier in this same snapshot.
      stored[candidate.clientId] = (
        seconds: version.seconds,
        contents: version.contents,
        photos: photoHashesOf == null ? null : kept,
      );
      changed++;
    }
    return changed;
  }

  /// The list of pictures [companion] brings, or null when it brings none.
  static String? _photoHashesIn(UpdateCompanion<Object?> companion) {
    final column = companion.toColumns(false)['photo_hashes'];
    if (column is! Variable) return null;
    final value = column.value;
    return value is String ? value : null;
  }

  /// Whether [candidate], stamped [candidateAt], replaces [stored],
  /// stamped [storedAt]: the rule [_mergeInto] applies to every row.
  static bool _wins(
    UpdateCompanion<Object?> candidate,
    DateTime candidateAt,
    UpdateCompanion<Object?> stored,
    DateTime storedAt,
  ) {
    final seconds = candidateAt.millisecondsSinceEpoch ~/ 1000;
    final previous = storedAt.millisecondsSinceEpoch ~/ 1000;
    if (seconds != previous) return seconds > previous;
    return _sharedContents(candidate).compareTo(_sharedContents(stored)) > 0;
  }

  static String _sharedContents(UpdateCompanion<Object?> companion) {
    final columns = companion.toColumns(false)
      ..remove('dirty')
      ..remove('photo_path')
      ..remove('second_photo_path')
      ..remove('third_photo_path')
      // Which pictures a row has is settled by its own rule, in
      // [_mergeInto]: a list never wins a row, and a row never loses its
      // list to one that knows nothing (#376).
      ..remove('photo_hashes')
      ..remove('updated_at');
    final names = columns.keys.toList()..sort();
    Object? valueOf(String name) {
      final value = (columns[name] as Variable).value;
      if (value is DateTime) return value.millisecondsSinceEpoch ~/ 1000;
      // Legacy nonfinite SQLite values must not prevent unrelated merges.
      // This representation is only a deterministic tie-break key, never
      // exported as a household value.
      if (value is double && !value.isFinite) {
        return {'nonFinite': value.toString()};
      }
      return value;
    }

    final deleted =
        columns.containsKey('deleted_at') && valueOf('deleted_at') != null;
    return '${deleted ? 1 : 0}${jsonEncode({
      for (final name in names) name: valueOf(name),
    })}';
  }

  // --- Sync cursor -----------------------------------------------------

  /// When the shared folder was last read successfully. Shown to the user
  /// and nothing else — the merge is a full comparison every time, so it
  /// has no cursor to resume from.
  ///
  /// SQLite round-trips the correct instant but always hands back a
  /// local-time-flagged [DateTime] (see drift's native [DateTimeColumn]
  /// behavior); normalize to UTC here, since it is compared with
  /// `DateTime.utc(...)` elsewhere.
  /// Every row of [householdId] in the tables a snapshot carries,
  /// tombstones included. It only ever drops when rows go missing here --
  /// a household deleted on this device, a database put back -- which is
  /// how the shared folder knows to read every file again (#254).
  Future<int> householdRowCount(String householdId) async {
    Future<int> rows(TableInfo table, GeneratedColumn<String> column) async {
      final count = countAll();
      final query = selectOnly(table)
        ..addColumns([count])
        ..where(column.equals(householdId));
      return (await query.getSingle()).read(count) ?? 0;
    }

    return await rows(inventoryItems, inventoryItems.householdId) +
        await rows(checklistTemplates, checklistTemplates.householdId) +
        await rows(checklistItems, checklistItems.householdId) +
        await rows(budgetEntries, budgetEntries.householdId) +
        await rows(householdPlans, householdPlans.householdId) +
        await rows(householdMembers, householdMembers.householdId) +
        await rows(possessions, possessions.householdId) +
        await rows(neighbourOffers, neighbourOffers.householdId) +
        await rows(reviewConfirmations, reviewConfirmations.householdId);
  }

  Future<DateTime?> lastPulledAt(String entity) async {
    final row = await (select(
      syncState,
    )..where((t) => t.entity.equals(entity))).getSingleOrNull();
    return row?.lastPulledAt.toUtc();
  }

  Future<void> setLastPulledAt(String entity, DateTime value) {
    return into(syncState).insertOnConflictUpdate(
      SyncStateCompanion.insert(entity: entity, lastPulledAt: value),
    );
  }
}

/// One row on its way in from another device's snapshot, with the two
/// fields the merge needs lifted out of the companion so the comparison
/// does not have to reach into a `Value` it cannot type.
typedef IncomingRow<C> = ({String clientId, DateTime updatedAt, C companion});

QueryExecutor _openConnection() {
  return LocalDatabaseEncryption.instance.open('preppsuite');
}

/// Identity of one immutable version acknowledged by a successful upload.
typedef PublishedRow = ({String clientId, DateTime updatedAt});
