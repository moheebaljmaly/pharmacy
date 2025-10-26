import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/sale.dart';
import '../models/customer.dart';
import '../models/payment.dart';
import '../services/database_service.dart';

class PharmacyInfo {
  final String name;
  final String? logoAssetPath;
  final String address;
  final String phone;

  const PharmacyInfo({
    required this.name,
    this.logoAssetPath,
    required this.address,
    required this.phone,
  });
}

class PrintService {
  static pw.Font? _arabicFont;

  static Future<pw.Font> _getArabicFont() async {
    if (_arabicFont != null) return _arabicFont!;
    
    try {
      final fontData = await rootBundle.load('assets/fonts/Cairo-Regular.ttf');
      _arabicFont = pw.Font.ttf(fontData);
      return _arabicFont!;
    } catch (e) {
      // Fallback to default font if Arabic font not found
      return pw.Font.helvetica();
    }
  }

  static Future<PharmacyInfo> _getPharmacyInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final pharmacyName = prefs.getString('pharmacyName') ?? '';
    final phoneNumber = prefs.getString('phoneNumber') ?? '';
    
    return PharmacyInfo(
      name: pharmacyName,
      logoAssetPath: 'assets/pharmacy.jpg',
      address: 'العنوان: ',
      phone: 'الهاتف: $phoneNumber',
    );
  }

  static Future<void> printSaleInvoice(BuildContext context, Sale sale, {PharmacyInfo? info}) async {
    final databaseService = DatabaseService();
    final items = await databaseService.getSaleItems(sale.id!);
    final pharmacyInfo = info ?? await _getPharmacyInfo();
    final pdfBytes = await _buildInvoicePdf(sale, items, pharmacyInfo);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdfBytes);
  }

  // Public helper to generate PDF bytes for previews
  static Future<Uint8List> generateSaleInvoicePdfBytes(Sale sale, {PharmacyInfo? info}) async {
    final databaseService = DatabaseService();
    final items = await databaseService.getSaleItems(sale.id!);
    final pharmacyInfo = info ?? await _getPharmacyInfo();
    return _buildInvoicePdf(sale, items, pharmacyInfo);
  }

  // Generate customer statement PDF
  static Future<Uint8List> generateCustomerStatementPdfBytes(Customer customer, {PharmacyInfo? info}) async {
    final databaseService = DatabaseService();
    final sales = await databaseService.getAllSales();
    final customerSales = sales.where((sale) => sale.customerId == customer.id && sale.paymentType == 'credit').toList();
    final payments = await databaseService.getPaymentsByCustomer(customer.id!);
    final pharmacyInfo = info ?? await _getPharmacyInfo();
    
    return _buildCustomerStatementPdf(customer, customerSales, payments, pharmacyInfo);
  }

  // Generate payment receipt PDF
  static Future<Uint8List> generatePaymentReceiptPdfBytes(Payment payment, {Customer? customer, PharmacyInfo? info}) async {
    final pharmacyInfo = info ?? await _getPharmacyInfo();
    return _buildPaymentReceiptPdf(payment, customer, pharmacyInfo);
  }

  static Future<Uint8List> _buildInvoicePdf(
    Sale sale,
    List<SaleItem> items,
    PharmacyInfo info,
  ) async {
    final pdf = pw.Document();
    final arabicFont = await _getArabicFont();

    final dateStr = _formatDateTime(sale.date);
    final invoiceNo = '#${sale.id ?? ''}';

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(20),
          textDirection: pw.TextDirection.rtl,
        ),
        build: (context) => [
          pw.Column(
            children: [
            // Top blue banner with company info
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(16),
              decoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1976D2), // Dark blue color
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  // Company info on the right
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF1565C0), // Darker blue for company box
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          info.name,
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                            font: arabicFont,
                          ),
                        ),
                        pw.SizedBox(height: 2),
                        pw.Text(
                          '',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.white,
                            font: arabicFont,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Invoice title on the left
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFF1565C0), // Darker blue for title box
                    ),
                    child: pw.Text(
                      'فاتورة مبيعات',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                        font: arabicFont,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            pw.SizedBox(height: 16),
            
            // Customer and invoice details
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // Customer details on the right
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'اسم المريض: ${sale.patientName?.isNotEmpty == true ? sale.patientName : ''}',
                      style: pw.TextStyle(fontSize: 12, font: arabicFont),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'التاريخ: $dateStr',
                      style: pw.TextStyle(fontSize: 12, font: arabicFont),
                    ),
                  ],
                ),
                // Invoice number on the left
                pw.Text(
                  'رقم الفاتورة: $invoiceNo',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    font: arabicFont,
                  ),
                ),
              ],
            ),
            
            pw.SizedBox(height: 16),
            
            // Items table
            _buildItemsTable(items, arabicFont),
            
            pw.SizedBox(height: 16),
            
            // Financial summary
            _buildSummarySection(sale, items, arabicFont),
            
            pw.SizedBox(height: 20),
            
            // Notes and signature section
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Notes section
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'ملاحظات',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF1976D2),
                          font: arabicFont,
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      pw.Text(
                        '• البضاعة المباعة لا ترد ولا تستبدل',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      ),
                      pw.Text(
                        '• التاكد من استلام جميع بنود الفاتورة',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                // Signature section
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'توقيع البائع',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        font: arabicFont,
                      ),
                    ),
                    pw.SizedBox(height: 20),
                    pw.Container(
                      width: 100,
                      height: 2,
                      color: PdfColor.fromInt(0xFF1976D2),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'شكرا لكم.',
                      style: pw.TextStyle(
                        fontSize: 12,
                        font: arabicFont,
                      ),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ],
            ),
            
            pw.SizedBox(height: 20),
            
            // Footer
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(12),
              decoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1976D2),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    info.phone,
                    style: pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.white,
                      font: arabicFont,
                    ),
                  ),
                  pw.Text(
                    'www.yourcompany.com',
                    style: pw.TextStyle(
                      fontSize: 12,
                      color: PdfColors.white,
                      font: arabicFont,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ],
      ),
    );

    return pdf.save();
  }

  static String _formatDateTime(String date) {
    try {
      final dt = DateTime.parse(date);
      return DateFormat('yyyy-MM-dd HH:mm').format(dt);
    } catch (_) {
      return date;
    }
  }

  static pw.Widget _buildItemsTable(List<SaleItem> items, pw.Font arabicFont) {
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        children: [
          // Header row with dark blue background
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF1976D2), // Dark blue header
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'م',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'البيان',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'الكمية',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'السعر',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'الاجمالي',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          // Data rows with alternating colors
          ...items.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isEven = index % 2 == 0;
            
            return pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              decoration: pw.BoxDecoration(
                color: isEven ? PdfColors.white : PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      '${index + 1}',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      item.medicineName,
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      item.quantity.toString(),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormat('#,##0.##', 'ar_SA').format(item.unitPrice),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormat('#,##0.##', 'ar_SA').format(item.totalPrice),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          // Add empty rows to match the design
          ...List.generate(3, (index) {
            final isEven = (items.length + index) % 2 == 0;
            return pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              decoration: pw.BoxDecoration(
                color: isEven ? PdfColors.white : PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  static pw.Widget _buildSummarySection(Sale sale, List<SaleItem> items, pw.Font arabicFont) {
    final subtotal = items.fold<double>(0.0, (sum, i) => sum + i.totalPrice);
    final discount = sale.discount;
    final tax = sale.tax;
    final net = sale.netAmount;

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 200,
        padding: const pw.EdgeInsets.all(12),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _summaryRow('السعر', subtotal, arabicFont),
            if (discount > 0) _summaryRow('الخصم', discount, arabicFont),
            _summaryRow('الضريبة', tax, arabicFont),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 4),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    NumberFormat('#,##0.##', 'ar_SA').format(net),
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromInt(0xFF1976D2),
                      font: arabicFont,
                    ),
                  ),
                  pw.Text(
                    'الاجمالي',
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromInt(0xFF1976D2),
                      font: arabicFont,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _summaryRow(String label, double value, pw.Font arabicFont, {bool isEmphasis = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(NumberFormat('#,##0.##', 'ar_SA').format(value),
            style: pw.TextStyle(
              fontSize: isEmphasis ? 14 : 12,
              fontWeight: isEmphasis ? pw.FontWeight.bold : pw.FontWeight.normal,
              font: arabicFont,
            )),
        pw.Text(label,
            style: pw.TextStyle(
              fontSize: isEmphasis ? 14 : 12,
              fontWeight: isEmphasis ? pw.FontWeight.bold : pw.FontWeight.normal,
              font: arabicFont,
            )),
      ],
    );
  }

  // Build customer statement PDF
  static Future<Uint8List> _buildCustomerStatementPdf(
    Customer customer,
    List<Sale> sales,
    List<Payment> payments,
    PharmacyInfo info,
  ) async {
    final pdf = pw.Document();
    final arabicFont = await _getArabicFont();

    // Get all sale items for detailed medicine list
    final databaseService = DatabaseService();
    final allSaleItems = <SaleItem>[];
    for (final sale in sales) {
      final items = await databaseService.getSaleItems(sale.id!);
      allSaleItems.addAll(items);
    }

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(20),
          textDirection: pw.TextDirection.rtl,
        ),
        build: (ctx) => [
          // Header with blue background
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF1976D2), // Dark blue color
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                // Company info on the right
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF1565C0), // Darker blue for company box
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        info.name,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                          font: arabicFont,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        '',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.white,
                          font: arabicFont,
                        ),
                      ),
                    ],
                  ),
                ),
                // Statement title on the left
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: const pw.BoxDecoration(
                    color: PdfColor.fromInt(0xFF1565C0), // Darker blue for title box
                  ),
                  child: pw.Text(
                    'كشف حساب العميل',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          pw.SizedBox(height: 16),
          
          // Customer details
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              // Customer details on the right
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'اسم العميل: ${customer.name}',
                    style: pw.TextStyle(fontSize: 12, font: arabicFont),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'الهاتف: ${customer.phone}',
                    style: pw.TextStyle(fontSize: 12, font: arabicFont),
                  ),
                ],
              ),
              // Statement date on the left
              pw.Text(
                'التاريخ: ${_formatDateTime(DateTime.now().toIso8601String())}',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  font: arabicFont,
                ),
              ),
            ],
          ),
          
          pw.SizedBox(height: 16),
          
          // Account statement table
          _buildAccountStatementTable(sales, payments, allSaleItems, arabicFont),
          
          pw.SizedBox(height: 20),
          
          // Summary section
          _buildStatementSummary(sales, payments, arabicFont),
        ],
      ),
    );

    return pdf.save();
  }

  // Build account statement table
  static pw.Widget _buildAccountStatementTable(
    List<Sale> sales,
    List<Payment> payments,
    List<SaleItem> allSaleItems,
    pw.Font arabicFont,
  ) {
    return pw.Container(
      width: double.infinity,
      child: pw.Column(
        children: [
          // Header row with dark blue background
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF1976D2), // Dark blue header
            ),
            child: pw.Row(
              children: [
                pw.Expanded(
                  flex: 1,
                  child: pw.Text(
                    'م',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    'البيان',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'التاريخ',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'مدين',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    'دائن',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      font: arabicFont,
                      fontSize: 12,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
          // Sales entries (Debit) with medicine details
          ...sales.asMap().entries.expand((entry) {
            final saleIndex = entry.key;
            final sale = entry.value;
            final isEven = saleIndex % 2 == 0;
            
            // Get sale items for this sale
            final saleItems = allSaleItems.where((item) => item.saleId == sale.id).toList();
            
            // First row: Sale header
            final saleHeader = pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              decoration: pw.BoxDecoration(
                color: isEven ? PdfColors.white : PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      '${saleIndex + 1}',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'فاتورة مبيعات #${sale.id}',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      _formatDateTime(sale.date),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormat('#,##0.##', 'ar_SA').format(sale.netAmount),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, fontWeight: pw.FontWeight.bold),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
            
            // Medicine detail rows
            final medicineRows = saleItems.asMap().entries.map((itemEntry) {
              final itemIndex = itemEntry.key;
              final item = itemEntry.value;
              final itemIsEven = (saleIndex + itemIndex + 1) % 2 == 0;
              
              return pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                decoration: pw.BoxDecoration(
                  color: itemIsEven ? PdfColors.white : PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
                ),
                child: pw.Row(
                  children: [
                    pw.Expanded(
                      flex: 1,
                      child: pw.Text(
                        '',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 3,
                      child: pw.Text(
                        '  • ${item.medicineName} (${item.quantity} × ${NumberFormat('#,##0.##', 'ar_SA').format(item.unitPrice)})',
                        style: pw.TextStyle(fontSize: 9, font: arabicFont),
                        textAlign: pw.TextAlign.right,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        NumberFormat('#,##0.##', 'ar_SA').format(item.totalPrice),
                        style: pw.TextStyle(fontSize: 9, font: arabicFont),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                    pw.Expanded(
                      flex: 2,
                      child: pw.Text(
                        '',
                        style: pw.TextStyle(fontSize: 10, font: arabicFont),
                        textAlign: pw.TextAlign.center,
                      ),
                    ),
                  ],
                ),
              );
            }).toList();
            
            return [saleHeader, ...medicineRows];
          }).toList(),
          // Payment entries (Credit)
          ...payments.asMap().entries.map((entry) {
            final index = entry.key + sales.length;
            final payment = entry.value;
            final isEven = index % 2 == 0;
            
            return pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              decoration: pw.BoxDecoration(
                color: isEven ? PdfColors.white : PdfColors.grey100,
                border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
              ),
              child: pw.Row(
                children: [
                  pw.Expanded(
                    flex: 1,
                    child: pw.Text(
                      '${index + 1}',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'سند قبض #${payment.id ?? 'N/A'}',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      _formatDateTime(payment.date),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      '-',
                      style: pw.TextStyle(fontSize: 10, font: arabicFont, color: PdfColors.grey400),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                  pw.Expanded(
                    flex: 2,
                    child: pw.Text(
                      NumberFormat('#,##0.##', 'ar_SA').format(payment.amount),
                      style: pw.TextStyle(fontSize: 10, font: arabicFont),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // Build statement summary
  static pw.Widget _buildStatementSummary(
    List<Sale> sales,
    List<Payment> payments,
    pw.Font arabicFont,
  ) {
    final totalDebit = sales.fold<double>(0.0, (sum, sale) => sum + sale.netAmount);
    final totalCredit = payments.fold<double>(0.0, (sum, payment) => sum + payment.amount);
    final balance = totalDebit - totalCredit;

    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 300,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300, width: 1),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _summaryRow('إجمالي المدين', totalDebit, arabicFont),
            _summaryRow('إجمالي الدائن', totalCredit, arabicFont),
            pw.Divider(color: PdfColors.grey300),
            _summaryRow(
              'الإجمالي',
              balance.abs(),
              arabicFont,
              isEmphasis: true,
            ),
          ],
        ),
      ),
    );
  }

  // Build payment receipt PDF
  static Future<Uint8List> _buildPaymentReceiptPdf(
    Payment payment,
    Customer? customer,
    PharmacyInfo info,
  ) async {
    final pdf = pw.Document();
    final arabicFont = await _getArabicFont();

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          margin: const pw.EdgeInsets.all(24),
          textDirection: pw.TextDirection.rtl,
        ),
        header: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(info.name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, font: arabicFont)),
                pw.SizedBox(height: 4),
                pw.Text(info.address, style: pw.TextStyle(fontSize: 10, font: arabicFont)),
                pw.Text(info.phone, style: pw.TextStyle(fontSize: 10, font: arabicFont)),
              ],
            ),
          ],
        ),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          pw.Center(
            child: pw.Text(
              'سند قبض',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, font: arabicFont),
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'رقم السند: #${payment.id}',
            style: pw.TextStyle(fontSize: 12, font: arabicFont),
          ),
          pw.Text(
            'التاريخ: ${_formatDateTime(payment.date)}',
            style: pw.TextStyle(fontSize: 12, font: arabicFont),
          ),
          if (customer != null) ...[
            pw.Text(
              'العميل: ${customer.name}',
              style: pw.TextStyle(fontSize: 12, font: arabicFont),
            ),
            pw.Text(
              'الهاتف: ${customer.phone}',
              style: pw.TextStyle(fontSize: 12, font: arabicFont),
            ),
          ],
          pw.SizedBox(height: 16),
          pw.Text(
            'المبلغ: ${NumberFormat('#,##0.##', 'ar_SA').format(payment.amount)} ريال',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, font: arabicFont),
          ),
          if (payment.notes != null && payment.notes!.isNotEmpty) ...[
            pw.SizedBox(height: 8),
            pw.Text(
              'ملاحظة: ${payment.notes}',
              style: pw.TextStyle(fontSize: 10, font: arabicFont),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }
}


