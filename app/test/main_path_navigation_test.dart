import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_billing/app.dart';

void main() {
  testWidgets('router opens on dashboard and omits deferred paths',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final router = container.read(routerProvider);

    expect(router.routeInformationProvider.value.uri.path, '/dashboard');

    final paths = collectPaths(router.configuration.routes);
    expect(
      paths,
      containsAll(const [
        '/dashboard',
        '/bills',
        '/bills/edit',
        '/bills/merge',
        '/imports',
        '/imports/:id',
        '/settings',
        '/settings/tags',
        '/settings/tags/new',
        '/settings/tags/rule',
      ]),
    );
    expect(paths, isNot(contains('/assets')));
    expect(paths, isNot(contains('/bills/new')));
    expect(paths, isNot(contains('/settings/login')));
    expect(paths, isNot(contains('/settings/sync')));
    expect(paths, isNot(contains('/tags')));
    expect(paths, isNot(contains('/settings/imports')));
  });

  testWidgets('bottom navigation shows the four main-path entries',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/dashboard',
      routes: [
        ShellRoute(
          builder: (context, state, child) => AppScaffold(child: child),
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const SizedBox.shrink(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));

    expect(find.text('概览'), findsOneWidget);
    expect(find.text('账单'), findsOneWidget);
    expect(find.text('导入'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('资产'), findsNothing);
    expect(find.text('标签'), findsNothing);
  });
}

List<String> collectPaths(List<RouteBase> routes, [String prefix = '']) {
  final paths = <String>[];
  for (final route in routes) {
    if (route is GoRoute) {
      final path =
          route.path.startsWith('/') ? route.path : '$prefix/${route.path}';
      paths.add(path);
      paths.addAll(collectPaths(route.routes, path));
    } else if (route is ShellRoute) {
      paths.addAll(collectPaths(route.routes, prefix));
    }
  }
  return paths;
}
