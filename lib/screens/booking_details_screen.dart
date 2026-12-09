import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../widgets/badges.dart';
import '../widgets/dual_delete_dialog.dart';
import '../widgets/extra_item_form_dialog.dart';
import '../widgets/extra_item_row.dart';
import 'add_booking_screen.dart';
import 'booking_invoice_screen.dart';

/// Detailed view of a single booking showing customer info, status controls,
/// payment summary, payment history, and a dialog to record new advances.
class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({super.key, required this.bookingId});

  final String bookingId;

  Future<void> _showPaymentDialog(
    BuildContext context,
    Booking booking, {
    AdvancePayment? existing,
    int? editIndex,
  }) async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    var mode = existing?.mode ?? PaymentMode.upi;
    var paymentDate = existing?.date ?? DateTime.now();
    var isSavingPayment = false;
    final isEditing = existing != null;

    final state = AppScope.read(context);
    final strings = state.strings;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(
              isEditing ? strings.editPaymentTitle : strings.recordPaymentAction,
            ),
            content: SizedBox(
              width: 420,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isEditing && booking.remainingAmount > 0)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () {
                              amountController.text =
                                  booking.remainingAmount.toStringAsFixed(0);
                            },
                            icon: const Icon(Icons.done_all_rounded, size: 16),
                            label: Text(
                              '${strings.fillRemainingBalance} (${strings.formatCurrency(booking.remainingAmount)})',
                            ),
                          ),
                        ),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: strings.paymentAmount,
                          prefixText: '₹ ',
                          prefixIcon: const Icon(Icons.currency_rupee_rounded),
                        ),
                        validator: (v) {
                          final val = double.tryParse(v?.trim() ?? '');
                          if (val == null || val <= 0) {
                            return strings.errorInvalidAmount;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: paymentDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setDialogState(() => paymentDate = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: strings.paymentDate,
                            prefixIcon: const Icon(Icons.calendar_today_rounded),
                          ),
                          child: Text(strings.formatDate(paymentDate)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<PaymentMode>(
                        initialValue: mode,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: strings.paymentModeTitle,
                          prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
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
                        onChanged: (val) {
                          if (val != null) setDialogState(() => mode = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSavingPayment
                    ? null
                    : () => Navigator.of(ctx).pop(),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: isSavingPayment
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setDialogState(() => isSavingPayment = true);
                        try {
                          final amount = double.parse(
                            amountController.text.trim(),
                          );
                          final payment = AdvancePayment(
                            id: existing?.id ??
                                'adv_${DateTime.now().microsecondsSinceEpoch}',
                            amount: amount,
                            date: paymentDate,
                            mode: mode,
                            note: existing?.note ?? '',
                          );
                          if (isEditing &&
                              editIndex != null &&
                              editIndex >= 0 &&
                              editIndex < booking.advances.length) {
                            final updatedAdvances =
                                List<AdvancePayment>.from(booking.advances);
                            updatedAdvances[editIndex] = payment;
                            await state.updateBooking(
                              booking.copyWith(advances: updatedAdvances),
                            );
                          } else {
                            await state.addAdvancePayment(booking.id, payment);
                          }
                          if (!ctx.mounted) return;
                          Navigator.of(ctx).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEditing
                                    ? strings.paymentUpdatedSuccess
                                    : strings.paymentRecordedSuccess,
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                              content: Text(
                                '${strings.operationFailedPrefix} $e',
                              ),
                            ),
                          );
                        } finally {
                          if (ctx.mounted) {
                            setDialogState(() => isSavingPayment = false);
                          }
                        }
                      },
                child: Text(strings.save),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmDeletePayment(
    BuildContext context,
    Booking booking,
    int index,
  ) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final adv = booking.advances[index];
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.deletePaymentTitle,
      message: strings.deletePaymentConfirm,
      itemName:
          '${strings.formatCurrency(adv.amount)} (${strings.formatDate(adv.date)})',
    );
    if (!confirmed || !context.mounted) return;

    final updatedAdvances = List<AdvancePayment>.from(booking.advances)
      ..removeAt(index);
    await state.updateBooking(booking.copyWith(advances: updatedAdvances));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.paymentDeletedSuccess)),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context, Booking booking) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.deleteBookingTitle,
      message: strings.deleteBookingConfirm,
      itemName:
          '${booking.customerName} (${strings.formatDate(booking.date)})',
    );

    if (confirmed && context.mounted) {
      await state.deleteBooking(booking.id);
      if (context.mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
    Booking booking,
    BookingStatus newStatus,
  ) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    try {
      await state.updateBookingStatus(booking.id, newStatus);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.statusUpdated)),
        );
      }
    } on SlotConflictException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.error,
            content: Text(
              strings.slotConflictDescription(
                e.conflictingBooking.customerName,
                booking.slot,
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _persistExtraItems(
    BuildContext context,
    Booking booking,
    List<BookingExtraItem> updatedItems,
  ) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final messenger = ScaffoldMessenger.of(context);
    final errorColor = Theme.of(context).colorScheme.error;

    final base = booking.baseAmount;
    final extraSum = updatedItems.fold<double>(0.0, (sum, e) => sum + e.total);
    final newTotal = base + booking.foodChargesTotal + extraSum;
    if (newTotal < booking.paidAmount) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorColor,
          content: Text(strings.errorAmountBelowPaid),
        ),
      );
      return;
    }

    try {
      await state.updateBooking(
        booking.copyWith(
          baseAmount: base,
          extraItems: updatedItems,
          totalAmount: newTotal,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: errorColor,
          content: Text('${strings.operationFailedPrefix} $e'),
        ),
      );
    }
  }

  Future<void> _showExtraItemDialog(
    BuildContext context,
    Booking booking, {
    BookingExtraItem? existing,
    int? editIndex,
  }) async {
    final newItem = await showExtraItemFormDialog(context, existing: existing);
    if (newItem == null || !context.mounted) return;

    final updatedItems = List<BookingExtraItem>.from(booking.extraItems);
    if (editIndex != null &&
        editIndex >= 0 &&
        editIndex < updatedItems.length) {
      updatedItems[editIndex] = newItem;
    } else {
      updatedItems.add(newItem);
    }
    await _persistExtraItems(context, booking, updatedItems);
  }

  Future<void> _adjustExtraItemQty(
    BuildContext context,
    Booking booking,
    int index,
    double delta,
  ) async {
    final updatedItems = List<BookingExtraItem>.from(booking.extraItems);
    final current = updatedItems[index];
    final nextQty = current.quantity + delta;
    if (nextQty <= 0) return;
    updatedItems[index] = current.copyWith(quantity: nextQty);
    await _persistExtraItems(context, booking, updatedItems);
  }

  Future<void> _removeExtraItem(
    BuildContext context,
    Booking booking,
    int index,
  ) async {
    final strings = AppScope.read(context).strings;
    final item = booking.extraItems[index];
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.delete,
      message: strings.confirmPermanentDeleteMessage,
      itemName: item.content,
    );
    if (!confirmed || !context.mounted) return;

    final updatedItems = List<BookingExtraItem>.from(booking.extraItems)
      ..removeAt(index);
    await _persistExtraItems(context, booking, updatedItems);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final booking = state.findBookingById(bookingId);

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.bookingDetails)),
        body: Center(child: Text(strings.noBookingsFound)),
      );
    }

    final linkedExpenses = state.expenses
        .where((e) => e.linkedBookingId == booking.id)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.bookingDetails),
        actions: [
          const LanguageToggleButton(),
          IconButton(
            tooltip: strings.viewBillInvoice,
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BookingInvoiceScreen(bookingId: booking.id),
                ),
              );
            },
          ),
          IconButton(
            tooltip: strings.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddBookingScreen(existingBooking: booking),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete') {
                _confirmDelete(context, booking);
              } else if (value.startsWith('status_')) {
                final status = BookingStatus.values.byName(
                  value.replaceFirst('status_', ''),
                );
                _changeStatus(context, booking, status);
              }
            },
            itemBuilder: (ctx) => [
              for (final s in BookingStatus.values)
                PopupMenuItem(
                  value: 'status_${s.name}',
                  child: Row(
                    children: [
                      Icon(
                        booking.status == s
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(strings.bookingStatusLabel(s)),
                    ],
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      strings.delete,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          SlotBadge(slot: booking.slot),
                          StatusBadge(status: booking.status),
                          PaymentStatusBadge(booking: booking),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        booking.customerName,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_month_rounded,
                                size: 17,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '${strings.formatDateWithWeekday(booking.date)} (${strings.formatRelativeTag(booking.date)})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.celebration_outlined,
                                size: 17,
                                color: theme.colorScheme.secondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                strings.eventTypeLabel(booking.eventType),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Payment Summary + Action
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        strings.paymentSummaryTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _PaymentBox(
                              label: strings.totalLabel,
                              amount: strings.formatCurrency(
                                booking.totalAmount,
                              ),
                              color: const Color(0xFF1F2937),
                              bgColor: const Color(0xFFF3F4F6),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PaymentBox(
                              label: strings.paidLabel,
                              amount: strings.formatCurrency(booking.paidAmount),
                              color: AppTheme.paidFg,
                              bgColor: AppTheme.paidBg,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PaymentBox(
                              label: strings.remainingLabel,
                              amount: strings.formatCurrency(
                                booking.remainingAmount,
                              ),
                              color: booking.remainingAmount > 0
                                  ? AppTheme.pendingFg
                                  : AppTheme.paidFg,
                              bgColor: booking.remainingAmount > 0
                                  ? AppTheme.pendingBg
                                  : AppTheme.paidBg,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: booking.paymentProgress,
                          minHeight: 8,
                          backgroundColor: Colors.grey.shade200,
                          color: booking.isFullyPaid
                              ? AppTheme.paidFg
                              : theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (booking.isActive)
                        FilledButton.icon(
                          onPressed: () => _showPaymentDialog(context, booking),
                          icon: const Icon(Icons.add_card_rounded),
                          label: Text(strings.recordPaymentAction),
                        ),
                      if (booking.isActive) const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BookingInvoiceScreen(bookingId: booking.id),
                            ),
                          );
                        },
                        icon: const Icon(Icons.receipt_long_rounded),
                        label: Text(strings.viewBillInvoice),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Extra Items / Charges Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              strings.extraChargesLabel,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                _showExtraItemDialog(context, booking),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: Text(strings.addExtraItem),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                strings.baseLawnRentLine,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            Text(
                              strings.formatCurrency(booking.baseAmount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (booking.bookingType == BookingType.package) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFBEB),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFFDE68A),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${strings.foodChargesLabel} (${booking.guestCount} × ${strings.formatCurrency(booking.perPlateRate)})',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    strings.formatCurrency(
                                      booking.foodChargesTotal,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                              if (booking.foodPackageDetails.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  booking.foodPackageDetails,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (booking.extraItems.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            strings.noExtraItemsHint,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        )
                      else ...[
                        const SizedBox(height: 8),
                        ...List.generate(booking.extraItems.length, (i) {
                          final item = booking.extraItems[i];
                          return ExtraItemRow(
                            item: item,
                            onIncrement: () =>
                                _adjustExtraItemQty(context, booking, i, 1),
                            onDecrement: item.quantity > 1
                                ? () => _adjustExtraItemQty(
                                      context,
                                      booking,
                                      i,
                                      -1,
                                    )
                                : null,
                            onEdit: () => _showExtraItemDialog(
                              context,
                              booking,
                              existing: item,
                              editIndex: i,
                            ),
                            onDelete: () =>
                                _removeExtraItem(context, booking, i),
                          );
                        }),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withAlpha(90),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                strings.extraChargesLabel,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                strings.formatCurrency(
                                  booking.extraChargesTotal,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Payment History List
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            strings.paymentHistoryTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${booking.advances.length}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (booking.advances.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            strings.noPaymentsRecorded,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        )
                      else
                        ...List.generate(booking.advances.length, (i) {
                          final adv = booking.advances[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppTheme.paidBg,
                                  child: const Icon(
                                    Icons.south_west_rounded,
                                    size: 18,
                                    color: AppTheme.paidFg,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${strings.formatDate(adv.date)} • ${strings.paymentModeLabel(adv.mode)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        strings.formatCurrency(adv.amount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: AppTheme.paidFg,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: strings.editPaymentTitle,
                                  onPressed: () => _showPaymentDialog(
                                    context,
                                    booking,
                                    existing: adv,
                                    editIndex: i,
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: theme.colorScheme.error,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  tooltip: strings.delete,
                                  onPressed: () => _confirmDeletePayment(
                                    context,
                                    booking,
                                    i,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Customer Information Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.customerInfo,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _InfoRow(
                        icon: Icons.phone_outlined,
                        label: strings.phoneLabel,
                        value: booking.phone,
                      ),
                      if (booking.alternatePhone.isNotEmpty)
                        _InfoRow(
                          icon: Icons.phone_forwarded_outlined,
                          label: strings.alternatePhoneLabel,
                          value: booking.alternatePhone,
                        ),
                      if (booking.address.isNotEmpty)
                        _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: strings.addressLabel,
                          value: booking.address,
                        ),
                    ],
                  ),
                ),
              ),

              if (linkedExpenses.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.expensesHeader,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...linkedExpenses.map(
                          (exp) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: const Icon(
                              Icons.receipt_long_outlined,
                              color: Color(0xFFB91C1C),
                            ),
                            title: Text(exp.title),
                            subtitle: Text(
                              '${strings.formatDate(exp.date)} • ${strings.expenseCategoryLabel(exp.category)}',
                            ),
                            trailing: Text(
                              strings.formatCurrency(exp.amount),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB91C1C),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentBox extends StatelessWidget {
  const _PaymentBox({
    required this.label,
    required this.amount,
    required this.color,
    required this.bgColor,
  });

  final String label;
  final String amount;
  final Color color;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color.withAlpha(210),
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              amount,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade600),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
