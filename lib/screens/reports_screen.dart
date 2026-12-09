import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/lawn_service.dart';
import '../widgets/summary_metric_card.dart';
import 'booking_details_screen.dart';

enum _ReportPreset { allTime, thisMonth, next30Days, singleDate, customRange }

/// Date-wise and date-range financial reports screen with KPI totals,
/// expense category breakdown, and responsive breakdown table/cards.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _ReportPreset _preset = _ReportPreset.allTime;
  DateTime? _singleDate;
  DateTimeRange? _customRange;

  (DateTime?, DateTime?) _resolveRange() {
    final now = LawnService.normalizeDate(DateTime.now());
    switch (_preset) {
      case _ReportPreset.allTime:
        return (null, null);
      case _ReportPreset.thisMonth:
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0);
        return (start, end);
      case _ReportPreset.next30Days:
        return (now, now.add(const Duration(days: 30)));
      case _ReportPreset.singleDate:
        final d = _singleDate ?? now;
        return (d, d);
      case _ReportPreset.customRange:
        return (_customRange?.start, _customRange?.end);
    }
  }

  Future<void> _pickSingleDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _singleDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _singleDate = LawnService.normalizeDate(picked);
        _preset = _ReportPreset.singleDate;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: _customRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 15)),
            end: now.add(const Duration(days: 15)),
          ),
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _preset = _ReportPreset.customRange;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);

    final (startDate, endDate) = _resolveRange();
    final summary = state.getSummary(startDate: startDate, endDate: endDate);
    final breakdowns = state.getDateBreakdowns(
      startDate: startDate,
      endDate: endDate,
    );
    final expensesByCat = state.getExpenseByCategory(
      startDate: startDate,
      endDate: endDate,
    );

    final collectionPercent = summary.totalBookingValue <= 0
        ? 0.0
        : (summary.totalPaid / summary.totalBookingValue).clamp(0.0, 1.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1160),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Period Filter Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.filterPeriodLabel,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (startDate != null && endDate != null)
                          Flexible(
                            child: Text(
                              '${strings.formatDate(startDate)} – ${strings.formatDate(endDate)}',
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          selected: _preset == _ReportPreset.allTime,
                          label: Text(strings.presetAllTime),
                          onSelected: (_) => setState(
                            () => _preset = _ReportPreset.allTime,
                          ),
                        ),
                        ChoiceChip(
                          selected: _preset == _ReportPreset.thisMonth,
                          label: Text(strings.presetThisMonth),
                          onSelected: (_) => setState(
                            () => _preset = _ReportPreset.thisMonth,
                          ),
                        ),
                        ChoiceChip(
                          selected: _preset == _ReportPreset.next30Days,
                          label: Text(strings.presetNext30Days),
                          onSelected: (_) => setState(
                            () => _preset = _ReportPreset.next30Days,
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                          ),
                          backgroundColor: _preset == _ReportPreset.singleDate
                              ? theme.colorScheme.primaryContainer
                              : null,
                          label: Text(
                            _preset == _ReportPreset.singleDate &&
                                    _singleDate != null
                                ? strings.formatDate(_singleDate!)
                                : strings.pickDate,
                          ),
                          onPressed: _pickSingleDate,
                        ),
                        ActionChip(
                          avatar: const Icon(
                            Icons.date_range_rounded,
                            size: 16,
                          ),
                          backgroundColor: _preset == _ReportPreset.customRange
                              ? theme.colorScheme.primaryContainer
                              : null,
                          label: Text(
                            _preset == _ReportPreset.customRange &&
                                    _customRange != null
                                ? '${strings.formatDateShort(_customRange!.start)} – ${strings.formatDateShort(_customRange!.end)}'
                                : strings.presetCustom,
                          ),
                          onPressed: _pickDateRange,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Financial KPI Grid
            FinancialSummaryGrid(summary: summary),

            const SizedBox(height: 14),

            // Collection Rate + Category Expenses
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 780;
                final collectionCard = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              strings.collectionRateLabel,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${(collectionPercent * 100).round()}%',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.paidFg,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: collectionPercent,
                            minHeight: 10,
                            backgroundColor: Colors.grey.shade200,
                            color: AppTheme.paidFg,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  '${strings.paidLabel}: ${strings.formatCurrency(summary.totalPaid)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.paidFg,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  '${strings.remainingLabel}: ${strings.formatCurrency(summary.totalRemaining)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.pendingFg,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );

                final categoryCard = Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.expenseBreakdownTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (expensesByCat.isEmpty)
                          Text(
                            strings.noExpensesFound,
                            style: TextStyle(color: Colors.grey.shade600),
                          )
                        else
                          ...expensesByCat.entries.map((entry) {
                            final ratio = summary.totalExpenses <= 0
                                ? 0.0
                                : (entry.value / summary.totalExpenses)
                                      .clamp(0.0, 1.0);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        strings.expenseCategoryLabel(entry.key),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        strings.formatCurrency(entry.value),
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      backgroundColor: Colors.grey.shade200,
                                      color: const Color(0xFFB91C1C),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: collectionCard),
                      const SizedBox(width: 12),
                      Expanded(child: categoryCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    collectionCard,
                    const SizedBox(height: 12),
                    categoryCard,
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            Text(
              strings.dateWiseBreakdownTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),

            if (breakdowns.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Text(
                      strings.noReportData,
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 860) {
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStatePropertyAll(
                            theme.colorScheme.surfaceContainerHighest
                                .withAlpha(120),
                          ),
                          columns: [
                            DataColumn(label: Text(strings.colDate)),
                            DataColumn(label: Text(strings.colDay)),
                            DataColumn(label: Text(strings.colNight)),
                            DataColumn(
                              numeric: true,
                              label: Text(strings.colRevenue),
                            ),
                            DataColumn(
                              numeric: true,
                              label: Text(strings.colPaid),
                            ),
                            DataColumn(
                              numeric: true,
                              label: Text(strings.colRemaining),
                            ),
                            DataColumn(
                              numeric: true,
                              label: Text(strings.colExpenses),
                            ),
                            DataColumn(
                              numeric: true,
                              label: Text(strings.colNet),
                            ),
                          ],
                          rows: breakdowns.map((row) {
                            return DataRow(
                              cells: [
                                DataCell(Text(strings.formatDate(row.date))),
                                DataCell(
                                  _SlotTableCell(
                                    booking: row.dayBooking,
                                    openText: strings.openSlotText,
                                  ),
                                ),
                                DataCell(
                                  _SlotTableCell(
                                    booking: row.nightBooking,
                                    openText: strings.openSlotText,
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    strings.formatCurrency(row.totalRevenue),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    strings.formatCurrency(row.totalPaid),
                                    style: const TextStyle(
                                      color: AppTheme.paidFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    strings.formatCurrency(row.totalRemaining),
                                    style: TextStyle(
                                      color: row.totalRemaining > 0
                                          ? AppTheme.pendingFg
                                          : AppTheme.paidFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    strings.formatCurrency(row.totalExpenses),
                                    style: const TextStyle(
                                      color: Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    strings.formatCurrency(row.netBalance),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: row.netBalance >= 0
                                          ? AppTheme.fullDayFg
                                          : const Color(0xFFB91C1C),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: breakdowns
                        .map((row) => _MobileDateBreakdownCard(row: row))
                        .toList(),
                  );
                },
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SlotTableCell extends StatelessWidget {
  const _SlotTableCell({required this.booking, required this.openText});

  final Booking? booking;
  final String openText;

  @override
  Widget build(BuildContext context) {
    if (booking == null) {
      return Text(openText, style: TextStyle(color: Colors.grey.shade500));
    }
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BookingDetailsScreen(bookingId: booking!.id),
          ),
        );
      },
      child: Text(
        booking!.customerName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.primary,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }
}

class _MobileDateBreakdownCard extends StatelessWidget {
  const _MobileDateBreakdownCard({required this.row});

  final DateBreakdown row;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.formatDateWithWeekday(row.date),
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${strings.colNet}: ${strings.formatCurrency(row.netBalance)}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: row.netBalance >= 0
                        ? AppTheme.fullDayFg
                        : const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _MiniSlotChip(
                  label: strings.dayShort,
                  booking: row.dayBooking,
                  bg: AppTheme.daySlotBg,
                  fg: AppTheme.daySlotFg,
                ),
                _MiniSlotChip(
                  label: strings.nightShort,
                  booking: row.nightBooking,
                  bg: AppTheme.nightSlotBg,
                  fg: AppTheme.nightSlotFg,
                ),
              ],
            ),
            const Divider(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MiniMetric(
                    label: strings.colRevenue,
                    value: strings.formatCurrency(row.totalRevenue),
                    color: const Color(0xFF1F2937),
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: strings.colPaid,
                    value: strings.formatCurrency(row.totalPaid),
                    color: AppTheme.paidFg,
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: strings.colRemaining,
                    value: strings.formatCurrency(row.totalRemaining),
                    color: row.totalRemaining > 0
                        ? AppTheme.pendingFg
                        : AppTheme.paidFg,
                  ),
                ),
                Expanded(
                  child: _MiniMetric(
                    label: strings.colExpenses,
                    value: strings.formatCurrency(row.totalExpenses),
                    color: const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniSlotChip extends StatelessWidget {
  const _MiniSlotChip({
    required this.label,
    required this.booking,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Booking? booking;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final strings = AppScope.of(context).strings;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: booking != null ? bg : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        booking != null
            ? '$label: ${booking!.customerName}'
            : '$label: ${strings.openSlotText}',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: booking != null ? fg : Colors.grey.shade600,
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
