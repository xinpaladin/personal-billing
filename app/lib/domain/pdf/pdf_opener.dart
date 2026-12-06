import 'package:pdfrx/pdfrx.dart';

sealed class PdfOpenResult {
  const PdfOpenResult();
}

class PdfOpened extends PdfOpenResult {
  final String text;
  final bool encrypted;
  const PdfOpened(this.text, {required this.encrypted});
}

class PdfNeedsPassword extends PdfOpenResult {
  const PdfNeedsPassword();
}

class PdfWrongPassword extends PdfOpenResult {
  const PdfWrongPassword();
}

class PdfNoText extends PdfOpenResult {
  final bool encrypted;
  const PdfNoText({required this.encrypted});
}

abstract class PdfOpener {
  Future<PdfOpenResult> open(String filePath, {String? password});
}

class PdfrxPdfOpener implements PdfOpener {
  @override
  Future<PdfOpenResult> open(String filePath, {String? password}) async {
    final encrypted = password != null;
    var supplied = false;
    try {
      final document = await PdfDocument.openFile(
        filePath,
        firstAttemptByEmptyPassword: password == null,
        passwordProvider: password == null
            ? null
            : () async {
                if (supplied) return null;
                supplied = true;
                return password;
              },
      );
      try {
        final pages = <String>[];
        for (final page in document.pages) {
          final text = await page.loadText();
          pages.add(text?.fullText ?? '');
        }
        final body = pages.join('\f');
        if (body.trim().isEmpty) {
          return PdfNoText(encrypted: encrypted);
        }
        return PdfOpened(body, encrypted: encrypted);
      } finally {
        await document.dispose();
      }
    } on PdfPasswordException {
      if (password == null) return const PdfNeedsPassword();
      return const PdfWrongPassword();
    }
  }
}
