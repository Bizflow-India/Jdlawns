import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../app_state.dart';

/// Generates a clean A4 Cash Memo PDF for [booking] using the official
/// JD Lawns letterhead banner and Marathi language formatting.
class InvoicePdfService {
  static const List<String> _standardParticularsMr = [
    'हॉल, पाणी, साफसफाई',
    '४ रूम वधु-वरांसाठी',
    'स्टेज व गेट डेकोरेशन',
    'जनरेटर व लाईटिंग',
    'साऊंड सिस्टीम',
    'खुर्ची व टेबल व्यवस्था',
  ];

  static Future<pw.MemoryImage?> _loadAssetImage(String path) async {
    try {
      final data = await rootBundle.load(path);
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static Future<void> _appendRulesPages(
    pw.Document pdf, {
    Uint8List? renderedRulesPage2Png,
  }) async {
    final page1 = await _loadAssetImage('assets/images/jd_rules_page1.jpg');
    final pw.MemoryImage? page2 =
        (renderedRulesPage2Png != null && renderedRulesPage2Png.isNotEmpty)
            ? pw.MemoryImage(renderedRulesPage2Png)
            : await _loadAssetImage('assets/images/jd_rules_page2.jpg');
    for (final rulesImg in [page1, page2]) {
      if (rulesImg == null) continue;
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(8),
          build: (_) => pw.Center(
            child: pw.Image(rulesImg, fit: pw.BoxFit.contain),
          ),
        ),
      );
    }
  }

  static Future<Uint8List> buildCashMemoPdf({
    required Booking booking,
    required LawnSettings settings,
    required String invoiceNo,
    Uint8List? renderedInvoicePng,
    Uint8List? renderedRulesPage2Png,
  }) async {
    if (renderedInvoicePng != null && renderedInvoicePng.isNotEmpty) {
      final imagePdf = pw.Document();
      final invoiceImage = pw.MemoryImage(renderedInvoicePng);
      imagePdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(14),
          build: (_) => pw.Center(
            child: pw.Image(invoiceImage, fit: pw.BoxFit.contain),
          ),
        ),
      );
      await _appendRulesPages(
        imagePdf,
        renderedRulesPage2Png: renderedRulesPage2Png,
      );
      return imagePdf.save();
    }

    const locale = AppLocale.mr;
    final strings = AppStrings.of(locale);

    pw.Font? devRegular;
    pw.Font? devBold;
    try {
      devRegular = await PdfGoogleFonts.notoSansDevanagariRegular();
      devBold = await PdfGoogleFonts.notoSansDevanagariBold();
    } catch (_) {
      // Fall back to default Helvetica if offline font load fails.
    }

    pw.MemoryImage? letterheadImage;
    try {
      final data = await rootBundle.load('assets/images/jd_letterhead_header.jpg');
      letterheadImage = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      // Ignore if asset not bundled in isolated unit test environment.
    }

    final theme = (devRegular != null && devBold != null)
        ? pw.ThemeData.withFont(
            base: devRegular,
            bold: devBold,
            fontFallback: [pw.Font.helvetica(), pw.Font.helveticaBold()],
          )
        : pw.ThemeData.base();

    final pdf = pw.Document(theme: theme);
    final crimson = PdfColor.fromHex('#B91C1C');
    final lightRed = PdfColor.fromHex('#FEF2F2');
    final borderRed = PdfColor.fromHex('#FECACA');
    final amberBg = PdfColor.fromHex('#FFFBEB');
    final amberBorder = PdfColor.fromHex('#FDE68A');
    final amberText = PdfColor.fromHex('#78350F');
    final paidGreen = PdfColor.fromHex('#15803D');
    final pendingOrange = PdfColor.fromHex('#B45309');

    final rulesText = settings.localizedInvoiceRules(locale);
    final ownerPhone = settings.contactPhone.trim().isNotEmpty
        ? settings.contactPhone.trim()
        : '8956403076';
    final firstAdvance =
        booking.advances.isNotEmpty ? booking.advances.first.amount : 0.0;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(20),
        footer: (_) => pw.Container(
          height: 10,
          color: crimson,
        ),
        build: (context) => [
          // Official Letterhead Header Image
          if (letterheadImage != null)
            pw.ClipRRect(
              horizontalRadius: 6,
              verticalRadius: 6,
              child: pw.Image(letterheadImage, fit: pw.BoxFit.fitWidth),
            )
          else
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              color: crimson,
              child: pw.Text(
                'जे.डी. लॉन्स व मंगल कार्यालय',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),

          // Owner Phone & Memo Strip
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: crimson,
              borderRadius: const pw.BorderRadius.vertical(
                bottom: pw.Radius.circular(6),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  '${strings.invoiceNoLabel}: $invoiceNo  |  ${strings.cashMemoBadge}',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'मो. $ownerPhone  •  ${strings.billDateLabel}: ${strings.formatDate(booking.date)}',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 10),

          // Customer & Event Strip
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: lightRed,
              border: pw.Border.all(color: borderRed),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${strings.mrMrsPrefix} ${booking.customerName}',
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                    pw.Text(
                      booking.bookingType == BookingType.package
                          ? strings.packageModeLabel
                          : strings.rentalModeLabel,
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: crimson,
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  '${strings.phoneLabel}: ${booking.phone}'
                  '${booking.address.isNotEmpty ? '   •   ${strings.residentShort}: ${booking.address}' : ''}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  '${strings.eventDateShort}: ${strings.formatDate(booking.date)}   •   '
                  '${strings.slotLabel(booking.slot)}   •   '
                  '${strings.eventTypeLabel(booking.eventType)}',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 10),

          // Particulars Table
          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderRed),
            headerDecoration: pw.BoxDecoration(color: lightRed),
            headerStyle: pw.TextStyle(
              color: crimson,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10.5,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignment: pw.Alignment.centerLeft,
            columnWidths: {
              0: const pw.FlexColumnWidth(5),
              1: const pw.FlexColumnWidth(2),
            },
            headers: [strings.lawnParticularsHeader, strings.itemTotalLabel],
            data: [
              [
                '${strings.baseLawnRentLine} (${strings.slotLabel(booking.slot)})',
                strings.formatCurrency(booking.baseAmount),
              ],
              if (booking.bookingType == BookingType.package &&
                  booking.foodChargesTotal > 0)
                [
                  '${strings.foodChargesLabel} (${booking.guestCount} × ${strings.formatCurrency(booking.perPlateRate)})'
                      '${booking.foodPackageDetails.isNotEmpty ? ' — ${booking.foodPackageDetails}' : ''}',
                  strings.formatCurrency(booking.foodChargesTotal),
                ],
              ...booking.extraItems.map(
                (item) => [
                  '${item.content} (${item.quantityDisplay} × ${strings.formatCurrency(item.rate)})',
                  strings.formatCurrency(item.total),
                ],
              ),
            ],
          ),

          pw.SizedBox(height: 8),

          // Package Checklist Reference
          pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey300),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  strings.packageHeader,
                  style: pw.TextStyle(
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  _standardParticularsMr.map((e) => '• $e').join('   '),
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 10),

          // Totals Box
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: lightRed,
              border: pw.Border.all(color: borderRed),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              children: [
                _pdfSummaryRow(
                  strings.eventTotalAmountLabel,
                  strings.formatCurrency(booking.totalAmount),
                  bold: true,
                ),
                _pdfSummaryRow(
                  strings.advancePaidLabel,
                  strings.formatCurrency(firstAdvance),
                ),
                _pdfSummaryRow(
                  strings.receivedLabel,
                  strings.formatCurrency(booking.paidAmount),
                  bold: true,
                  valueColor: paidGreen,
                ),
                pw.Divider(),
                _pdfSummaryRow(
                  strings.balanceDueLabel,
                  strings.formatCurrency(booking.remainingAmount),
                  bold: true,
                  valueColor:
                      booking.remainingAmount > 0 ? pendingOrange : paidGreen,
                  fontSize: 12.5,
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 10),

          // Marathi Terms & Rules
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: amberBg,
              border: pw.Border.all(color: amberBorder),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  strings.rulesAndConditionsTitle,
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: amberText,
                  ),
                ),
                pw.SizedBox(height: 3),
                pw.Text(
                  rulesText,
                  style: pw.TextStyle(
                    fontSize: 9,
                    lineSpacing: 2.5,
                    color: amberText,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // Signature Footer
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Container(width: 140, height: 1, color: PdfColors.grey500),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    strings.customerSignLabel,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(width: 140, height: 1, color: crimson),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    '${strings.lawnSignLabel} (मो. $ownerPhone)',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: crimson,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    await _appendRulesPages(
      pdf,
      renderedRulesPage2Png: renderedRulesPage2Png,
    );
    return pdf.save();
  }

  static pw.Widget _pdfSummaryRow(
    String label,
    String value, {
    bool bold = false,
    PdfColor? valueColor,
    double fontSize = 10,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
