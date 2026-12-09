import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/lawn_service.dart';
import '../widgets/booking_card.dart';
import '../widgets/lawn_calendar.dart';
import 'add_booking_screen.dart';
import 'booking_details_screen.dart';
import 'enquiries_screen.dart';

enum _BookingFilter {
  all,
  selectedDate,
  upcoming,
  past,
  pendingPayment,
  fullyPaid,
}

/// Date-wise bookings explorer featuring an interactive bilingual monthly
/// calendar, filter tabs, date-range picker, and search.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  _BookingFilter _filter = _BookingFilter.all;
  DateTimeRange? _dateRange;
  String _searchQuery = '';
  bool _showCalendar = true;
  bool _showEnquiriesTab = false;

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: _dateRange ??
          DateTimeRange(
            start: now.subtract(const Duration(days: 7)),
            end: now.add(const Duration(days: 30)),
          ),
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
      });
    }
  }

  List<Booking> _applyFilters(AppState state) {
    final today = LawnService.normalizeDate(DateTime.now());
    final query = _searchQuery.trim().toLowerCase();

    final list = state.bookings.where((booking) {
      if (query.isNotEmpty) {
        final matchesName = booking.customerName.toLowerCase().contains(query);
        final matchesPhone = booking.phone.toLowerCase().contains(query);
        if (!matchesName && !matchesPhone) return false;
      }

      if (_dateRange != null &&
          !LawnService.isInDateRange(
            booking.date,
            startDate: _dateRange!.start,
            endDate: _dateRange!.end,
          )) {
        return false;
      }

      switch (_filter) {
        case _BookingFilter.all:
          return true;
        case _BookingFilter.selectedDate:
          return LawnService.isSameDate(booking.date, state.selectedDate);
        case _BookingFilter.upcoming:
          return !booking.date.isBefore(today) && booking.isActive;
        case _BookingFilter.past:
          return booking.date.isBefore(today);
        case _BookingFilter.pendingPayment:
          return booking.hasPendingBalance;
        case _BookingFilter.fullyPaid:
          return booking.isFullyPaid;
      }
    }).toList();

    // Upcoming filters read naturally nearest-first; All/Past show newest first.
    if (_filter == _BookingFilter.upcoming) {
      list.sort((a, b) {
        final cmp = a.date.compareTo(b.date);
        return cmp != 0 ? cmp : a.slot.index.compareTo(b.slot.index);
      });
    }
    return list;
  }

  String _filterLabel(AppStrings strings, _BookingFilter filter) {
    switch (filter) {
      case _BookingFilter.all:
        return strings.filterAll;
      case _BookingFilter.selectedDate:
        return strings.filterSelectedDate;
      case _BookingFilter.upcoming:
        return strings.filterUpcoming;
      case _BookingFilter.past:
        return strings.filterPast;
      case _BookingFilter.pendingPayment:
        return strings.filterPendingPayment;
      case _BookingFilter.fullyPaid:
        return strings.filterFullyPaid;
    }
  }

  void _openBookingDetails(Booking booking) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BookingDetailsScreen(bookingId: booking.id),
      ),
    );
  }

  void _openAddBooking(DateTime initialDate) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddBookingScreen(initialDate: initialDate),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = state.strings;
    final theme = Theme.of(context);
    final filtered = _applyFilters(state);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  icon: const Icon(Icons.event_note_rounded, size: 18),
                  label: Text(
                    '${strings.bookingsTabLabel} (${state.bookings.length})',
                  ),
                ),
                ButtonSegment<bool>(
                  value: true,
                  icon: const Icon(Icons.contact_phone_rounded, size: 18),
                  label: Text(
                    '${strings.enquiriesTabLabel} (${state.enquiries.length})',
                  ),
                ),
              ],
              selected: {_showEnquiriesTab},
              onSelectionChanged: (sel) {
                setState(() => _showEnquiriesTab = sel.first);
              },
            ),
          ),
          Expanded(
            child: _showEnquiriesTab
                ? const EnquiriesView()
                : LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 920;

          final calendarSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LawnMonthCalendar(
                selectedDate: state.selectedDate,
                onDateSelected: (date) {
                  state.setSelectedDate(date);
                  setState(() => _filter = _BookingFilter.selectedDate);
                },
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_note_rounded,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              strings.formatDateWithWeekday(state.selectedDate),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              strings.availabilitySummaryLabel(
                                state.getSlotAvailability(state.selectedDate),
                              ),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        onPressed: () => _openAddBooking(state.selectedDate),
                        child: Text(strings.bookSlotAction),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );

          final listSection = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search & Date Range + Calendar Toggle bar
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText: strings.searchCustomerHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: strings.selectRange,
                    onPressed: _pickDateRange,
                    icon: const Icon(Icons.date_range_rounded),
                  ),
                  if (!isWide) ...[
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: strings.calendarView,
                      onPressed: () =>
                          setState(() => _showCalendar = !_showCalendar),
                      icon: Icon(
                        _showCalendar
                            ? Icons.calendar_view_month
                            : Icons.calendar_today_outlined,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),

              if (_dateRange != null) ...[
                Wrap(
                  spacing: 8,
                  children: [
                    InputChip(
                      label: Text(
                        '${strings.formatDateShort(_dateRange!.start)} – ${strings.formatDateShort(_dateRange!.end)}',
                      ),
                      onDeleted: () => setState(() => _dateRange = null),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],

              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _BookingFilter.values.map((f) {
                    final selected = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: selected,
                        label: Text(_filterLabel(strings, f)),
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    strings.bookingsCountLabel(filtered.length),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.grey.shade700,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_filter != _BookingFilter.all || _dateRange != null)
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _filter = _BookingFilter.all;
                          _dateRange = null;
                        });
                      },
                      child: Text(strings.clear),
                    ),
                ],
              ),
              const SizedBox(height: 6),

              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 36,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_busy_rounded,
                          size: 44,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          strings.noBookingsFound,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...filtered.map(
                  (booking) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: BookingCard(
                      booking: booking,
                      onTap: () => _openBookingDetails(booking),
                    ),
                  ),
                ),
              if (state.hasMoreBookings)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: OutlinedButton.icon(
                    onPressed: state.isLoadingMoreBookings
                        ? null
                        : state.loadMoreBookings,
                    icon: state.isLoadingMoreBookings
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
          );

          if (isWide) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 370,
                    child: SingleChildScrollView(child: calendarSection),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SingleChildScrollView(child: listSection),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: state.refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_showCalendar) ...[
                  calendarSection,
                  const SizedBox(height: 14),
                ],
                listSection,
              ],
            ),
          );
        },
            ),
          ),
        ],
      ),
    );
  }
}
