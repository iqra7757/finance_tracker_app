import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/finance_controller.dart';

class AnalyticsView extends StatelessWidget {
  const AnalyticsView({super.key});

  static const List<Color> _palette = [
    Colors.teal,
    Colors.orange,
    Colors.indigo,
    Colors.pink,
    Colors.amber,
    Colors.cyan,
    Colors.purple,
  ];

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FinanceController>();
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);

    return Obx(() {
      final dataMap = ctrl.expenseByCategory;
      final totalExp = ctrl.totalExpense;

      if (dataMap.isEmpty || totalExp <= 0) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.pie_chart_outline_rounded,
                  size: 48,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Add expenses to view category analytics',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      }

      final entries = dataMap.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final selectedMonth = ctrl.selectedMonth.value;
      final monthLabel = DateFormat('MMMM yyyy').format(selectedMonth);
      final monthlySpend = ctrl.monthlyExpenseTotal;
      final totalBudget = ctrl.totalMonthlyBudget;

      final now = DateTime.now();
      final daysInMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + 1,
        0,
      ).day;
      final elapsedDays =
          (selectedMonth.year == now.year && selectedMonth.month == now.month)
          ? now.day.clamp(1, daysInMonth)
          : daysInMonth;
      final dailyAvgSpend = monthlySpend / elapsedDays;

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MetricBlock(
                      label: '$monthLabel Spend',
                      value: formatter.format(monthlySpend),
                      subtext: totalBudget > 0
                          ? 'Budget: ${formatter.format(totalBudget)}'
                          : 'No monthly budget set',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MetricBlock(
                      label: 'Daily Avg ($monthLabel)',
                      value: formatter.format(dailyAvgSpend),
                      subtext: 'Across $elapsedDays active days',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Expense Breakdown by Category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Overall expense distribution across all recorded entries',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: SizedBox(
                height: 230,
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 42,
                    sections: List.generate(entries.length, (i) {
                      final entry = entries[i];
                      final pct = (entry.value / totalExp) * 100;
                      final color = _palette[i % _palette.length];
                      return PieChartSectionData(
                        value: entry.value,
                        color: color,
                        radius: 68,
                        title: '${pct.toStringAsFixed(0)}%',
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Category Details & Budget Status',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...List.generate(entries.length, (i) {
              final entry = entries[i];
              final color = _palette[i % _palette.length];
              final pct = (entry.value / totalExp) * 100;
              final limit = ctrl.budgets[entry.key];
              final status = ctrl.budgetStatus(entry.key);

              String subtitle = '${pct.toStringAsFixed(1)}% of total expense';
              if (limit != null && limit > 0) {
                final monthSpent = ctrl.monthlySpentForCategory(entry.key);
                subtitle =
                    '$subtitle • $monthLabel: ${formatter.format(monthSpent)} / ${formatter.format(limit)}';
              }

              Color? statusColor;
              String? statusLabel;
              if (status == 'exceeded') {
                statusColor = Colors.red.shade600;
                statusLabel = 'Over';
              } else if (status == 'warning') {
                statusColor = Colors.amber.shade800;
                statusLabel = '75%+';
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  leading: CircleAvatar(backgroundColor: color, radius: 11),
                  title: Row(
                    children: [
                      Text(
                        entry.key,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (statusLabel != null && statusColor != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  trailing: Text(
                    formatter.format(entry.value),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      );
    });
  }
}

class _MetricBlock extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;

  const _MetricBlock({
    required this.label,
    required this.value,
    required this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          subtext,
          style: TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}