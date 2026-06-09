import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:personal_billing/app.dart';

void main() {
  testWidgets('app scaffold renders dashboard without database', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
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
                        child: Scaffold(
                          body: Center(child: Text('概览 Dashboard')),
                        ),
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

    await tester.pumpAndSettle();
    expect(find.text('概览 Dashboard'), findsOneWidget);
  });
}
