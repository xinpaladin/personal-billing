import 'package:flutter/material.dart';

Future<String?> promptPdfPassword(
  BuildContext context, {
  required bool wrongPassword,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) {
      return _PdfPasswordDialog(wrongPassword: wrongPassword);
    },
  );
}

class _PdfPasswordDialog extends StatefulWidget {
  const _PdfPasswordDialog({required this.wrongPassword});

  final bool wrongPassword;

  @override
  State<_PdfPasswordDialog> createState() => _PdfPasswordDialogState();
}

class _PdfPasswordDialogState extends State<_PdfPasswordDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('输入 PDF 密码'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.wrongPassword) const Text('密码不正确'),
          TextField(
            controller: _controller,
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
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('打开'),
        ),
      ],
    );
  }
}
