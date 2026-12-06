import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

import '../../core/constants.dart';

part 'database.g.dart';

const _uuid = Uuid();

// ─── Bill Table ──────────────────────────────────────────

class Bills extends Table {
  TextColumn get id => text().clientDefault(() => _uuid.v4())();
  TextColumn get importId => text().nullable()();

  TextColumn get source =>
      text().map(const EnumNameConverter(BillSource.values))();
  TextColumn get direction =>
      text().map(const EnumNameConverter(BillDirection.values))();

  RealColumn get amount => real()();
  TextColumn get currency => text().withDefault(const Constant('CNY'))();

  DateTimeColumn get transactionAt => dateTime()();
  DateTimeColumn get bookedAt => dateTime().nullable()();

  TextColumn get description => text()();
  TextColumn get counterparty => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get paymentMethod => text().nullable()();
  TextColumn get referenceNo => text().nullable()();

  TextColumn get status => text()
      .map(const EnumNameConverter(BillStatus.values))
      .withDefault(const Constant('completed'))();

  TextColumn get rawData => text().nullable()();
  TextColumn get sourceFile => text().nullable()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Import Record Table ─────────────────────────────────

class ImportRecords extends Table {
  TextColumn get id => text().clientDefault(() => _uuid.v4())();
  TextColumn get source =>
      text().map(const EnumNameConverter(BillSource.values))();
  TextColumn get originalName => text()();
  TextColumn get storedPath => text()();
  IntColumn get fileSize => integer()();
  TextColumn get fileHash => text().nullable()();
  IntColumn get rowCount => integer()();
  IntColumn get importedCount => integer().withDefault(const Constant(0))();
  IntColumn get skippedCount => integer().withDefault(const Constant(0))();
  TextColumn get status =>
      text().map(const EnumNameConverter(ImportStatus.values))();
  TextColumn get errors => text().nullable()();
  DateTimeColumn get importedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get rolledBackAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Tag Table ────────────────────────────────────────────

class Tags extends Table {
  TextColumn get id => text().clientDefault(() => _uuid.v4())();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get parentId => text().nullable()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['UNIQUE(name)'];
}

// ─── Bill-Tag Junction ────────────────────────────────────

class BillTags extends Table {
  TextColumn get billId =>
      text().references(Bills, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {billId, tagId};
}

// ─── Asset Table ──────────────────────────────────────────

class Assets extends Table {
  TextColumn get id => text().clientDefault(() => _uuid.v4())();
  TextColumn get name => text()();
  TextColumn get type =>
      text().map(const EnumNameConverter(AssetType.values))();
  RealColumn get balance => real().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('CNY'))();
  TextColumn get institution => text().nullable()();
  TextColumn get accountNo => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Asset Snapshot Table ─────────────────────────────────

class AssetSnapshots extends Table {
  TextColumn get id => text().clientDefault(() => _uuid.v4())();
  TextColumn get assetId =>
      text().references(Assets, #id, onDelete: KeyAction.cascade)();
  RealColumn get balance => real()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get source =>
      text().map(const EnumNameConverter(SnapshotSource.values))();

  @override
  Set<Column> get primaryKey => {id};
}

// ─── Sync Queue Table ─────────────────────────────────────

class SyncQueue extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get syncTable => text().named('table_name')();
  TextColumn get recordId => text()();
  TextColumn get action => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

// ─── Database ─────────────────────────────────────────────

@DriftDatabase(
  tables: [
    Bills,
    ImportRecords,
    Tags,
    BillTags,
    Assets,
    AssetSnapshots,
    SyncQueue
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTest(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // Sync queue queries
  Future<List<SyncQueueData>> allSyncQueueItems() => select(syncQueue).get();

  Future<void> deleteSyncQueueItems(List<int> ids) async {
    await (delete(syncQueue)..where((t) => t.id.isIn(ids))).go();
  }

  Future<void> enqueueSync(
      String table, String recordId, String action, String payload) async {
    await into(syncQueue).insert(SyncQueueCompanion(
      syncTable: Value(table),
      recordId: Value(recordId),
      action: Value(action),
      payload: Value(payload),
    ));
  }

  Future<void> upsertSyncChange(
      String tableName, String recordId, String payload) async {
    await customStatement(
      'INSERT OR REPLACE INTO sync_queue (table_name, record_id, action, payload) '
      'VALUES (?, ?, ?, ?)',
      [tableName, recordId, 'upsert', payload],
    );
  }

  Future<void> deleteBySyncChange(String tableName, String recordId) async {
    if (tableName == 'bills') {
      await (delete(bills)..where((t) => t.id.equals(recordId))).go();
    } else if (tableName == 'assets') {
      await (delete(assets)..where((t) => t.id.equals(recordId))).go();
    } else if (tableName == 'tags') {
      await (delete(tags)..where((t) => t.id.equals(recordId))).go();
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'personal_billing.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
