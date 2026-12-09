import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking.dart';
import '../models/enquiry.dart';
import '../models/expense.dart';
import '../models/lawn_package_service.dart';
import '../models/lawn_settings.dart';
import '../models/staff.dart';
import 'lawn_repository.dart';

/// Firestore-backed implementation of [BookingRepository], [ExpenseRepository],
/// [SettingsRepository], [LawnServicesRepository], [EnquiryRepository], and
/// [StaffRepository].
///
/// Designed for the Firebase Spark Free Plan:
/// - Uses bounded paginated queries (`limit` + `startAfterDocument`)
/// - Embeds advance summaries on booking docs while keeping the
///   `bookings/{bookingId}/advance_payments` subcollection in sync atomically
/// - Uses `booking_slots/{yyyy-MM-dd}_{day|night}` inside Firestore
///   transactions to prevent duplicate slot bookings across devices
class FirestoreLawnRepository
    implements
        BookingRepository,
        ExpenseRepository,
        SettingsRepository,
        LawnServicesRepository,
        EnquiryRepository,
        StaffRepository {
  FirestoreLawnRepository({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentSnapshot<Map<String, dynamic>>? _lastBookingDoc;
  DocumentSnapshot<Map<String, dynamic>>? _lastExpenseDoc;

  CollectionReference<Map<String, dynamic>> get _bookingsCol =>
      _firestore.collection('bookings');

  CollectionReference<Map<String, dynamic>> get _slotsCol =>
      _firestore.collection('booking_slots');

  CollectionReference<Map<String, dynamic>> get _expensesCol =>
      _firestore.collection('expenses');

  CollectionReference<Map<String, dynamic>> get _settingsCol =>
      _firestore.collection('settings');

  CollectionReference<Map<String, dynamic>> get _servicesCol =>
      _firestore.collection('lawn_services');

  CollectionReference<Map<String, dynamic>> get _enquiriesCol =>
      _firestore.collection('enquiries');

  CollectionReference<Map<String, dynamic>> get _staffCol =>
      _firestore.collection('staff_members');

  CollectionReference<Map<String, dynamic>> get _attendanceCol =>
      _firestore.collection('staff_attendance');

  static String formatDateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static String slotDocId(DateTime d, BookingSlot slot) =>
      '${formatDateKey(d)}_${slot.name}';

  static DateTime _parseDate(dynamic value, {DateTime? fallback}) {
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      final parsed = DateTime.tryParse(value);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }

  // ---------------------------------------------------------------------------
  // BookingRepository
  // ---------------------------------------------------------------------------

  @override
  Future<List<Booking>> getAllBookings() async {
    final page = await getBookingsPage(limit: 100, reset: true);
    return page.items;
  }

  @override
  Future<PagedResult<Booking>> getBookingsPage({
    int limit = 100,
    bool reset = false,
  }) async {
    if (reset) {
      _lastBookingDoc = null;
    }
    Query<Map<String, dynamic>> query = _bookingsCol
        .orderBy('date', descending: true)
        .limit(limit);
    if (!reset && _lastBookingDoc != null) {
      query = query.startAfterDocument(_lastBookingDoc!);
    }

    final snapshot = await query.get();
    if (snapshot.docs.isNotEmpty) {
      _lastBookingDoc = snapshot.docs.last;
    }
    final items = snapshot.docs.map(_bookingFromDoc).toList();
    return PagedResult(
      items: items,
      hasMore: snapshot.docs.length >= limit,
    );
  }

  @override
  Future<Booking?> getBookingById(String id) async {
    final doc = await _bookingsCol.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    return _bookingFromDoc(doc);
  }

  @override
  Future<List<AdvancePayment>> getAdvancePayments(String bookingId) async {
    final snap = await _bookingsCol
        .doc(bookingId)
        .collection('advance_payments')
        .orderBy('date')
        .get();
    return snap.docs.map(_advanceFromDoc).toList();
  }

  @override
  Future<void> saveBooking(Booking booking) async {
    final bookingRef = _bookingsCol.doc(booking.id);
    final targetSlotId = slotDocId(booking.date, booking.slot);
    final targetSlotRef = _slotsCol.doc(targetSlotId);

    await _firestore.runTransaction((tx) async {
      final existingBookingSnap = await tx.get(bookingRef);
      Booking? previous;
      if (existingBookingSnap.exists && existingBookingSnap.data() != null) {
        previous = _bookingFromDoc(existingBookingSnap);
      }

      if (booking.isActive) {
        final targetSlotSnap = await tx.get(targetSlotRef);
        if (targetSlotSnap.exists && targetSlotSnap.data() != null) {
          final slotData = targetSlotSnap.data()!;
          final occupantId = slotData['bookingId'] as String?;
          if (occupantId != null && occupantId != booking.id) {
            final conflictBooking = Booking(
              id: occupantId,
              date: _parseDate(slotData['date'], fallback: booking.date),
              slot: booking.slot,
              customerName: (slotData['customerName'] as String?) ?? 'Booked',
              phone: '',
              eventType: EventType.other,
              totalAmount: 0,
            );
            throw SlotConflictException(conflictBooking);
          }
        }
      }

      // Release previous slot lock if date/slot moved or booking was cancelled.
      if (previous != null && previous.isActive) {
        final prevSlotId = slotDocId(previous.date, previous.slot);
        if (!booking.isActive || prevSlotId != targetSlotId) {
          tx.delete(_slotsCol.doc(prevSlotId));
        }
      }

      // Preserve existing subcollection payments on edits if advances are empty.
      final bookingPayload = _bookingToFirestore(booking);
      tx.set(bookingRef, bookingPayload, SetOptions(merge: true));

      if (booking.isActive) {
        tx.set(targetSlotRef, {
          'bookingId': booking.id,
          'dateKey': formatDateKey(booking.date),
          'date': Timestamp.fromDate(booking.date),
          'slot': booking.slot.name,
          'customerName': booking.customerName,
          'status': booking.status.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Ensure subcollection `bookings/{bookingId}/advance_payments` matches
      // newly created advances inside the same atomic transaction.
      if (previous == null) {
        for (final adv in booking.advances) {
          final advRef = bookingRef.collection('advance_payments').doc(adv.id);
          tx.set(advRef, _advanceToFirestore(adv));
        }
      }
    });
  }

  @override
  Future<void> addAdvancePayment(
    String bookingId,
    AdvancePayment payment,
  ) async {
    final bookingRef = _bookingsCol.doc(bookingId);
    final advRef = bookingRef.collection('advance_payments').doc(payment.id);

    await _firestore.runTransaction((tx) async {
      final snap = await tx.get(bookingRef);
      if (!snap.exists || snap.data() == null) return;
      final existing = _bookingFromDoc(snap);
      final updatedList = [
        ...existing.advances.where((a) => a.id != payment.id),
        payment,
      ]..sort((a, b) => a.date.compareTo(b.date));

      final newPaid = updatedList.fold(0.0, (s, item) => s + item.amount);
      tx.set(advRef, _advanceToFirestore(payment));
      tx.update(bookingRef, {
        'advances': updatedList.map(_advanceToFirestore).toList(),
        'paidAmount': newPaid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> deleteBooking(String id) async {
    final bookingRef = _bookingsCol.doc(id);
    final advancesSnap = await bookingRef.collection('advance_payments').get();

    await _firestore.runTransaction((tx) async {
      final bookingSnap = await tx.get(bookingRef);
      if (bookingSnap.exists && bookingSnap.data() != null) {
        final booking = _bookingFromDoc(bookingSnap);
        final slotRef = _slotsCol.doc(slotDocId(booking.date, booking.slot));
        final slotSnap = await tx.get(slotRef);
        if (slotSnap.exists && slotSnap.data()?['bookingId'] == id) {
          tx.delete(slotRef);
        }
      }
      for (final advDoc in advancesSnap.docs) {
        tx.delete(advDoc.reference);
      }
      tx.delete(bookingRef);
    });
  }

  // ---------------------------------------------------------------------------
  // ExpenseRepository
  // ---------------------------------------------------------------------------

  @override
  Future<List<Expense>> getAllExpenses() async {
    final page = await getExpensesPage(limit: 100, reset: true);
    return page.items;
  }

  @override
  Future<PagedResult<Expense>> getExpensesPage({
    int limit = 100,
    bool reset = false,
  }) async {
    if (reset) {
      _lastExpenseDoc = null;
    }
    Query<Map<String, dynamic>> query = _expensesCol
        .orderBy('date', descending: true)
        .limit(limit);
    if (!reset && _lastExpenseDoc != null) {
      query = query.startAfterDocument(_lastExpenseDoc!);
    }

    final snapshot = await query.get();
    if (snapshot.docs.isNotEmpty) {
      _lastExpenseDoc = snapshot.docs.last;
    }
    final items = snapshot.docs.map(_expenseFromDoc).toList();
    return PagedResult(
      items: items,
      hasMore: snapshot.docs.length >= limit,
    );
  }

  @override
  Future<void> saveExpense(Expense expense) async {
    await _expensesCol.doc(expense.id).set(
          _expenseToFirestore(expense),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> deleteExpense(String id) async {
    await _expensesCol.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // SettingsRepository
  // ---------------------------------------------------------------------------

  @override
  Future<LawnSettings> getSettings() async {
    final doc = await _settingsCol.doc('lawn_profile').get();
    if (!doc.exists || doc.data() == null) {
      return const LawnSettings();
    }
    return LawnSettings.fromMap(doc.data()!);
  }

  @override
  Future<void> saveSettings(LawnSettings settings) async {
    final payload = settings.toMap()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await _settingsCol
        .doc('lawn_profile')
        .set(payload, SetOptions(merge: true));
  }

  // ---------------------------------------------------------------------------
  // LawnServicesRepository (`lawn_services`)
  // ---------------------------------------------------------------------------

  @override
  Future<List<LawnPackageService>> getAllServices() async {
    final snap = await _servicesCol.orderBy('name').limit(100).get();
    return snap.docs
        .map((doc) => LawnPackageService.fromMap(doc.data(), docId: doc.id))
        .toList();
  }

  @override
  Future<void> saveService(LawnPackageService service) async {
    final payload = {
      'id': service.id,
      'name': service.name,
      'nameMr': service.nameMr,
      'description': service.description,
      'price': service.price,
      'unit': service.unit,
      'isActive': service.isActive,
      'createdAt': service.createdAt != null
          ? Timestamp.fromDate(service.createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await _servicesCol.doc(service.id).set(payload, SetOptions(merge: true));
  }

  @override
  Future<void> deleteService(String id) async {
    await _servicesCol.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // EnquiryRepository (`enquiries`)
  // ---------------------------------------------------------------------------

  @override
  Future<List<Enquiry>> getAllEnquiries() async {
    final snap = await _enquiriesCol
        .orderBy('date', descending: false)
        .limit(100)
        .get();
    return snap.docs.map(_enquiryFromDoc).toList();
  }

  @override
  Future<void> saveEnquiry(Enquiry enquiry) async {
    await _enquiriesCol.doc(enquiry.id).set({
      'id': enquiry.id,
      'name': enquiry.name,
      'date': Timestamp.fromDate(enquiry.date),
      'dateKey': formatDateKey(enquiry.date),
      'slot': enquiry.slot.name,
      'contact': enquiry.contact,
      'occasion': enquiry.occasion.name,
      'notes': enquiry.notes,
      'status': enquiry.status.name,
      'createdAt': Timestamp.fromDate(enquiry.createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteEnquiry(String id) async {
    await _enquiriesCol.doc(id).delete();
  }

  // ---------------------------------------------------------------------------
  // StaffRepository
  // ---------------------------------------------------------------------------

  @override
  Future<List<StaffMember>> getAllStaff() async {
    final snap = await _staffCol.orderBy('name').limit(100).get();
    return snap.docs.map((doc) {
      final data = doc.data();
      return StaffMember.fromMap({...data, 'id': (data['id'] as String?) ?? doc.id});
    }).toList();
  }

  @override
  Future<void> saveStaff(StaffMember member) async {
    await _staffCol.doc(member.id).set({
      ...member.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteStaff(String id) async {
    await _staffCol.doc(id).delete();
  }

  @override
  Future<List<StaffAttendanceRecord>> getAttendanceForDate(DateTime date) async {
    final key = formatDateKey(date);
    final snap = await _attendanceCol
        .where('dateKey', isEqualTo: key)
        .limit(100)
        .get();
    return snap.docs.map((doc) {
      final data = doc.data();
      return StaffAttendanceRecord(
        id: (data['id'] as String?) ?? doc.id,
        staffId: (data['staffId'] as String?) ?? '',
        date: _parseDate(data['date'], fallback: date),
        status: AttendanceStatus.values.byName(
          (data['status'] as String?) ?? 'present',
        ),
      );
    }).toList();
  }

  @override
  Future<void> saveAttendance(StaffAttendanceRecord record) async {
    final dateKey = formatDateKey(record.date);
    final docId = '${dateKey}_${record.staffId}';
    await _attendanceCol.doc(docId).set({
      'id': docId,
      'staffId': record.staffId,
      'date': Timestamp.fromDate(record.date),
      'dateKey': dateKey,
      'status': record.status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ---------------------------------------------------------------------------
  // Serialization helpers
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _bookingToFirestore(Booking b) {
    return {
      'id': b.id,
      'date': Timestamp.fromDate(b.date),
      'dateKey': formatDateKey(b.date),
      'slot': b.slot.name,
      'customerName': b.customerName,
      'phone': b.phone,
      'alternatePhone': b.alternatePhone,
      'address': b.address,
      'notes': b.notes,
      'eventType': b.eventType.name,
      'baseAmount': b.baseAmount,
      'bookingType': b.bookingType.name,
      'guestCount': b.guestCount,
      'perPlateRate': b.perPlateRate,
      'foodPackageDetails': b.foodPackageDetails,
      'foodChargesTotal': b.foodChargesTotal,
      'extraChargesTotal': b.extraChargesTotal,
      'extraItems': b.extraItems.map((e) => e.toMap()).toList(),
      'totalAmount': b.totalAmount,
      'paidAmount': b.paidAmount,
      'advances': b.advances.map(_advanceToFirestore).toList(),
      'status': b.status.name,
      'createdAt': Timestamp.fromDate(b.createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Booking _bookingFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final rawExtras = data['extraItems'] as List<dynamic>? ?? const [];
    final extraItems = rawExtras
        .map(
          (item) => BookingExtraItem.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    final rawAdvances = data['advances'] as List<dynamic>? ?? const [];
    final advances = rawAdvances
        .map((item) => _advanceFromMap(Map<String, dynamic>.from(item as Map)))
        .toList();

    final rawType = data['bookingType'] as String?;
    final parsedType = BookingType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => BookingType.rental,
    );

    return Booking(
      id: (data['id'] as String?) ?? doc.id,
      date: _parseDate(data['date']),
      slot: BookingSlot.values.byName((data['slot'] as String?) ?? 'day'),
      customerName: (data['customerName'] as String?) ?? '',
      phone: (data['phone'] as String?) ?? '',
      alternatePhone: (data['alternatePhone'] as String?) ?? '',
      address: (data['address'] as String?) ?? '',
      notes: (data['notes'] as String?) ?? '',
      eventType: EventType.values.byName(
        (data['eventType'] as String?) ?? 'other',
      ),
      totalAmount: (data['totalAmount'] as num?)?.toDouble() ?? 0.0,
      baseAmount: (data['baseAmount'] as num?)?.toDouble(),
      bookingType: parsedType,
      guestCount: (data['guestCount'] as num?)?.toInt() ?? 0,
      perPlateRate: (data['perPlateRate'] as num?)?.toDouble() ?? 0.0,
      foodPackageDetails: (data['foodPackageDetails'] as String?) ?? '',
      extraItems: extraItems,
      advances: advances,
      status: BookingStatus.values.byName(
        (data['status'] as String?) ?? 'confirmed',
      ),
      createdAt: _parseDate(data['createdAt']),
    );
  }

  Enquiry _enquiryFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return Enquiry(
      id: (data['id'] as String?) ?? doc.id,
      name: (data['name'] as String?) ?? '',
      date: _parseDate(data['date']),
      slot: BookingSlot.values.byName((data['slot'] as String?) ?? 'day'),
      contact: (data['contact'] as String?) ?? '',
      occasion: EventType.values.byName(
        (data['occasion'] as String?) ?? 'wedding',
      ),
      notes: (data['notes'] as String?) ?? '',
      status: EnquiryStatus.values.byName(
        (data['status'] as String?) ?? 'pending',
      ),
      createdAt: _parseDate(data['createdAt']),
    );
  }

  Map<String, dynamic> _advanceToFirestore(AdvancePayment a) {
    return {
      'id': a.id,
      'amount': a.amount,
      'date': Timestamp.fromDate(a.date),
      'mode': a.mode.name,
      'note': a.note,
    };
  }

  AdvancePayment _advanceFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return _advanceFromMap(data, fallbackId: doc.id);
  }

  AdvancePayment _advanceFromMap(
    Map<String, dynamic> map, {
    String? fallbackId,
  }) {
    return AdvancePayment(
      id: (map['id'] as String?) ?? fallbackId ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      date: _parseDate(map['date']),
      mode: PaymentMode.values.byName((map['mode'] as String?) ?? 'cash'),
      note: (map['note'] as String?) ?? '',
    );
  }

  Map<String, dynamic> _expenseToFirestore(Expense e) {
    return {
      'id': e.id,
      'date': Timestamp.fromDate(e.date),
      'dateKey': formatDateKey(e.date),
      'category': e.category.name,
      'title': e.title,
      'amount': e.amount,
      'paymentMode': e.paymentMode.name,
      'linkedBookingId': e.linkedBookingId,
      'notes': e.notes,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Expense _expenseFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    return Expense(
      id: (data['id'] as String?) ?? doc.id,
      date: _parseDate(data['date']),
      category: ExpenseCategory.values.byName(
        (data['category'] as String?) ?? 'misc',
      ),
      title: (data['title'] as String?) ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMode: PaymentMode.values.byName(
        (data['paymentMode'] as String?) ?? 'cash',
      ),
      linkedBookingId: data['linkedBookingId'] as String?,
      notes: (data['notes'] as String?) ?? '',
    );
  }
}
