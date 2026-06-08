import '../database/database.dart';
import '../../core/constants.dart';

abstract class AssetRepository {
  Stream<List<Asset>> watchAll();
  Stream<List<Asset>> watchActive();
  Stream<Asset?> watchById(String id);
  Stream<List<AssetSnapshot>> watchSnapshots(String assetId);
  Future<void> insert({
    required String name,
    required AssetType type,
    double balance = 0,
    String? institution,
    String? notes,
  });
  Future<void> update(String id, {
    String? name,
    double? balance,
    String? institution,
    bool? isActive,
    String? notes,
  });
  Future<void> delete(String id);
  Future<void> recordSnapshot(String assetId, double balance);
}

class DriftAssetRepository implements AssetRepository {
  final AppDatabase _db;
  const DriftAssetRepository(this._db);

  @override
  Stream<List<Asset>> watchAll() => _db.select(_db.assets).watch();

  @override
  Stream<List<Asset>> watchActive() =>
      (_db.select(_db.assets)..where((a) => a.isActive.equals(true))).watch();

  @override
  Stream<Asset?> watchById(String id) =>
      (_db.select(_db.assets)..where((a) => a.id.equals(id)))
          .watch()
          .map((rows) => rows.isEmpty ? null : rows.first);

  @override
  Stream<List<AssetSnapshot>> watchSnapshots(String assetId) =>
      (_db.select(_db.assetSnapshots)
            ..where((s) => s.assetId.equals(assetId))
            ..orderBy([(s) => OrderingTerm.desc(s.recordedAt)]))
          .watch();

  @override
  Future<void> insert({
    required String name,
    required AssetType type,
    double balance = 0,
    String? institution,
    String? notes,
  }) async {
    await _db.into(_db.assets).insert(AssetsCompanion(
      name: Value(name),
      type: Value(type.name),
      balance: Value(balance),
      institution: Value.absentIfNull(institution),
      notes: Value.absentIfNull(notes),
    ));
  }

  @override
  Future<void> update(String id, {
    String? name,
    double? balance,
    String? institution,
    bool? isActive,
    String? notes,
    bool clearInstitution = false,
    bool clearNotes = false,
  }) async {
    await (_db.update(_db.assets)..where((a) => a.id.equals(id)))
        .write(AssetsCompanion(
      name: name != null ? Value(name) : const Value.absent(),
      balance: balance != null ? Value(balance) : const Value.absent(),
      institution: clearInstitution
          ? const Value(null)
          : institution != null
              ? Value(institution)
              : const Value.absent(),
      isActive: isActive != null ? Value(isActive) : const Value.absent(),
      notes: clearNotes
          ? const Value(null)
          : notes != null
              ? Value(notes)
              : const Value.absent(),
      updatedAt: Value(DateTime.now()),
    ));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.assets)..where((a) => a.id.equals(id))).go();
  }

  @override
  Future<void> recordSnapshot(String assetId, double balance) async {
    await _db.transaction(() async {
      await _db.into(_db.assetSnapshots).insert(AssetSnapshotsCompanion(
        assetId: Value(assetId),
        balance: Value(balance),
        recordedAt: Value(DateTime.now()),
        source: Value(SnapshotSource.manual.name),
      ));
      await (_db.update(_db.assets)..where((a) => a.id.equals(assetId)))
          .write(AssetsCompanion(
        balance: Value(balance),
        updatedAt: Value(DateTime.now()),
      ));
    });
  }
}
