import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/lawn_service.dart';

/// Custom bilingual monthly calendar displaying Day / Night / Full-Day slot
/// occupancy markers on every date with zero external dependencies.
class LawnMonthCalendar extends StatefulWidget {
  const LawnMonthCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  @override
  State<LawnMonthCalendar> createState() => _LawnMonthCalendarState();
}

class _LawnMonthCalendarState extends State<LawnMonthCalendar> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
    );
  }

  @override
  void didUpdateWidget(covariant LawnMonthCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate.year != widget.selectedDate.year ||
        oldWidget.selectedDate.month != widget.selectedDate.month) {
      _visibleMonth = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
      );
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final today = LawnService.normalizeDate(DateTime.now());

    final firstDayOfMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    );
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    // Monday = 1 .. Sunday = 7 -> leading empty cells 0..6
    final leadingEmpty = firstDayOfMonth.weekday - 1;
    final totalCells = leadingEmpty + daysInMonth;
    final rowCount = (totalCells / 7).ceil();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Month switcher header
            Row(
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      strings.monthYear(_visibleMonth),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _visibleMonth = DateTime(today.year, today.month);
                    });
                    widget.onDateSelected(today);
                  },
                  child: Text(strings.today),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Weekday row
            Row(
              children: strings.weekdaysShort
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 6),

            // Calendar grid
            for (var row = 0; row < rowCount; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _buildDayCell(
                          index: row * 7 + col,
                          leadingEmpty: leadingEmpty,
                          daysInMonth: daysInMonth,
                          today: today,
                          state: state,
                          theme: theme,
                        ),
                      ),
                  ],
                ),
              ),

            const Divider(height: 16),

            // Slot legend
            Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _LegendDot(
                  color: AppTheme.daySlotBorder,
                  label: strings.daySlot,
                ),
                _LegendDot(
                  color: AppTheme.nightSlotBorder,
                  label: strings.nightSlot,
                ),
                _LegendDot(
                  color: AppTheme.fullDayFg,
                  label: strings.fullDay,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required int index,
    required int leadingEmpty,
    required int daysInMonth,
    required DateTime today,
    required AppState state,
    required ThemeData theme,
  }) {
    final dayNum = index - leadingEmpty + 1;
    if (dayNum < 1 || dayNum > daysInMonth) {
      return const SizedBox(height: 46);
    }

    final cellDate = DateTime(_visibleMonth.year, _visibleMonth.month, dayNum);
    final isSelected = LawnService.isSameDate(cellDate, widget.selectedDate);
    final isToday = LawnService.isSameDate(cellDate, today);
    final availability = state.getSlotAvailability(cellDate);

    final hasDay =
        availability == DateSlotAvailability.dayBooked ||
        availability == DateSlotAvailability.fullDayBooked;
    final hasNight =
        availability == DateSlotAvailability.nightBooked ||
        availability == DateSlotAvailability.fullDayBooked;
    final isFull = availability == DateSlotAvailability.fullDayBooked;

    Color? bgColor;
    if (isSelected) {
      bgColor = theme.colorScheme.primary;
    } else if (isFull) {
      bgColor = AppTheme.fullDayBg.withAlpha(140);
    } else if (hasDay) {
      bgColor = AppTheme.daySlotBg.withAlpha(120);
    } else if (hasNight) {
      bgColor = AppTheme.nightSlotBg.withAlpha(120);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => widget.onDateSelected(cellDate),
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: isToday && !isSelected
                ? Border.all(color: theme.colorScheme.primary, width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$dayNum',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected || isToday
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : const Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (hasDay)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.amber.shade200
                            : (isFull
                                  ? AppTheme.fullDayFg
                                  : AppTheme.daySlotBorder),
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (hasDay && hasNight) const SizedBox(width: 3),
                  if (hasNight)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.indigo.shade100
                            : (isFull
                                  ? AppTheme.fullDayFg
                                  : AppTheme.nightSlotBorder),
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (!hasDay && !hasNight) const SizedBox(height: 6),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: Colors.grey.shade700,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
