import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'features/bills/bill_list_screen.dart';
import 'features/bills/bill_form_screen.dart';
import 'features/assets/asset_list_screen.dart';
import 'features/assets/asset_form_screen.dart';
import 'data/models/unified_bill.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/bills',
    routes: [
      ShellRoute(
        builder: (context, state, child) => AppScaffold(child: child),
        routes: [
          GoRoute(
            path: '/dashboard',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: Scaffold(body: Center(child: Text('概览 Dashboard'))),
            ),
          ),
          GoRoute(
            path: '/bills',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BillListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                pageBuilder: (context, state) => const MaterialPage(
                  child: BillFormScreen(),
                ),
              ),
              GoRoute(
                path: 'edit',
                pageBuilder: (context, state) => MaterialPage(
                  child: BillFormScreen(bill: state.extra as UnifiedBill?),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/assets',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: AssetListScreen(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                pageBuilder: (context, state) => const MaterialPage(
                  child: AssetFormScreen(),
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/tags',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: Scaffold(body: Center(child: Text('标签 Tags'))),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: Scaffold(body: Center(child: Text('设置 Settings'))),
            ),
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
          NavigationDestination(icon: Icon(Icons.account_balance), label: '资产'),
          NavigationDestination(icon: Icon(Icons.label), label: '标签'),
          NavigationDestination(icon: Icon(Icons.settings), label: '设置'),
        ],
        onDestinationSelected: (index) {
          final routes = ['/dashboard', '/bills', '/assets', '/tags', '/settings'];
          context.go(routes[index]);
        },
      ),
    );
  }

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    const routes = ['/dashboard', '/bills', '/assets', '/tags', '/settings'];
    return routes.indexOf(location).clamp(0, 4);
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
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.dark,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
