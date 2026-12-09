import '../core/localization/app_strings.dart';

/// Configurable lawn profile, slot timings, and default package pricing.
class LawnSettings {
  const LawnSettings({
    this.customName,
    this.customNameMr,
    this.ownerName = 'Prashant Deshpande',
    this.contactPhone = '8956403076',
    this.address = 'Paud Road, Pune',
    this.capacity = 800,
    this.daySlotTiming = '7:00 AM – 4:00 PM',
    this.nightSlotTiming = '5:00 PM – 11:30 PM',
    this.defaultDayPrice = 27000,
    this.defaultNightPrice = 32000,
    this.invoiceRules = defaultInvoiceRulesText,
    this.invoiceRulesMr = defaultInvoiceRulesTextMr,
  });

  static const String defaultInvoiceRulesText =
      '1. Advance payment is mandatory and non-refundable upon cancellation.\n'
      '2. Day slot: 7:00 AM – 4:00 PM | Night slot: 5:00 PM – 11:30 PM.\n'
      '3. DJ / sound systems must stop strictly by 10:00 PM.\n'
      '4. Full remaining balance must be paid before event start.\n'
      '5. Any damage to lawn property or equipment will be charged extra.';

  static const String defaultInvoiceRulesTextMr =
      '१. बुकिंगसाठी ॲडव्हान्स रक्कम भरणे अनिवार्य आहे व बुकिंग रद्द केल्यास ती परत मिळणार नाही.\n'
      '२. दिवस सत्र: सकाळी ७:०० ते दुपारी ४:०० | रात्र सत्र: संध्या. ५:०० ते रात्री ११:३०.\n'
      '३. डी.जे. / साऊंड सिस्टीम रात्री १०:०० वाजेपर्यंत बंद करणे बंधनकारक राहील.\n'
      '४. कार्यक्रम सुरू होण्यापूर्वी संपूर्ण बाकी रक्कम जमा करणे आवश्यक आहे.\n'
      '५. लॉनच्या साहित्याचे किंवा मालमत्तेचे नुकसान झाल्यास त्याचा खर्च वेगळा आकारला जाईल.';

  final String? customName;
  final String? customNameMr;
  final String ownerName;
  final String contactPhone;
  final String address;
  final int capacity;
  final String daySlotTiming;
  final String nightSlotTiming;
  final double defaultDayPrice;
  final double defaultNightPrice;
  final String invoiceRules;
  final String invoiceRulesMr;

  String localizedInvoiceRules(AppLocale locale) {
    if (locale == AppLocale.mr) {
      return invoiceRulesMr.trim().isNotEmpty
          ? invoiceRulesMr
          : defaultInvoiceRulesTextMr;
    }
    return invoiceRules.trim().isNotEmpty
        ? invoiceRules
        : defaultInvoiceRulesText;
  }

  /// Resolves the lawn name for [locale], falling back cleanly to the
  /// primary custom name or localized default.
  String displayName(AppLocale locale) {
    final en = customName?.trim() ?? '';
    final mr = customNameMr?.trim() ?? '';

    if (locale == AppLocale.mr) {
      if (mr.isNotEmpty) return mr;
      if (en.isNotEmpty) return en;
      return 'शुभांगण लॉन्स';
    }
    if (en.isNotEmpty) return en;
    if (mr.isNotEmpty) return mr;
    return 'Shubhangan Lawns';
  }

  LawnSettings copyWith({
    String? customName,
    bool clearCustomName = false,
    String? customNameMr,
    bool clearCustomNameMr = false,
    String? ownerName,
    String? contactPhone,
    String? address,
    int? capacity,
    String? daySlotTiming,
    String? nightSlotTiming,
    double? defaultDayPrice,
    double? defaultNightPrice,
    String? invoiceRules,
    String? invoiceRulesMr,
  }) {
    return LawnSettings(
      customName: clearCustomName ? null : (customName ?? this.customName),
      customNameMr: clearCustomNameMr
          ? null
          : (customNameMr ?? this.customNameMr),
      ownerName: ownerName ?? this.ownerName,
      contactPhone: contactPhone ?? this.contactPhone,
      address: address ?? this.address,
      capacity: capacity ?? this.capacity,
      daySlotTiming: daySlotTiming ?? this.daySlotTiming,
      nightSlotTiming: nightSlotTiming ?? this.nightSlotTiming,
      defaultDayPrice: defaultDayPrice ?? this.defaultDayPrice,
      defaultNightPrice: defaultNightPrice ?? this.defaultNightPrice,
      invoiceRules: invoiceRules ?? this.invoiceRules,
      invoiceRulesMr: invoiceRulesMr ?? this.invoiceRulesMr,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customName': customName,
      'customNameMr': customNameMr,
      'ownerName': ownerName,
      'contactPhone': contactPhone,
      'address': address,
      'capacity': capacity,
      'daySlotTiming': daySlotTiming,
      'nightSlotTiming': nightSlotTiming,
      'defaultDayPrice': defaultDayPrice,
      'defaultNightPrice': defaultNightPrice,
      'invoiceRules': invoiceRules,
      'invoiceRulesMr': invoiceRulesMr,
    };
  }

  factory LawnSettings.fromMap(Map<String, dynamic> map) {
    return LawnSettings(
      customName: map['customName'] as String?,
      customNameMr: map['customNameMr'] as String?,
      ownerName: (map['ownerName'] as String?) ?? '',
      contactPhone: (map['contactPhone'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      capacity: (map['capacity'] as num?)?.toInt() ?? 800,
      daySlotTiming: (map['daySlotTiming'] as String?) ?? '7:00 AM – 4:00 PM',
      nightSlotTiming:
          (map['nightSlotTiming'] as String?) ?? '5:00 PM – 11:30 PM',
      defaultDayPrice: (map['defaultDayPrice'] as num?)?.toDouble() ?? 27000,
      defaultNightPrice:
          (map['defaultNightPrice'] as num?)?.toDouble() ?? 32000,
      invoiceRules:
          (map['invoiceRules'] as String?) ?? defaultInvoiceRulesText,
      invoiceRulesMr:
          (map['invoiceRulesMr'] as String?) ?? defaultInvoiceRulesTextMr,
    );
  }
}
