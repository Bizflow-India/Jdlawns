import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/lawn_service.dart';
import '../widgets/dual_delete_dialog.dart';
import '../widgets/expense_form_dialog.dart';
import 'booking_details_screen.dart';

/// Date-wise Lawn Expenses management screen with category/date filters and
/// add/edit/delete operations.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  ExpenseCategory? _selectedCategory;
  DateTime? _singleDateFilter;
  DateTimeRange? _dateRangeFilter;

  Future<void> _pickSingleDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _singleDateFilter ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _singleDateFilter = LawnService.normalizeDate(picked);
        _dateRangeFilter = null;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: _dateRangeFilter ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 14)),
            end: now.add(const Duration(days: 7)),
          ),
    );
    if (picked != null) {
      setState(() {
        _dateRangeFilter = picked;
        _singleDateFilter = null;
      });
    }
  }

  Future<void> _confirmDelete(BuildContext context, Expense expense) async {
    final state = AppScope.read(context);
    final strings = state.strings;
    final confirmed = await showDualDeleteConfirmation(
      context,
      title: strings.deleteExpenseTitle,
      message: strings.deleteExpenseConfirm,
      itemName: '${expense.title} (${strings.formatCurrency(expense.amount)})',
    );
    if (confirmed && context.mounted) {
      await state.deleteExpense(expense.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.expenseDeletedSuccess)),
        );
      }
    }
  }

  IconData _categoryIcon(ExpenseCategory cat) {
    switch (cat) {
      case ExpenseCategory.cleaning:
        return Icons.cleaning_services_rounded;
      case ExpenseCategory.generator:
        return Icons.local_gas_station_rounded;
      case ExpenseCategory.staff:
        return Icons.groups_rounded;
      case ExpenseCategory.decoration:
        return Icons.lightbulb_outline_rounded;
      case ExpenseCategory.electricity:
        return Icons.bolt_rounded;
      case ExpenseCategory.misc:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final filtered = state.expenses.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      if (_singleDateFilter != null &&
          !LawnService.isSameDate(e.date, _singleDateFilter!)) {
        return false;
      }
      if (_dateRangeFilter != null &&
          !LawnService.isInDateRange(
            e.date,
            startDate: _dateRangeFilter!.start,
            endDate: _dateRangeFilter!.end,
          )) {
        return false;
      }
      return true;
    }).toList();

    final totalAmount = filtered.fold(0.0, (sum, e) => sum + e.amount);

    // Group filtered expenses by date descending
    final groupedByDate = <DateTime, List<Expense>>{};
    for (final exp in filtered) {
      final d = LawnService.normalizeDate(exp.date);
      groupedByDate.putIfAbsent(d, () => []).add(exp);
    }
    final sortedDates = groupedByDate.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: RefreshIndicator(
            onRefresh: state.refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
              // Total Expenses Summary Header Card
              Card(
                color: const Color(0xFFFEF2F2),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.receipt_long_rounded,
                              color: Color(0xFFB91C1C),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.totalExpenses,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.red.shade900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                strings.formatCurrency(totalAmount),
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF991B1B),
                                ),
                              ),
                              Text(
                                strings.expenseItemsCount(filtered.length),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: () => showExpenseFormDialog(
                          context,
                          initialDate: _singleDateFilter ?? DateTime.now(),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB91C1C),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: Text(strings.addExpenseTitle),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Date Filter Bar
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilterChip(
                    selected:
                        _singleDateFilter == null && _dateRangeFilter == null,
                    label: Text(strings.all),
                    onSelected: (_) => setState(() {
                      _singleDateFilter = null;
                      _dateRangeFilter = null;
                    }),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      _singleDateFilter != null
                          ? strings.formatDate(_singleDateFilter!)
                          : strings.pickDate,
                    ),
                    onPressed: _pickSingleDate,
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.date_range_rounded, size: 16),
                    label: Text(
                      _dateRangeFilter != null
                          ? '${strings.formatDateShort(_dateRangeFilter!.start)} – ${strings.formatDateShort(_dateRangeFilter!.end)}'
                          : strings.selectRange,
                    ),
                    onPressed: _pickDateRange,
                  ),
                  if (_singleDateFilter != null ||
                      _dateRangeFilter != null ||
                      _selectedCategory != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _singleDateFilter = null;
                        _dateRangeFilter = null;
                        _selectedCategory = null;
                      }),
                      child: Text(strings.clear),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Category Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: _selectedCategory == null,
                        label: Text(strings.all),
                        onSelected: (_) =>
                            setState(() => _selectedCategory = null),
                      ),
                    ),
                    ...ExpenseCategory.values.map(
                      (cat) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          selected: _selectedCategory == cat,
                          avatar: Icon(_categoryIcon(cat), size: 16),
                          label: Text(strings.expenseCategoryLabel(cat)),
                          onSelected: (_) => setState(() {
                            _selectedCategory =
                                _selectedCategory == cat ? null : cat;
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (sortedDates.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_outlined,
                          size: 44,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          strings.noExpensesFound,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...sortedDates.map((date) {
                  final items = groupedByDate[date]!;
                  final dayTotal = items.fold(0.0, (s, e) => s + e.amount);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${strings.formatDateWithWeekday(date)} (${strings.formatRelativeTag(date)})',
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: Colors.grey.shade800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                strings.formatCurrency(dayTotal),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...items.map((exp) {
                          final linkedBooking = state.findBookingById(
                            exp.linkedBookingId,
                          );
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  CircleAvatar(
                                    backgroundColor: const Color(0xFFFEE2E2),
                                    child: Icon(
                                      _categoryIcon(exp.category),
                                      size: 20,
                                      color: const Color(0xFFB91C1C),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          exp.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          children: [
                                            Text(
                                              '${strings.expenseCategoryLabel(exp.category)} • ${strings.paymentModeLabel(exp.paymentMode)}',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (linkedBooking != null) ...[
                                          const SizedBox(height: 6),
                                          InkWell(
                                            onTap: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      BookingDetailsScreen(
                                                        bookingId:
                                                            linkedBooking.id,
                                                      ),
                                                ),
                                              );
                                            },
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: theme.colorScheme
                                                    .primaryContainer
                                                    .withAlpha(110),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.link_rounded,
                                                    size: 13,
                                                    color: theme
                                                        .colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      '${linkedBooking.customerName} (${strings.slotShortLabel(linkedBooking.slot)})',
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: theme.colorScheme
                                                            .primary,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (exp.notes.isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            exp.notes,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        strings.formatCurrency(exp.amount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: Color(0xFFB91C1C),
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: strings.edit,
                                            visualDensity:
                                                VisualDensity.compact,
                                            iconSize: 18,
                                            onPressed: () =>
                                                showExpenseFormDialog(
                                                  context,
                                                  existingExpense: exp,
                                                ),
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: strings.delete,
                                            visualDensity:
                                                VisualDensity.compact,
                                            iconSize: 18,
                                            onPressed: () =>
                                                _confirmDelete(context, exp),
                                            icon: Icon(
                                              Icons.delete_outline,
                                              color: theme.colorScheme.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  );
                }),
              if (state.hasMoreExpenses)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: state.isLoadingMoreExpenses
                        ? null
                        : state.loadMoreExpenses,
                    icon: state.isLoadingMoreExpenses
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.expand_more_rounded),
                    label: Text(strings.loadMoreRecords),
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    ),
    );
  }
}
