import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/asset_providers.dart';
import '../../data/providers/dashboard_filter_provider.dart';
import '../../data/providers/dashboard_providers.dart';
import '../../data/providers/tag_providers.dart';
import '../tags/tag_utils.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(dashboardFiltersProvider);
    final filtersNotifier = ref.read(dashboardFiltersProvider.notifier);
    final summaryAsync = ref.watch(dashboardPeriodSummaryProvider);
    final barsAsync = ref.watch(dashboardMonthlyBarsProvider);
    final tagSlicesAsync = ref.watch(dashboardExpenseByTagProvider);
    final netWorthTrendAsync = ref.watch(dashboardNetWorthTrendProvider);
    final netWorthAsync = ref.watch(netWorthProvider);
    final allTagsAsync = ref.watch(allTagsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('概览'), centerTitle: true),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('本月'),
                selected: filters.range == DashboardRange.thisMonth,
                onSelected: (_) =>
                    filtersNotifier.setRange(DashboardRange.thisMonth),
              ),
              ChoiceChip(
                label: const Text('近3月'),
                selected: filters.range == DashboardRange.last3Months,
                onSelected: (_) =>
                    filtersNotifier.setRange(DashboardRange.last3Months),
              ),
              ChoiceChip(
                label: const Text('今年'),
                selected: filters.range == DashboardRange.thisYear,
                onSelected: (_) =>
                    filtersNotifier.setRange(DashboardRange.thisYear),
              ),
            ],
          ),
          const SizedBox(height: 12),
          summaryAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('加载失败: $e'),
            data: (s) => _SummaryCards(summary: s),
          ),
          const SizedBox(height: 16),
          Text('月度收支趋势', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          barsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('趋势加载失败: $e'),
            data: (points) {
              if (points.isEmpty) {
                return const SizedBox.shrink();
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    height: 180,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: _maxBarY(points),
                        barGroups: points.asMap().entries.map((e) {
                          final p = e.value;
                          return BarChartGroupData(
                            x: e.key,
                            barRods: [
                              BarChartRodData(
                                toY: p.income,
                                color: Colors.green,
                                width: 8,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              BarChartRodData(
                                toY: p.expense,
                                color: Colors.red,
                                width: 8,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ],
                          );
                        }).toList(),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (v, _) {
                                final i = v.toInt();
                                if (i < 0 || i >= points.length) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  _barMonthLabel(points[i].label),
                                  style: const TextStyle(fontSize: 10),
                                );
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Text('净资产趋势', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          netWorthTrendAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('净资产趋势加载失败: $e'),
            data: (points) {
              if (points.isEmpty) {
                return const SizedBox.shrink();
              }
              final maxY = points.fold<double>(
                0,
                (m, p) => p.total > m ? p.total : m,
              );
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    height: 160,
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: maxY > 0 ? maxY * 1.1 : 100,
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: points
                                .asMap()
                                .entries
                                .map((e) => FlSpot(
                                      e.key.toDouble(),
                                      e.value.total,
                                    ))
                                .toList(),
                            isCurved: true,
                            color: Theme.of(context).colorScheme.primary,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          netWorthAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (nw) => Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: const Text('净资产'),
                trailing: Text(
                  '¥ ${nw.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text('支出分类', style: Theme.of(context).textTheme.titleSmall),
              ),
              allTagsAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (tags) => DropdownButton<String?>(
                  value: filters.tagName,
                  hint: const Text('全部标签'),
                  underline: const SizedBox.shrink(),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('全部'),
                    ),
                    ...tags.map(
                      (t) => DropdownMenuItem<String?>(
                        value: t.name,
                        child: Text(t.name),
                      ),
                    ),
                  ],
                  onChanged: filtersNotifier.setTag,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          tagSlicesAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('图表加载失败: $e'),
            data: (slices) {
              if (slices.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('所选时段暂无支出数据')),
                  ),
                );
              }
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 36,
                            sections: _pieSections(slices),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...slices.take(6).map((s) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: _sliceColor(s, slices.indexOf(s)),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(child: Text(s.name)),
                                Text('¥${s.amount.toStringAsFixed(2)}'),
                              ],
                            ),
                          )),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _pieSections(List<TagExpenseSlice> slices) {
    final total = slices.fold(0.0, (s, e) => s + e.amount);
    if (total <= 0) return [];

    return List.generate(slices.length, (i) {
      final slice = slices[i];
      final pct = slice.amount / total * 100;
      return PieChartSectionData(
        value: slice.amount,
        title: pct >= 8 ? '${pct.toStringAsFixed(0)}%' : '',
        color: _sliceColor(slice, i),
        radius: 56,
        titleStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  Color _sliceColor(TagExpenseSlice slice, int index) {
    return parseTagColor(slice.color) ??
        _fallbackColors[index % _fallbackColors.length];
  }

  static const _fallbackColors = [
    Color(0xFF6366F1),
    Color(0xFF22C55E),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF64748B),
  ];
}

String _barMonthLabel(String monthKey) {
  final parts = monthKey.split('-');
  if (parts.length >= 2) {
    return '${parts[1]}月';
  }
  return monthKey;
}

double _maxBarY(List<MonthlyBarPoint> points) {
  var max = 0.0;
  for (final p in points) {
    if (p.income > max) max = p.income;
    if (p.expense > max) max = p.expense;
  }
  return max > 0 ? max * 1.2 : 100;
}

class _SummaryCards extends StatelessWidget {
  final PeriodSummary summary;
  const _SummaryCards({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: '收入',
            amount: summary.income,
            color: Colors.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: '支出',
            amount: summary.expense,
            color: Colors.red,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: '结余',
            amount: summary.balance,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;

  const _StatCard({
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              '¥${amount.toStringAsFixed(0)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
