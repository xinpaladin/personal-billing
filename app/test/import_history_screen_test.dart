import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/database/database.dart';
import 'package:personal_billing/data/providers/import_providers.dart';
import 'package:personal_billing/features/imports/import_history_screen.dart';

void main() {
  testWidgets('import action stays available when history is empty',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allImportRecordsProvider.overrideWith(
            (ref) => Stream.value(const <ImportRecord>[]),
          ),
        ],
        child: const MaterialApp(home: ImportHistoryScreen()),
      ),
    );

    await tester.pump();

    expect(find.byTooltip('导入账单'), findsOneWidget);
    expect(find.text('暂无导入记录'), findsOneWidget);
  });

  testWidgets('history row opens /imports/:id', (tester) async {
    final record = ImportRecord(
      id: 'imp-1',
      source: BillSource.alipay,
      originalName: 'alipay.csv',
      storedPath: '/tmp/alipay.csv',
      fileSize: 12,
      rowCount: 1,
      importedCount: 1,
      skippedCount: 0,
      status: ImportStatus.done,
      importedAt: DateTime.utc(2026, 12, 1, 8),
    );
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const ImportHistoryScreen(),
        ),
        GoRoute(
          path: '/imports/:id',
          builder: (context, state) =>
              Text('detail-${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allImportRecordsProvider.overrideWith(
            (ref) => Stream.value([record]),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('alipay.csv'));
    await tester.pumpAndSettle();

    expect(find.text('detail-imp-1'), findsOneWidget);
  });
}
