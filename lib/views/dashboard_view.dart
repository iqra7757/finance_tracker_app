import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/finance_controller.dart';
import '../widgets/balance_card.dart';
import '../widgets/transaction_tile.dart';
import 'add_edit_transaction_view.dart';
import 'analytics_view.dart';
import 'history_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FinanceController>();

    final pages = [
      _HomeTab(ctrl: ctrl, onSeeAll: () => setState(() => _currentIndex = 1)),
      const HistoryView(),
      const AnalyticsView(),
    ];

    final titles = ['Finance Tracker', 'Transactions', 'Analytics'];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titles[_currentIndex],
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (_currentIndex == 0)
              Obx(
                () => Text(
                  DateFormat('MMMM yyyy').format(ctrl.selectedMonth.value),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
        actions: [
          if (_currentIndex == 0)
            IconButton(
              tooltip: 'Set Category Budgets',
              icon: const Icon(Icons.tune_rounded),
              onPressed: () => _openBudgetSheet(context, ctrl),
            ),
        ],
      ),
      body: pages[_currentIndex],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.to(() => const AddEditTransactionView()),
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Analytics',
          ),
        ],
      ),
    );
  }

  void _openBudgetSheet(BuildContext context, FinanceController ctrl) {
    final amountController = TextEditingController();
    String chosenCategory = FinanceController.budgetCategories.first;

    final existing = ctrl.budgets[chosenCategory];
    if (existing != null && existing > 0) {
      amountController.text = existing.toStringAsFixed(0);
    }

    Get.bottomSheet(
      StatefulBuilder(
        builder: (sheetContext, setModalState) {
          final colorScheme = Theme.of(sheetContext).colorScheme;

          return Container(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              MediaQuery.of(sheetContext).viewInsets.bottom + 24,
            ),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Monthly Category Budget',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: chosenCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: FinanceController.budgetCategories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    setModalState(() {
                      chosenCategory = val;
                      final currentLimit = ctrl.budgets[val];
                      amountController.text =
                          (currentLimit != null && currentLimit > 0)
                          ? currentLimit.toStringAsFixed(0)
                          : '';
                    });
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monthly Limit (PKR)',
                    hintText: 'e.g. 8000',
                    prefixText: 'PKR ',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    if (ctrl.budgets.containsKey(chosenCategory))
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await ctrl.clearCategoryBudget(chosenCategory);
                            Get.back();
                          },
                          child: const Text('Remove'),
                        ),
                      ),
                    if (ctrl.budgets.containsKey(chosenCategory))
                      const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final parsed = double.tryParse(
                            amountController.text.trim(),
                          );
                          if (parsed == null || parsed <= 0) {
                            Get.snackbar(
                              'Invalid Limit',
                              'Please enter a valid positive budget amount.',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                            return;
                          }
                          await ctrl.setCategoryBudget(chosenCategory, parsed);
                          Get.back();
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Save Budget'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      isScrollControlled: true,
    );
  }
}

class _HomeTab extends StatelessWidget {
  final FinanceController ctrl;
  final VoidCallback onSeeAll;

  const _HomeTab({required this.ctrl, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      if (ctrl.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      final recent = ctrl.monthlyTransactions.take(5).toList();
      final budgetEntries = ctrl.budgets.entries.toList();

      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        children: [
          _MonthSwitcherCard(ctrl: ctrl),
          const SizedBox(height: 12),
          BalanceCard(
            balance: ctrl.totalBalance,
            income: ctrl.totalIncome,
            expense: ctrl.totalExpense,
          ),
          const SizedBox(height: 14),
          _MonthlySnapshotRow(ctrl: ctrl),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Category Budgets',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: () {
                  final parentState = context
                      .findAncestorStateOfType<_DashboardViewState>();
                  parentState?._openBudgetSheet(context, ctrl);
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Set Limit'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (budgetEntries.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Set monthly limits for Food, Travel, Study, or Shopping to track alerts.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            ...budgetEntries.map(
              (entry) => _BudgetProgressCard(
                category: entry.key,
                limit: entry.value,
                spent: ctrl.monthlySpentForCategory(entry.key),
                progress: ctrl.budgetProgress(entry.key),
                status: ctrl.budgetStatus(entry.key),
                onTap: () {
                  final parentState = context
                      .findAncestorStateOfType<_DashboardViewState>();
                  parentState?._openBudgetSheet(context, ctrl);
                },
              ),
            ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Transactions',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              TextButton(onPressed: onSeeAll, child: const Text('See All')),
            ],
          ),
          const SizedBox(height: 6),
          if (recent.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: const Center(
                child: Text(
                  'No transactions for this month yet. Tap "+ Add" to start.',
                ),
              ),
            )
          else
            ...recent.map(
              (txn) => TransactionTile(
                transaction: txn,
                onTap: () =>
                    Get.to(() => AddEditTransactionView(transaction: txn)),
                onDelete: () => ctrl.removeTransaction(txn),
              ),
            ),
        ],
      );
    });
  }
}

class _MonthSwitcherCard extends StatelessWidget {
  final FinanceController ctrl;

  const _MonthSwitcherCard({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final month = ctrl.selectedMonth.value;
      final label = DateFormat('MMMM yyyy').format(month);

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_left),
              onPressed: () =>
                  ctrl.changeMonth(DateTime(month.year, month.month - 1)),
            ),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.chevron_right),
              onPressed: () =>
                  ctrl.changeMonth(DateTime(month.year, month.month + 1)),
            ),
          ],
        ),
      );
    });
  }
}

class _MonthlySnapshotRow extends StatelessWidget {
  final FinanceController ctrl;

  const _MonthlySnapshotRow({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Obx(() {
      final monthlySpend = ctrl.monthlyExpenseTotal;
      final totalBudget = ctrl.totalMonthlyBudget;
      final alertsCount = ctrl.alertedCategories.length;

      return Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Spend',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'PKR ${monthlySpend.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (totalBudget > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      'of PKR ${totalBudget.toStringAsFixed(0)} budget',
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: alertsCount > 0
                    ? Colors.amber.withValues(alpha: 0.14)
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: alertsCount > 0
                      ? Colors.amber.shade700
                      : colorScheme.outlineVariant,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget Alerts',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    alertsCount == 0
                        ? 'All On Track'
                        : '$alertsCount ${alertsCount == 1 ? 'Category' : 'Categories'}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: alertsCount > 0
                          ? Colors.amber.shade900
                          : Colors.teal.shade700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    alertsCount == 0
                        ? 'Within safe limits'
                        : '75%+ limit reached',
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _BudgetProgressCard extends StatelessWidget {
  final String category;
  final double limit;
  final double spent;
  final double progress;
  final String status;
  final VoidCallback onTap;

  const _BudgetProgressCard({
    required this.category,
    required this.limit,
    required this.spent,
    required this.progress,
    required this.status,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final clampedBar = progress.clamp(0.0, 1.0);
    final pctText = '${(progress * 100).toStringAsFixed(0)}%';

    Color barColor;
    String badgeText;
    if (status == 'exceeded') {
      barColor = Colors.red.shade600;
      badgeText = 'Exceeded';
    } else if (status == 'warning') {
      barColor = Colors.amber.shade700;
      badgeText = 'Warning';
    } else {
      barColor = Colors.teal.shade600;
      badgeText = 'Safe';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(
                        category,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: barColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: barColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    pctText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: barColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: clampedBar,
                  minHeight: 8,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Spent: PKR ${spent.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Limit: PKR ${limit.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}