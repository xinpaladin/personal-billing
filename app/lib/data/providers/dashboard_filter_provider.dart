import 'package:riverpod/riverpod.dart';

enum DashboardRange {
  thisMonth,
  last3Months,
  thisYear,
}

class DashboardFilters {
  final DashboardRange range;
  /// When set, expense pie highlights this tag; others dimmed.
  final String? tagName;

  const DashboardFilters({
    this.range = DashboardRange.thisMonth,
    this.tagName,
  });

  DashboardFilters copyWith({
    DashboardRange? range,
    String? tagName,
    bool clearTag = false,
  }) {
    return DashboardFilters(
      range: range ?? this.range,
      tagName: clearTag ? null : (tagName ?? this.tagName),
    );
  }
}

class DashboardFiltersNotifier extends Notifier<DashboardFilters> {
  @override
  DashboardFilters build() => const DashboardFilters();

  void setRange(DashboardRange range) {
    state = state.copyWith(range: range);
  }

  void setTag(String? tagName) {
    state = state.copyWith(tagName: tagName, clearTag: tagName == null);
  }
}

final dashboardFiltersProvider =
    NotifierProvider<DashboardFiltersNotifier, DashboardFilters>(
  DashboardFiltersNotifier.new,
);

class DateRangeBounds {
  final DateTime start;
  final DateTime end;
  const DateRangeBounds(this.start, this.end);

  bool contains(DateTime dt) =>
      !dt.isBefore(start) && !dt.isAfter(end);
}

DateRangeBounds boundsForRange(DashboardRange range, [DateTime? now]) {
  final n = now ?? DateTime.now();
  switch (range) {
    case DashboardRange.thisMonth:
      return DateRangeBounds(
        DateTime(n.year, n.month, 1),
        DateTime(n.year, n.month + 1, 0, 23, 59, 59, 999),
      );
    case DashboardRange.last3Months:
      final startMonth = DateTime(n.year, n.month - 2, 1);
      return DateRangeBounds(
        startMonth,
        DateTime(n.year, n.month + 1, 0, 23, 59, 59, 999),
      );
    case DashboardRange.thisYear:
      return DateRangeBounds(
        DateTime(n.year, 1, 1),
        DateTime(n.year, 12, 31, 23, 59, 59, 999),
      );
  }
}

String monthKey(DateTime dt) => '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
