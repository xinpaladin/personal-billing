import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/database/database.dart';
import 'package:personal_billing/data/providers/database_provider.dart';
import 'package:personal_billing/data/providers/import_providers.dart';
import 'package:riverpod/src/framework.dart' show UnmountedRefException;

void main() {
  test('reparse reads PDF providers before the import row await', () async {
    final db = AppDatabase.forTest(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });

    const importId = 'pdf-reparse-1';
    await db.into(db.importRecords).insert(ImportRecordsCompanion.insert(
          id: const Value(importId),
          source: BillSource.alipay,
          originalName: 'missing.pdf',
          storedPath: '/tmp/personal-billing-missing.pdf',
          fileSize: 1,
          rowCount: 0,
          status: ImportStatus.done,
        ));

    final reparse = container.read(reparseImportProvider);
    await Future<void>.delayed(Duration.zero);

    await expectLater(
      reparse(
        importId,
        promptPdfPassword: ({required wrongPassword}) async => null,
      ),
      throwsA(isNot(isA<UnmountedRefException>())),
    );
  });
}
