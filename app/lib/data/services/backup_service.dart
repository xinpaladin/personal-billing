import 'dart:convert';

import '../database/database.dart';

class BackupService {
  final AppDatabase _db;
  const BackupService(this._db);

  Future<Map<String, dynamic>> exportAll() async {
    final bills = await _db.select(_db.bills).get();
    final tags = await _db.select(_db.tags).get();
    final billTags = await _db.select(_db.billTags).get();
    final assets = await _db.select(_db.assets).get();
    final snapshots = await _db.select(_db.assetSnapshots).get();
    final imports = await _db.select(_db.importRecords).get();

    return {
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'bills': bills.map((r) => r.toJson()).toList(),
      'tags': tags.map((r) => r.toJson()).toList(),
      'bill_tags': billTags.map((r) => r.toJson()).toList(),
      'assets': assets.map((r) => r.toJson()).toList(),
      'asset_snapshots': snapshots.map((r) => r.toJson()).toList(),
      'import_records': imports.map((r) => r.toJson()).toList(),
    };
  }

  Future<String> exportToJsonString() async {
    final data = await exportAll();
    return const JsonEncoder.withIndent('  ').convert(data);
  }


  BackupPreview previewFromJsonString(String jsonStr) {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式无效');
    }
    final version = decoded['version'];
    if (version != 1) {
      throw FormatException('不支持的备份版本: $version');
    }

    final exportedAtRaw = decoded['exportedAt'] as String?;
    final exportedAt =
        exportedAtRaw != null ? DateTime.tryParse(exportedAtRaw) : null;

    return BackupPreview(
      exportedAt: exportedAt,
      bills: (decoded['bills'] as List<dynamic>? ?? []).length,
      tags: (decoded['tags'] as List<dynamic>? ?? []).length,
      assets: (decoded['assets'] as List<dynamic>? ?? []).length,
      imports: (decoded['import_records'] as List<dynamic>? ?? []).length,
    );
  }

  Future<BackupRestoreResult> restoreFromJsonString(String jsonStr) async {
    final dynamic decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('备份文件格式无效');
    }
    final version = decoded['version'];
    if (version != 1) {
      throw FormatException('不支持的备份版本: $version');
    }

    return _db.transaction(() async {
      await _db.delete(_db.billTags).go();
      await _db.delete(_db.bills).go();
      await _db.delete(_db.assetSnapshots).go();
      await _db.delete(_db.assets).go();
      await _db.delete(_db.tags).go();
      await _db.delete(_db.importRecords).go();
      await _db.delete(_db.syncQueue).go();

      final tags = (decoded['tags'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in tags) {
        await _db.into(_db.tags).insert(Tag.fromJson(row));
      }

      final bills = (decoded['bills'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in bills) {
        await _db.into(_db.bills).insert(Bill.fromJson(row));
      }

      final billTags = (decoded['bill_tags'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in billTags) {
        await _db.into(_db.billTags).insert(BillTag.fromJson(row));
      }

      final assets = (decoded['assets'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in assets) {
        await _db.into(_db.assets).insert(Asset.fromJson(row));
      }

      final snapshots = (decoded['asset_snapshots'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in snapshots) {
        await _db.into(_db.assetSnapshots).insert(AssetSnapshot.fromJson(row));
      }

      final imports = (decoded['import_records'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();
      for (final row in imports) {
        await _db.into(_db.importRecords).insert(ImportRecord.fromJson(row));
      }

      return BackupRestoreResult(
        bills: bills.length,
        tags: tags.length,
        assets: assets.length,
        imports: imports.length,
      );
    });
  }
}


class BackupPreview {
  final DateTime? exportedAt;
  final int bills;
  final int tags;
  final int assets;
  final int imports;

  const BackupPreview({
    this.exportedAt,
    required this.bills,
    required this.tags,
    required this.assets,
    required this.imports,
  });
}

class BackupRestoreResult {
  final int bills;
  final int tags;
  final int assets;
  final int imports;

  const BackupRestoreResult({
    required this.bills,
    required this.tags,
    required this.assets,
    required this.imports,
  });
}
