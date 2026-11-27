import 'package:riverpod/riverpod.dart';

import '../repositories/asset_repository.dart';
import '../repositories/bill_repository.dart';
import 'database_provider.dart';

final billRepositoryProvider = Provider<BillRepository>((ref) {
  return DriftBillRepository(ref.watch(databaseProvider));
});

final assetRepositoryProvider = Provider<AssetRepository>((ref) {
  return DriftAssetRepository(ref.watch(databaseProvider));
});
