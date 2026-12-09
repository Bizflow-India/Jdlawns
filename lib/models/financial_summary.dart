import 'booking.dart';
import 'expense.dart';

/// Availability state of a calendar date across Day and Night slots.
enum DateSlotAvailability {
  available,
  dayBooked,
  nightBooked,
  fullDayBooked,
}

/// Aggregated financial metrics across a filtered set of bookings and expenses.
class FinancialSummary {
  const FinancialSummary({
    required this.totalBookings,
    required this.cancelledBookings,
    required this.dayBookings,
    required this.nightBookings,
    required this.totalBookingValue,
    required this.totalPaid,
    required this.totalRemaining,
    required this.totalExpenses,
  });

  final int totalBookings;
  final int cancelledBookings;
  final int dayBookings;
  final int nightBookings;
  final double totalBookingValue;
  final double totalPaid;
  final double totalRemaining;
  final double totalExpenses;

  /// Actual realized cashflow (`Total Paid - Total Expenses`).
  double get netCashflow => totalPaid - totalExpenses;

  /// Projected net balance assuming all remaining receivables are collected.
  double get estimatedNet => totalBookingValue - totalExpenses;
}

/// Date-wise summary row combining Day/Night slot occupancy, revenue, and expenses.
class DateBreakdown {
  const DateBreakdown({
    required this.date,
    required this.dayBooking,
    required this.nightBooking,
    required this.bookings,
    required this.expenses,
    required this.totalRevenue,
    required this.totalPaid,
    required this.totalRemaining,
    required this.totalExpenses,
  });

  final DateTime date;
  final Booking? dayBooking;
  final Booking? nightBooking;
  final List<Booking> bookings;
  final List<Expense> expenses;
  final double totalRevenue;
  final double totalPaid;
  final double totalRemaining;
  final double totalExpenses;

  double get netBalance => totalPaid - totalExpenses;
}
