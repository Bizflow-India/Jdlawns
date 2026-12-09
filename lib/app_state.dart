import 'dart:async';

import 'package:flutter/widgets.dart';

import 'core/localization/app_strings.dart';
import 'models/booking.dart';
import 'models/enquiry.dart';
import 'models/expense.dart';
import 'models/financial_summary.dart';
import 'models/lawn_package_service.dart';
import 'models/lawn_settings.dart';
import 'models/staff.dart';
import 'repositories/firestore_lawn_repository.dart';
import 'repositories/in_memory_lawn_repository.dart';
import 'repositories/lawn_repository.dart';
import 'services/lawn_service.dart';

export 'core/localization/app_strings.dart';
export 'models/booking.dart';
export 'models/enquiry.dart';
export 'models/expense.dart';
export 'models/financial_summary.dart';
export 'models/lawn_package_service.dart';
export 'models/lawn_settings.dart';
export 'models/staff.dart';
export 'repositories/lawn_repository.dart' show SlotConflictException;

/// Central reactive application state (`ChangeNotifier`) managing bilingual
/// localization (`en` / `mr`), selected calendar date, bookings, payments,
/// expenses, enquiries, lawn services, and settings.
class AppState extends ChangeNotifier {
  AppState({
    BookingRepository? bookingRepository,
    ExpenseRepository? expenseRepository,
    SettingsRepository? settingsRepository,
    LawnServicesRepository? servicesRepository,
    EnquiryRepository? enquiryRepository,
    StaffRepository? staffRepository,
    LawnService service = const LawnService(),
    AppLocale initialLocale = AppLocale.en,
    DateTime? initialDate,
    bool useFirebaseDefaults = false,
  }) : this._internal(
         service,
         initialLocale,
         bookingRepository: bookingRepository,
         expenseRepository: expenseRepository,
         settingsRepository: settingsRepository,
         servicesRepository: servicesRepository,
         enquiryRepository: enquiryRepository,
         staffRepository: staffRepository,
         initialDate: initialDate,
         useFirebaseDefaults: useFirebaseDefaults,
       );

  /// Production factory wired directly to Cloud Firestore with zero mock data.
  factory AppState.firebase({
    AppLocale initialLocale = AppLocale.en,
    DateTime? initialDate,
  }) {
    final firestoreRepo = FirestoreLawnRepository();
    return AppState(
      bookingRepository: firestoreRepo,
      expenseRepository: firestoreRepo,
      settingsRepository: firestoreRepo,
      servicesRepository: firestoreRepo,
      enquiryRepository: firestoreRepo,
      staffRepository: firestoreRepo,
      initialLocale: initialLocale,
      initialDate: initialDate,
      useFirebaseDefaults: true,
    );
  }

  AppState._internal(
    this._service,
    this._locale, {
    BookingRepository? bookingRepository,
    ExpenseRepository? expenseRepository,
    SettingsRepository? settingsRepository,
    LawnServicesRepository? servicesRepository,
    EnquiryRepository? enquiryRepository,
    StaffRepository? staffRepository,
    DateTime? initialDate,
    required bool useFirebaseDefaults,
  }) : _selectedDate = LawnService.normalizeDate(
         initialDate ?? DateTime.now(),
       ) {
    if (useFirebaseDefaults) {
      final firestoreRepo =
          (bookingRepository is FirestoreLawnRepository)
          ? bookingRepository
          : FirestoreLawnRepository();
      _bookingRepository = bookingRepository ?? firestoreRepo;
      _expenseRepository = expenseRepository ?? firestoreRepo;
      _settingsRepository = settingsRepository ?? firestoreRepo;
      _servicesRepository = servicesRepository ?? firestoreRepo;
      _enquiryRepository = enquiryRepository ?? firestoreRepo;
      _staffRepository = staffRepository ?? firestoreRepo;
      return;
    }

    final needsInMemory =
        bookingRepository == null ||
        expenseRepository == null ||
        settingsRepository == null ||
        servicesRepository == null ||
        enquiryRepository == null ||
        staffRepository == null;
    final defaultRepo = needsInMemory
        ? InMemoryLawnRepository(referenceDate: _selectedDate)
        : null;
    _bookingRepository = bookingRepository ?? defaultRepo!;
    _expenseRepository = expenseRepository ?? defaultRepo!;
    _settingsRepository = settingsRepository ?? defaultRepo!;
    _servicesRepository = servicesRepository ?? defaultRepo!;
    _enquiryRepository = enquiryRepository ?? defaultRepo!;
    _staffRepository = staffRepository ?? defaultRepo!;

    if (_bookingRepository is InMemoryLawnRepository) {
      _bookings = List.of(_bookingRepository.initialBookingsSnapshot);
    }
    if (_expenseRepository is InMemoryLawnRepository) {
      _expenses = List.of(_expenseRepository.initialExpensesSnapshot);
    }
    if (_settingsRepository is InMemoryLawnRepository) {
      _settings = _settingsRepository.initialSettingsSnapshot;
    }
    if (_servicesRepository is InMemoryLawnRepository) {
      _services = List.of(_servicesRepository.initialServicesSnapshot);
    }
    if (_enquiryRepository is InMemoryLawnRepository) {
      _enquiries = List.of(_enquiryRepository.initialEnquiriesSnapshot);
    }
    if (_staffRepository is InMemoryLawnRepository) {
      _staff = List.of(_staffRepository.initialStaffSnapshot);
    }
    _sortCollections();
  }

  late final BookingRepository _bookingRepository;
  late final ExpenseRepository _expenseRepository;
  late final SettingsRepository _settingsRepository;
  late final LawnServicesRepository _servicesRepository;
  late final EnquiryRepository _enquiryRepository;
  late final StaffRepository _staffRepository;
  final LawnService _service;

  bool _isDataLoading = false;
  bool _hasLoadedInitialData = false;
  bool _hasMoreBookings = false;
  bool _hasMoreExpenses = false;
  bool _isLoadingMoreBookings = false;
  bool _isLoadingMoreExpenses = false;
  String? _lastError;

  AppLocale _locale;
  DateTime _selectedDate;
  List<Booking> _bookings = [];
  List<Expense> _expenses = [];
  List<LawnPackageService> _services = [];
  List<Enquiry> _enquiries = [];
  List<StaffMember> _staff = [];
  DateTime _attendanceDate = LawnService.normalizeDate(DateTime.now());
  Map<String, AttendanceStatus> _attendanceByStaffId = {};
  LawnSettings _settings = const LawnSettings();

  AppLocale get locale => _locale;
  AppStrings get strings => AppStrings.of(_locale);
  bool get isMarathi => _locale == AppLocale.mr;
  DateTime get selectedDate => _selectedDate;
  LawnSettings get settings => _settings;
  String get lawnDisplayName => _settings.displayName(_locale);

  bool get isDataLoading => _isDataLoading;
  bool get hasLoadedInitialData => _hasLoadedInitialData;
  bool get hasMoreBookings => _hasMoreBookings;
  bool get hasMoreExpenses => _hasMoreExpenses;
  bool get isLoadingMoreBookings => _isLoadingMoreBookings;
  bool get isLoadingMoreExpenses => _isLoadingMoreExpenses;
  String? get lastError => _lastError;

  List<Booking> get bookings => List.unmodifiable(_bookings);
  List<Expense> get expenses => List.unmodifiable(_expenses);
  List<LawnPackageService> get services => List.unmodifiable(_services);
  List<Enquiry> get enquiries => List.unmodifiable(_enquiries);
  List<StaffMember> get staffMembers => List.unmodifiable(_staff);
  DateTime get attendanceDate => _attendanceDate;
  Map<String, AttendanceStatus> get attendanceByStaffId =>
      Map.unmodifiable(_attendanceByStaffId);

  /// Switches immediately between English (`en`) and Marathi (`mr`).
  void toggleLanguage() {
    _locale = _locale == AppLocale.en ? AppLocale.mr : AppLocale.en;
    notifyListeners();
  }

  /// Explicitly selects [locale] (`en` or `mr`).
  void setLocale(AppLocale locale) {
    if (_locale == locale) return;
    _locale = locale;
    notifyListeners();
  }

  /// Updates the active selected date used across Dashboard & Calendar views.
  void setSelectedDate(DateTime date) {
    final normalized = LawnService.normalizeDate(date);
    if (LawnService.isSameDate(_selectedDate, normalized)) return;
    _selectedDate = normalized;
    notifyListeners();
  }

  /// Loads initial paginated bookings, expenses, settings, and lawn services.
  Future<void> refresh() async {
    _isDataLoading = true;
    _lastError = null;
    notifyListeners();
    try {
      final bookingsFuture = _bookingRepository.getBookingsPage(
        limit: 100,
        reset: true,
      );
      final expensesFuture = _expenseRepository.getExpensesPage(
        limit: 100,
        reset: true,
      );
      final settingsFuture = _settingsRepository.getSettings();
      final servicesFuture = _servicesRepository.getAllServices();
      final enquiriesFuture = _enquiryRepository.getAllEnquiries();
      final staffFuture = _staffRepository.getAllStaff();
      final attendanceFuture = _staffRepository.getAttendanceForDate(
        _attendanceDate,
      );

      final bookingsPage = await bookingsFuture;
      final expensesPage = await expensesFuture;
      final loadedSettings = await settingsFuture;
      final loadedServices = await servicesFuture;
      final loadedEnquiries = await enquiriesFuture;
      final loadedStaff = await staffFuture;
      final loadedAttendance = await attendanceFuture;

      _bookings = List.of(bookingsPage.items);
      _hasMoreBookings = bookingsPage.hasMore;
      _expenses = List.of(expensesPage.items);
      _hasMoreExpenses = expensesPage.hasMore;
      _settings = loadedSettings;
      _services = List.of(loadedServices);
      _enquiries = List.of(loadedEnquiries);
      _staff = List.of(loadedStaff);
      _attendanceByStaffId = {
        for (final rec in loadedAttendance) rec.staffId: rec.status,
      };
      _hasLoadedInitialData = true;
      _sortCollections();
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isDataLoading = false;
      notifyListeners();
    }
  }

  /// Loads the next cursor page of bookings to conserve Spark Plan reads.
  Future<void> loadMoreBookings() async {
    if (_isLoadingMoreBookings || !_hasMoreBookings) return;
    _isLoadingMoreBookings = true;
    notifyListeners();
    try {
      final page = await _bookingRepository.getBookingsPage(
        limit: 100,
        reset: false,
      );
      final existingIds = _bookings.map((b) => b.id).toSet();
      for (final item in page.items) {
        if (!existingIds.contains(item.id)) {
          _bookings.add(item);
        }
      }
      _hasMoreBookings = page.hasMore;
      _sortCollections();
    } finally {
      _isLoadingMoreBookings = false;
      notifyListeners();
    }
  }

  /// Loads the next cursor page of expenses to conserve Spark Plan reads.
  Future<void> loadMoreExpenses() async {
    if (_isLoadingMoreExpenses || !_hasMoreExpenses) return;
    _isLoadingMoreExpenses = true;
    notifyListeners();
    try {
      final page = await _expenseRepository.getExpensesPage(
        limit: 100,
        reset: false,
      );
      final existingIds = _expenses.map((e) => e.id).toSet();
      for (final item in page.items) {
        if (!existingIds.contains(item.id)) {
          _expenses.add(item);
        }
      }
      _hasMoreExpenses = page.hasMore;
      _sortCollections();
    } finally {
      _isLoadingMoreExpenses = false;
      notifyListeners();
    }
  }

  /// Syncs the `advance_payments` subcollection for [bookingId] on demand.
  Future<void> syncBookingPayments(String bookingId) async {
    final payments = await _bookingRepository.getAdvancePayments(bookingId);
    if (payments.isEmpty) return;
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx < 0) return;
    final sorted = List.of(payments)..sort((a, b) => a.date.compareTo(b.date));
    _bookings[idx] = _bookings[idx].copyWith(advances: sorted);
    notifyListeners();
  }

  /// Persists updated lawn settings and notifies the UI immediately.
  Future<void> updateSettings(LawnSettings newSettings) async {
    await _settingsRepository.saveSettings(newSettings);
    _settings = newSettings;
    notifyListeners();
  }

  /// Restores lawn settings back to defaults.
  Future<void> resetSettings() async {
    const defaults = LawnSettings();
    await _settingsRepository.saveSettings(defaults);
    _settings = defaults;
    notifyListeners();
  }

  /// Adds or updates a lawn service package in `lawn_services`.
  Future<void> saveLawnService(LawnPackageService service) async {
    await _servicesRepository.saveService(service);
    final idx = _services.indexWhere((s) => s.id == service.id);
    if (idx >= 0) {
      _services[idx] = service;
    } else {
      _services.add(service);
    }
    _services.sort((a, b) => a.name.compareTo(b.name));
    notifyListeners();
  }

  /// Removes a lawn service package from `lawn_services`.
  Future<void> deleteLawnService(String serviceId) async {
    await _servicesRepository.deleteService(serviceId);
    _services.removeWhere((s) => s.id == serviceId);
    notifyListeners();
  }

  /// Adds or updates a customer enquiry in `enquiries`.
  Future<void> saveEnquiry(Enquiry enquiry) async {
    await _enquiryRepository.saveEnquiry(enquiry);
    final idx = _enquiries.indexWhere((e) => e.id == enquiry.id);
    if (idx >= 0) {
      _enquiries[idx] = enquiry;
    } else {
      _enquiries.add(enquiry);
    }
    _sortCollections();
    notifyListeners();
  }

  /// Marks an enquiry as converted after a booking is confirmed from it.
  Future<void> markEnquiryConverted(String enquiryId) async {
    final idx = _enquiries.indexWhere((e) => e.id == enquiryId);
    if (idx < 0) return;
    final updated = _enquiries[idx].copyWith(status: EnquiryStatus.converted);
    await saveEnquiry(updated);
  }

  /// Deletes an enquiry from `enquiries`.
  Future<void> deleteEnquiry(String enquiryId) async {
    await _enquiryRepository.deleteEnquiry(enquiryId);
    _enquiries.removeWhere((e) => e.id == enquiryId);
    notifyListeners();
  }

  /// Returns the conflicting booking if [date] + [slot] is already booked.
  Booking? findSlotConflict({
    required DateTime date,
    required BookingSlot slot,
    String? excludingBookingId,
  }) {
    return _service.findSlotConflict(
      _bookings,
      date: date,
      slot: slot,
      excludingBookingId: excludingBookingId,
    );
  }

  /// Returns the active booking occupying [date] and [slot], if any.
  Booking? getBookingForDateAndSlot(DateTime date, BookingSlot slot) {
    return _service.bookingForDateAndSlot(_bookings, date, slot);
  }

  /// Returns combined Day/Night slot availability status for [date].
  DateSlotAvailability getSlotAvailability(DateTime date) {
    return _service.slotAvailabilityForDate(_bookings, date);
  }

  /// Finds a booking by [id] from current state, or returns `null`.
  Booking? findBookingById(String? id) {
    if (id == null) return null;
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  /// Creates and persists a new booking after verifying there is no slot conflict.
  Future<void> addBooking(Booking booking) async {
    if (booking.isActive) {
      final conflict = findSlotConflict(
        date: booking.date,
        slot: booking.slot,
      );
      if (conflict != null) {
        throw SlotConflictException(conflict);
      }
    }
    await _bookingRepository.saveBooking(booking);
    _bookings.add(booking);
    _sortCollections();
    notifyListeners();
  }

  /// Updates an existing booking, validating against double-booking conflicts.
  Future<void> updateBooking(Booking updated) async {
    if (updated.isActive) {
      final conflict = findSlotConflict(
        date: updated.date,
        slot: updated.slot,
        excludingBookingId: updated.id,
      );
      if (conflict != null) {
        throw SlotConflictException(conflict);
      }
    }
    await _bookingRepository.saveBooking(updated);
    final idx = _bookings.indexWhere((b) => b.id == updated.id);
    if (idx >= 0) {
      _bookings[idx] = updated;
    } else {
      _bookings.add(updated);
    }
    _sortCollections();
    notifyListeners();
  }

  /// Updates only the [BookingStatus] of [bookingId].
  Future<void> updateBookingStatus(
    String bookingId,
    BookingStatus newStatus,
  ) async {
    final existing = findBookingById(bookingId);
    if (existing == null) return;
    final updated = existing.copyWith(status: newStatus);
    await updateBooking(updated);
  }

  /// Deletes a booking permanently.
  Future<void> deleteBooking(String bookingId) async {
    await _bookingRepository.deleteBooking(bookingId);
    _bookings.removeWhere((b) => b.id == bookingId);
    notifyListeners();
  }

  /// Adds an advance or settlement installment to [bookingId] and recalculates
  /// paid and remaining totals.
  Future<void> addAdvancePayment(
    String bookingId,
    AdvancePayment payment,
  ) async {
    await _bookingRepository.addAdvancePayment(bookingId, payment);
    final idx = _bookings.indexWhere((b) => b.id == bookingId);
    if (idx >= 0) {
      final current = _bookings[idx];
      final updatedAdvances = [
        ...current.advances.where((a) => a.id != payment.id),
        payment,
      ]..sort((a, b) => a.date.compareTo(b.date));
      _bookings[idx] = current.copyWith(advances: updatedAdvances);
      notifyListeners();
    }
  }

  /// Saves a new expense entry.
  Future<void> addExpense(Expense expense) async {
    await _expenseRepository.saveExpense(expense);
    _expenses.add(expense);
    _sortCollections();
    notifyListeners();
  }

  /// Updates an existing expense entry.
  Future<void> updateExpense(Expense expense) async {
    await _expenseRepository.saveExpense(expense);
    final idx = _expenses.indexWhere((e) => e.id == expense.id);
    if (idx >= 0) {
      _expenses[idx] = expense;
    } else {
      _expenses.add(expense);
    }
    _sortCollections();
    notifyListeners();
  }

  /// Deletes an expense entry by [expenseId].
  Future<void> deleteExpense(String expenseId) async {
    await _expenseRepository.deleteExpense(expenseId);
    _expenses.removeWhere((e) => e.id == expenseId);
    notifyListeners();
  }

  /// Computes financial totals overall or for `[startDate]..[endDate]`.
  FinancialSummary getSummary({DateTime? startDate, DateTime? endDate}) {
    return _service.computeSummary(
      _bookings,
      _expenses,
      startDate: startDate,
      endDate: endDate,
    );
  }

  /// Computes date-wise financial breakdown rows for `[startDate]..[endDate]`.
  List<DateBreakdown> getDateBreakdowns({
    DateTime? startDate,
    DateTime? endDate,
    bool descending = true,
  }) {
    return _service.computeDateBreakdowns(
      _bookings,
      _expenses,
      startDate: startDate,
      endDate: endDate,
      descending: descending,
    );
  }

  /// Computes expense totals grouped by [ExpenseCategory].
  Map<ExpenseCategory, double> getExpenseByCategory({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return _service.computeExpenseByCategory(
      _expenses,
      startDate: startDate,
      endDate: endDate,
    );
  }

  void _sortCollections() {
    _bookings.sort((a, b) {
      final dateCmp = b.date.compareTo(a.date);
      if (dateCmp != 0) return dateCmp;
      return a.slot.index.compareTo(b.slot.index);
    });
    _expenses.sort((a, b) => b.date.compareTo(a.date));
    _enquiries.sort((a, b) {
      final statusCmp = a.status.index.compareTo(b.status.index);
      if (statusCmp != 0) return statusCmp;
      return a.date.compareTo(b.date);
    });
    _staff.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// Loads daily staff attendance records for [date].
  Future<void> loadAttendanceForDate(DateTime date) async {
    _attendanceDate = LawnService.normalizeDate(date);
    final records = await _staffRepository.getAttendanceForDate(_attendanceDate);
    _attendanceByStaffId = {
      for (final rec in records) rec.staffId: rec.status,
    };
    notifyListeners();
  }

  /// Adds or updates a [StaffMember].
  Future<void> saveStaffMember(StaffMember member) async {
    await _staffRepository.saveStaff(member);
    final idx = _staff.indexWhere((s) => s.id == member.id);
    if (idx >= 0) {
      _staff[idx] = member;
    } else {
      _staff.add(member);
    }
    _sortCollections();
    notifyListeners();
  }

  /// Deletes a [StaffMember] by [id].
  Future<void> deleteStaffMember(String id) async {
    await _staffRepository.deleteStaff(id);
    _staff.removeWhere((s) => s.id == id);
    _attendanceByStaffId.remove(id);
    notifyListeners();
  }

  /// Marks daily attendance status (`present`, `halfDay`, `absent`) for [member].
  Future<void> markStaffAttendance(
    StaffMember member,
    DateTime date,
    AttendanceStatus status,
  ) async {
    final normalized = LawnService.normalizeDate(date);
    final record = StaffAttendanceRecord(
      id: '${normalized.toIso8601String()}_${member.id}',
      staffId: member.id,
      date: normalized,
      status: status,
    );
    await _staffRepository.saveAttendance(record);
    if (LawnService.isSameDate(normalized, _attendanceDate)) {
      _attendanceByStaffId[member.id] = status;
    }
    notifyListeners();
  }
}

/// Provides [AppState] down the widget tree without external package dependencies.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.notifier!;
  }

  static AppState read(BuildContext context) {
    final element =
        context.getElementForInheritedWidgetOfExactType<AppScope>();
    final widget = element?.widget as AppScope?;
    assert(widget != null, 'AppScope not found in widget tree');
    return widget!.notifier!;
  }
}
