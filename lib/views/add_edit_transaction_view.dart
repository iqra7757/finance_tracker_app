import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../controllers/finance_controller.dart';
import '../controllers/transaction_form_controller.dart';
import '../models/transaction_model.dart';

class AddEditTransactionView extends StatelessWidget {
  final TransactionModel? transaction;

  const AddEditTransactionView({super.key, this.transaction});

  @override
  Widget build(BuildContext context) {
    final formCtrl = Get.put(TransactionFormController());
    formCtrl.initForm(existing: transaction);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          formCtrl.isEditing ? 'Edit Transaction' : 'Add Transaction',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: formCtrl.formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Obx(
                () => SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'expense',
                      label: Text('Expense'),
                      icon: Icon(Icons.arrow_upward),
                    ),
                    ButtonSegment(
                      value: 'income',
                      label: Text('Income'),
                      icon: Icon(Icons.arrow_downward),
                    ),
                  ],
                  selected: {formCtrl.selectedType.value},
                  onSelectionChanged: (selection) {
                    formCtrl.selectedType.value = selection.first;
                  },
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: formCtrl.titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  hintText: 'e.g., Hostel Mess, Freelance, Bus Fare',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter a title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: formCtrl.amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Amount (PKR)',
                  hintText: 'e.g., 500',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final parsed = double.tryParse(val?.trim() ?? '');
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Obx(
                () => DropdownButtonFormField<String>(
                  initialValue: formCtrl.selectedCategory.value,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: FinanceController.categories
                      .map(
                        (cat) => DropdownMenuItem(value: cat, child: Text(cat)),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) formCtrl.selectedCategory.value = val;
                  },
                ),
              ),
              const SizedBox(height: 14),
              Obx(
                () => ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: Colors.grey.shade400),
                  ),
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Date'),
                  subtitle: Text(
                    DateFormat('dd MMM yyyy')
                        .format(formCtrl.selectedDate.value),
                  ),
                  onTap: () => formCtrl.pickDate(context),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: formCtrl.noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              Obx(
                () => FilledButton(
                  onPressed: formCtrl.isSaving.value
                      ? null
                      : formCtrl.saveTransaction,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: formCtrl.isSaving.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          formCtrl.isEditing
                              ? 'Update Transaction'
                              : 'Save Transaction',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
