/// Whether the booking is lawn-only rental or a full food/catering package.
enum BookingType {
  rental,
  package,
}

/// Represents a booking time slot for the lawn on a given date.
enum BookingSlot {
  day,
  night,
}

/// Represents the lifecycle status of a lawn booking.
enum BookingStatus {
  confirmed,
  tentative,
  completed,
  cancelled,
}

/// Supported event categories for lawn bookings.
enum EventType {
  wedding,
  reception,
  engagement,
  birthday,
  corporate,
  other,
}

/// Supported payment methods for advances and expenses.
enum PaymentMode {
  cash,
  upi,
  bankTransfer,
}

/// Represents an individual advance or settlement installment for a booking.
class AdvancePayment {
  const AdvancePayment({
    required this.id,
    required this.amount,
    required this.date,
    required this.mode,
    this.note = '',
  });

  final String id;
  final double amount;
  final DateTime date;
  final PaymentMode mode;
  final String note;

  AdvancePayment copyWith({
    String? id,
    double? amount,
    DateTime? date,
    PaymentMode? mode,
    String? note,
  }) {
    return AdvancePayment(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      mode: mode ?? this.mode,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'date': date.toIso8601String(),
      'mode': mode.name,
      'note': note,
    };
  }

  factory AdvancePayment.fromMap(Map<String, dynamic> map) {
    return AdvancePayment(
      id: map['id'] as String,
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.parse(map['date'] as String),
      mode: PaymentMode.values.byName(map['mode'] as String),
      note: (map['note'] as String?) ?? '',
    );
  }
}

/// Extra billable item added to a booking (Content, Rate, Quantity).
class BookingExtraItem {
  const BookingExtraItem({
    required this.id,
    required this.content,
    required this.rate,
    required this.quantity,
  });

  final String id;
  final String content;
  final double rate;
  final double quantity;

  double get total => rate * quantity;

  String get quantityDisplay =>
      quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();

  BookingExtraItem copyWith({
    String? id,
    String? content,
    double? rate,
    double? quantity,
  }) {
    return BookingExtraItem(
      id: id ?? this.id,
      content: content ?? this.content,
      rate: rate ?? this.rate,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'content': content,
      'rate': rate,
      'quantity': quantity,
    };
  }

  factory BookingExtraItem.fromMap(Map<String, dynamic> map) {
    return BookingExtraItem(
      id: (map['id'] as String?) ?? '',
      content: (map['content'] as String?) ?? '',
      rate: (map['rate'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
    );
  }
}

/// Represents a single event lawn booking for a date and slot (Day or Night).
class Booking {
  Booking({
    required this.id,
    required DateTime date,
    required this.slot,
    required this.customerName,
    required this.phone,
    this.alternatePhone = '',
    this.address = '',
    this.notes = '',
    required this.eventType,
    required this.totalAmount,
    double? baseAmount,
    this.bookingType = BookingType.rental,
    this.guestCount = 0,
    this.perPlateRate = 0.0,
    this.foodPackageDetails = '',
    List<BookingExtraItem> extraItems = const [],
    List<AdvancePayment> advances = const [],
    this.status = BookingStatus.confirmed,
    DateTime? createdAt,
  })  : date = DateTime(date.year, date.month, date.day),
        // ignore: prefer_initializing_formals
        _baseAmount = baseAmount,
        extraItems = List.unmodifiable(extraItems),
        advances = List.unmodifiable(advances),
        createdAt = createdAt ?? DateTime.now();

  final String id;
  final DateTime date;
  final BookingSlot slot;
  final String customerName;
  final String phone;
  final String alternatePhone;
  final String address;
  final String notes;
  final EventType eventType;
  final double totalAmount;
  final double? _baseAmount;
  final BookingType bookingType;
  final int guestCount;
  final double perPlateRate;
  final String foodPackageDetails;
  final List<BookingExtraItem> extraItems;
  final List<AdvancePayment> advances;
  final BookingStatus status;
  final DateTime createdAt;

  /// Sum of all extra itemized charges (`rate * quantity`).
  double get extraChargesTotal =>
      extraItems.fold(0.0, (sum, item) => sum + item.total);

  /// Food / catering total when [bookingType] is [BookingType.package].
  double get foodChargesTotal => bookingType == BookingType.package
      ? (guestCount > 0 && perPlateRate > 0 ? guestCount * perPlateRate : 0.0)
      : 0.0;

  /// Lawn base rent excluding itemized extras and package food charges.
  double get baseAmount {
    if (_baseAmount != null) return _baseAmount;
    final diff = totalAmount - extraChargesTotal - foodChargesTotal;
    return diff < 0.0 ? 0.0 : diff;
  }

  /// Sum of all recorded advance and settlement installments.
  double get paidAmount =>
      advances.fold(0.0, (sum, item) => sum + item.amount);

  /// Remaining receivable balance (`Total Amount - Total Paid`).
  double get remainingAmount {
    final diff = totalAmount - paidAmount;
    return diff <= 0.0 ? 0.0 : diff;
  }

  /// Whether the booking is active and occupies its date+slot.
  bool get isActive => status != BookingStatus.cancelled;

  /// Whether the full package amount has been settled.
  bool get isFullyPaid => isActive && remainingAmount <= 0.01;

  /// Whether there is still a pending balance to collect.
  bool get hasPendingBalance => isActive && remainingAmount > 0.01;

  /// Normalized 0..1 progress of payments received against total amount.
  double get paymentProgress {
    if (totalAmount <= 0) return 0.0;
    return (paidAmount / totalAmount).clamp(0.0, 1.0);
  }

  Booking copyWith({
    String? id,
    DateTime? date,
    BookingSlot? slot,
    String? customerName,
    String? phone,
    String? alternatePhone,
    String? address,
    String? notes,
    EventType? eventType,
    double? totalAmount,
    double? baseAmount,
    BookingType? bookingType,
    int? guestCount,
    double? perPlateRate,
    String? foodPackageDetails,
    List<BookingExtraItem>? extraItems,
    List<AdvancePayment>? advances,
    BookingStatus? status,
    DateTime? createdAt,
  }) {
    return Booking(
      id: id ?? this.id,
      date: date ?? this.date,
      slot: slot ?? this.slot,
      customerName: customerName ?? this.customerName,
      phone: phone ?? this.phone,
      alternatePhone: alternatePhone ?? this.alternatePhone,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      eventType: eventType ?? this.eventType,
      totalAmount: totalAmount ?? this.totalAmount,
      baseAmount: baseAmount ?? _baseAmount,
      bookingType: bookingType ?? this.bookingType,
      guestCount: guestCount ?? this.guestCount,
      perPlateRate: perPlateRate ?? this.perPlateRate,
      foodPackageDetails: foodPackageDetails ?? this.foodPackageDetails,
      extraItems: extraItems ?? this.extraItems,
      advances: advances ?? this.advances,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'slot': slot.name,
      'customerName': customerName,
      'phone': phone,
      'alternatePhone': alternatePhone,
      'address': address,
      'notes': notes,
      'eventType': eventType.name,
      'baseAmount': baseAmount,
      'bookingType': bookingType.name,
      'guestCount': guestCount,
      'perPlateRate': perPlateRate,
      'foodPackageDetails': foodPackageDetails,
      'extraItems': extraItems.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'advances': advances.map((a) => a.toMap()).toList(),
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Booking.fromMap(Map<String, dynamic> map) {
    final extraList = (map['extraItems'] as List<dynamic>? ?? [])
        .map(
          (e) => BookingExtraItem.fromMap(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
    final advancesList = (map['advances'] as List<dynamic>? ?? [])
        .map((e) => AdvancePayment.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
    final rawType = map['bookingType'] as String?;
    final parsedType = BookingType.values.firstWhere(
      (t) => t.name == rawType,
      orElse: () => BookingType.rental,
    );
    return Booking(
      id: map['id'] as String,
      date: DateTime.parse(map['date'] as String),
      slot: BookingSlot.values.byName(map['slot'] as String),
      customerName: map['customerName'] as String,
      phone: map['phone'] as String,
      alternatePhone: (map['alternatePhone'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      eventType: EventType.values.byName(map['eventType'] as String),
      totalAmount: (map['totalAmount'] as num).toDouble(),
      baseAmount: (map['baseAmount'] as num?)?.toDouble(),
      bookingType: parsedType,
      guestCount: (map['guestCount'] as num?)?.toInt() ?? 0,
      perPlateRate: (map['perPlateRate'] as num?)?.toDouble() ?? 0.0,
      foodPackageDetails: (map['foodPackageDetails'] as String?) ?? '',
      extraItems: extraList,
      advances: advancesList,
      status: BookingStatus.values.byName(map['status'] as String),
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
