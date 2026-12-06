import 'package:riverpod/riverpod.dart';

import 'pdf_bill_parser.dart';
import 'pdf_opener.dart';
import 'pdf_password_store.dart';

final pdfOpenerProvider = Provider<PdfOpener>((ref) => PdfrxPdfOpener());
final pdfPasswordStoreProvider =
    Provider<PdfPasswordStore>((ref) => SecurePdfPasswordStore());
final pdfParserRegistryProvider =
    Provider<PdfParserRegistry>((ref) => PdfParserRegistry(const []));
