import '../models/booking.dart';
import '../models/expense.dart';
import '../models/financial_summary.dart';

/// Pure domain logic and formatting helpers for lawn booking management.
class LawnService {
  const LawnService();

  /// Normalizes a [DateTime] to midnight local calendar date.
  static DateTime normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Checks whether two [DateTime] values represent the same calendar day.
  static bool isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  /// Checks whether [date] falls inclusively within [startDate]..[endDate].
  static bool isInDateRange(
    DateTime date, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final normalized = normalizeDate(date);
    if (startDate != null && normalized.isBefore(normalizeDate(startDate))) {
      return false;
    }
    if (endDate != null && normalized.isAfter(normalizeDate(endDate))) {
      return false;
    }
    return true;
  }

  /// Returns the conflicting active booking if [date] and [slot] are already
  /// occupied, ignoring cancelled bookings and [excludingBookingId].
  Booking? findSlotConflict(
    List<Booking> bookings, {
    required DateTime date,
    required BookingSlot slot,
    String? excludingBookingId,
  }) {
    final targetDate = normalizeDate(date);
    for (final booking in bookings) {
      if (!booking.isActive) continue;
      if (excludingBookingId != null && booking.id == excludingBookingId) {
        continue;
      }
      if (isSameDate(booking.date, targetDate) && booking.slot == slot) {
        return booking;
      }
    }
    return null;
  }

  /// Returns the active booking occupying [date] and [slot], if any.
  Booking? bookingForDateAndSlot(
    List<Booking> bookings,
    DateTime date,
    BookingSlot slot,
  ) {
    return findSlotConflict(bookings, date: date, slot: slot);
  }

  /// Summarizes Day/Night slot availability on [date].
  DateSlotAvailability slotAvailabilityForDate(
    List<Booking> bookings,
    DateTime date,
  ) {
    final hasDay = bookingForDateAndSlot(bookings, date, BookingSlot.day) != null;
    final hasNight =
        bookingForDateAndSlot(bookings, date, BookingSlot.night) != null;

    if (hasDay && hasNight) return DateSlotAvailability.fullDayBooked;
    if (hasDay) return DateSlotAvailability.dayBooked;
    if (hasNight) return DateSlotAvailability.nightBooked;
    return DateSlotAvailability.available;
  }

  /// Computes aggregated financial summary across [bookings] and [expenses],
  /// optionally constrained to [startDate]..[endDate].
  FinancialSummary computeSummary(
    List<Booking> bookings,
    List<Expense> expenses, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final filteredBookings = bookings
        .where(
          (b) => isInDateRange(b.date, startDate: startDate, endDate: endDate),
        )
        .toList();
    final filteredExpenses = expenses
        .where(
          (e) => isInDateRange(e.date, startDate: startDate, endDate: endDate),
        )
        .toList();

    var totalBookings = 0;
    var cancelledBookings = 0;
    var dayBookings = 0;
    var nightBookings = 0;
    var totalBookingValue = 0.0;
    var totalPaid = 0.0;
    var totalRemaining = 0.0;

    for (final booking in filteredBookings) {
      if (!booking.isActive) {
        cancelledBookings++;
        continue;
      }
      totalBookings++;
      if (booking.slot == BookingSlot.day) {
        dayBookings++;
      } else {
        nightBookings++;
      }
      totalBookingValue += booking.totalAmount;
      totalPaid += booking.paidAmount;
      totalRemaining += booking.remainingAmount;
    }

    final totalExpenses = filteredExpenses.fold(
      0.0,
      (sum, item) => sum + item.amount,
    );

    return FinancialSummary(
      totalBookings: totalBookings,
      cancelledBookings: cancelledBookings,
      dayBookings: dayBookings,
      nightBookings: nightBookings,
      totalBookingValue: totalBookingValue,
      totalPaid: totalPaid,
      totalRemaining: totalRemaining,
      totalExpenses: totalExpenses,
    );
  }

  /// Groups bookings and expenses into date-wise [DateBreakdown] rows sorted
  /// from most recent/upcoming descending (or chronological if desired).
  List<DateBreakdown> computeDateBreakdowns(
    List<Booking> bookings,
    List<Expense> expenses, {
    DateTime? startDate,
    DateTime? endDate,
    bool descending = true,
  }) {
    final activeBookings = bookings.where(
      (b) =>
          b.isActive &&
          isInDateRange(b.date, startDate: startDate, endDate: endDate),
    );
    final filteredExpenses = expenses.where(
      (e) => isInDateRange(e.date, startDate: startDate, endDate: endDate),
    );

    final dates = <DateTime>{};
    for (final b in activeBookings) {
      dates.add(normalizeDate(b.date));
    }
    for (final e in filteredExpenses) {
      dates.add(normalizeDate(e.date));
    }

    final sortedDates = dates.toList()
      ..sort((a, b) => descending ? b.compareTo(a) : a.compareTo(b));

    return sortedDates.map((date) {
      final dayBookings = activeBookings
          .where((b) => isSameDate(b.date, date))
          .toList()
        ..sort((a, b) => a.slot.index.compareTo(b.slot.index));
      final dateExpenses = filteredExpenses
          .where((e) => isSameDate(e.date, date))
          .toList();

      Booking? daySlot;
      Booking? nightSlot;
      for (final b in dayBookings) {
        if (b.slot == BookingSlot.day) daySlot = b;
        if (b.slot == BookingSlot.night) nightSlot = b;
      }

      final revenue = dayBookings.fold(0.0, (s, b) => s + b.totalAmount);
      final paid = dayBookings.fold(0.0, (s, b) => s + b.paidAmount);
      final remaining = dayBookings.fold(0.0, (s, b) => s + b.remainingAmount);
      final expenseSum = dateExpenses.fold(0.0, (s, e) => s + e.amount);

      return DateBreakdown(
        date: date,
        dayBooking: daySlot,
        nightBooking: nightSlot,
        bookings: dayBookings,
        expenses: dateExpenses,
        totalRevenue: revenue,
        totalPaid: paid,
        totalRemaining: remaining,
        totalExpenses: expenseSum,
      );
    }).toList();
  }

  /// Summarizes expense totals per [ExpenseCategory] in the selected range.
  Map<ExpenseCategory, double> computeExpenseByCategory(
    List<Expense> expenses, {
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final totals = <ExpenseCategory, double>{};
    for (final expense in expenses) {
      if (!isInDateRange(expense.date, startDate: startDate, endDate: endDate)) {
        continue;
      }
      totals[expense.category] =
          (totals[expense.category] ?? 0.0) + expense.amount;
    }
    return totals;
  }

  /// Formats a numeric rupee value using Indian numbering separators (e.g.
  /// `125000` -> `₹1,25,000`, `-4500` -> `-₹4,500`).
  static String formatInr(double amount, {bool includeSymbol = true}) {
    final isNegative = amount < -0.005;
    final absVal = amount.abs();
    final roundedTwo = (absVal * 100).round();
    final whole = roundedTwo ~/ 100;
    final paise = roundedTwo % 100;

    final formattedInt = _formatIndianInteger(whole);
    final decimalPart = paise == 0
        ? ''
        : '.${paise.toString().padLeft(2, '0')}';
    final prefix = '${isNegative ? '-' : ''}${includeSymbol ? '₹' : ''}';
    return '$prefix$formattedInt$decimalPart';
  }

  static String _formatIndianInteger(int value) {
    final digits = value.toString();
    if (digits.length <= 3) return digits;

    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.add(remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.add(remaining);
    }
    final prefix = groups.reversed.join(',');
    return '$prefix,$lastThree';
  }
}
