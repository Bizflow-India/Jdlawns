import '../models/booking.dart';
import '../models/enquiry.dart';
import '../models/expense.dart';
import '../models/lawn_package_service.dart';
import '../models/lawn_settings.dart';
import '../models/staff.dart';
import 'lawn_repository.dart';

/// In-memory mock implementation of [BookingRepository], [ExpenseRepository],
/// [SettingsRepository], [LawnServicesRepository], [EnquiryRepository], and
/// [StaffRepository].
///
/// Retained for automated tests; production builds use Firestore repositories.
class InMemoryLawnRepository
    implements
        BookingRepository,
        ExpenseRepository,
        SettingsRepository,
        LawnServicesRepository,
        EnquiryRepository,
        StaffRepository {
  InMemoryLawnRepository({DateTime? referenceDate}) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _bookings.addAll(_buildSeedBookings(today));
    _expenses.addAll(_buildSeedExpenses(today));
    _services.addAll(_buildSeedServices());
    _enquiries.addAll(_buildSeedEnquiries(today));
    _staff.addAll(_buildSeedStaff());
  }

  final List<Booking> _bookings = [];
  final List<Expense> _expenses = [];
  final List<LawnPackageService> _services = [];
  final List<Enquiry> _enquiries = [];
  final List<StaffMember> _staff = [];
  final Map<String, StaffAttendanceRecord> _attendance = {};
  LawnSettings _settings = const LawnSettings();

  /// Synchronous snapshot used for zero-flicker initial state bootstrapping.
  List<Booking> get initialBookingsSnapshot => List.unmodifiable(_bookings);

  /// Synchronous snapshot used for zero-flicker initial state bootstrapping.
  List<Expense> get initialExpensesSnapshot => List.unmodifiable(_expenses);

  /// Synchronous snapshot of initial lawn settings.
  LawnSettings get initialSettingsSnapshot => _settings;

  /// Synchronous snapshot of initial lawn package services.
  List<LawnPackageService> get initialServicesSnapshot =>
      List.unmodifiable(_services);

  /// Synchronous snapshot of initial enquiries.
  List<Enquiry> get initialEnquiriesSnapshot => List.unmodifiable(_enquiries);

  /// Synchronous snapshot of initial staff members.
  List<StaffMember> get initialStaffSnapshot => List.unmodifiable(_staff);

  @override
  Future<List<StaffMember>> getAllStaff() async => List.unmodifiable(_staff);

  @override
  Future<void> saveStaff(StaffMember member) async {
    final index = _staff.indexWhere((s) => s.id == member.id);
    if (index >= 0) {
      _staff[index] = member;
    } else {
      _staff.add(member);
    }
  }

  @override
  Future<void> deleteStaff(String id) async {
    _staff.removeWhere((s) => s.id == id);
  }

  String _dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  @override
  Future<List<StaffAttendanceRecord>> getAttendanceForDate(DateTime date) async {
    final key = _dateKey(date);
    return _attendance.values
        .where((r) => _dateKey(r.date) == key)
        .toList();
  }

  @override
  Future<void> saveAttendance(StaffAttendanceRecord record) async {
    final key = '${_dateKey(record.date)}_${record.staffId}';
    _attendance[key] = StaffAttendanceRecord(
      id: key,
      staffId: record.staffId,
      date: record.date,
      status: record.status,
    );
  }

  static List<StaffMember> _buildSeedStaff() {
    return const [
      StaffMember(
        id: 'stf_1',
        name: 'Ramesh Pawar',
        role: 'Manager',
        phone: '9822011111',
        dailyWage: 800,
      ),
      StaffMember(
        id: 'stf_2',
        name: 'Sunil Shinde',
        role: 'Cleaning & Setup',
        phone: '9822022222',
        dailyWage: 500,
      ),
    ];
  }

  @override
  Future<List<Enquiry>> getAllEnquiries() async =>
      List.unmodifiable(_enquiries);

  @override
  Future<void> saveEnquiry(Enquiry enquiry) async {
    final index = _enquiries.indexWhere((e) => e.id == enquiry.id);
    if (index >= 0) {
      _enquiries[index] = enquiry;
    } else {
      _enquiries.add(enquiry);
    }
  }

  @override
  Future<void> deleteEnquiry(String id) async {
    _enquiries.removeWhere((e) => e.id == id);
  }

  @override
  Future<LawnSettings> getSettings() async => _settings;

  @override
  Future<void> saveSettings(LawnSettings settings) async {
    _settings = settings;
  }

  @override
  Future<List<LawnPackageService>> getAllServices() async =>
      List.unmodifiable(_services);

  @override
  Future<void> saveService(LawnPackageService service) async {
    final index = _services.indexWhere((s) => s.id == service.id);
    if (index >= 0) {
      _services[index] = service;
    } else {
      _services.add(service);
    }
  }

  @override
  Future<void> deleteService(String id) async {
    _services.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<Booking>> getAllBookings() async {
    return List.unmodifiable(_bookings);
  }

  @override
  Future<PagedResult<Booking>> getBookingsPage({
    int limit = 100,
    bool reset = false,
  }) async {
    return PagedResult(
      items: List.unmodifiable(_bookings),
      hasMore: false,
    );
  }

  @override
  Future<List<AdvancePayment>> getAdvancePayments(String bookingId) async {
    final b = await getBookingById(bookingId);
    return b?.advances ?? const [];
  }

  @override
  Future<Booking?> getBookingById(String id) async {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  @override
  Future<void> saveBooking(Booking booking) async {
    final index = _bookings.indexWhere((b) => b.id == booking.id);
    if (index >= 0) {
      _bookings[index] = booking;
    } else {
      _bookings.add(booking);
    }
  }

  @override
  Future<void> deleteBooking(String id) async {
    _bookings.removeWhere((b) => b.id == id);
  }

  @override
  Future<void> addAdvancePayment(
    String bookingId,
    AdvancePayment payment,
  ) async {
    final index = _bookings.indexWhere((b) => b.id == bookingId);
    if (index < 0) return;
    final current = _bookings[index];
    final updatedAdvances = [...current.advances, payment]
      ..sort((a, b) => a.date.compareTo(b.date));
    _bookings[index] = current.copyWith(advances: updatedAdvances);
  }

  @override
  Future<List<Expense>> getAllExpenses() async {
    return List.unmodifiable(_expenses);
  }

  @override
  Future<PagedResult<Expense>> getExpensesPage({
    int limit = 100,
    bool reset = false,
  }) async {
    return PagedResult(
      items: List.unmodifiable(_expenses),
      hasMore: false,
    );
  }

  @override
  Future<void> saveExpense(Expense expense) async {
    final index = _expenses.indexWhere((e) => e.id == expense.id);
    if (index >= 0) {
      _expenses[index] = expense;
    } else {
      _expenses.add(expense);
    }
  }

  @override
  Future<void> deleteExpense(String id) async {
    _expenses.removeWhere((e) => e.id == id);
  }

  static List<Booking> _buildSeedBookings(DateTime today) {
    DateTime d(int offsetDays) => today.add(Duration(days: offsetDays));

    return [
      Booking(
        id: 'bk_1',
        date: d(0),
        slot: BookingSlot.day,
        customerName: 'Rajesh & Sneha Kulkarni',
        phone: '98230 45120',
        alternatePhone: '98230 45121',
        address: 'Kothrud, Pune',
        notes: '350 guests, stage floral setup requested by 7:30 AM.',
        eventType: EventType.engagement,
        totalAmount: 85000,
        status: BookingStatus.confirmed,
        createdAt: d(-15),
        advances: [
          AdvancePayment(
            id: 'adv_1a',
            amount: 25000,
            date: d(-15),
            mode: PaymentMode.upi,
            note: 'Booking confirmation token',
          ),
          AdvancePayment(
            id: 'adv_1b',
            amount: 20000,
            date: d(-4),
            mode: PaymentMode.cash,
            note: 'Second installment',
          ),
        ],
      ),
      Booking(
        id: 'bk_2',
        date: d(1),
        slot: BookingSlot.day,
        customerName: 'Prakash Deshmukh',
        phone: '97654 11223',
        alternatePhone: '97654 11224',
        address: 'Shivaji Nagar, Nashik',
        notes: '650 guests, morning muhurt at 10:15 AM, mandap & dining area.',
        eventType: EventType.wedding,
        totalAmount: 165000,
        status: BookingStatus.confirmed,
        createdAt: d(-25),
        advances: [
          AdvancePayment(
            id: 'adv_2a',
            amount: 50000,
            date: d(-25),
            mode: PaymentMode.bankTransfer,
            note: 'NEFT booking advance',
          ),
          AdvancePayment(
            id: 'adv_2b',
            amount: 50000,
            date: d(-6),
            mode: PaymentMode.upi,
            note: 'Pre-event installment',
          ),
        ],
      ),
      Booking(
        id: 'bk_3',
        date: d(1),
        slot: BookingSlot.night,
        customerName: 'Vikram & Pooja Patil',
        phone: '98901 77889',
        address: 'Wakad, Pune',
        notes: 'DJ sound permission till 10 PM, buffet lighting required.',
        eventType: EventType.reception,
        totalAmount: 145000,
        status: BookingStatus.confirmed,
        createdAt: d(-20),
        advances: [
          AdvancePayment(
            id: 'adv_3a',
            amount: 75000,
            date: d(-20),
            mode: PaymentMode.bankTransfer,
            note: 'Initial booking deposit',
          ),
          AdvancePayment(
            id: 'adv_3b',
            amount: 70000,
            date: d(-1),
            mode: PaymentMode.upi,
            note: 'Final settlement prior to event',
          ),
        ],
      ),
      Booking(
        id: 'bk_4',
        date: d(3),
        slot: BookingSlot.night,
        customerName: 'Rohan Joshi',
        phone: '99220 33445',
        address: 'Baner, Pune',
        notes: 'Kids zone + 150 guests evening dinner.',
        eventType: EventType.birthday,
        totalAmount: 55000,
        status: BookingStatus.confirmed,
        createdAt: d(-8),
        advances: [
          AdvancePayment(
            id: 'adv_4a',
            amount: 20000,
            date: d(-8),
            mode: PaymentMode.upi,
            note: 'Advance received via GPay',
          ),
        ],
      ),
      Booking(
        id: 'bk_5',
        date: d(4),
        slot: BookingSlot.day,
        customerName: 'Nitin More',
        phone: '98501 66770',
        address: 'Karve Nagar, Pune',
        notes: 'Cancelled due to family schedule change.',
        eventType: EventType.birthday,
        totalAmount: 50000,
        status: BookingStatus.cancelled,
        createdAt: d(-12),
        advances: [
          AdvancePayment(
            id: 'adv_5a',
            amount: 10000,
            date: d(-12),
            mode: PaymentMode.upi,
            note: 'Initial token (slot released)',
          ),
        ],
      ),
      Booking(
        id: 'bk_6',
        date: d(5),
        slot: BookingSlot.day,
        customerName: 'Sanket & Meera Pawar',
        phone: '94220 88991',
        alternatePhone: '94220 88992',
        address: 'Satara Road, Pune',
        notes: '700 guests, full lawn + bridal rooms.',
        eventType: EventType.wedding,
        totalAmount: 180000,
        status: BookingStatus.confirmed,
        createdAt: d(-18),
        advances: [
          AdvancePayment(
            id: 'adv_6a',
            amount: 60000,
            date: d(-18),
            mode: PaymentMode.cash,
            note: 'First advance',
          ),
          AdvancePayment(
            id: 'adv_6b',
            amount: 30000,
            date: d(-3),
            mode: PaymentMode.upi,
            note: 'Second installment',
          ),
        ],
      ),
      Booking(
        id: 'bk_7',
        date: d(5),
        slot: BookingSlot.night,
        customerName: 'Sahyadri Tech Solutions',
        phone: '98810 22334',
        address: 'Hinjewadi Phase 2, Pune',
        notes: 'Annual awards gala, projector screen & corporate seating.',
        eventType: EventType.corporate,
        totalAmount: 95000,
        status: BookingStatus.tentative,
        createdAt: d(-3),
        advances: [
          AdvancePayment(
            id: 'adv_7a',
            amount: 25000,
            date: d(-3),
            mode: PaymentMode.bankTransfer,
            note: 'Hold deposit pending PO approval',
          ),
        ],
      ),
      Booking(
        id: 'bk_8',
        date: d(9),
        slot: BookingSlot.night,
        customerName: 'Prashant Shinde',
        phone: '96045 55667',
        address: 'Hadapsar, Pune',
        notes: 'Ring ceremony dinner for 250 guests.',
        eventType: EventType.engagement,
        totalAmount: 75000,
        status: BookingStatus.tentative,
        createdAt: d(-2),
        advances: [
          AdvancePayment(
            id: 'adv_8a',
            amount: 15000,
            date: d(-2),
            mode: PaymentMode.cash,
            note: 'Tentative hold advance',
          ),
        ],
      ),
      Booking(
        id: 'bk_9',
        date: d(-2),
        slot: BookingSlot.night,
        customerName: 'Amol & Kavita Sawant',
        phone: '98224 90123',
        address: 'Aundh, Pune',
        notes: '500 guests evening reception, settled in full.',
        eventType: EventType.reception,
        totalAmount: 135000,
        status: BookingStatus.completed,
        createdAt: d(-22),
        advances: [
          AdvancePayment(
            id: 'adv_9a',
            amount: 50000,
            date: d(-22),
            mode: PaymentMode.cash,
            note: 'Booking advance',
          ),
          AdvancePayment(
            id: 'adv_9b',
            amount: 85000,
            date: d(-2),
            mode: PaymentMode.bankTransfer,
            note: 'Final settlement after event',
          ),
        ],
      ),
      Booking(
        id: 'bk_10',
        date: d(-5),
        slot: BookingSlot.day,
        customerName: 'Anjali Gokhale',
        phone: '97640 33112',
        address: 'Deccan, Pune',
        notes: 'Balance ₹15,000 promised via cheque/UPI.',
        eventType: EventType.wedding,
        totalAmount: 150000,
        status: BookingStatus.completed,
        createdAt: d(-30),
        advances: [
          AdvancePayment(
            id: 'adv_10a',
            amount: 60000,
            date: d(-30),
            mode: PaymentMode.upi,
            note: 'Initial booking deposit',
          ),
          AdvancePayment(
            id: 'adv_10b',
            amount: 75000,
            date: d(-5),
            mode: PaymentMode.cash,
            note: 'Event day payment',
          ),
        ],
      ),
      Booking(
        id: 'bk_11',
        date: d(-9),
        slot: BookingSlot.night,
        customerName: 'Kiran & Neha Bhosale',
        phone: '98509 44556',
        address: 'Pimpri, Pune',
        notes: 'All dues cleared.',
        eventType: EventType.engagement,
        totalAmount: 70000,
        status: BookingStatus.completed,
        createdAt: d(-25),
        advances: [
          AdvancePayment(
            id: 'adv_11a',
            amount: 30000,
            date: d(-25),
            mode: PaymentMode.upi,
            note: 'Advance',
          ),
          AdvancePayment(
            id: 'adv_11b',
            amount: 40000,
            date: d(-9),
            mode: PaymentMode.cash,
            note: 'Final balance settled',
          ),
        ],
      ),
    ];
  }

  static List<Expense> _buildSeedExpenses(DateTime today) {
    DateTime d(int offsetDays) => today.add(Duration(days: offsetDays));

    return [
      Expense(
        id: 'exp_1',
        date: d(0),
        category: ExpenseCategory.cleaning,
        title: 'Pre-event lawn & stage deep cleaning',
        amount: 4500,
        paymentMode: PaymentMode.cash,
        linkedBookingId: 'bk_1',
        notes: 'Morning crew of 5 cleaners + sanitizing supplies',
      ),
      Expense(
        id: 'exp_2',
        date: d(0),
        category: ExpenseCategory.staff,
        title: 'Security & parking attendants',
        amount: 3200,
        paymentMode: PaymentMode.upi,
        linkedBookingId: 'bk_1',
        notes: '4 attendants for day shift',
      ),
      Expense(
        id: 'exp_3',
        date: d(1),
        category: ExpenseCategory.generator,
        title: 'Diesel refill for 62kVA generator',
        amount: 8500,
        paymentMode: PaymentMode.cash,
        linkedBookingId: 'bk_2',
        notes: '90 liters diesel reserved for full-day events',
      ),
      Expense(
        id: 'exp_4',
        date: d(-1),
        category: ExpenseCategory.decoration,
        title: 'Main gate arch & garden lighting maintenance',
        amount: 12000,
        paymentMode: PaymentMode.upi,
        notes: 'Replaced warm LED strips & entrance truss cloth',
      ),
      Expense(
        id: 'exp_5',
        date: d(-2),
        category: ExpenseCategory.staff,
        title: 'Reception housekeeping & floor support',
        amount: 6500,
        paymentMode: PaymentMode.cash,
        linkedBookingId: 'bk_9',
        notes: 'Evening shift support team',
      ),
      Expense(
        id: 'exp_6',
        date: d(-2),
        category: ExpenseCategory.generator,
        title: 'Generator fuel & operator charges',
        amount: 5800,
        paymentMode: PaymentMode.upi,
        linkedBookingId: 'bk_9',
        notes: '4 hours backup usage during voltage drop',
      ),
      Expense(
        id: 'exp_7',
        date: d(-4),
        category: ExpenseCategory.electricity,
        title: 'Monthly MSEDCL 3-phase power bill',
        amount: 18400,
        paymentMode: PaymentMode.bankTransfer,
        notes: 'Lawn + kitchen + floodlights meter',
      ),
      Expense(
        id: 'exp_8',
        date: d(-5),
        category: ExpenseCategory.cleaning,
        title: 'Post-wedding waste clearance & wash',
        amount: 5200,
        paymentMode: PaymentMode.cash,
        linkedBookingId: 'bk_10',
        notes: 'Tractor trolley garbage disposal',
      ),
      Expense(
        id: 'exp_9',
        date: d(-7),
        category: ExpenseCategory.decoration,
        title: 'Walkway LED floodlights & cabling',
        amount: 7400,
        paymentMode: PaymentMode.bankTransfer,
        notes: 'New waterproof fixtures near lawn entrance',
      ),
      Expense(
        id: 'exp_10',
        date: d(-9),
        category: ExpenseCategory.misc,
        title: 'Water tanker (20,000L) & ice supply',
        amount: 3500,
        paymentMode: PaymentMode.cash,
        linkedBookingId: 'bk_11',
        notes: 'Additional water backup for kitchen area',
      ),
    ];
  }

  static List<LawnPackageService> _buildSeedServices() {
    const marathiParticulars = [
      'हॉल, पाणी, साफसफाई',
      'चार रूम वधु वरांसाठी',
      'ब्राम्हण (फळांसह)',
      'ब्राम्हण (सप्तपदी)',
      'अक्षदा',
      'गंध, अक्षदा लावणे',
      'हार, गुच्छ',
      'बॅनर (मुलामुलीचे नांव व आडनाव)',
      'स्टेज डेकोरेशन',
      'गेट डेकोरेशन',
      'राजमार्ग मॅट',
      'राजमार्ग डेकोरेशन',
      'जनरेटर',
      'नाईट लग्नासाठी हॉलसाठी लाईटींग',
      'साऊंड सिस्टीम',
      'मंडप ५० द ६०',
      'बॅन्जो (टाळी/फळ/देवकासाठी)',
      'डि.जे / ब्रास बँड',
      'घोडा (नवरदेव मिरवणुकीसाठी)',
      'फटाके (दुपार १०००) ची लाड',
      'रात्रीसाठी २५० शॉटचा एक बॉक्स २०००ची एक माळ',
      'खुर्ची',
      'टेबल',
      'गादी',
      'ब्लँकेट',
      'चादरी',
      'सतरंजी',
      'मॅट',
      'ऑर्केस्ट्रा',
    ];
    return [
      for (var i = 0; i < marathiParticulars.length; i++)
        LawnPackageService(
          id: 'srv_memo_${i + 1}',
          name: marathiParticulars[i],
          nameMr: marathiParticulars[i],
          price: 0,
          unit: 'लॉन्स तपशील',
        ),
      const LawnPackageService(
        id: 'srv_dg',
        name: '62kVA Generator Backup',
        nameMr: '62kVA जनरेटर बॅकअप',
        description: 'Standby diesel generator with operator',
        price: 8500,
        unit: 'Per Event',
      ),
    ];
  }

  static List<Enquiry> _buildSeedEnquiries(DateTime today) {
    return [
      Enquiry(
        id: 'enq_1',
        name: 'Suresh Jadhav',
        date: today.add(const Duration(days: 6)),
        slot: BookingSlot.day,
        contact: '98225 67890',
        occasion: EventType.wedding,
        notes: 'Visited lawn, requested package quotation with extra chairs.',
        createdAt: today.subtract(const Duration(days: 1)),
      ),
      Enquiry(
        id: 'enq_2',
        name: 'Meenal Kale',
        date: today.add(const Duration(days: 12)),
        slot: BookingSlot.night,
        contact: '97661 23456',
        occasion: EventType.engagement,
        notes: 'Asked for 300 guests night slot availability.',
        createdAt: today,
      ),
    ];
  }
}
