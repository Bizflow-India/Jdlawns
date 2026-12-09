import '../models/booking.dart';
import '../models/enquiry.dart';
import '../models/expense.dart';
import '../models/lawn_package_service.dart';
import '../models/lawn_settings.dart';
import '../models/staff.dart';

/// Exception thrown when an operation attempts to double-book an occupied slot.
class SlotConflictException implements Exception {
  const SlotConflictException(this.conflictingBooking);

  final Booking conflictingBooking;
}

/// Paginated batch returned by repositories that support cursor pagination.
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.hasMore,
  });

  final List<T> items;
  final bool hasMore;
}

/// Abstract data access interface for lawn bookings.
///
/// Implement this interface to plug in SQLite, Drift, Hive, Firebase, or a REST
/// API without changing UI widgets or business logic.
abstract class BookingRepository {
  Future<List<Booking>> getAllBookings();
  Future<PagedResult<Booking>> getBookingsPage({int limit = 100, bool reset = false});
  Future<Booking?> getBookingById(String id);
  Future<List<AdvancePayment>> getAdvancePayments(String bookingId);
  Future<void> saveBooking(Booking booking);
  Future<void> deleteBooking(String id);
  Future<void> addAdvancePayment(String bookingId, AdvancePayment payment);
}

/// Abstract data access interface for lawn operational and event expenses.
abstract class ExpenseRepository {
  Future<List<Expense>> getAllExpenses();
  Future<PagedResult<Expense>> getExpensesPage({int limit = 100, bool reset = false});
  Future<void> saveExpense(Expense expense);
  Future<void> deleteExpense(String id);
}

/// Abstract data access interface for configurable lawn profile & defaults.
abstract class SettingsRepository {
  Future<LawnSettings> getSettings();
  Future<void> saveSettings(LawnSettings settings);
}

/// Abstract data access interface for lawn service packages (`lawn_services`).
abstract class LawnServicesRepository {
  Future<List<LawnPackageService>> getAllServices();
  Future<void> saveService(LawnPackageService service);
  Future<void> deleteService(String id);
}

/// Abstract data access interface for customer lawn enquiries (`enquiries`).
abstract class EnquiryRepository {
  Future<List<Enquiry>> getAllEnquiries();
  Future<void> saveEnquiry(Enquiry enquiry);
  Future<void> deleteEnquiry(String id);
}

/// Abstract data access interface for lawn staff & daily attendance.
abstract class StaffRepository {
  Future<List<StaffMember>> getAllStaff();
  Future<void> saveStaff(StaffMember member);
  Future<void> deleteStaff(String id);
  Future<List<StaffAttendanceRecord>> getAttendanceForDate(DateTime date);
  Future<void> saveAttendance(StaffAttendanceRecord record);
}
