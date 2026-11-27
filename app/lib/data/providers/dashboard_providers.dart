import 'package:riverpod/riverpod.dart';

import '../../core/constants.dart';
import 'dashboard_filter_provider.dart';
import 'database_provider.dart';

class PeriodSummary {
  final double income;
  final double expense;
  final int billCount;

  const PeriodSummary({
    this.income = 0,
    this.expense = 0,
    this.billCount = 0,
  });

  double get balance => income - expense;
}

class TagExpenseSlice {
  final String name;
  final String? color;
  final double amount;

  const TagExpenseSlice({
    required this.name,
    this.color,
    required this.amount,
  });
}

class MonthlyBarPoint {
  final String label;
  final double income;
  final double expense;

  const MonthlyBarPoint({
    required this.label,
    required this.income,
    required this.expense,
  });
}

class NetWorthPoint {
  final DateTime month;
  final double total;

  const NetWorthPoint({required this.month, required this.total});
}

final dashboardPeriodSummaryProvider = StreamProvider<PeriodSummary>((ref) {
  final db = ref.watch(databaseProvider);
  final filters = ref.watch(dashboardFiltersProvider);
  final bounds = boundsForRange(filters.range);

  return db.select(db.bills).watch().map((rows) {
    var income = 0.0;
    var expense = 0.0;
    var count = 0;
    for (final row in rows) {
      if (!bounds.contains(row.transactionAt)) continue;
      count++;
      if (row.direction == BillDirection.income) {
        income += row.amount;
      } else if (row.direction == BillDirection.expense) {
        expense += row.amount;
      }
    }
    return PeriodSummary(income: income, expense: expense, billCount: count);
  });
});

final dashboardExpenseByTagProvider =
    StreamProvider<List<TagExpenseSlice>>((ref) {
  final db = ref.watch(databaseProvider);
  final filters = ref.watch(dashboardFiltersProvider);
  final bounds = boundsForRange(filters.range);

  return db.select(db.bills).watch().asyncMap((bills) async {
    final inRange = bills.where((b) =>
        bounds.contains(b.transactionAt) &&
        b.direction == BillDirection.expense);

    if (inRange.isEmpty) return <TagExpenseSlice>[];

    final billTags = await db.select(db.billTags).get();
    final tags = await db.select(db.tags).get();
    final tagById = {for (final t in tags) t.id: t};

    final amounts = <String, double>{};
    final colors = <String, String?>{};

    for (final bill in inRange) {
      final linked = billTags.where((bt) => bt.billId == bill.id).toList();
      if (filters.tagName != null) {
        final names = linked
            .map((bt) => tagById[bt.tagId]?.name)
            .whereType<String>()
            .toList();
        if (!names.contains(filters.tagName)) continue;
      }
      if (linked.isEmpty) {
        amounts['未分类'] = (amounts['未分类'] ?? 0) + bill.amount;
      } else {
        for (final bt in linked) {
          final tag = tagById[bt.tagId];
          final name = tag?.name ?? '未知';
          amounts[name] = (amounts[name] ?? 0) + bill.amount;
          if (tag?.color != null) colors[name] = tag!.color;
        }
      }
    }

    return amounts.entries
        .map((e) => TagExpenseSlice(
              name: e.key,
              color: colors[e.key],
              amount: e.value,
            ))
        .toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));
  });
});

final dashboardMonthlyBarsProvider =
    StreamProvider<List<MonthlyBarPoint>>((ref) {
  final db = ref.watch(databaseProvider);
  final filters = ref.watch(dashboardFiltersProvider);
  final bounds = boundsForRange(filters.range);

  return db.select(db.bills).watch().map((rows) {
    final byMonth = <String, MonthlyBarPoint>{};
    for (final row in rows) {
      if (!bounds.contains(row.transactionAt)) continue;
      final key = monthKey(row.transactionAt);
      final existing = byMonth[key];
      var income = existing?.income ?? 0.0;
      var expense = existing?.expense ?? 0.0;
      if (row.direction == BillDirection.income) {
        income += row.amount;
      } else if (row.direction == BillDirection.expense) {
        expense += row.amount;
      }
      byMonth[key] = MonthlyBarPoint(
        label: key,
        income: income,
        expense: expense,
      );
    }
    final keys = byMonth.keys.toList()..sort();
    return keys.map((k) => byMonth[k]!).toList();
  });
});

final dashboardNetWorthTrendProvider = StreamProvider<List<NetWorthPoint>>((ref) {
  final db = ref.watch(databaseProvider);
  final filters = ref.watch(dashboardFiltersProvider);
  final bounds = boundsForRange(filters.range);

  return db.select(db.assets).watch().asyncMap((assets) async {
    final active = assets.where((a) => a.isActive);
    if (active.isEmpty) return <NetWorthPoint>[];

    final snapshots = await db.select(db.assetSnapshots).get();
    snapshots.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    final months = <DateTime>[];
    var cursor = DateTime(bounds.start.year, bounds.start.month, 1);
    final endMonth = DateTime(bounds.end.year, bounds.end.month, 1);
    while (!cursor.isAfter(endMonth)) {
      months.add(cursor);
      cursor = DateTime(cursor.year, cursor.month + 1, 1);
    }

    return months.map((monthStart) {
      final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0, 23, 59, 59);
      var total = 0.0;
      for (final asset in active) {
        final assetSnaps = snapshots
            .where((s) =>
                s.assetId == asset.id && !s.recordedAt.isAfter(monthEnd))
            .toList();
        if (assetSnaps.isNotEmpty) {
          total += assetSnaps.last.balance;
        } else {
          total += asset.balance;
        }
      }
      return NetWorthPoint(month: monthStart, total: total);
    }).toList();
  });
});

// Legacy aliases for widget tests
final currentMonthSummaryProvider = dashboardPeriodSummaryProvider;
final currentMonthExpenseByTagProvider = dashboardExpenseByTagProvider;
