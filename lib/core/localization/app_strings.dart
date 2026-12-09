import '../../models/booking.dart';
import '../../models/enquiry.dart';
import '../../models/expense.dart';
import '../../models/financial_summary.dart';
import '../../services/lawn_service.dart';

/// Supported UI locales for the Lawn Booking application.
enum AppLocale { en, mr }

/// Strongly-typed bilingual string catalog for English (`en`) and Marathi (`mr`).
///
/// Using strongly-typed getters instead of untyped map keys prevents missing
/// translation keys at compile time.
class AppStrings {
  const AppStrings._(this.locale);

  factory AppStrings.of(AppLocale locale) =>
      locale == AppLocale.mr ? _marathi : _english;

  static const AppStrings _english = AppStrings._(AppLocale.en);
  static const AppStrings _marathi = AppStrings._(AppLocale.mr);

  final AppLocale locale;

  bool get isMr => locale == AppLocale.mr;

  String _t(String en, String mr) => isMr ? mr : en;

  // App Branding & Navigation
  String get appTitle => _t('Shubhangan Lawns', 'शुभांगण लॉन्स');
  String get appSubtitle =>
      _t('Lawn Booking & Accounts', 'लॉन बुकिंग आणि हिशोब');
  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return _t('Good Morning 👋', 'शुभ प्रभात 👋');
    if (hour < 17) return _t('Good Afternoon 👋', 'शुभ दुपार 👋');
    return _t('Good Evening 👋', 'शुभ संध्याकाळ 👋');
  }

  String get navDashboard => _t('Dashboard', 'डॅशबोर्ड');
  String get navBookings => _t('Bookings', 'बुकिंग्स');
  String get navExpenses => _t('Expenses', 'खर्च');
  String get navReports => _t('Reports', 'अहवाल');
  String get languageToggleLabel => _t('मराठी', 'EN');
  String get currentLanguageBadge => _t('EN', 'मराठी');
  String get switchLanguageTooltip =>
      _t('Switch to Marathi', 'इंग्रजी भाषा निवडा');
  String get quickAddTitle => _t('Quick Add', 'त्वरित नोंद');
  String get newBookingSub => _t(
    'Reserve Day or Night slot for an event',
    'कार्यक्रमासाठी दिवस किंवा रात्र सत्र बुक करा',
  );
  String get newExpenseSub => _t(
    'Record cleaning, diesel, staff or electricity cost',
    'स्वच्छता, डिझेल, कर्मचारी किंवा वीज खर्च नोंदवा',
  );
  String get quickActionsTitle => _t('Quick Actions', 'जलद कृती');
  String get qaBookTitle => _t('Book Lawn', 'लॉन बुकिंग');
  String get qaBookSub => _t('New Slot', 'नवीन सत्र');
  String get qaCalendarTitle => _t('Calendar', 'कॅलेंडर');
  String get qaCalendarSub => _t('Bookings', 'बुकिंग्स');
  String get qaExpenseTitle => _t('Expense', 'खर्च जोडा');
  String get qaExpenseSub => _t('Record', 'नोंद करा');
  String get qaReportsTitle => _t('Reports', 'अहवाल');
  String get qaReportsSub => _t('Summary', 'तपशील पहा');
  String get heroCardTitle =>
      _t('Net Cashflow (Paid - Exp.)', 'निव्वळ शिल्लक (जमा - खर्च)');
  String get heroShortValue => _t('Booking Value', 'एकूण रक्कम');
  String get heroShortPaid => _t('Paid', 'जमा');
  String get heroShortPending => _t('Pending', 'बाकी');
  String get heroShortExpenses => _t('Expenses', 'खर्च');
  String pendingBookingsBadge(int count) =>
      isMr ? '$count बाकी बुकिंग्स' : '$count Due';

  // Common Actions & Words
  String get today => _t('Today', 'आज');
  String get tomorrow => _t('Tomorrow', 'उद्या');
  String get yesterday => _t('Yesterday', 'काल');
  String get pickDate => _t('Pick Date', 'तारीख निवडा');
  String get selectRange => _t('Date Range', 'कालावधी निवडा');
  String get clear => _t('Clear', 'साफ करा');
  String get cancel => _t('Cancel', 'रद्द करा');
  String get save => _t('Save', 'जतन करा');
  String get update => _t('Update', 'अपडेट करा');
  String get delete => _t('Delete', 'हटवा');
  String get edit => _t('Edit', 'बदला');
  String get close => _t('Close', 'बंद करा');
  String get all => _t('All', 'सर्व');
  String get optional => _t('Optional', 'ऐच्छिक');
  String get notes => _t('Notes', 'टीप');
  String get date => _t('Date', 'तारीख');

  // Slots & Availability
  String get daySlot => _t('Day Slot', 'दिवस सत्र');
  String get nightSlot => _t('Night Slot', 'रात्र सत्र');
  String get dayShort => _t('Day', 'दिवस');
  String get nightShort => _t('Night', 'रात्र');
  String get fullDay => _t('Full Day', 'पूर्ण दिवस');
  String get dayTiming => _t('7:00 AM – 4:00 PM', 'सकाळी 7:00 – दुपारी 4:00');
  String get nightTiming =>
      _t('5:00 PM – 11:30 PM', 'संध्या. 5:00 – रात्री 11:30');
  String get available => _t('Available', 'उपलब्ध');
  String get booked => _t('Booked', 'बुक');
  String get fullDayBooked => _t('Full Day Booked', 'पूर्ण दिवस बुक');
  String get oneSlotAvailable => _t('1 Slot Open', '1 सत्र उपलब्ध');
  String get bothSlotsAvailable =>
      _t('Both Slots Open', 'दोन्ही सत्रे उपलब्ध');
  String get bookSlotAction => _t('Book Slot', 'सत्र बुक करा');
  String get viewDetailsAction => _t('View Details', 'तपशील पहा');
  String get slotConflictTitle =>
      _t('Slot Already Booked', 'हे सत्र आधीच बुक आहे');
  String slotConflictDescription(String customerName, BookingSlot slot) {
    final slotLabel = slot == BookingSlot.day ? daySlot : nightSlot;
    return isMr
        ? '$slotLabel आधीच "$customerName" यांच्या नावाने बुक आहे. दुहेरी बुकिंग टाळण्यासाठी कृपया दुसरे सत्र किंवा तारीख निवडा.'
        : '$slotLabel is already booked by "$customerName". Please pick another slot or date to avoid double booking.';
  }

  String availabilitySummaryLabel(DateSlotAvailability status) {
    switch (status) {
      case DateSlotAvailability.available:
        return bothSlotsAvailable;
      case DateSlotAvailability.dayBooked:
        return _t('Day Booked • Night Open', 'दिवस बुक • रात्र उपलब्ध');
      case DateSlotAvailability.nightBooked:
        return _t('Day Open • Night Booked', 'दिवस उपलब्ध • रात्र बुक');
      case DateSlotAvailability.fullDayBooked:
        return fullDayBooked;
    }
  }

  // Enums
  String slotLabel(BookingSlot slot) =>
      slot == BookingSlot.day ? daySlot : nightSlot;

  String slotShortLabel(BookingSlot slot) =>
      slot == BookingSlot.day ? dayShort : nightShort;

  String bookingStatusLabel(BookingStatus status) {
    switch (status) {
      case BookingStatus.confirmed:
        return _t('Confirmed', 'निश्चित');
      case BookingStatus.tentative:
        return _t('Tentative / Hold', 'तात्पुरते');
      case BookingStatus.completed:
        return _t('Completed', 'पूर्ण झाले');
      case BookingStatus.cancelled:
        return _t('Cancelled', 'रद्द');
    }
  }

  String eventTypeLabel(EventType type) {
    switch (type) {
      case EventType.wedding:
        return _t('Wedding', 'लग्न / विवाह');
      case EventType.reception:
        return _t('Reception', 'स्वागत समारंभ');
      case EventType.engagement:
        return _t('Engagement', 'साखरपुडा');
      case EventType.birthday:
        return _t('Birthday', 'वाढदिवस');
      case EventType.corporate:
        return _t('Corporate', 'कॉर्पोरेट');
      case EventType.other:
        return _t('Other', 'इतर');
    }
  }

  String paymentModeLabel(PaymentMode mode) {
    switch (mode) {
      case PaymentMode.cash:
        return _t('Cash', 'रोख');
      case PaymentMode.upi:
        return _t('UPI', 'यूपीआय');
      case PaymentMode.bankTransfer:
        return _t('Bank Transfer', 'बँक ट्रान्सफर');
    }
  }

  String expenseCategoryLabel(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.cleaning:
        return _t('Cleaning', 'स्वच्छता');
      case ExpenseCategory.generator:
        return _t('Generator / Diesel', 'जनरेटर / डिझेल');
      case ExpenseCategory.staff:
        return _t('Staff / Security', 'कर्मचारी / सुरक्षा');
      case ExpenseCategory.decoration:
        return _t('Decoration / Maint.', 'सजावट / देखभाल');
      case ExpenseCategory.electricity:
        return _t('Electricity', 'वीज बिल');
      case ExpenseCategory.misc:
        return _t('Miscellaneous', 'इतर खर्च');
    }
  }

  // Date & Currency Formatting
  static const List<String> _enMonthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _mrMonthsShort = [
    'जाने',
    'फेब्रु',
    'मार्च',
    'एप्रि',
    'मे',
    'जून',
    'जुलै',
    'ऑग',
    'सप्टें',
    'ऑक्टो',
    'नोव्हें',
    'डिसें',
  ];

  static const List<String> _enMonthsFull = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _mrMonthsFull = [
    'जानेवारी',
    'फेब्रुवारी',
    'मार्च',
    'एप्रिल',
    'मे',
    'जून',
    'जुलै',
    'ऑगस्ट',
    'सप्टेंबर',
    'ऑक्टोबर',
    'नोव्हेंबर',
    'डिसेंबर',
  ];

  static const List<String> _enWeekdaysShort = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _mrWeekdaysShort = [
    'सोम',
    'मंगळ',
    'बुध',
    'गुरु',
    'शुक्र',
    'शनि',
    'रवि',
  ];

  List<String> get weekdaysShort => isMr ? _mrWeekdaysShort : _enWeekdaysShort;

  String monthYear(DateTime date) {
    final months = isMr ? _mrMonthsFull : _enMonthsFull;
    return '${months[date.month - 1]} ${date.year}';
  }

  String formatDate(DateTime date) {
    final months = isMr ? _mrMonthsShort : _enMonthsShort;
    final day = date.day.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}';
  }

  String formatDateWithWeekday(DateTime date) {
    final w = weekdaysShort[date.weekday - 1];
    return '$w, ${formatDate(date)}';
  }

  String formatDateShort(DateTime date) {
    final months = isMr ? _mrMonthsShort : _enMonthsShort;
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]}';
  }

  String formatRelativeTag(DateTime date) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = d.difference(todayDate).inDays;
    if (diff == 0) return today;
    if (diff == 1) return tomorrow;
    if (diff == -1) return yesterday;
    return weekdaysShort[date.weekday - 1];
  }

  String formatCurrency(double amount) => LawnService.formatInr(amount);

  // Dashboard Screen
  String get slotAvailabilityForDate =>
      _t('Slot Availability', 'सत्र उपलब्धता');
  String get financialSummary => _t('Financial Overview', 'आर्थिक सारांश');
  String get overallStats => _t('Overall Business', 'एकूण व्यवहार');
  String get selectedDateStats =>
      _t('Selected Date Summary', 'निवडलेल्या तारखेचा सारांश');
  String get totalBookings => _t('Total Bookings', 'एकूण बुकिंग्स');
  String get totalBookingValue => _t('Total Booking Value', 'एकूण बुकिंग रक्कम');
  String get totalPaidCollected => _t('Paid / Advance', 'जमा / ॲडव्हान्स');
  String get totalRemainingBalance => _t('Remaining Balance', 'येणे बाकी');
  String get totalExpenses => _t('Total Expenses', 'एकूण खर्च');
  String get netProfit => _t('Net Profit (Paid - Exp.)', 'निव्वळ नफा (जमा - खर्च)');
  String get netCashflow => _t('Net Cashflow', 'निव्वळ रोकड');
  String get estimatedNet => _t('Estimated Net', 'अंदाजित निव्वळ');
  String dayNightSplit(int dayCount, int nightCount) => isMr
      ? 'दिवस: $dayCount  •  रात्र: $nightCount'
      : 'Day: $dayCount  •  Night: $nightCount';
  String get newBookingButton => _t('+ New Booking', '+ नवीन बुकिंग');
  String get addExpenseButton => _t('+ Add Expense', '+ नवीन खर्च');
  String get upcomingBookings => _t('Upcoming Bookings', 'पुढील बुकिंग्स');
  String get viewAll => _t('View All', 'सर्व पहा');
  String get noUpcomingBookings =>
      _t('No upcoming bookings yet.', 'पुढील बुकिंग्स नाहीत.');

  // Bookings Screen & Filters
  String get calendarView => _t('Calendar', 'कॅलेंडर');
  String get listView => _t('List', 'यादी');
  String get searchCustomerHint =>
      _t('Search by customer or phone...', 'ग्राहक किंवा मोबाईल शोधा...');
  String get filterAll => _t('All', 'सर्व');
  String get filterSelectedDate => _t('Selected Date', 'निवडलेली तारीख');
  String get filterUpcoming => _t('Upcoming', 'पुढील');
  String get filterPast => _t('Past', 'मागील');
  String get filterPendingPayment => _t('Pending Balance', 'बाकी रक्कम');
  String get filterFullyPaid => _t('Fully Paid', 'पूर्ण जमा');
  String get totalLabel => _t('Total', 'एकूण');
  String get paidLabel => _t('Paid', 'जमा');
  String get remainingLabel => _t('Remaining', 'बाकी');
  String get fullyPaidBadge => _t('Fully Paid', 'पूर्ण जमा');
  String get paymentPendingBadge => _t('Balance Due', 'रक्कम बाकी');
  String get noBookingsFound =>
      _t('No bookings match the selected filters.', 'निवडलेल्या फिल्टरनुसार बुकिंग आढळले नाही.');
  String bookingsCountLabel(int count) =>
      isMr ? '$count बुकिंग्स' : '$count ${count == 1 ? 'Booking' : 'Bookings'}';
  String get calendarLegend =>
      _t('Legend: Amber = Day • Indigo = Night • Teal = Full Day',
          'ओळख: केशरी = दिवस • निळा = रात्र • हिरवा = पूर्ण दिवस');

  // Booking Details Screen
  String get bookingDetails => _t('Booking Details', 'बुकिंग तपशील');
  String get customerInfo => _t('Customer Information', 'ग्राहक माहिती');
  String get phoneLabel => _t('Phone', 'मोबाईल');
  String get alternatePhoneLabel => _t('Alternate Contact', 'पर्यायी संपर्क');
  String get addressLabel => _t('Address', 'पत्ता');
  String get eventTypeLabelTitle => _t('Event Type', 'कार्यक्रमाचा प्रकार');
  String get paymentSummaryTitle => _t('Payment Summary', 'पेमेंट सारांश');
  String get paymentHistoryTitle => _t('Payment History', 'पेमेंट इतिहास');
  String get noPaymentsRecorded =>
      _t('No payments recorded yet.', 'अद्याप कोणतेही पेमेंट नोंदवलेले नाही.');
  String get recordPaymentAction =>
      _t('Record Payment / Advance', 'नवीन पेमेंट / ॲडव्हान्स नोंदवा');
  String get fillRemainingBalance =>
      _t('Pay Full Balance', 'पूर्ण बाकी भरा');
  String get paymentAmount => _t('Payment Amount (₹)', 'पेमेंट रक्कम (₹)');
  String get paymentDate => _t('Payment Date', 'पेमेंट तारीख');
  String get paymentModeTitle => _t('Payment Mode', 'पेमेंट पद्धत');
  String get paymentNoteHint =>
      _t('e.g., 2nd installment / Final settlement', 'उदा. दुसरा हप्ता / अंतिम रक्कम');
  String get paymentRecordedSuccess =>
      _t('Payment recorded & balance updated', 'पेमेंट नोंदवले व बाकी रक्कम अपडेट झाली');
  String get updateStatusTitle => _t('Update Status', 'स्थिती बदला');
  String get deleteBookingTitle => _t('Delete Booking?', 'बुकिंग हटवायचे का?');
  String get deleteBookingConfirm => _t(
        'This will permanently remove this booking and its payment records.',
        'हे बुकिंग आणि त्याचे पेमेंट तपशील कायमचे हटवले जातील.',
      );
  String get cancelBookingAction => _t('Cancel Booking', 'बुकिंग रद्द करा');
  String get statusUpdated => _t('Booking status updated', 'बुकिंग स्थिती अपडेट झाली');

  // Add / Edit Booking Form
  String get addBookingTitle => _t('New Lawn Booking', 'नवीन लॉन बुकिंग');
  String get editBookingTitle => _t('Edit Booking', 'बुकिंग बदला');
  String get bookingDateLabel => _t('Booking Date', 'बुकिंग तारीख');
  String get selectSlotLabel => _t('Select Slot', 'सत्र निवडा');
  String get customerNameLabel => _t('Customer / Party Name', 'ग्राहक / पार्टीचे नाव');
  String get customerNameHint =>
      _t('e.g., Rajesh & Sneha Kulkarni', 'उदा. राजेश आणि स्नेहा कुलकर्णी');
  String get phoneNumberLabel => _t('Phone Number', 'मोबाईल नंबर');
  String get phoneNumberHint => _t('e.g., 98230 45120', 'उदा. 98230 45120');
  String get alternatePhoneHint =>
      _t('Optional secondary number', 'पर्यायी मोबाईल नंबर (ऐच्छिक)');
  String get addressHint => _t('City / Locality', 'शहर / पत्ता');
  String get notesHint =>
      _t('Guest count, stage requirements, special notes...', 'पाहुण्यांची संख्या, सजावट, विशेष सूचना...');
  String get totalLawnAmountLabel =>
      _t('Total Lawn / Package Amount (₹)', 'एकूण लॉन / पॅकेज रक्कम (₹)');
  String get baseLawnAmountLabel =>
      _t('Basic Lawn Rate (₹)', 'बेसिक लॉन दर (₹)');
  String basicRatePillLabel(double rate) =>
      isMr ? 'बेसिक दर: ${formatCurrency(rate)}' : 'Basic Rate: ${formatCurrency(rate)}';
  String get quickAddServicesTitle =>
      _t('Quick Add Extra Services', 'अतिरिक्त सेवा त्वरित जोडा');
  String get totalPayableHeading =>
      _t('Total Booking Payment', 'एकूण बुकिंग रक्कम');
  String get extraChargesLabel =>
      _t('Extra Items / Charges', 'अतिरिक्त खर्च / वस्तू');
  String get grandTotalLabel =>
      _t('Grand Total Amount', 'एकूण देय रक्कम');
  String get addExtraItem => _t('Add Item', 'नवीन वस्तू जोडा');
  String get editExtraItem => _t('Edit Item', 'वस्तू बदला');
  String get itemContentLabel =>
      _t('Content / Item Name', 'वस्तू / कामाचे नाव');
  String get itemContentHint =>
      _t('e.g., Plastic Chairs / Extra Lights', 'उदा. खुर्च्या / अतिरिक्त लाईट');
  String get itemRateLabel => _t('Rate (₹)', 'दर (₹)');
  String get itemQtyLabel => _t('Qty', 'संख्या');
  String get itemTotalLabel => _t('Amount', 'रक्कम');
  String get noExtraItemsHint => _t(
    'No extra items added. Tap "+ Add Item" for chairs, stage, sound, etc.',
    'कोणत्याही अतिरिक्त वस्तू नाहीत. खुर्च्या, जनरेटर इ. जोडण्यासाठी "+ नवीन वस्तू जोडा" वर क्लिक करा.',
  );
  String get initialAdvanceLabel =>
      _t('Initial Advance Amount (₹) *', 'सुरुवातीचा ॲडव्हान्स (₹) *');
  String get errorAdvanceRequired => _t(
    'Initial advance payment is compulsory (must be > ₹0)',
    'बुकिंगसाठी सुरुवातीचा ॲडव्हान्स भरणे अनिवार्य आहे (₹0 पेक्षा जास्त)',
  );
  String get advanceDateLabel => _t('Advance Date', 'ॲडव्हान्स तारीख');
  String get advanceNoteLabel => _t('Advance Note', 'ॲडव्हान्स टीप');
  String get saveBookingButton => _t('Confirm & Save Booking', 'बुकिंग जतन करा');
  String get updateBookingButton => _t('Save Changes', 'बदल जतन करा');
  String get bookingCreatedSuccess =>
      _t('Booking created successfully!', 'नवीन बुकिंग यशस्वीरित्या जतन झाले!');
  String get bookingUpdatedSuccess =>
      _t('Booking updated successfully!', 'बुकिंग यशस्वीरित्या अपडेट झाले!');

  // Validation
  String get errorRequired => _t('This field is required', 'ही माहिती आवश्यक आहे');
  String get errorInvalidPhone =>
      _t('Enter a valid 10-digit phone number', 'वैध 10 अंकी मोबाईल नंबर टाका');
  String get errorInvalidAmount =>
      _t('Enter a valid amount greater than 0', '0 पेक्षा जास्त वैध रक्कम टाका');
  String get errorNegativeAmount =>
      _t('Amount cannot be negative', 'रक्कम ऋण असू शकत नाही');
  String get errorAdvanceExceedsTotal =>
      _t('Advance cannot exceed total booking amount',
          'ॲडव्हान्स रक्कम एकूण रकमेपेक्षा जास्त असू शकत नाही');
  String get errorAmountBelowPaid =>
      _t('Total amount cannot be less than already paid amount',
          'एकूण रक्कम आधीच जमा केलेल्या रकमेपेक्षा कमी असू शकत नाही');
  String get errorSlotConflict =>
      _t('Selected date and slot is already booked',
          'निवडलेली तारीख आणि सत्र आधीच बुक केलेले आहे');

  // Expenses Screen
  String get expensesHeader => _t('Lawn Expenses', 'लॉन खर्च');
  String get addExpenseTitle => _t('Add Expense', 'नवीन खर्च नोंदवा');
  String get editExpenseTitle => _t('Edit Expense', 'खर्च बदला');
  String get expenseTitleLabel => _t('Expense Description', 'खर्चाचे वर्णन');
  String get expenseTitleHint =>
      _t('e.g., Diesel for backup generator', 'उदा. जनरेटरसाठी डिझेल');
  String get expenseCategoryLabelTitle => _t('Category', 'खर्चाचा प्रकार');
  String get expenseAmountLabel => _t('Amount (₹)', 'रक्कम (₹)');
  String get linkedBookingLabel =>
      _t('Linked Booking (Optional)', 'संबंधित बुकिंग (ऐच्छिक)');
  String get generalLawnExpense =>
      _t('General Lawn Expense (No Booking)', 'सर्वसाधारण लॉन खर्च (कोणत्याही बुकिंगशिवाय)');
  String get deleteExpenseTitle => _t('Delete Expense?', 'खर्च हटवायचा का?');
  String get deleteExpenseConfirm => _t(
        'Are you sure you want to delete this expense record?',
        'तुम्हाला खात्री आहे की हा खर्च हटवायचा आहे?',
      );
  String get noExpensesFound =>
      _t('No expenses found for the selected filter.', 'निवडलेल्या फिल्टरमध्ये खर्च आढळले नाहीत.');
  String expenseItemsCount(int count) =>
      isMr ? '$count नोंदी' : '$count ${count == 1 ? 'Entry' : 'Entries'}';
  String get expenseSavedSuccess => _t('Expense saved', 'खर्च जतन झाला');
  String get expenseDeletedSuccess => _t('Expense deleted', 'खर्च हटवला');

  // Reports Screen
  String get reportsHeader => _t('Financial Reports', 'आर्थिक अहवाल');
  String get filterPeriodLabel => _t('Report Period', 'अहवाल कालावधी');
  String get presetAllTime => _t('All Time', 'संपूर्ण कालावधी');
  String get presetThisMonth => _t('This Month', 'हा महिना');
  String get presetNext30Days => _t('Next 30 Days', 'पुढील 30 दिवस');
  String get presetCustom => _t('Custom Range', 'कालावधी निवडा');
  String get fromDateLabel => _t('From', 'पासून');
  String get toDateLabel => _t('To', 'पर्यंत');
  String get expenseBreakdownTitle =>
      _t('Expenses by Category', 'प्रकारानुसार खर्च');
  String get dateWiseBreakdownTitle =>
      _t('Date-Wise Financial Breakdown', 'तारीखनिहाय आर्थिक तपशील');
  String get collectionRateLabel => _t('Collection Rate', 'वसुली दर');
  String get openSlotText => _t('Open', 'उपलब्ध');
  String get noReportData =>
      _t('No bookings or expenses in this date range.',
          'या कालावधीत कोणतेही बुकिंग किंवा खर्च नाहीत.');
  String get colDate => _t('Date', 'तारीख');
  String get colDay => _t('Day Slot', 'दिवस सत्र');
  String get colNight => _t('Night Slot', 'रात्र सत्र');
  String get colRevenue => _t('Revenue', 'एकूण रक्कम');
  String get colPaid => _t('Paid', 'जमा');
  String get colRemaining => _t('Remaining', 'बाकी');
  String get colExpenses => _t('Expenses', 'खर्च');
  String get colNet => _t('Net Balance', 'निव्वळ शिल्लक');

  // Lawn Settings Screen
  String get settingsTitle => _t('Lawn Settings', 'लॉन सेटिंग्ज');
  String get settingsTooltip => _t('Lawn Settings', 'लॉन सेटिंग्ज');
  String get lawnProfileSection => _t('Lawn Profile', 'लॉन माहिती');
  String get lawnNameLabel => _t('Lawn Name', 'लॉनचे नाव');
  String get lawnNameHint =>
      _t('e.g., Shubhangan Lawns', 'उदा. शुभांगण लॉन्स');
  String get lawnNameMrLabel =>
      _t('Lawn Name in Marathi (Optional)', 'मराठीत लॉनचे नाव (ऐच्छिक)');
  String get lawnNameMrHint =>
      _t('Leave blank to use main name', 'रिकामे ठेवल्यास मुख्य नाव दिसेल');
  String get ownerNameLabel =>
      _t('Owner / Manager Name', 'मालक / व्यवस्थापकाचे नाव');
  String get lawnAddressLabel =>
      _t('Lawn Address / City', 'लॉनचा पत्ता / शहर');
  String get capacityLabel =>
      _t('Guest Capacity', 'पाहुण्यांची क्षमता');
  String get guestsUnit => _t('Guests', 'पाहुणे');
  String get slotDefaultsSection =>
      _t('Slot Timings & Default Rates', 'सत्र वेळा व पॅकेज दर');
  String get dayTimingLabel => _t('Day Slot Timing', 'दिवस सत्राची वेळ');
  String get nightTimingLabel => _t('Night Slot Timing', 'रात्र सत्राची वेळ');
  String get defaultDayPriceLabel =>
      _t('Default Day Rate (₹)', 'दिवस सत्राचा दर (₹)');
  String get defaultNightPriceLabel =>
      _t('Default Night Rate (₹)', 'रात्र सत्राचा दर (₹)');
  String get languagePreferenceSection =>
      _t('App Language / भाषा', 'ॲप भाषा / Language');
  String get saveSettingsButton => _t('Save Settings', 'सेटिंग्ज जतन करा');
  String get resetDefaultsButton =>
      _t('Reset Defaults', 'मूळ सेटिंग्ज करा');
  String get settingsSavedSuccess =>
      _t('Lawn settings updated!', 'लॉन सेटिंग्ज जतन झाल्या!');
  String get settingsResetSuccess =>
      _t('Settings restored to defaults', 'मूळ सेटिंग्ज पुन्हा लागू झाल्या');
  String useDefaultRateLabel(double amount) => isMr
      ? 'डिफॉल्ट दर वापरा (${formatCurrency(amount)})'
      : 'Use default rate (${formatCurrency(amount)})';

  // Lawn Services Management (`lawn_services`)
  String get lawnServicesSection =>
      _t('Lawn Services & Add-ons', 'लॉन सेवा आणि पॅकेजेस');
  String get addServiceTitle => _t('Add Service', 'नवीन सेवा जोडा');
  String get editServiceTitle => _t('Edit Service', 'सेवा बदला');
  String get serviceNameLabel => _t('Service Name', 'सेवेचे नाव');
  String get serviceNameMrLabel =>
      _t('Marathi Name (Optional)', 'मराठी नाव (ऐच्छिक)');
  String get serviceDescLabel => _t('Description', 'वर्णन');
  String get servicePriceLabel => _t('Price (₹)', 'दर (₹)');
  String get serviceUnitLabel => _t('Unit (e.g. Per Event)', 'एकक (उदा. प्रति कार्यक्रम)');
  String get serviceActiveLabel => _t('Available for Bookings', 'बुकिंगसाठी उपलब्ध');
  String get noServicesYet => _t(
    'No lawn services added yet.',
    'अद्याप कोणत्याही लॉन सेवा जोडलेल्या नाहीत.',
  );
  String get serviceSavedSuccess => _t('Service saved', 'सेवा जतन झाली');
  String get serviceDeletedSuccess => _t('Service deleted', 'सेवा हटवली');

  String get syncSectionDummy => ''; // unused placeholder avoidance
  String get loadingData => _t('Loading lawn records...', 'माहिती लोड होत आहे...');
  String get loadMoreRecords => _t('Load Older Records', 'जुने रेकॉर्ड लोड करा');
  String get refreshAction => _t('Refresh', 'रीफ्रेश करा');
  String get operationFailedPrefix =>
      _t('Action could not be completed:', 'कृती पूर्ण होऊ शकली नाही:');

  // Bill / Invoice & Rules
  String get viewBillInvoice => _t('Bill / Invoice', 'बिल / पावती');
  String get billInvoiceTitle => _t('Lawn Bill / Invoice', 'लॉन बिल / पावती');
  String get invoiceNoLabel => _t('Invoice No', 'बिल क्रमांक');
  String get billToLabel => _t('Bill To', 'ग्राहकाचे नाव');
  String get particularsLabel => _t('Particulars', 'तपशील');
  String get baseLawnRentLine => _t('Base Lawn Rent', 'मूळ लॉन भाडे');
  String get paidInFullStamp => _t('PAID IN FULL', 'पूर्ण रक्कम जमा');
  String get balanceDueStamp => _t('BALANCE DUE', 'बाकी रक्कम');
  String get rulesAndConditionsTitle =>
      _t('Terms & Rules', 'लॉनचे नियम व अटी');
  String get invoiceRulesLabel =>
      _t('Bill / Invoice Rules', 'बिल / पावतीवरील नियम व अटी');
  String get invoiceRulesHint => _t(
    'Enter rules printed on customer bills/invoices...',
    'ग्राहकांच्या बिलावर दिसणारे नियम व अटी लिहा...',
  );
  String get copyBillButton => _t('Copy Bill Text', 'बिल कॉपी करा');
  String get billCopiedSuccess =>
      _t('Formatted bill copied to clipboard', 'बिल क्लिपबोर्डवर कॉपी झाले');

  // Enquiries (`enquiries`)
  String get enquiriesTitle => _t('Enquiries', 'चौकशी / इन्क्वायरी');
  String get bookingsTabLabel => _t('Bookings', 'बुकिंग्स');
  String get enquiriesTabLabel => _t('Enquiries', 'चौकशी');
  String get addEnquiryTitle => _t('Add Enquiry', 'नवीन चौकशी');
  String get editEnquiryTitle => _t('Edit Enquiry', 'चौकशी बदला');
  String get enquiryNameLabel => _t('Customer Name', 'ग्राहकाचे नाव');
  String get enquiryContactLabel => _t('Contact Number', 'संपर्क नंबर');
  String get enquiryOccasionLabel => _t('Occasion', 'कार्यक्रम / निमित्त');
  String get convertToBooking => _t('Convert to Booking', 'बुकिंगमध्ये रूपांतर करा');
  String get noEnquiriesFound => _t(
    'No enquiries recorded yet.',
    'अद्याप कोणतीही चौकशी नोंदवलेली नाही.',
  );
  String get enquirySavedSuccess => _t('Enquiry saved', 'चौकशी जतन झाली');
  String get enquiryDeletedSuccess => _t('Enquiry deleted', 'चौकशी हटवली');
  String get qaEnquiryTitle => _t('Enquiries', 'चौकशी');
  String get qaEnquirySub => _t('Leads', 'नोंद / पहा');
  String get newEnquirySub => _t(
    'Save customer enquiry with date, slot & occasion',
    'तारीख, सत्र आणि कार्यक्रमासह चौकशी जतन करा',
  );

  String enquiryStatusLabel(EnquiryStatus status) {
    switch (status) {
      case EnquiryStatus.pending:
        return _t('Pending', 'प्रलंबित');
      case EnquiryStatus.converted:
        return _t('Booked', 'बुक झाले');
      case EnquiryStatus.closed:
        return _t('Closed', 'बंद');
    }
  }

  // Dual Delete Confirmation & Payment CRUD
  String get confirmPermanentDeleteTitle =>
      _t('Final Confirmation', 'अंतिम खात्री करा');
  String get confirmPermanentDeleteMessage => _t(
    'This action cannot be undone. Are you sure you want to permanently delete this record?',
    'ही माहिती कायमची हटवली जाईल आणि परत मिळवता येणार नाही. तुम्हाला नक्की हटवायचे का?',
  );
  String get confirmDeleteButton =>
      _t('Confirm Delete', 'कायमचे हटवा');
  String get editPaymentTitle => _t('Edit Payment', 'पेमेंट बदला');
  String get deletePaymentTitle =>
      _t('Delete Payment?', 'पेमेंट हटवायचे का?');
  String get deletePaymentConfirm => _t(
    'Remove this payment entry and recalculate the remaining balance?',
    'ही पेमेंट नोंद हटवून बाकी रक्कम पुन्हा मोजायची का?',
  );
  String get paymentUpdatedSuccess =>
      _t('Payment updated & balance recalculated', 'पेमेंट अपडेट झाले व बाकी रक्कम मोजली');
  String get paymentDeletedSuccess =>
      _t('Payment deleted & balance updated', 'पेमेंट हटवले व बाकी रक्कम अपडेट झाली');

  // Cash Memo Format Labels
  String get cashMemoBadge => _t('CASH MEMO', 'कॅश मेमो');
  String get billDateLabel => _t('Date', 'दिनांक');
  String get mrMrsPrefix => _t('Mr./Mrs.', 'श्री./सौ.');
  String get residentShort => _t('At', 'रा.');
  String get eventDateShort => _t('Event Date', 'कार्यक्रम दिनांक');
  String get lawnParticularsHeader =>
      _t('Lawn Particulars', 'लॉन्ससाठी तपशील');
  String get packageHeader => _t('Package', 'पॅकेज');
  String get eventTotalAmountLabel =>
      _t('Event Total Amount', 'कार्यक्रम एकूण रक्कम');
  String get advancePaidLabel => _t('Advance', 'ॲडव्हान्स');
  String get receivedLabel => _t('Paid / Received', 'जमा');
  String get balanceDueLabel => _t('Balance', 'बाकी');
  String get customerSignLabel =>
      _t('Event Host Sign', 'कार्यक्रम देणार');
  String get lawnSignLabel =>
      _t('For JD Lawns', 'जे.डी. लॉन्स करीता');
  String get includedInPackageLabel =>
      _t('Included / Base', 'पॅकेजमध्ये समाविष्ट');
  String get selectFromServicesLabel =>
      _t('Select from Lawn Services', 'लॉन सेवांमधून निवडा');
  String get customItemOptionLabel =>
      _t('Custom / Other Item', 'इतर / नवीन वस्तू');
  String get shareWhatsAppButton =>
      _t('Share on WhatsApp', 'WhatsApp वर शेअर करा');
  String get downloadPdfTooltip =>
      _t('Download / Print PDF', 'PDF डाउनलोड / प्रिंट करा');
  String get whatsappOpenFailed => _t(
    'Could not open WhatsApp. Bill text copied to clipboard!',
    'WhatsApp उघडता आले नाही. बिल क्लिपबोर्डवर कॉपी केले आहे!',
  );

  // Rental vs Package Booking Mode
  String get bookingModeLabel => _t('Booking Mode', 'बुकिंग प्रकार');
  String get rentalModeLabel => _t('Rental', 'रेन्टल');
  String get packageModeLabel => _t('Package', 'पॅकेज');
  String get foodCateringSection =>
      _t('Food / Catering Package', 'जेवण / कॅटरिंग पॅकेज');
  String get guestCountLabel => _t('Guests (Count)', 'पाहुणे संख्या');
  String get perPlateRateLabel => _t('Per Plate Rate (₹)', 'प्रति ताट दर (₹)');
  String get foodDetailsLabel =>
      _t('Food / Menu Items', 'जेवण / मेनू तपशील');
  String get foodDetailsHint =>
      _t('e.g. Bundi, Dal, Rice, Puri, Bhaji, Papad', 'उदा. बुंदी, डाळ, भात, पुरी, भाजी, पापड');
  String get foodChargesLabel =>
      _t('Food / Catering Total', 'जेवण / कॅटरिंग रक्कम');

  // Staff Attendance
  String get staffAttendanceTitle =>
      _t('Staff Attendance', 'कर्मचारी हजेरी');
  String get staffAttendanceSub =>
      _t('Daily staff attendance & wages', 'दैनंदिन कर्मचारी हजेरी व मजुरी');
  String get addStaffTitle => _t('Add Staff', 'नवीन कर्मचारी जोडा');
  String get editStaffTitle => _t('Edit Staff', 'कर्मचारी माहिती बदला');
  String get staffNameLabel => _t('Staff Name', 'कर्मचारी नाव');
  String get staffRoleLabel => _t('Role / Work', 'काम / पद');
  String get staffRoleHint =>
      _t('e.g. Manager, Cleaner, Cook, Security', 'उदा. मॅनेजर, स्वच्छता, कूक, सुरक्षा');
  String get dailyWageLabel => _t('Daily Wage (₹)', 'दैनिक मजुरी (₹)');
  String get presentLabel => _t('Present', 'हजर');
  String get halfDayLabel => _t('Half Day', 'अर्धा दिवस');
  String get absentLabel => _t('Absent', 'गैरहजर');
  String get noStaffYet => _t(
    'No staff members added yet. Tap "+ Add Staff" to begin.',
    'अद्याप कोणतेही कर्मचारी जोडलेले नाहीत. सुरू करण्यासाठी "+ नवीन कर्मचारी जोडा" वर क्लिक करा.',
  );
  String get staffSavedSuccess =>
      _t('Staff member saved', 'कर्मचारी माहिती जतन झाली');
  String get staffDeletedSuccess =>
      _t('Staff member deleted', 'कर्मचारी हटवला');
  String get attendanceSavedSuccess =>
      _t('Attendance updated', 'हजेरी अपडेट झाली');
  String get todayWagesLabel =>
      _t('Payable Wages', 'देय मजुरी');
}
