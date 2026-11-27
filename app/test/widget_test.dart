import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_billing/app.dart';
import 'package:personal_billing/data/providers/asset_providers.dart';
import 'package:personal_billing/data/providers/dashboard_filter_provider.dart';
import 'package:personal_billing/data/providers/dashboard_providers.dart';
import 'package:personal_billing/data/providers/tag_providers.dart';
import 'package:personal_billing/features/dashboard/dashboard_screen.dart';

void main() {
  testWidgets('app scaffold renders dashboard without database',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardPeriodSummaryProvider
              .overrideWith((ref) => Stream.value(const PeriodSummary())),
          dashboardMonthlyBarsProvider
              .overrideWith((ref) => Stream.value(const [])),
          dashboardExpenseByTagProvider
              .overrideWith((ref) => Stream.value(const [])),
          dashboardNetWorthTrendProvider
              .overrideWith((ref) => Stream.value(const [])),
          allTagsProvider.overrideWith((ref) => Stream.value([])),
          dashboardFiltersProvider.overrideWith(_FixedFiltersNotifier.new),
          netWorthProvider.overrideWith((ref) => Stream.value(0.0)),
          routerProvider.overrideWith((ref) {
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
                  ],
                ),
              ],
            );
          }),
        ],
        child: const PersonalBillingApp(),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.descendant(
        of: find.byType(DashboardScreen),
        matching: find.text('概览'),
      ),
      findsOneWidget,
    );
  });
}

class _FixedFiltersNotifier extends DashboardFiltersNotifier {
  @override
  DashboardFilters build() => const DashboardFilters();
}
