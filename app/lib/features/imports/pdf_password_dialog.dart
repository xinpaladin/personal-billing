import 'package:flutter/material.dart';

Future<String?> promptPdfPassword(
  BuildContext context, {
  required bool wrongPassword,
}) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('输入 PDF 密码'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (wrongPassword) const Text('密码不正确'),
            TextField(
              controller: controller,
              obscureText: true,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('打开'),
          ),
        ],
      );
    },
  );
}