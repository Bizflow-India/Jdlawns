import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lawn_booking/app_state.dart';
import 'package:lawn_booking/firebase_options.dart';
import 'package:lawn_booking/main.dart';
import 'package:lawn_booking/repositories/firestore_lawn_repository.dart';
import 'package:lawn_booking/screens/add_booking_screen.dart';
import 'package:lawn_booking/screens/booking_invoice_screen.dart';
import 'package:lawn_booking/screens/dashboard_screen.dart';
import 'package:lawn_booking/screens/enquiries_screen.dart';
import 'package:lawn_booking/screens/settings_screen.dart';
import 'package:lawn_booking/screens/staff_attendance_screen.dart';
import 'package:lawn_booking/services/lawn_service.dart';

void main() {
  group('LawnService, Models & Firestore keys unit tests', () {
    test('DefaultFirebaseOptions targets jd-lawns for Android and Web', () {
      expect(DefaultFirebaseOptions.android.projectId, 'jd-lawns');
      expect(
        DefaultFirebaseOptions.android.appId,
        '1:749571599672:android:3c00c376a4b0587ca1e5cd',
      );
      expect(DefaultFirebaseOptions.web.projectId, 'jd-lawns');
      expect(
        DefaultFirebaseOptions.web.appId,
        '1:749571599672:web:b24cad525278d5ada1e5cd',
      );
    });

    test('formats Indian Rupee numbers accurately', () {
      expect(LawnService.formatInr(0), '₹0');
      expect(LawnService.formatInr(850), '₹850');
      expect(LawnService.formatInr(12500), '₹12,500');
      expect(LawnService.formatInr(125000), '₹1,25,000');
      expect(LawnService.formatInr(1234567), '₹12,34,567');
      expect(LawnService.formatInr(-4500), '-₹4,500');
    });

    test('serializes LawnPackageService and Firestore slot keys', () {
      const srv = LawnPackageService(
        id: 'srv_1',
        name: 'Floral Stage',
        nameMr: 'फुलांचे स्टेज',
        price: 15000,
        unit: 'Per Event',
      );
      final parsedSrv = LawnPackageService.fromMap(srv.toMap());
      expect(parsedSrv.localizedName(AppLocale.mr), 'फुलांचे स्टेज');
      expect(parsedSrv.price, 15000);

      expect(
        FirestoreLawnRepository.slotDocId(
          DateTime(2026, 12, 5),
          BookingSlot.night,
        ),
        '2026-12-05_night',
      );
    });

    test('prevents double-booking on same date and slot', () async {
      final refDate = DateTime(2026, 12, 10);
      final state = AppState(initialDate: refDate);

      expect(
        state.findSlotConflict(date: refDate, slot: BookingSlot.day),
        isNotNull,
      );
      expect(
        state.findSlotConflict(date: refDate, slot: BookingSlot.night),
        isNull,
      );

      await expectLater(
        state.addBooking(
          Booking(
            id: 'conflict_test',
            date: refDate,
            slot: BookingSlot.day,
            customerName: 'Test Party',
            phone: '9876543210',
            eventType: EventType.wedding,
            totalAmount: 90000,
          ),
        ),
        throwsA(isA<SlotConflictException>()),
      );

      await state.addBooking(
        Booking(
          id: 'night_ok',
          date: refDate,
          slot: BookingSlot.night,
          customerName: 'Evening Party',
          phone: '9876543210',
          eventType: EventType.reception,
          totalAmount: 100000,
        ),
      );
      expect(
        state.getSlotAvailability(refDate),
        DateSlotAvailability.fullDayBooked,
      );
    });

    test('calculates advances, remaining balance, and net cashflow', () async {
      final refDate = DateTime(2026, 12, 10);
      final state = AppState(initialDate: refDate);

      final booking = state.getBookingForDateAndSlot(refDate, BookingSlot.day)!;
      final beforeRemaining = booking.remainingAmount;
      final beforeSummary = state.getSummary();

      await state.addAdvancePayment(
        booking.id,
        AdvancePayment(
          id: 'adv_test',
          amount: 10000,
          date: refDate,
          mode: PaymentMode.upi,
          note: 'Test installment',
        ),
      );

      final updated = state.findBookingById(booking.id)!;
      expect(updated.remainingAmount, beforeRemaining - 10000);

      final afterSummary = state.getSummary();
      expect(afterSummary.totalPaid, beforeSummary.totalPaid + 10000);
      expect(
        afterSummary.netCashflow,
        afterSummary.totalPaid - afterSummary.totalExpenses,
      );
    });

    test('defaults rates to 27000/32000 and serializes extras and enquiries', () {
      const settings = LawnSettings();
      expect(settings.defaultDayPrice, 27000);
      expect(settings.defaultNightPrice, 32000);
      expect(settings.invoiceRules, isNotEmpty);

      final item = BookingExtraItem(
        id: 'itm_1',
        content: 'Plastic Chairs',
        rate: 25,
        quantity: 100,
      );
      expect(item.total, 2500);

      final booking = Booking(
        id: 'bk_extra_1',
        date: DateTime(2026, 12, 20),
        slot: BookingSlot.day,
        customerName: 'Patil Family',
        phone: '9823011223',
        eventType: EventType.wedding,
        totalAmount: 29500,
        baseAmount: 27000,
        extraItems: [item],
      );
      final parsedBooking = Booking.fromMap(booking.toMap());
      expect(parsedBooking.baseAmount, 27000);
      expect(parsedBooking.extraChargesTotal, 2500);
      expect(parsedBooking.extraItems.length, 1);
      expect(parsedBooking.extraItems.first.content, 'Plastic Chairs');
      expect(parsedBooking.totalAmount, 29500);

      final enquiry = Enquiry(
        id: 'enq_test_1',
        name: 'Omkar Joshi',
        date: DateTime(2026, 12, 25),
        slot: BookingSlot.night,
        contact: '9890011223',
        occasion: EventType.reception,
      );
      final parsedEnquiry = Enquiry.fromMap(enquiry.toMap());
      expect(parsedEnquiry.name, 'Omkar Joshi');
      expect(parsedEnquiry.slot, BookingSlot.night);
      expect(parsedEnquiry.occasion, EventType.reception);
      expect(parsedEnquiry.status, EnquiryStatus.pending);
    });
  });

  group('LawnBookingApp direct-to-Dashboard mobile view tests', () {
    testWidgets('launches directly to Dashboard in mobile app frame', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const LawnBookingApp());
      await tester.pumpAndSettle();

      final shellSize = tester.getSize(find.byType(HomeShell));
      expect(shellSize.width, inInclusiveRange(420, 430));
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.byType(BottomAppBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byKey(const ValueKey('center_add_fab')), findsOneWidget);
    });

    testWidgets('renders all tabs and toggles English/Marathi seamlessly', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const LawnBookingApp());
      await tester.pumpAndSettle();

      expect(find.text('Shubhangan Lawns'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('language_toggle_button')));
      await tester.pumpAndSettle();

      expect(find.text('शुभांगण लॉन्स'), findsOneWidget);
      expect(find.text('डॅशबोर्ड'), findsOneWidget);

      final bottomBar = find.byType(BottomAppBar);
      await tester.tap(
        find.descendant(of: bottomBar, matching: find.text('बुकिंग्स')),
      );
      await tester.pumpAndSettle();
      expect(find.text('सत्र बुक करा'), findsOneWidget);

      await tester.tap(
        find.descendant(of: bottomBar, matching: find.text('खर्च')),
      );
      await tester.pumpAndSettle();
      expect(find.text('एकूण खर्च'), findsOneWidget);

      await tester.tap(
        find.descendant(of: bottomBar, matching: find.text('अहवाल')),
      );
      await tester.pumpAndSettle();
      expect(find.text('अहवाल कालावधी'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('language_toggle_button')));
      await tester.pumpAndSettle();
      expect(find.text('Report Period'), findsOneWidget);
    });

    testWidgets('center + button opens quick add sheet for Booking & Expense', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const LawnBookingApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('center_add_fab')));
      await tester.pumpAndSettle();

      expect(find.text('Quick Add'), findsOneWidget);
      expect(find.text('New Booking'), findsOneWidget);
      expect(find.text('Add Expense'), findsOneWidget);
      expect(find.text('Enquiries'), findsWidgets);
    });

    testWidgets('records new advance payment and updates remaining balance', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const LawnBookingApp());
      await tester.pumpAndSettle();

      final viewDetailsBtn = find.text('View Details').first;
      await Scrollable.ensureVisible(
        tester.element(viewDetailsBtn),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(viewDetailsBtn);
      await tester.pumpAndSettle();

      expect(find.text('Booking Details'), findsOneWidget);
      expect(find.text('₹40,000'), findsOneWidget);

      await tester.tap(find.text('Record Payment / Advance'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, '10000');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('₹55,000'), findsOneWidget);
      expect(find.text('₹30,000'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('₹10,000'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('₹10,000'), findsOneWidget);
    });

    testWidgets('shows double-booking conflict warning on occupied slot', (
      WidgetTester tester,
    ) async {
      final refDate = DateTime(2026, 12, 10);
      final state = AppState(initialDate: refDate);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            home: AddBookingScreen(
              initialDate: refDate,
              initialSlot: BookingSlot.day,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Slot Already Booked'), findsOneWidget);
      expect(
        find.textContaining('Rajesh & Sneha Kulkarni'),
        findsWidgets,
      );
    });

    testWidgets('updates lawn name from Settings and reflects on Dashboard', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const LawnBookingApp());
      await tester.pumpAndSettle();

      expect(find.text('Shubhangan Lawns'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('settings_button')));
      await tester.pumpAndSettle();

      expect(find.text('Lawn Settings'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('lawn_name_field')),
        'Shivshakti Lawns',
      );
      final saveBtn = find.byKey(const ValueKey('save_settings_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Shivshakti Lawns'), findsOneWidget);
      expect(find.textContaining('Shivshakti Lawns •'), findsOneWidget);
    });

    testWidgets(
      'enforces default rates (27000/32000), compulsory advance, and extra items',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final openDate = DateTime(2026, 12, 28);
        final state = AppState(initialDate: openDate);

        await tester.pumpWidget(
          AppScope(
            state: state,
            child: MaterialApp(
              home: AddBookingScreen(
                initialDate: openDate,
                initialSlot: BookingSlot.day,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Day slot shows ₹27,000 basic rate badge and pre-populates 27000;
        // switching to Night shows ₹32,000 basic rate and updates field to 32000.
        expect(find.text('Basic Rate: ₹27,000'), findsOneWidget);
        expect(find.text('Basic Rate: ₹32,000'), findsOneWidget);

        final listScrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.widgetWithText(TextFormField, 'Basic Lawn Rate (₹)'),
          300,
          scrollable: listScrollable,
        );
        expect(find.text('27000'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Night Slot'),
          -300,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(find.text('Night Slot'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Night Slot'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.widgetWithText(TextFormField, 'Basic Lawn Rate (₹)'),
          300,
          scrollable: listScrollable,
        );
        expect(find.text('32000'), findsOneWidget);

        // Fill customer name & phone, leave Advance empty -> validation blocks save.
        await tester.scrollUntilVisible(
          find.widgetWithText(TextFormField, 'Customer / Party Name'),
          -300,
          scrollable: listScrollable,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Customer / Party Name'),
          'Mahesh Shinde',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number'),
          '9876543210',
        );

        final saveBtn = find.text('Confirm & Save Booking');
        await tester.scrollUntilVisible(
          saveBtn,
          300,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(saveBtn);
        await tester.pumpAndSettle();
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Initial advance payment is compulsory (must be > ₹0)'),
          findsOneWidget,
        );

        // Add an Extra Item (Content | Rate | Qty -> 250 * 20 = 5000).
        final addItemBtn = find.text('Add Item');
        await tester.scrollUntilVisible(
          addItemBtn,
          -200,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(addItemBtn);
        await tester.pumpAndSettle();
        await tester.tap(addItemBtn);
        await tester.pumpAndSettle();

        expect(find.text('Select from Lawn Services'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Content / Item Name'),
          'VIP Tables',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Rate (₹)'),
          '250',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Qty'),
          '20',
        );
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.text('VIP Tables'), findsOneWidget);
        expect(find.text('₹37,000'), findsWidgets);
        expect(find.text('Quick Add Extra Services'), findsNothing);

        // Increment quantity via + stepper (20 -> 21) and verify Total Booking Payment
        // increases live from ₹37,000 to ₹37,250.
        final plusBtn = find.byIcon(Icons.add_rounded).last;
        await tester.ensureVisible(plusBtn);
        await tester.tap(plusBtn);
        await tester.pumpAndSettle();
        expect(find.text('₹37,250'), findsWidgets);

        // Enter compulsory Initial Advance and save.
        final advField = find.widgetWithText(
          TextFormField,
          'Initial Advance Amount (₹) *',
        );
        await tester.scrollUntilVisible(
          advField,
          200,
          scrollable: listScrollable,
        );
        await tester.enterText(advField, '10000');

        await tester.scrollUntilVisible(
          saveBtn,
          200,
          scrollable: listScrollable,
        );
        await tester.ensureVisible(saveBtn);
        await tester.pumpAndSettle();
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        final saved = state.bookings.firstWhere(
          (b) => b.customerName == 'Mahesh Shinde',
        );
        expect(saved.baseAmount, 32000);
        expect(saved.extraChargesTotal, 5250);
        expect(saved.totalAmount, 37250);
        expect(saved.paidAmount, 10000);
        expect(saved.remainingAmount, 27250);
      },
    );

    testWidgets('renders Bill / Invoice with extra items and custom rules', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 20));
      final booking = Booking(
        id: 'bk_inv_1',
        date: DateTime(2026, 12, 22),
        slot: BookingSlot.day,
        customerName: 'Deshmukh Wedding',
        phone: '9823012345',
        eventType: EventType.wedding,
        baseAmount: 27000,
        extraItems: [
          BookingExtraItem(
            id: 'i1',
            content: 'Extra Generator Hours',
            rate: 1500,
            quantity: 2,
          ),
        ],
        totalAmount: 30000,
        advances: [
          AdvancePayment(
            id: 'a1',
            amount: 10000,
            date: DateTime(2026, 12, 1),
            mode: PaymentMode.upi,
          ),
        ],
      );
      await state.addBooking(booking);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(
            home: BookingInvoiceScreen(bookingId: 'bk_inv_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('लॉन बिल / पावती'), findsOneWidget);
      expect(find.text('कॅश मेमो'), findsOneWidget);
      expect(find.text('श्री./सौ. Deshmukh Wedding'), findsOneWidget);
      expect(find.text('Extra Generator Hours'), findsOneWidget);
      expect(find.textContaining('8956403076'), findsWidgets);
      expect(find.text('लॉनचे नियम व अटी'), findsOneWidget);
      expect(
        find.textContaining('बुकिंगसाठी ॲडव्हान्स रक्कम भरणे अनिवार्य आहे'),
        findsOneWidget,
      );
      expect(find.text('जे.डी. लॉन्स करीता'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('WhatsApp वर शेअर करा'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text('लॉनचे नियम व अटी (संपूर्ण प्रत व ग्राहक संमती)'),
        findsOneWidget,
      );
      expect(find.text('Deshmukh Wedding'), findsOneWidget);
      expect(find.text('WhatsApp वर शेअर करा'), findsOneWidget);
      expect(find.text('Copy Bill Text'), findsNothing);
      expect(find.byIcon(Icons.copy_all_rounded), findsNothing);
      expect(find.textContaining('₹30,000'), findsWidgets);
    });

    testWidgets('adds Enquiry and converts it to prefilled Booking', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 20));
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: EnquiriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer Name'),
        'Sagar Kale',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Contact Number'),
        '9850011223',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Sagar Kale'), findsOneWidget);
      expect(
        state.enquiries.any((e) => e.name == 'Sagar Kale'),
        isTrue,
      );

      final convertBtn = find.text('Convert to Booking').first;
      await tester.ensureVisible(convertBtn);
      await tester.tap(convertBtn);
      await tester.pumpAndSettle();

      expect(find.text('New Lawn Booking'), findsOneWidget);
      expect(find.text('Sagar Kale'), findsWidgets);
    });

    testWidgets('requires dual confirmation before deleting an Enquiry', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 20));
      final beforeCount = state.enquiries.length;

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: EnquiriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();

      // Step 1 confirmation dialog
      expect(find.text('Delete'), findsWidgets);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      // Still not deleted until Step 2 Final Confirmation!
      expect(state.enquiries.length, beforeCount);
      expect(find.text('Final Confirmation'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Confirm Delete'));
      await tester.pumpAndSettle();

      expect(state.enquiries.length, beforeCount - 1);
    });

    testWidgets('shows Marathi lawn services with Edit and Dual Delete', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 20));
      final beforeCount = state.services.length;
      expect(beforeCount, 30); // 29 Marathi memo items + 1 generator service

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final listScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('हॉल, पाणी, साफसफाई'),
        300,
        scrollable: listScrollable,
      );
      expect(find.text('हॉल, पाणी, साफसफाई'), findsOneWidget);

      // Edit first Marathi service price
      final firstEditBtn = find.byIcon(Icons.edit_outlined).first;
      await tester.ensureVisible(firstEditBtn);
      await tester.tap(firstEditBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price (₹)'),
        '5000',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(state.services.any((s) => s.price == 5000), isTrue);

      // Delete first Marathi service requires Dual Confirmation
      final firstDeleteBtn = find.byIcon(Icons.delete_outline).first;
      await tester.ensureVisible(firstDeleteBtn);
      await tester.tap(firstDeleteBtn);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(state.services.length, beforeCount);
      expect(find.text('Final Confirmation'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Confirm Delete'));
      await tester.pumpAndSettle();
      expect(state.services.length, beforeCount - 1);

      // Duplicate bottom App Language section and reset icon were removed from SettingsScreen
      expect(find.text('App Language / भाषा'), findsNothing);
      expect(find.byIcon(Icons.restart_alt_rounded), findsNothing);
    });

    testWidgets('Package mode in AddBookingScreen computes food + base total', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 22));
      final s = AppStrings.of(AppLocale.en);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            home: AddBookingScreen(
              initialDate: DateTime(2026, 12, 22),
              initialSlot: BookingSlot.day,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Package mode
      await tester.scrollUntilVisible(
        find.text(s.packageModeLabel),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text(s.packageModeLabel)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.packageModeLabel));
      await tester.pumpAndSettle();

      expect(find.text(s.foodCateringSection), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, s.guestCountLabel),
        '100',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, s.perPlateRateLabel),
        '400',
      );
      await tester.pumpAndSettle();

      // 27,000 base + (100 * 400 = 40,000) = 67,000
      expect(find.textContaining('₹40,000'), findsWidgets);
      expect(find.textContaining('₹67,000'), findsWidgets);
    });

    testWidgets('StaffAttendanceScreen marks attendance and supports CRUD', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final state = AppState(initialDate: DateTime(2026, 12, 22));
      final s = AppStrings.of(AppLocale.en);

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: const MaterialApp(home: StaffAttendanceScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Seed staff loaded from InMemoryStaffRepository
      expect(find.text('Ramesh Pawar'), findsOneWidget);
      expect(find.text('Sunil Shinde'), findsOneWidget);
      final initialCount = state.staffMembers.length;

      // Mark first staff Present (index 0 is the top summary chip, index 1 is first staff row)
      await tester.tap(find.text(s.presentLabel).at(1));
      await tester.pumpAndSettle();
      expect(
        state.attendanceByStaffId[state.staffMembers.first.id],
        AttendanceStatus.present,
      );

      // Add a new staff member
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, s.staffNameLabel),
        'Mahesh Kale',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, s.staffRoleLabel),
        'Supervisor',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, s.dailyWageLabel),
        '800',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      expect(state.staffMembers.length, initialCount + 1);
      expect(find.text('Mahesh Kale'), findsOneWidget);

      // Delete a staff member with dual confirmation
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Final Confirmation'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm Delete'));
      await tester.pumpAndSettle();

      expect(state.staffMembers.length, initialCount);
    });
  });
}
