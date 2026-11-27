import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';
import '../../core/constants.dart';

// ─── All assets ───────────────────────────────────────────

final allAssetsProvider = StreamProvider<List<Asset>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.assets).watch().map((rows) =>
      rows.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt)));
});

final activeAssetsProvider = StreamProvider<List<Asset>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.assets)..where((a) => a.isActive.equals(true)))
      .watch()
      .map((rows) => rows.toList());
});

// ─── Asset by ID ──────────────────────────────────────────

final assetByIdProvider = StreamProvider.family<Asset?, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.assets)..where((a) => a.id.equals(id)))
      .watch()
      .map((rows) => rows.isEmpty ? null : rows.first);
});

// ─── Asset CRUD ───────────────────────────────────────────

final createAssetProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return ({
    required String name,
    required AssetType type,
    double balance = 0,
    String? institution,
    String? notes,
  }) async {
    final row = await db.into(db.assets).insertReturning(AssetsCompanion(
          name: drift.Value(name),
          type: drift.Value(type),
          balance: drift.Value(balance),
          institution: drift.Value.absentIfNull(institution),
          notes: drift.Value.absentIfNull(notes),
        ));
    return row.id;
  };
});

final updateAssetProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (
    String id, {
    String? name,
    double? balance,
    String? institution,
    bool? isActive,
    String? notes,
  }) {
    return (db.update(db.assets)..where((a) => a.id.equals(id)))
        .write(AssetsCompanion(
      name: name != null ? drift.Value(name) : const drift.Value.absent(),
      balance:
          balance != null ? drift.Value(balance) : const drift.Value.absent(),
      institution: institution != null
          ? drift.Value(institution)
          : const drift.Value.absent(),
      isActive:
          isActive != null ? drift.Value(isActive) : const drift.Value.absent(),
      notes: notes != null ? drift.Value(notes) : const drift.Value.absent(),
    ));
  };
});

final deleteAssetProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String id) =>
      (db.delete(db.assets)..where((a) => a.id.equals(id))).go();
});

// ─── Snapshots ────────────────────────────────────────────

final snapshotsForAssetProvider =
    StreamProvider.family<List<AssetSnapshot>, String>((ref, assetId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.assetSnapshots)
        ..where((s) => s.assetId.equals(assetId))
        ..orderBy([(s) => drift.OrderingTerm.desc(s.recordedAt)]))
      .watch()
      .map((rows) => rows.toList());
});

final recordSnapshotProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String assetId, double balance) {
    return db.into(db.assetSnapshots).insert(AssetSnapshotsCompanion(
          assetId: drift.Value(assetId),
          balance: drift.Value(balance),
          recordedAt: drift.Value(DateTime.now()),
          source: drift.Value(SnapshotSource.manual),
        ));
  };
});

// ─── Net worth ────────────────────────────────────────────

final netWorthProvider = StreamProvider<double>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.assets)..where((a) => a.isActive.equals(true)))
      .watch()
      .map((list) => list.fold<double>(0, (sum, a) => sum + a.balance));
});
