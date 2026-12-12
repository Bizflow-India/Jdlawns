import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../core/theme/app_theme.dart';
import '../services/invoice_pdf_service.dart';
import '../widgets/badges.dart';

/// Customer-ready JD Lawns Cash Memo / Bill Invoice screen modeled after the
/// official JD Lawns letterhead PDF and always rendered, shared, and printed
/// in Marathi.
class BookingInvoiceScreen extends StatefulWidget {
  const BookingInvoiceScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<BookingInvoiceScreen> createState() => _BookingInvoiceScreenState();
}

class _BookingInvoiceScreenState extends State<BookingInvoiceScreen> {
  static const AppLocale _invoiceLocale = AppLocale.mr;
  static final AppStrings _mrStrings = AppStrings.of(_invoiceLocale);

  final GlobalKey _invoiceBoundaryKey = GlobalKey();
  final GlobalKey _rulesPage2BoundaryKey = GlobalKey();

  static const List<String> _standardParticularsMr = [
    'हॉल, पाणी, साफसफाई',
    '४ रूम वधु-वरांसाठी',
    'स्टेज व गेट डेकोरेशन',
    'जनरेटर व लाईटिंग',
    'साऊंड सिस्टीम',
    'खुर्ची व टेबल व्यवस्था',
  ];

  String _buildInvoiceNumber(Booking booking) {
    final y = booking.date.year.toString();
    final m = booking.date.month.toString().padLeft(2, '0');
    final d = booking.date.day.toString().padLeft(2, '0');
    final slotTag = booking.slot == BookingSlot.day ? 'DAY' : 'NGT';
    return 'INV-$y$m$d-$slotTag';
  }

  String _buildShareableBillText({
    required Booking booking,
    required LawnSettings settings,
    required String invoiceNo,
  }) {
    final strings = _mrStrings;
    final ownerPhone = settings.contactPhone.trim().isNotEmpty
        ? settings.contactPhone.trim()
        : '8956403076';
    final buf = StringBuffer()
      ..writeln('*जे.डी. लॉन्स व मंगल कार्यालय* (${strings.cashMemoBadge})')
      ..writeln('जोर्वे रोड, निंबाळे, ता. संगमनेर | मो. $ownerPhone')
      ..writeln('--------------------------------')
      ..writeln('${strings.invoiceNoLabel}: $invoiceNo')
      ..writeln('${strings.mrMrsPrefix} ${booking.customerName} (${booking.phone})')
      ..writeln(
        '${strings.eventDateShort}: ${strings.formatDate(booking.date)} (${strings.slotLabel(booking.slot)})',
      )
      ..writeln('${strings.eventTypeLabelTitle}: ${strings.eventTypeLabel(booking.eventType)}')
      ..writeln('--------------------------------')
      ..writeln(
        '• ${strings.baseLawnRentLine}: ${strings.formatCurrency(booking.baseAmount)}',
      );

    if (booking.bookingType == BookingType.package &&
        booking.foodChargesTotal > 0) {
      buf.writeln(
        '• ${strings.foodChargesLabel} (${booking.guestCount} × ${strings.formatCurrency(booking.perPlateRate)}): ${strings.formatCurrency(booking.foodChargesTotal)}',
      );
    }

    for (final item in booking.extraItems) {
      buf.writeln(
        '• ${item.content} (${item.quantityDisplay} × ${strings.formatCurrency(item.rate)}): ${strings.formatCurrency(item.total)}',
      );
    }

    final rulesText = settings.localizedInvoiceRules(_invoiceLocale);

    buf
      ..writeln('--------------------------------')
      ..writeln('${strings.eventTotalAmountLabel}: ${strings.formatCurrency(booking.totalAmount)}')
      ..writeln('${strings.receivedLabel}: ${strings.formatCurrency(booking.paidAmount)}')
      ..writeln(
        '${strings.balanceDueLabel}: ${strings.formatCurrency(booking.remainingAmount)}',
      )
      ..writeln('--------------------------------')
      ..writeln('${strings.rulesAndConditionsTitle}:')
      ..writeln(rulesText);

    return buf.toString();
  }

  String _normalizeWhatsAppPhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 10) return '91$digits';
    if (digits.length == 12 && digits.startsWith('91')) return digits;
    if (digits.length == 11 && digits.startsWith('0')) {
      return '91${digits.substring(1)}';
    }
    return digits.length >= 10 ? digits : '';
  }

  Future<Uint8List?> _captureBoundaryPng(GlobalKey key) async {
    try {
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _downloadPdf(
    BuildContext context, {
    required Booking booking,
    required LawnSettings settings,
    required String invoiceNo,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final pngBytes = await _captureBoundaryPng(_invoiceBoundaryKey);
      final rulesPage2Bytes = await _captureBoundaryPng(_rulesPage2BoundaryKey);
      final pdfBytes = await InvoicePdfService.buildCashMemoPdf(
        booking: booking,
        settings: settings,
        invoiceNo: invoiceNo,
        renderedInvoicePng: pngBytes,
        renderedRulesPage2Png: rulesPage2Bytes,
      );
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: 'JD_Lawns_$invoiceNo.pdf',
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('${_mrStrings.operationFailedPrefix} $e')),
      );
    }
  }

  Future<void> _shareOnWhatsApp(
    BuildContext context, {
    required Booking booking,
    required LawnSettings settings,
    required String invoiceNo,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = _buildShareableBillText(
      booking: booking,
      settings: settings,
      invoiceNo: invoiceNo,
    );

    if (!kIsWeb) {
      try {
        final pngBytes = await _captureBoundaryPng(_invoiceBoundaryKey);
        final rulesPage2Bytes =
            await _captureBoundaryPng(_rulesPage2BoundaryKey);
        final pdfBytes = await InvoicePdfService.buildCashMemoPdf(
          booking: booking,
          settings: settings,
          invoiceNo: invoiceNo,
          renderedInvoicePng: pngBytes,
          renderedRulesPage2Png: rulesPage2Bytes,
        );
        final shared = await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'JD_Lawns_$invoiceNo.pdf',
        );
        if (shared) return;
      } catch (_) {
        // Fall through to direct WhatsApp link if PDF share sheet fails.
      }
    }

    final phone = _normalizeWhatsAppPhone(booking.phone);
    final encoded = Uri.encodeComponent(text);
    final uri = Uri.parse(
      phone.isNotEmpty
          ? 'https://wa.me/$phone?text=$encoded'
          : 'https://wa.me/?text=$encoded',
    );
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        await Clipboard.setData(ClipboardData(text: text));
        messenger.showSnackBar(
          SnackBar(content: Text(_mrStrings.whatsappOpenFailed)),
        );
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        SnackBar(content: Text(_mrStrings.whatsappOpenFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final strings = _mrStrings;
    final theme = Theme.of(context);
    final booking = state.findBookingById(widget.bookingId);

    if (booking == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.billInvoiceTitle)),
        body: Center(child: Text(strings.noBookingsFound)),
      );
    }

    final settings = state.settings;
    final invoiceNo = _buildInvoiceNumber(booking);
    final rulesText = settings.localizedInvoiceRules(_invoiceLocale);
    final ownerPhone = settings.contactPhone.trim().isNotEmpty
        ? settings.contactPhone.trim()
        : '8956403076';
    final firstAdvance =
        booking.advances.isNotEmpty ? booking.advances.first.amount : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.billInvoiceTitle),
        actions: [
          IconButton(
            tooltip: strings.shareWhatsAppButton,
            icon: const Icon(Icons.share_rounded),
            onPressed: () => _shareOnWhatsApp(
              context,
              booking: booking,
              settings: settings,
              invoiceNo: invoiceNo,
            ),
          ),
          IconButton(
            tooltip: strings.downloadPdfTooltip,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => _downloadPdf(
              context,
              booking: booking,
              settings: settings,
              invoiceNo: invoiceNo,
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Official Letterhead Cash Memo Paper Card (Always Marathi)
                RepaintBoundary(
                  key: _invoiceBoundaryKey,
                  child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFDC2626).withAlpha(90),
                    width: 1.2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0D000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(15),
                      ),
                      child: Image.asset(
                        'assets/images/jd_letterhead_header.jpg',
                        fit: BoxFit.fitWidth,
                      ),
                    ),

                    // Crimson Metadata Bar with Owner Contact 8956403076
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      color: const Color(0xFFB91C1C),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                '${strings.invoiceNoLabel}: $invoiceNo',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  strings.cashMemoBadge,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontWeight: FontWeight.w900,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: booking.isFullyPaid
                                      ? AppTheme.paidBg
                                      : AppTheme.pendingBg,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  booking.isFullyPaid
                                      ? strings.paidInFullStamp
                                      : strings.balanceDueStamp,
                                  style: TextStyle(
                                    color: booking.isFullyPaid
                                        ? AppTheme.paidFg
                                        : AppTheme.pendingFg,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 12,
                            runSpacing: 2,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Text(
                                'मालक संपर्क: $ownerPhone',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(235),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                              Text(
                                '${strings.billDateLabel}: ${strings.formatDate(booking.date)}',
                                style: TextStyle(
                                  color: Colors.white.withAlpha(235),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Cash Memo Customer & Event Info Strip
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFECACA),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${strings.mrMrsPrefix} ${booking.customerName}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        booking.bookingType ==
                                                BookingType.package
                                            ? strings.packageModeLabel
                                            : strings.rentalModeLabel,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF991B1B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      '${strings.phoneLabel}: ${booking.phone}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                    if (booking.address.isNotEmpty)
                                      Text(
                                        '${strings.residentShort}: ${booking.address}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                    Text(
                                      '${strings.eventDateShort}: ${strings.formatDate(booking.date)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.grey.shade800,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    SlotBadge(
                                      slot: booking.slot,
                                      stringsOverride: strings,
                                    ),
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        strings.eventTypeLabel(
                                          booking.eventType,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Particulars Table Header (लॉन्ससाठी तपशील | रक्कम)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: Text(
                                    strings.lawnParticularsHeader,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: Color(0xFF7F1D1D),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    strings.itemTotalLabel,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                      color: Color(0xFF7F1D1D),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Base Lawn Rent
                          _InvoiceLineItemRow(
                            title: strings.baseLawnRentLine,
                            subtitle:
                                '${strings.slotLabel(booking.slot)} • ${strings.formatDate(booking.date)}',
                            amount: strings.formatCurrency(booking.baseAmount),
                          ),

                          // Package Food / Catering row
                          if (booking.bookingType == BookingType.package &&
                              booking.foodChargesTotal > 0)
                            _InvoiceLineItemRow(
                              title: strings.foodChargesLabel,
                              subtitle:
                                  '${booking.guestCount} × ${strings.formatCurrency(booking.perPlateRate)}'
                                  '${booking.foodPackageDetails.isNotEmpty ? ' • ${booking.foodPackageDetails}' : ''}',
                              amount: strings.formatCurrency(
                                booking.foodChargesTotal,
                              ),
                            ),

                          // Extra Items
                          for (final item in booking.extraItems)
                            _InvoiceLineItemRow(
                              title: item.content,
                              subtitle:
                                  '${item.quantityDisplay} × ${strings.formatCurrency(item.rate)}',
                              amount: strings.formatCurrency(item.total),
                            ),

                          const SizedBox(height: 8),

                          // Cash Memo Standard Facilities Reference
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.packageHeader,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: _standardParticularsMr
                                      .map(
                                        (line) => Text(
                                          '• $line',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Cash Memo Totals Box
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: Column(
                              children: [
                                _SummaryRow(
                                  label: strings.eventTotalAmountLabel,
                                  value: strings.formatCurrency(
                                    booking.totalAmount,
                                  ),
                                  isBold: true,
                                ),
                                const SizedBox(height: 4),
                                _SummaryRow(
                                  label: strings.advancePaidLabel,
                                  value: strings.formatCurrency(firstAdvance),
                                ),
                                const SizedBox(height: 4),
                                _SummaryRow(
                                  label: strings.receivedLabel,
                                  value: strings.formatCurrency(
                                    booking.paidAmount,
                                  ),
                                  valueColor: AppTheme.paidFg,
                                  isBold: true,
                                ),
                                const Divider(height: 12),
                                _SummaryRow(
                                  label: strings.balanceDueLabel,
                                  value: strings.formatCurrency(
                                    booking.remainingAmount,
                                  ),
                                  isBold: true,
                                  valueColor: booking.remainingAmount > 0
                                      ? AppTheme.pendingFg
                                      : AppTheme.paidFg,
                                  fontSize: 16,
                                ),
                              ],
                            ),
                          ),

                          if (booking.advances.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              strings.paymentHistoryTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (final adv in booking.advances)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${strings.formatDate(adv.date)} (${strings.paymentModeLabel(adv.mode)})',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      strings.formatCurrency(adv.amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                        color: AppTheme.paidFg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],

                          const SizedBox(height: 12),

                          // Marathi Rules & Conditions Section
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.gavel_rounded,
                                      size: 16,
                                      color: Color(0xFFB45309),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        strings.rulesAndConditionsTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: Color(0xFF92400E),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  rulesText,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: Color(0xFF78350F),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Cash Memo Signature Row
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Divider(endIndent: 28),
                                    Text(
                                      strings.customerSignLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Divider(indent: 28),
                                    Text(
                                      strings.lawnSignLabel,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF991B1B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Red bottom bar matching official JD Lawns letterhead
                    Container(
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Color(0xFFB91C1C),
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(15),
                        ),
                      ),
                    ),
                  ],
                ),
                  ),
                ),

                const SizedBox(height: 14),

                // Official 2-page JD Lawns Rules & Customer Consent Form
                _RulesPdfPagesCard(
                  title: strings.rulesAndConditionsTitle,
                  customerName: booking.customerName,
                  customerPhone: booking.phone,
                  page2BoundaryKey: _rulesPage2BoundaryKey,
                ),

                const SizedBox(height: 14),

              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                ),
                onPressed: () => _shareOnWhatsApp(
                  context,
                  booking: booking,
                  settings: settings,
                  invoiceNo: invoiceNo,
                ),
                icon: const Icon(Icons.chat_rounded),
                label: Text(strings.shareWhatsAppButton),
              ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InvoiceLineItemRow extends StatelessWidget {
  const _InvoiceLineItemRow({
    required this.title,
    required this.subtitle,
    required this.amount,
  });

  final String title;
  final String subtitle;
  final String amount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
    this.fontSize = 13,
  });

  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? const Color(0xFF1F2937) : Colors.grey.shade700,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? const Color(0xFF1F2937),
          ),
        ),
      ],
    );
  }
}

class _RulesPdfPagesCard extends StatelessWidget {
  const _RulesPdfPagesCard({
    required this.title,
    required this.customerName,
    required this.customerPhone,
    required this.page2BoundaryKey,
  });

  final String title;
  final String customerName;
  final String customerPhone;
  final GlobalKey page2BoundaryKey;

  @override
  Widget build(BuildContext context) {
    final digits = customerPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final tenDigits = digits.length >= 10
        ? digits.substring(digits.length - 10)
        : digits.padRight(10, ' ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFDC2626).withAlpha(70),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                size: 18,
                color: Color(0xFFB91C1C),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$title (संपूर्ण प्रत व ग्राहक संमती)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: Color(0xFF991B1B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/jd_rules_page1.jpg',
              fit: BoxFit.fitWidth,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: RepaintBoundary(
              key: page2BoundaryKey,
              child: AspectRatio(
                aspectRatio: 2100 / 2970,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final h = constraints.maxHeight;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/images/jd_rules_page2.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                        // Pre-filled Customer Name on "बुकिंग करणाऱ्याचे नाव:-"
                        Positioned(
                          left: w * 0.265,
                          top: h * 0.793,
                          width: w * 0.61,
                          height: h * 0.020,
                          child: Align(
                            alignment: Alignment.bottomLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.bottomLeft,
                              child: Text(
                                customerName,
                                style: TextStyle(
                                  fontSize: h * 0.0155,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF111827),
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Pre-filled 10-digit Mobile Number in "मोबाईल नं." boxes
                        Positioned(
                          left: w * 0.13524,
                          top: h * 0.84411,
                          width: w * 0.30714,
                          height: h * 0.02323,
                          child: Row(
                            children: List.generate(
                              10,
                              (i) => Expanded(
                                child: Center(
                                  child: Text(
                                    tenDigits[i],
                                    style: TextStyle(
                                      fontSize: h * 0.0145,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF111827),
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
