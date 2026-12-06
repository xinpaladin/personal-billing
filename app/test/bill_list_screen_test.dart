import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/data/providers/database_provider.dart';
import 'package:personal_billing/data/providers/merge_providers.dart';
import 'package:personal_billing/domain/merge/merge_detector.dart';
import 'package:personal_billing/features/bills/bill_list_screen.dart';

void main() {
  testWidgets('empty bill list points to import and has no add button',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allBillsProvider.overrideWith(
            (ref) => Stream.value(const <UnifiedBill>[]),
          ),
          mergeCandidatesProvider.overrideWith(
            (ref) => const AsyncValue.data(<MergeCandidate>[]),
          ),
        ],
        child: const MaterialApp(home: BillListScreen()),
      ),
    );

    await tester.pump();

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byTooltip('导入账单'), findsNothing);
    expect(find.text('暂无账单记录\n请到「导入」页选择账单文件'), findsOneWidget);
  });
}
