import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../models/transaction_model.dart';
import 'finance_controller.dart';

class TransactionFormController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final noteController = TextEditingController();

  var selectedType = 'expense'.obs; // 'income' or 'expense'
  var selectedCategory = FinanceController.categories.first.obs;
  var selectedDate = DateTime.now().obs;
  var isSaving = false.obs;

  int? editingId;
  bool get isEditing => editingId != null;

  void initForm({TransactionModel? existing}) {
    if (existing != null) {
      editingId = existing.id;
      titleController.text = existing.title;
      amountController.text = existing.amount.toString();
      noteController.text = existing.note ?? '';
      selectedType.value = existing.type;
      selectedCategory.value =
          FinanceController.categories.contains(existing.category)
          ? existing.category
          : 'Other';
      selectedDate.value = existing.date;
    } else {
      editingId = null;
      titleController.clear();
      amountController.clear();
      noteController.clear();
      selectedType.value = 'expense';
      selectedCategory.value = FinanceController.categories.first;
      selectedDate.value = DateTime.now();
    }
  }

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      selectedDate.value = picked;
    }
  }

  Future<void> saveTransaction() async {
    if (!(formKey.currentState?.validate() ?? false)) return;

    final parsedAmount = double.tryParse(amountController.text.trim());
    if (parsedAmount == null || parsedAmount <= 0) return;

    isSaving.value = true;
    try {
      final financeCtrl = Get.find<FinanceController>();
      final txn = TransactionModel(
        id: editingId,
        title: titleController.text.trim(),
        amount: parsedAmount,
        type: selectedType.value,
        category: selectedCategory.value,
        date: selectedDate.value,
        note: noteController.text.trim().isEmpty
            ? null
            : noteController.text.trim(),
      );

      if (isEditing) {
        await financeCtrl.editTransaction(txn);
      } else {
        await financeCtrl.addTransaction(txn);
      }

      Get.back();
      Get.snackbar(
        'Success',
        isEditing ? 'Transaction updated' : 'Transaction added',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
    super.onClose();
  }
}
