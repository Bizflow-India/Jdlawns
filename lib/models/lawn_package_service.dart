import '../core/localization/app_strings.dart';

/// Represents a configurable lawn service or add-on package stored in the
/// `lawn_services` Firestore collection (e.g., Mandap, DJ & Sound, Generator).
class LawnPackageService {
  const LawnPackageService({
    required this.id,
    required this.name,
    this.nameMr = '',
    this.description = '',
    required this.price,
    this.unit = 'Per Event',
    this.isActive = true,
    this.createdAt,
  });

  final String id;
  final String name;
  final String nameMr;
  final String description;
  final double price;
  final String unit;
  final bool isActive;
  final DateTime? createdAt;

  String localizedName(AppLocale locale) {
    if (locale == AppLocale.mr && nameMr.trim().isNotEmpty) {
      return nameMr.trim();
    }
    return name;
  }

  LawnPackageService copyWith({
    String? id,
    String? name,
    String? nameMr,
    String? description,
    double? price,
    String? unit,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return LawnPackageService(
      id: id ?? this.id,
      name: name ?? this.name,
      nameMr: nameMr ?? this.nameMr,
      description: description ?? this.description,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'nameMr': nameMr,
      'description': description,
      'price': price,
      'unit': unit,
      'isActive': isActive,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }

  factory LawnPackageService.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) {
    return LawnPackageService(
      id: (map['id'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? '',
      nameMr: (map['nameMr'] as String?) ?? '',
      description: (map['description'] as String?) ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      unit: (map['unit'] as String?) ?? 'Per Event',
      isActive: (map['isActive'] as bool?) ?? true,
      createdAt: map['createdAt'] is String
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }
}
