import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/bills/bill_list_screen.dart';
import 'features/bills/bill_form_screen.dart';
import 'features/bills/merge_review_screen.dart';
import 'features/tags/tag_list_screen.dart';
import 'features/tags/tag_form_screen.dart';
import 'features/tags/tag_rule_form_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/imports/import_history_screen.dart';
import 'features/imports/import_detail_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'data/models/unified_bill.dart';
import 'data/database/database.dart';
import 'domain/tagger/tag_engine.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppScaffold(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: DashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/bills',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BillListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'edit',
                pageBuilder: (context, state) => MaterialPage(
                  child: BillFormScreen(bill: state.extra as UnifiedBill?),
                ),
              ),
              GoRoute(
                path: 'merge',
                pageBuilder: (context, state) => const MaterialPage(
                  child: MergeReviewScreen(),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/imports',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: ImportHistoryScreen(),
            ),
            routes: [
              GoRoute(
                path: ':id',
                pageBuilder: (context, state) => MaterialPage(
                  child: ImportDetailScreen(
                    importId: state.pathParameters['id']!,
                  ),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
            routes: [
              GoRoute(
                path: 'tags',
                pageBuilder: (context, state) => const MaterialPage(
                  child: TagListScreen(),
                ),
                routes: [
                  GoRoute(
                    path: 'new',
                    pageBuilder: (context, state) => const MaterialPage(
                      child: TagFormScreen(),
                    ),
                  ),
                  GoRoute(
                    path: 'rule',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return MaterialPage(
                        child: TagRuleFormScreen(
                          tag: extra['tag'] as Tag,
                          existing: extra['existing'] as TagRule?,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class AppScaffold extends StatelessWidget {
  final Widget child;
  const AppScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateSelectedIndex(context),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.pie_chart), label: '概览'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: '账单'),
          NavigationDestination(icon: Icon(Icons.upload_file), label: '导入'),
          NavigationDestination(icon: Icon(Icons.settings), label: '设置'),
        ],
        onDestinationSelected: (index) {
          final routes = ['/dashboard', '/bills', '/imports', '/settings'];
          context.go(routes[index]);
        },
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    const routes = ['/dashboard', '/bills', '/imports', '/settings'];
    final index = routes.indexWhere(
      (route) => location == route || location.startsWith('$route/'),
    );
    return index < 0 ? 0 : index;
  }
}

class PersonalBillingApp extends ConsumerWidget {
  const PersonalBillingApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      routerConfig: router,
      title: 'Personal Billing',
      theme: _appTheme(Brightness.light),
      darkTheme: _appTheme(Brightness.dark),
      debugShowCheckedModeBanner: false,
    );
  }
}

ThemeData _appTheme(Brightness brightness) {
  return ThemeData(
    colorSchemeSeed: Colors.indigo,
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'LXGWNeoXiHeiPlus',
  );
}
