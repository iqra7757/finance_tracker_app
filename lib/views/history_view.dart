import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/finance_controller.dart';
import '../models/transaction_model.dart';
import '../widgets/transaction_tile.dart';
import 'add_edit_transaction_view.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedType = 'All'; // 'All', 'income', 'expense'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<FinanceController>();
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat.currency(symbol: 'PKR ', decimalDigits: 0);
    final filterCategories = ['All', ...FinanceController.categories];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Obx(
            () => TextField(
              controller: _searchController,
              onChanged: (val) => ctrl.searchQuery.value = val,
              decoration: InputDecoration(
                hintText: 'Search by title, category, or note...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: ctrl.searchQuery.value.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ctrl.searchQuery.value = '';
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                isDense: true,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            children: [
              _TypeFilterChip(
                label: 'All',
                selected: _selectedType == 'All',
                onTap: () => setState(() => _selectedType = 'All'),
              ),
              const SizedBox(width: 8),
              _TypeFilterChip(
                label: 'Income',
                selected: _selectedType == 'income',
                onTap: () => setState(() => _selectedType = 'income'),
              ),
              const SizedBox(width: 8),
              _TypeFilterChip(
                label: 'Expense',
                selected: _selectedType == 'expense',
                onTap: () => setState(() => _selectedType = 'expense'),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            scrollDirection: Axis.horizontal,
            itemCount: filterCategories.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = filterCategories[index];
              return Obx(
                () => ChoiceChip(
                  label: Text(cat),
                  selected: ctrl.selectedCategory.value == cat,
                  onSelected: (_) => ctrl.selectedCategory.value = cat,
                ),
              );
            },
          ),
        ),
        Expanded(
          child: Obx(() {
            final _ = ctrl.selectedCategory.value;
            final baseList = ctrl.filteredTransactions;
            final list = baseList.where((txn) {
              if (_selectedType == 'All') return true;
              return txn.type.trim().toLowerCase() ==
                  _selectedType.toLowerCase();
            }).toList();

            double periodIncome = 0;
            double periodExpense = 0;
            for (final txn in list) {
              if (txn.type.trim().toLowerCase() == 'income') {
                periodIncome += txn.amount;
              } else if (txn.type.trim().toLowerCase() == 'expense') {
                periodExpense += txn.amount;
              }
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${list.length} ${list.length == 1 ? 'entry' : 'entries'}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'In: ${formatter.format(periodIncome)}  •  Out: ${formatter.format(periodExpense)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('No matching transactions found'),
                              if (ctrl.selectedCategory.value != 'All' ||
                                  ctrl.searchQuery.value.isNotEmpty ||
                                  _selectedType != 'All') ...[
                                const SizedBox(height: 8),
                                TextButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    ctrl.searchQuery.value = '';
                                    ctrl.selectedCategory.value = 'All';
                                    setState(() => _selectedType = 'All');
                                  },
                                  child: const Text('Reset Filters'),
                                ),
                              ],
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                          itemCount: list.length,
                          itemBuilder: (context, index) {
                            final txn = list[index];
                            return Dismissible(
                              key: ValueKey(txn.id ?? '${txn.title}_$index'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                margin: const EdgeInsets.symmetric(vertical: 5),
                                padding: const EdgeInsets.only(right: 20),
                                alignment: Alignment.centerRight,
                                decoration: BoxDecoration(
                                  color: Colors.red.shade600,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                ),
                              ),
                              onDismissed: (_) async {
                                final deletedItem = txn;
                                await ctrl.removeTransaction(deletedItem);
                                Get.snackbar(
                                  'Deleted',
                                  'Removed "${deletedItem.title}"',
                                  snackPosition: SnackPosition.BOTTOM,
                                  mainButton: TextButton(
                                    onPressed: () async {
                                      final restored = TransactionModel(
                                        title: deletedItem.title,
                                        amount: deletedItem.amount,
                                        type: deletedItem.type,
                                        category: deletedItem.category,
                                        date: deletedItem.date,
                                        note: deletedItem.note,
                                      );
                                      await ctrl.addTransaction(restored);
                                    },
                                    child: const Text('Undo'),
                                  ),
                                );
                              },
                              child: TransactionTile(
                                transaction: txn,
                                onTap: () => Get.to(
                                  () => AddEditTransactionView(transaction: txn),
                                ),
                                onDelete: () => ctrl.removeTransaction(txn),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          }),
        ),
      ],
    );
  }
}

class _TypeFilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}