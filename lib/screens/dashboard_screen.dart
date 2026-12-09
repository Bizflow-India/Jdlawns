import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/lawn_service.dart';
import '../widgets/badges.dart';
import '../widgets/booking_card.dart';
import '../widgets/expense_form_dialog.dart';
import 'add_booking_screen.dart';
import 'booking_details_screen.dart';
import 'enquiries_screen.dart';
import 'staff_attendance_screen.dart';

/// Mobile-first Dashboard / Home screen featuring a gradient financial hero
/// card, 4 quick-action tiles, selected-date Day/Night slot availability,
/// and upcoming bookings.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _selectedDateScopeOnly = false;

  Future<void> _pickDate(AppState state) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      state.setSelectedDate(picked);
    }
  }

  void _openNewBooking(
    BuildContext context, {
    required DateTime date,
    BookingSlot? slot,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddBookingScreen(
          initialDate: date,
          initialSlot: slot,
        ),
      ),
    );
  }

  void _openBookingDetails(BuildContext context, Booking booking) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailsScreen(bookingId: booking.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final selectedDate = state.selectedDate;
    final today = LawnService.normalizeDate(DateTime.now());

    final dayBooking = state.getBookingForDateAndSlot(
      selectedDate,
      BookingSlot.day,
    );
    final nightBooking = state.getBookingForDateAndSlot(
      selectedDate,
      BookingSlot.night,
    );
    final availability = state.getSlotAvailability(selectedDate);

    final summary = _selectedDateScopeOnly
        ? state.getSummary(startDate: selectedDate, endDate: selectedDate)
        : state.getSummary();

    final upcoming = state.bookings
        .where((b) => b.isActive && !b.date.isBefore(today))
        .toList()
      ..sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.slot.index.compareTo(b.slot.index);
      });

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
        children: [
          if (state.isDataLoading && !state.hasLoadedInitialData)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: LinearProgressIndicator(minHeight: 3),
            ),
          if (state.lastError != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    color: theme.colorScheme.error,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.lastError!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: state.refresh,
                    child: Text(strings.refreshAction),
                  ),
                ],
              ),
            ),
          // 1. Vibrant Hero Financial Card
        _HeroFinancialCard(
          summary: summary,
          selectedDate: selectedDate,
          isDateScoped: _selectedDateScopeOnly,
          onToggleScope: () =>
              setState(() => _selectedDateScopeOnly = !_selectedDateScopeOnly),
          onOpenReports: () => widget.onNavigateToTab(3),
        ),

        const SizedBox(height: 18),

        // 2. Quick Actions Row (4 tiles like mobile app design)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              strings.quickActionsTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            InkWell(
              onTap: () => widget.onNavigateToTab(1),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  strings.viewAll,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickActionTile(
                icon: Icons.event_available_rounded,
                iconColor: const Color(0xFF2563EB),
                iconBg: const Color(0xFFDBEAFE),
                title: strings.qaBookTitle,
                subtitle: strings.qaBookSub,
                onTap: () => _openNewBooking(context, date: selectedDate),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.calendar_month_rounded,
                iconColor: AppTheme.paidFg,
                iconBg: AppTheme.paidBg,
                title: strings.qaCalendarTitle,
                subtitle: strings.qaCalendarSub,
                onTap: () => widget.onNavigateToTab(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.receipt_long_rounded,
                iconColor: const Color(0xFFD97706),
                iconBg: const Color(0xFFFEF3C7),
                title: strings.qaExpenseTitle,
                subtitle: strings.qaExpenseSub,
                onTap: () => showExpenseFormDialog(
                  context,
                  initialDate: selectedDate,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickActionTile(
                icon: Icons.bar_chart_rounded,
                iconColor: const Color(0xFFBE185D),
                iconBg: const Color(0xFFFCE7F3),
                title: strings.qaReportsTitle,
                subtitle: strings.qaReportsSub,
                onTap: () => widget.onNavigateToTab(3),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Customer Enquiries Banner
        Card(
          color: const Color(0xFFF0F9FF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFBAE6FD)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EnquiriesScreen(),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFE0F2FE),
                    child: Icon(
                      Icons.contact_phone_rounded,
                      size: 18,
                      color: Color(0xFF0369A1),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.enquiriesTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: Color(0xFF0C4A6E),
                          ),
                        ),
                        Text(
                          '${state.enquiries.where((e) => e.status == EnquiryStatus.pending).length} ${strings.enquiryStatusLabel(EnquiryStatus.pending)} • ${strings.enquiriesTabLabel}: ${state.enquiries.length}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF0369A1),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Staff Attendance Banner
        Card(
          color: const Color(0xFFF0FDF4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFBBF7D0)),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const StaffAttendanceScreen(),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFDCFCE7),
                    child: Icon(
                      Icons.badge_outlined,
                      size: 18,
                      color: Color(0xFF15803D),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.staffAttendanceTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: Color(0xFF14532D),
                          ),
                        ),
                        Text(
                          '${strings.staffAttendanceSub} • ${state.staffMembers.length}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF15803D),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 18),

        // 3. Date Selector & Day/Night Slot Availability Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.slotAvailabilityForDate,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.availabilitySummaryLabel(availability),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: availability ==
                                      DateSlotAvailability.fullDayBooked
                                  ? AppTheme.fullDayFg
                                  : (availability ==
                                            DateSlotAvailability.available
                                        ? AppTheme.paidFg
                                        : AppTheme.daySlotFg),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: theme.colorScheme.primaryContainer.withAlpha(140),
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _pickDate(state),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${strings.formatDateShort(selectedDate)} (${strings.formatRelativeTag(selectedDate)})',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    IconButton.outlined(
                      onPressed: () => state.setSelectedDate(
                        selectedDate.subtract(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_left_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Center(
                        child: Text(
                          strings.formatDateWithWeekday(selectedDate),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                    if (!LawnService.isSameDate(selectedDate, today))
                      TextButton(
                        onPressed: () => state.setSelectedDate(today),
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(strings.today),
                      ),
                    const SizedBox(width: 4),
                    IconButton.outlined(
                      onPressed: () => state.setSelectedDate(
                        selectedDate.add(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_right_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _MobileSlotRow(
                  slot: BookingSlot.day,
                  booking: dayBooking,
                  onBook: () => _openNewBooking(
                    context,
                    date: selectedDate,
                    slot: BookingSlot.day,
                  ),
                  onViewBooking: (b) => _openBookingDetails(context, b),
                ),
                const SizedBox(height: 10),
                _MobileSlotRow(
                  slot: BookingSlot.night,
                  booking: nightBooking,
                  onBook: () => _openNewBooking(
                    context,
                    date: selectedDate,
                    slot: BookingSlot.night,
                  ),
                  onViewBooking: (b) => _openBookingDetails(context, b),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 18),

        // 4. Upcoming Bookings List
        Row(
          children: [
            Expanded(
              child: Text(
                strings.upcomingBookings,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton(
              onPressed: () => widget.onNavigateToTab(1),
              child: Text(strings.viewAll),
            ),
          ],
        ),
        const SizedBox(height: 6),

        if (upcoming.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(strings.noUpcomingBookings)),
            ),
          )
        else
          ...upcoming.take(4).map(
                (booking) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BookingCard(
                    booking: booking,
                    onTap: () => _openBookingDetails(context, booking),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class _HeroFinancialCard extends StatelessWidget {
  const _HeroFinancialCard({
    required this.summary,
    required this.selectedDate,
    required this.isDateScoped,
    required this.onToggleScope,
    required this.onOpenReports,
  });

  final FinancialSummary summary;
  final DateTime selectedDate;
  final bool isDateScoped;
  final VoidCallback onToggleScope;
  final VoidCallback onOpenReports;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final settings = state.settings;
    final infoParts = <String>[
      state.lawnDisplayName,
      if (settings.address.trim().isNotEmpty) settings.address.trim(),
      '${settings.capacity} ${strings.guestsUnit}',
    ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF14533C),
            Color(0xFF1B7A54),
            Color(0xFF0F766E),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14533C).withAlpha(70),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onOpenReports,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: title + scope pill + chevron
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.heroCardTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: onToggleScope,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(38),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          isDateScoped
                              ? strings.formatDateShort(selectedDate)
                              : strings.overallStats,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  infoParts.join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withAlpha(205),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),

                // Big Cashflow figure + Bookings count pill
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      strings.formatCurrency(summary.netCashflow),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(45),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${strings.bookingsCountLabel(summary.totalBookings)} (${strings.dayShort}:${summary.dayBookings} • ${strings.nightShort}:${summary.nightBookings})',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 4 Frosted Inner Mini Stat Pills
                Row(
                  children: [
                    Expanded(
                      child: _HeroMiniStat(
                        icon: Icons.account_balance_wallet_rounded,
                        amount: strings.formatCurrency(
                          summary.totalBookingValue,
                        ),
                        label: strings.heroShortValue,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniStat(
                        icon: Icons.payments_rounded,
                        amount: strings.formatCurrency(summary.totalPaid),
                        label: strings.heroShortPaid,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniStat(
                        icon: Icons.pending_actions_rounded,
                        amount: strings.formatCurrency(summary.totalRemaining),
                        label: strings.heroShortPending,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _HeroMiniStat(
                        icon: Icons.receipt_long_rounded,
                        amount: strings.formatCurrency(summary.totalExpenses),
                        label: strings.heroShortExpenses,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroMiniStat extends StatelessWidget {
  const _HeroMiniStat({
    required this.icon,
    required this.amount,
    required this.label,
  });

  final IconData icon;
  final String amount;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(42),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            amount,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 21),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileSlotRow extends StatelessWidget {
  const _MobileSlotRow({
    required this.slot,
    required this.booking,
    required this.onBook,
    required this.onViewBooking,
  });

  final BookingSlot slot;
  final Booking? booking;
  final VoidCallback onBook;
  final ValueChanged<Booking> onViewBooking;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final settings = state.settings;
    final isDay = slot == BookingSlot.day;
    final isBooked = booking != null;

    final accentFg = isDay ? AppTheme.daySlotFg : AppTheme.nightSlotFg;
    final accentBg = isDay ? AppTheme.daySlotBg : AppTheme.nightSlotBg;
    final slotTiming =
        isDay ? settings.daySlotTiming : settings.nightSlotTiming;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                  size: 18,
                  color: accentFg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.slotLabel(slot),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      slotTiming,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: isBooked ? AppTheme.pendingBg : AppTheme.paidBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isBooked ? strings.booked : strings.available,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isBooked ? AppTheme.pendingFg : AppTheme.paidFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isBooked) ...[
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking!.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            strings.eventTypeLabel(booking!.eventType),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          StatusBadge(status: booking!.status),
                        ],
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: () => onViewBooking(booking!),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  child: Text(strings.viewDetailsAction),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${strings.paidLabel}: ${strings.formatCurrency(booking!.paidAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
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
                      '${strings.remainingLabel}: ${strings.formatCurrency(booking!.remainingAmount)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: booking!.remainingAmount > 0
                            ? AppTheme.pendingFg
                            : AppTheme.paidFg,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    strings.available,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      color: AppTheme.paidFg,
                    ),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: onBook,
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: Text(strings.bookSlotAction),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
