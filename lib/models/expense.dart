import 'booking.dart';

/// Operational or event-related expense categories for the lawn.
enum ExpenseCategory {
  cleaning,
  generator,
  staff,
  decoration,
  electricity,
  misc,
}

/// Represents a lawn operational or event-linked expense entry.
class Expense {
  Expense({
    required this.id,
    required DateTime date,
    required this.category,
    required this.title,
    required this.amount,
    this.paymentMode = PaymentMode.cash,
    this.linkedBookingId,
    this.notes = '',
  }) : date = DateTime(date.year, date.month, date.day);

  final String id;
  final DateTime date;
  final ExpenseCategory category;
  final String title;
  final double amount;
  final PaymentMode paymentMode;
  final String? linkedBookingId;
  final String notes;

  Expense copyWith({
    String? id,
    DateTime? date,
    ExpenseCategory? category,
    String? title,
    double? amount,
    PaymentMode? paymentMode,
    String? linkedBookingId,
    bool clearLinkedBooking = false,
    String? notes,
  }) {
    return Expense(
      id: id ?? this.id,
      date: date ?? this.date,
      category: category ?? this.category,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      paymentMode: paymentMode ?? this.paymentMode,
      linkedBookingId: clearLinkedBooking
          ? null
          : (linkedBookingId ?? this.linkedBookingId),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'category': category.name,
      'title': title,
      'amount': amount,
      'paymentMode': paymentMode.name,
      'linkedBookingId': linkedBookingId,
      'notes': notes,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'] as String,
      date: DateTime.parse(map['date'] as String),
      category: ExpenseCategory.values.byName(map['category'] as String),
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      paymentMode: PaymentMode.values.byName(map['paymentMode'] as String),
      linkedBookingId: map['linkedBookingId'] as String?,
      notes: (map['notes'] as String?) ?? '',
    );
  }
}
