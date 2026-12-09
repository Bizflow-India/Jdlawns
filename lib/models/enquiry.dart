import 'booking.dart';

/// Lifecycle status of a customer lawn enquiry.
enum EnquiryStatus {
  pending,
  converted,
  closed,
}

/// Represents a prospective customer enquiry (`Name | Date | Slot | Contact | Occasion`).
class Enquiry {
  Enquiry({
    required this.id,
    required this.name,
    required DateTime date,
    required this.slot,
    required this.contact,
    required this.occasion,
    this.notes = '',
    this.status = EnquiryStatus.pending,
    DateTime? createdAt,
  }) : date = DateTime(date.year, date.month, date.day),
       createdAt = createdAt ?? DateTime.now();

  final String id;
  final String name;
  final DateTime date;
  final BookingSlot slot;
  final String contact;
  final EventType occasion;
  final String notes;
  final EnquiryStatus status;
  final DateTime createdAt;

  Enquiry copyWith({
    String? id,
    String? name,
    DateTime? date,
    BookingSlot? slot,
    String? contact,
    EventType? occasion,
    String? notes,
    EnquiryStatus? status,
    DateTime? createdAt,
  }) {
    return Enquiry(
      id: id ?? this.id,
      name: name ?? this.name,
      date: date ?? this.date,
      slot: slot ?? this.slot,
      contact: contact ?? this.contact,
      occasion: occasion ?? this.occasion,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'date': date.toIso8601String(),
      'slot': slot.name,
      'contact': contact,
      'occasion': occasion.name,
      'notes': notes,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Enquiry.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Enquiry(
      id: (map['id'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? '',
      date: map['date'] is String
          ? DateTime.parse(map['date'] as String)
          : DateTime.now(),
      slot: BookingSlot.values.byName((map['slot'] as String?) ?? 'day'),
      contact: (map['contact'] as String?) ?? '',
      occasion: EventType.values.byName((map['occasion'] as String?) ?? 'wedding'),
      notes: (map['notes'] as String?) ?? '',
      status: EnquiryStatus.values.byName(
        (map['status'] as String?) ?? 'pending',
      ),
      createdAt: map['createdAt'] is String
          ? DateTime.parse(map['createdAt'] as String)
          : DateTime.now(),
    );
  }
}
