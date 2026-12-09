import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';

/// Opens a clean modal dialog to add or edit a lawn [Expense].
Future<void> showExpenseFormDialog(
  BuildContext context, {
  Expense? existingExpense,
  DateTime? initialDate,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _ExpenseFormDialog(
      existingExpense: existingExpense,
      initialDate: initialDate,
    ),
  );
}

class _ExpenseFormDialog extends StatefulWidget {
  const _ExpenseFormDialog({
    this.existingExpense,
    this.initialDate,
  });

  final Expense? existingExpense;
  final DateTime? initialDate;

  @override
  State<_ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<_ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _date;
  late ExpenseCategory _category;
  late PaymentMode _paymentMode;
  String? _linkedBookingId;
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;

  bool _isSaving = false;

  bool get _isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingExpense;
    _date = existing?.date ?? widget.initialDate ?? DateTime.now();
    _category = existing?.category ?? ExpenseCategory.cleaning;
    _paymentMode = existing?.paymentMode ?? PaymentMode.cash;
    _linkedBookingId = existing?.linkedBookingId;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final state = AppScope.read(context);
    final strings = state.strings;
    final amount = double.parse(_amountController.text.trim());

    final expense = Expense(
      id: widget.existingExpense?.id ??
          'exp_${DateTime.now().microsecondsSinceEpoch}',
      date: _date,
      category: _category,
      title: _titleController.text.trim(),
      amount: amount,
      paymentMode: _paymentMode,
      linkedBookingId: _linkedBookingId,
      notes: widget.existingExpense?.notes ?? '',
    );

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await state.updateExpense(expense);
      } else {
        await state.addExpense(expense);
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.expenseSavedSuccess)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.error,
          content: Text('${strings.operationFailedPrefix} $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final activeBookings = state.bookings.where((b) => b.isActive).toList();
    final validLinkedId = activeBookings.any((b) => b.id == _linkedBookingId)
        ? _linkedBookingId
        : null;

    return AlertDialog(
      title: Text(
        _isEditing ? strings.editExpenseTitle : strings.addExpenseTitle,
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Date picker field
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: strings.date,
                      prefixIcon: const Icon(Icons.calendar_today_rounded),
                    ),
                    child: Text(strings.formatDateWithWeekday(_date)),
                  ),
                ),
                const SizedBox(height: 12),

                // Category dropdown
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.expenseCategoryLabelTitle,
                    prefixIcon: const Icon(Icons.category_outlined),
                  ),
                  items: ExpenseCategory.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            strings.expenseCategoryLabel(c),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),

                // Title / Description
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: strings.expenseTitleLabel,
                    hintText: strings.expenseTitleHint,
                    prefixIcon: const Icon(Icons.description_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? strings.errorRequired : null,
                ),
                const SizedBox(height: 12),

                // Amount & Payment Mode
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: strings.expenseAmountLabel,
                          prefixText: '₹ ',
                        ),
                        validator: (v) {
                          final parsed = double.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed <= 0) {
                            return strings.errorInvalidAmount;
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<PaymentMode>(
                        initialValue: _paymentMode,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.paymentModeTitle,
                        ),
                        items: PaymentMode.values
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(
                                  strings.paymentModeLabel(m),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _paymentMode = value);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Optional Linked Booking dropdown
                DropdownButtonFormField<String?>(
                  initialValue: validLinkedId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.linkedBookingLabel,
                    prefixIcon: const Icon(Icons.link_rounded),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        strings.generalLawnExpense,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ...activeBookings.map(
                      (b) => DropdownMenuItem<String?>(
                        value: b.id,
                        child: Text(
                          '${strings.formatDateShort(b.date)} • ${b.customerName} (${strings.slotShortLabel(b.slot)})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _linkedBookingId = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(_isEditing ? strings.update : strings.save),
        ),
      ],
    );
  }
}
