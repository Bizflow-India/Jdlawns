/// Attendance status options for lawn staff members.
enum AttendanceStatus {
  present,
  halfDay,
  absent,
}

/// Represents a lawn staff member (manager, cleaner, cook, security, etc.).
class StaffMember {
  const StaffMember({
    required this.id,
    required this.name,
    required this.role,
    this.phone = '',
    this.dailyWage = 0.0,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String role;
  final String phone;
  final double dailyWage;
  final bool isActive;

  StaffMember copyWith({
    String? id,
    String? name,
    String? role,
    String? phone,
    double? dailyWage,
    bool? isActive,
  }) {
    return StaffMember(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      dailyWage: dailyWage ?? this.dailyWage,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'phone': phone,
      'dailyWage': dailyWage,
      'isActive': isActive,
    };
  }

  factory StaffMember.fromMap(Map<String, dynamic> map) {
    return StaffMember(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      role: (map['role'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      dailyWage: (map['dailyWage'] as num?)?.toDouble() ?? 0.0,
      isActive: (map['isActive'] as bool?) ?? true,
    );
  }
}

/// Daily attendance record for a single [StaffMember] on a specific calendar date.
class StaffAttendanceRecord {
  StaffAttendanceRecord({
    required this.id,
    required this.staffId,
    required DateTime date,
    required this.status,
  }) : date = DateTime(date.year, date.month, date.day);

  final String id;
  final String staffId;
  final DateTime date;
  final AttendanceStatus status;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'staffId': staffId,
      'date': date.toIso8601String(),
      'status': status.name,
    };
  }

  factory StaffAttendanceRecord.fromMap(Map<String, dynamic> map) {
    return StaffAttendanceRecord(
      id: map['id'] as String,
      staffId: (map['staffId'] as String?) ?? '',
      date: DateTime.parse(map['date'] as String),
      status: AttendanceStatus.values.byName(
        (map['status'] as String?) ?? 'present',
      ),
    );
  }
}
