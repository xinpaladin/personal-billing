import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_billing/data/database/database.dart';
import 'package:personal_billing/data/providers/tag_providers.dart';
import 'package:personal_billing/domain/providers/tag_engine_provider.dart';
import 'package:personal_billing/domain/tagger/tag_engine.dart';
import 'package:personal_billing/features/settings/settings_screen.dart';
import 'package:personal_billing/features/tags/tag_list_screen.dart';

void main() {
  testWidgets('settings lists classification and backup only', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );

    expect(find.text('分类'), findsOneWidget);
    expect(find.text('导出备份'), findsOneWidget);
    expect(find.text('恢复备份'), findsOneWidget);
    expect(find.text('云同步'), findsNothing);
    expect(find.text('导入历史'), findsNothing);
  });

  testWidgets('new tag button opens /settings/tags/new', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const TagListScreen(),
        ),
        GoRoute(
          path: '/settings/tags/new',
          builder: (context, state) => const Text('new-tag'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTagsProvider.overrideWith((ref) => Stream.value(const <Tag>[])),
          tagUsageCountsProvider.overrideWith(
            (ref) => Stream.value(const <String, int>{}),
          ),
          tagEngineProvider.overrideWith(
            (ref) => TagEngine.createWithCustom(const []),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('new-tag'), findsOneWidget);
  });

  testWidgets('tag rule button opens /settings/tags/rule', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tag = Tag(
      id: 'tag-1',
      name: '餐饮',
      isSystem: false,
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const TagListScreen(),
        ),
        GoRoute(
          path: '/settings/tags/rule',
          builder: (context, state) => const Text('tag-rule'),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          allTagsProvider.overrideWith((ref) => Stream.value([tag])),
          tagUsageCountsProvider.overrideWith(
            (ref) => Stream.value(const <String, int>{}),
          ),
          tagEngineProvider.overrideWith(
            (ref) => TagEngine.createWithCustom(const []),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('餐饮'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('编辑自动规则'));
    await tester.pumpAndSettle();

    expect(find.text('tag-rule'), findsOneWidget);
  });
}
