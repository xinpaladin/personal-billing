class AppException implements Exception {
  final String message;
  final String? details;
  final Object? original;

  const AppException(this.message, {this.details, this.original});

  @override
  String toString() =>
      'AppException: $message${details != null ? ' ($details)' : ''}';
}

class ParseException extends AppException {
  final String fileName;

  ParseException(super.message, {required this.fileName, super.details});
}

class SyncException extends AppException {
  final int? statusCode;

  SyncException(super.message, {this.statusCode, super.details});
}

class DatabaseException extends AppException {
  DatabaseException(super.message, {super.details});
}
