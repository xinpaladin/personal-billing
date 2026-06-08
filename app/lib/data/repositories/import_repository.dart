import '../database/database.dart';
import '../../core/constants.dart';

abstract class ImportRepository {
  Stream<List<ImportRecord>> watchAll();
  Stream<ImportRecord?> watchById(String id);
  Future<String> create({
    required BillSource source,
    required String originalName,
    required String storedPath,
    required int fileSize,
    String? fileHash,
  });
  Future<void> complete(String id,
      {required int imported, required int skipped, required int rowCount});
  Future<void> markFailed(String id, String? errorMessage);
  Future<void> rollback(String id);
}

class DriftImportRepository implements ImportRepository {
  final AppDatabase _db;
  const DriftImportRepository(this._db);

  @override
  Stream<List<ImportRecord>> watchAll() =>
      _db.select(_db.importRecords).watch().map((rows) => rows.toList()
        ..sort((a, b) => b.importedAt.compareTo(a.importedAt)));

  @override
  Stream<ImportRecord?> watchById(String id) =>
      (_db.select(_db.importRecords)..where((r) => r.id.equals(id)))
          .watch()
          .map((rows) => rows.isEmpty ? null : rows.first);

  @override
  Future<String> create({
    required BillSource source,
    required String originalName,
    required String storedPath,
    required int fileSize,
    String? fileHash,
  }) async {
    final idList = await _db.into(_db.importRecords).insertReturning(
      ImportRecordsCompanion(
        source: Value(source.name),
        originalName: Value(originalName),
        storedPath: Value(storedPath),
        fileSize: Value(fileSize),
        fileHash: Value.absentIfNull(fileHash),
        rowCount: const Value(0),
        importedCount: const Value(0),
        skippedCount: const Value(0),
        status: Value(ImportStatus.importing.name),
      ),
    );
    return idList.first.id;
  }

  @override
  Future<void> complete(String id,
      {required int imported,
      required int skipped,
      required int rowCount}) async {
    await (_db.update(_db.importRecords)..where((r) => r.id.equals(id)))
        .write(ImportRecordsCompanion(
      status: Value(ImportStatus.done.name),
      importedCount: Value(imported),
      skippedCount: Value(skipped),
      rowCount: Value(rowCount),
    ));
  }

  @override
  Future<void> markFailed(String id, String? errorMessage) async {
    await (_db.update(_db.importRecords)..where((r) => r.id.equals(id)))
        .write(ImportRecordsCompanion(
      status: Value(ImportStatus.partialFail.name),
      errors: Value.absentIfNull(errorMessage),
    ));
  }

  @override
  Future<void> rollback(String id) async {
    await _db.transaction(() async {
      await (_db.delete(_db.bills)..where((b) => b.importId.equals(id))).go();
      await (_db.update(_db.importRecords)..where((r) => r.id.equals(id)))
          .write(ImportRecordsCompanion(
        status: Value(ImportStatus.rolledBack.name),
      ));
    });
  }
}
