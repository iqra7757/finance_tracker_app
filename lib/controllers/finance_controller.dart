import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/db_helper.dart';
import '../models/transaction_model.dart';

class FinanceController extends GetxController {
  final DBHelper _dbHelper = DBHelper.instance;
  static const String _budgetsStorageKey = 'finance_tracker_category_budgets_v1';

  var transactions = <TransactionModel>[].obs;
  var budgets = <String, double>{}.obs;
  var isLoading = false.obs;
  var selectedCategory = 'All'.obs;
  var searchQuery = ''.obs;
  var errorMessage = ''.obs;
  var selectedMonth = DateTime(DateTime.now().year, DateTime.now().month).obs;

  static const List<String> categories = [
    'Food',
    'Travel',
    'Study',
    'Bills',
    'Shopping',
    'Salary',
    'Other',
  ];

  static const List<String> budgetCategories = [
    'Food',
    'Travel',
    'Study',
    'Bills',
    'Shopping',
    'Other',
  ];

  @override
  void onInit() {
    super.onInit();
    loadBudgets();
    fetchTransactions();
  }

  Future<void> loadBudgets() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_budgetsStorageKey);
      if (raw == null || raw.isEmpty) return;

      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = <String, double>{};
      decoded.forEach((key, value) {
        final limit = (value as num?)?.toDouble() ?? 0.0;
        if (limit > 0) {
          parsed[key] = limit;
        }
      });
      budgets.assignAll(parsed);
    } catch (e, stackTrace) {
      debugPrint('loadBudgets error: $e');
      debugPrint('$stackTrace');
    }
  }

  Future<void> _saveBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_budgetsStorageKey, jsonEncode(budgets));
  }

  Future<bool> setCategoryBudget(String category, double limit) async {
    errorMessage.value = '';
    try {
      if (limit <= 0) {
        budgets.remove(category);
      } else {
        budgets[category] = limit;
      }
      budgets.refresh();
      await _saveBudgets();
      return true;
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to save budget';
      debugPrint('setCategoryBudget error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  Future<void> clearCategoryBudget(String category) async {
    errorMessage.value = '';
    try {
      budgets.remove(category);
      budgets.refresh();
      await _saveBudgets();
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to clear budget';
      debugPrint('clearCategoryBudget error: $e');
      debugPrint('$stackTrace');
    }
  }

  void changeMonth(DateTime month) {
    selectedMonth.value = DateTime(month.year, month.month);
  }

  Future<void> fetchTransactions() async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final data = await _dbHelper.getTransactions();
      transactions.assignAll(data);
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to load transactions';
      debugPrint('fetchTransactions error: $e');
      debugPrint('$stackTrace');
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addTransaction(TransactionModel txn) async {
    errorMessage.value = '';
    try {
      await _dbHelper.insertTransaction(txn);
      await fetchTransactions();
      _notifyBudgetIfNeeded(txn);
      return true;
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to add transaction';
      debugPrint('addTransaction error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  Future<bool> editTransaction(TransactionModel txn) async {
    errorMessage.value = '';
    try {
      await _dbHelper.updateTransaction(txn);
      await fetchTransactions();
      _notifyBudgetIfNeeded(txn);
      return true;
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to update transaction';
      debugPrint('editTransaction error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  Future<bool> removeTransaction(TransactionModel txn) async {
    errorMessage.value = '';
    try {
      if (txn.id != null) {
        await _dbHelper.deleteTransaction(txn.id!);
        await fetchTransactions();
      }
      return true;
    } catch (e, stackTrace) {
      errorMessage.value = 'Failed to delete transaction';
      debugPrint('removeTransaction error: $e');
      debugPrint('$stackTrace');
      return false;
    }
  }

  void _notifyBudgetIfNeeded(TransactionModel txn) {
    if (!_isExpense(txn)) return;
    final limit = budgets[txn.category];
    if (limit == null || limit <= 0) return;

    final status = budgetStatus(txn.category);
    final spent = monthlySpentForCategory(txn.category);
    final percent = (budgetProgress(txn.category) * 100).toStringAsFixed(0);

    if (status == 'exceeded') {
      Get.snackbar(
        'Budget Exceeded',
        '${txn.category} spent PKR ${spent.toStringAsFixed(0)} of PKR ${limit.toStringAsFixed(0)} limit.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } else if (status == 'warning') {
      Get.snackbar(
        'Budget Warning',
        '${txn.category} has reached $percent% of its monthly budget.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  bool _isIncome(TransactionModel txn) =>
      txn.type.trim().toLowerCase() == 'income';

  bool _isExpense(TransactionModel txn) =>
      txn.type.trim().toLowerCase() == 'expense';

  DateTime? _tryParseDate(dynamic rawDate) {
    if (rawDate == null) return null;
    if (rawDate is DateTime) return rawDate;
    if (rawDate is! String) return null;

    final iso = DateTime.tryParse(rawDate);
    if (iso != null) return iso;

    for (final format in ['dd MMM yyyy', 'd MMM yyyy', 'yyyy-MM-dd']) {
      try {
        return DateFormat(format).parseStrict(rawDate.trim());
      } catch (_) {}
    }
    return null;
  }

  List<TransactionModel> get monthlyTransactions {
    final target = selectedMonth.value;
    return transactions.where((t) {
      final parsed = _tryParseDate(t.date);
      if (parsed == null) return true;
      return parsed.year == target.year && parsed.month == target.month;
    }).toList();
  }

  double get totalIncome => transactions
      .where(_isIncome)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get totalExpense => transactions
      .where(_isExpense)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get totalBalance => totalIncome - totalExpense;

  double get monthlyExpenseTotal => monthlyTransactions
      .where(_isExpense)
      .fold(0.0, (sum, item) => sum + item.amount);

  double get totalMonthlyBudget =>
      budgets.values.fold(0.0, (sum, limit) => sum + limit);

  double monthlySpentForCategory(String category) {
    return monthlyTransactions
        .where((t) => _isExpense(t) && t.category == category)
        .fold(0.0, (sum, item) => sum + item.amount);
  }

  double remainingBudgetForCategory(String category) {
    final limit = budgets[category];
    if (limit == null || limit <= 0) return 0.0;
    return limit - monthlySpentForCategory(category);
  }

  double budgetProgress(String category) {
    final limit = budgets[category];
    if (limit == null || limit <= 0) return 0.0;
    return monthlySpentForCategory(category) / limit;
  }

  String budgetStatus(String category) {
    final limit = budgets[category];
    if (limit == null || limit <= 0) return 'none';
    final ratio = budgetProgress(category);
    if (ratio >= 1.0) return 'exceeded';
    if (ratio >= 0.75) return 'warning';
    return 'safe';
  }

  List<String> get alertedCategories {
    return budgets.keys.where((cat) {
      final status = budgetStatus(cat);
      return status == 'warning' || status == 'exceeded';
    }).toList();
  }

  List<TransactionModel> get filteredTransactions {
    return transactions.where((t) {
      final matchesCategory =
          selectedCategory.value == 'All' ||
          t.category == selectedCategory.value;
      final query = searchQuery.value.trim().toLowerCase();
      final matchesQuery =
          query.isEmpty ||
          t.title.toLowerCase().contains(query) ||
          t.category.toLowerCase().contains(query) ||
          (t.note?.toLowerCase().contains(query) ?? false);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  Map<String, double> get expenseByCategory {
    final Map<String, double> map = {};
    for (final txn in transactions.where(_isExpense)) {
      map[txn.category] = (map[txn.category] ?? 0.0) + txn.amount;
    }
    return map;
  }

  Map<String, double> get monthlyExpenseByCategory {
    final Map<String, double> map = {};
    for (final txn in monthlyTransactions.where(_isExpense)) {
      map[txn.category] = (map[txn.category] ?? 0.0) + txn.amount;
    }
    return map;
  }
}