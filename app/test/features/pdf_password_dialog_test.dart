import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/features/imports/pdf_password_dialog.dart';

void main() {
  testWidgets('wrong password copy and cancel return null', (tester) async {
    String? value = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              value = await promptPdfPassword(context, wrongPassword: true);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('输入 PDF 密码'), findsOneWidget);
    expect(find.text('密码不正确'), findsOneWidget);
    expect(find.text('打开'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(value, isNull);
  });

  testWidgets('open returns the field text', (tester) async {
    String? value = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              value = await promptPdfPassword(context, wrongPassword: false);
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'secret');
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(value, 'secret');
  });
}
