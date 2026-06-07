extension StringExt on String {
  String? get nullIfEmpty => isEmpty ? null : this;

  String get normalized => replaceAll(RegExp(r'[\s，。！？、]'), '').trim();
}

extension DateTimeExt on DateTime {
  String get isoDate => toIso8601String().split('T').first;

  DateTime get startOfDay => DateTime(year, month, day);

  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59, 999);

  bool isSameDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
