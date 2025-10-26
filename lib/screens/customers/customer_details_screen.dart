import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:printing/printing.dart';
import '../../services/database_service.dart';
import '../../services/print_service.dart';
import '../../services/theme_service.dart';
import '../../models/customer.dart';
import '../../models/sale.dart';
import '../../models/payment.dart';
import '../../utils/constants.dart';

class CustomerDetailsScreen extends StatefulWidget {
  final Customer customer;

  const CustomerDetailsScreen({super.key, required this.customer});

  @override
  State<CustomerDetailsScreen> createState() => _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState extends State<CustomerDetailsScreen> {
  final _paymentController = TextEditingController();
  final _notesController = TextEditingController();
  final _editNameController = TextEditingController();
  final _editPhoneController = TextEditingController();
  late Future<List<Sale>> _salesFuture;
  late Future<List<Payment>> _paymentsFuture;
  bool _showPayments = false;
  late Customer _customer; // Make a mutable copy

  @override
  void initState() {
    super.initState();
    _customer = Customer(
      id: widget.customer.id,
      name: widget.customer.name,
      phone: widget.customer.phone,
      notes: widget.customer.notes,
      creditLimit: widget.customer.creditLimit,
      currentDebt: widget.customer.currentDebt,
    );
    _salesFuture = _loadSales();
    _paymentsFuture = _loadPayments();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    _notesController.dispose();
    _editNameController.dispose();
    _editPhoneController.dispose();
    super.dispose();
  }

  Future<List<Sale>> _loadSales() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    return await databaseService.getAllSales();
  }

  Future<List<Payment>> _loadPayments() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    return await databaseService.getPaymentsByCustomer(_customer.id!);
  }

  Future<Map<String, double>> _getFinancialSummary() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    // Load all sales and filter credit sales for this customer
    final allSales = await databaseService.getAllSales();
    final customerSales =
        allSales
            .where(
              (sale) =>
                  sale.customerId == _customer.id &&
                  sale.paymentType == 'credit',
            )
            .toList();

    double totalInvoices = 0.0;
    for (var sale in customerSales) {
      totalInvoices += sale.netAmount;
    }

    // Load all payments for this customer
    final payments = await databaseService.getPaymentsByCustomer(_customer.id!);
    double totalPaid = 0.0;
    for (var p in payments) {
      totalPaid += p.amount;
    }

    final remaining = totalInvoices - totalPaid;
    return {
      'totalInvoices': totalInvoices,
      'totalPaid': totalPaid,
      'remaining': remaining,
    };
  }

  Future<void> _refreshAll() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    final updatedCustomer = await databaseService.getCustomerById(
      _customer.id!,
    );
    if (mounted) {
      setState(() {
        if (updatedCustomer != null) {
          _customer = updatedCustomer;
        }
        _salesFuture = _loadSales();
        _paymentsFuture = _loadPayments();
      });
    }
  }

  Future<void> _confirmDeleteSale(Sale sale) async {
    if (sale.id == null) return;
    if (!mounted) return;
    await showDialog(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text(
              'تأكيد الحذف',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'هل تريد حذف الفاتورة #${sale.id}?',
              style: const TextStyle(fontFamily: 'Cairo'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(fontFamily: 'Cairo'),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  try {
                    final databaseService = Provider.of<DatabaseService>(
                      context,
                      listen: false,
                    );
                    await databaseService.deleteSale(sale.id!);
                    await _refreshAll();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم حذف الفاتورة'),
                          backgroundColor: Color(0xFF1dc962),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('حدث خطأ أثناء حذف الفاتورة: $e'),
                        ),
                      );
                    }
                  }
                },
                child: const Text(
                  'حذف',
                  style: TextStyle(color: Colors.white, fontFamily: 'Cairo'),
                ),
              ),
            ],
          ),
    );
  }


  Future<void> _processPayment() async {
    if (_paymentController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('يرجى إدخال مبلغ السداد')));
      return;
    }

    final amount = double.tryParse(_paymentController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('يرجى إدخال مبلغ صحيح')));
      return;
    }

    if (amount > _customer.currentDebt) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('المبلغ المدفوع أكبر من الدين المستحق')),
      );
      return;
    }

    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );

      // Update customer debt
      final updatedCustomer = Customer(
        id: _customer.id,
        name: _customer.name,
        phone: _customer.phone,
        notes: _customer.notes,
        creditLimit: _customer.creditLimit,
        currentDebt: _customer.currentDebt - amount,
      );

      await databaseService.updateCustomer(updatedCustomer);

      // Create payment record
      final payment = Payment(
        customerId: _customer.id!,
        amount: amount,
        date: DateTime.now().toIso8601String(),
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
      );
      await databaseService.insertPayment(payment);

      // Refresh data
      setState(() {
        _customer = updatedCustomer; // Update the mutable copy
        _paymentController.clear();
        _notesController.clear();
        _paymentsFuture = _loadPayments();
      });

      if (mounted) {
        Navigator.of(context).pop(); // Close the dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تسجيل السداد بنجاح'),
            backgroundColor: Color(0xFF1dc962),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تسجيل السداد: $e')),
        );
      }
    }
  }

  void _showPaymentDialog() {
    _paymentController.text = ''; // Clear the controller
    _notesController.text = ''; // Clear the notes controller
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text(
            'سداد الدين',
            style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'الدين الحالي: ${NumberFormat("#,##0", "ar_SA").format(_customer.currentDebt)} ريال',
                style: const TextStyle(fontFamily: 'Cairo', fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _paymentController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: 'Cairo'),
                decoration: const InputDecoration(
                  labelText: 'مبلغ السداد',
                  labelStyle: TextStyle(fontFamily: 'Cairo'),
                  hintText: 'أدخل مبلغ السداد',
                  hintStyle: TextStyle(fontFamily: 'Cairo'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _notesController,
                textAlign: TextAlign.right,
                style: const TextStyle(fontFamily: 'Cairo'),
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'ملاحظة (اختياري)',
                  labelStyle: TextStyle(fontFamily: 'Cairo'),
                  hintText: 'أدخل ملاحظة للسداد',
                  hintStyle: TextStyle(fontFamily: 'Cairo'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'إلغاء',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                _processPayment();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1dc962),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'سداد',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لا يمكن الاتصال بهذا الرقم')),
        );
      }
    }
  }

  Future<void> _deletePayment(Payment payment) async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );

      // Update customer debt
      final updatedCustomer = Customer(
        id: _customer.id,
        name: _customer.name,
        phone: _customer.phone,
        notes: _customer.notes,
        creditLimit: _customer.creditLimit,
        currentDebt: _customer.currentDebt + payment.amount,
      );

      await databaseService.updateCustomer(updatedCustomer);

      // Delete payment record
      await databaseService.deletePayment(payment.id!);

      // Refresh data
      setState(() {
        _customer = updatedCustomer; // Update the mutable copy
        _paymentsFuture = _loadPayments();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف السداد بنجاح'),
            backgroundColor: Color(0xFF1dc962),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('حدث خطأ أثناء حذف السداد: $e')));
      }
    }
  }

  Future<void> _showDeletePaymentConfirmation(Payment payment) async {
    if (!mounted) return;

    // Get customer name
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    final customer = await databaseService.getCustomerById(payment.customerId);
    final customerName = customer?.name ?? 'غير معروف';

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text(
              'تأكيد الحذف',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'هل أنت متأكد من حذف سند القبض من العميل "$customerName" بمبلغ ${NumberFormat("#,##0", "ar_SA").format(payment.amount)} ريال؟',
                  style: const TextStyle(fontFamily: 'Cairo'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'سيتم إضافة هذا المبلغ إلى رصيد العميل المستحق.',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: Colors.orange,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
                ),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await _deletePayment(payment);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'حذف',
                  style: TextStyle(fontFamily: 'Cairo', color: Colors.white),
                ),
              ),
            ],
          ),
    );
  }

  void _showEditCustomerDialog() {
    _editNameController.text = _customer.name;
    _editPhoneController.text = _customer.phone;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Consumer<ThemeService>(
          builder: (context, themeService, child) {
            final isDark = themeService.isDarkMode;
            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
              title: Text(
                'تعديل بيانات العميل',
                style: TextStyle(
                  fontFamily: 'Cairo', 
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _editNameController,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: 'اسم العميل',
                      labelStyle: TextStyle(
                        fontFamily: 'Cairo',
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      hintText: 'أدخل اسم العميل',
                      hintStyle: TextStyle(
                        fontFamily: 'Cairo',
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _editPhoneController,
                    keyboardType: TextInputType.phone,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: 'رقم الهاتف',
                      labelStyle: TextStyle(
                        fontFamily: 'Cairo',
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      hintText: 'أدخل رقم الهاتف',
                      hintStyle: TextStyle(
                        fontFamily: 'Cairo',
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo', 
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (_editNameController.text.trim().isEmpty || 
                        _editPhoneController.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('يرجى ملء جميع الحقول')),
                      );
                      return;
                    }

                    try {
                      final databaseService = Provider.of<DatabaseService>(
                        context,
                        listen: false,
                      );

                      final updatedCustomer = Customer(
                        id: _customer.id,
                        name: _editNameController.text.trim(),
                        phone: _editPhoneController.text.trim(),
                        notes: _customer.notes,
                        creditLimit: _customer.creditLimit,
                        currentDebt: _customer.currentDebt,
                      );

                      await databaseService.updateCustomer(updatedCustomer);

                      setState(() {
                        _customer = updatedCustomer;
                      });

                      Navigator.of(context).pop();

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('تم تحديث بيانات العميل بنجاح'),
                            backgroundColor: Color(0xFF1dc962),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('حدث خطأ أثناء تحديث البيانات: $e')),
                        );
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1dc962),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'حفظ',
                    style: TextStyle(
                      fontFamily: 'Cairo', 
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
          appBar: AppBar(
            backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
            elevation: 0,
            title: Text(
              'تفاصيل العميل',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontFamily: 'Cairo',
              ),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios, color: isDark ? AppColors.darkTextSecondary : Colors.grey),
              onPressed: () => Navigator.of(context).pop(),
            ),
        actions: [
          IconButton(
            tooltip: 'تعديل العميل',
            onPressed: () => _showEditCustomerDialog(),
            icon: Icon(Icons.edit, color: isDark ? AppColors.darkTextSecondary : Colors.grey),
          ),
          IconButton(
            tooltip: 'طباعة كشف حساب',
            onPressed: () async {
              try {
                final bytes =
                    await PrintService.generateCustomerStatementPdfBytes(
                      _customer,
                    );
                await Printing.layoutPdf(onLayout: (format) async => bytes);
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تعذر طباعة كشف الحساب: $e')),
                );
              }
            },
            icon: Icon(Icons.picture_as_pdf, color: isDark ? AppColors.darkTextSecondary : Colors.grey),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Customer info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black.withOpacity(0.2) : Colors.grey.withOpacity(0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Avatar
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1dc962).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.person,
                        color: Color(0xFF1dc962),
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Customer info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _customer.name,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _customer.phone,
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Call button
                  IconButton(
                    onPressed: () => _makePhoneCall(_customer.phone),
                    icon: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Center(
                        child: Icon(Icons.call, color: isDark ? AppColors.darkTextSecondary : Colors.grey, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Debt summary
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black.withOpacity(0.2) : Colors.grey.withOpacity(0.05),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: FutureBuilder<Map<String, double>>(
                future: _getFinancialSummary(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Text('حدث خطأ: ${snapshot.error}');
                  }
                  final totalInvoices = snapshot.data?['totalInvoices'] ?? 0.0;
                  final totalPaid = snapshot.data?['totalPaid'] ?? 0.0;
                  final remainingBalance = snapshot.data?['remaining'] ?? 0.0;

                  return Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'إجمالي الفواتير',
                            style: TextStyle(
                              fontSize: 16,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          Text(
                            '${NumberFormat("#,##0", "ar_SA").format(totalInvoices)} ريال',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المبلغ المدفوع',
                            style: TextStyle(
                              fontSize: 16,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          Text(
                            '${NumberFormat("#,##0", "ar_SA").format(totalPaid)} ريال',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1dc962),
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(color: Color(0xFFE5E7EB), thickness: 1),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الرصيد المتبقي',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          Text(
                            '${NumberFormat("#,##0", "ar_SA").format(remainingBalance)} ريال',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color:
                                  remainingBalance > 0
                                      ? Colors.red
                                      : Colors.green,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            // Tabs
            Center(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black.withOpacity(0.2) : Colors.grey.withValues(alpha: 0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color:
                            !_showPayments
                                ? const Color(0xFF1dc962)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _showPayments = false;
                          });
                        },
                        style: TextButton.styleFrom(
                          foregroundColor:
                              !_showPayments
                                  ? Colors.white
                                  : (isDark ? AppColors.darkTextSecondary : const Color(0xFF9CA3AF)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'الفواتير',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color:
                            _showPayments
                                ? const Color(0xFF1dc962)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _showPayments = true;
                          });
                        },
                        style: TextButton.styleFrom(
                          foregroundColor:
                              _showPayments
                                  ? Colors.white
                                  : (isDark ? AppColors.darkTextSecondary : const Color(0xFF9CA3AF)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'الدفعات',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Content based on selected tab
            if (!_showPayments) ...[
              // Invoices
              FutureBuilder<List<Sale>>(
                future: _salesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  final sales = snapshot.data ?? [];
                  // Filter sales for this customer
                  final customerSales =
                      sales
                          .where(
                            (sale) =>
                                sale.customerId == _customer.id &&
                                sale.paymentType == 'credit',
                          )
                          .toList();

                  if (customerSales.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد فواتير',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    );
                  }

                  return Column(
                    children:
                        customerSales.map((sale) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark ? [
                                  AppColors.darkCardBackground,
                                  AppColors.darkSurfaceVariant,
                                ] : [
                                  AppColors.cardBackground,
                                  AppColors.surfaceVariant,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? AppColors.darkBorder : AppColors.border,
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark 
                                      ? Colors.black.withOpacity(0.2)
                                      : Colors.grey.withOpacity(0.05),
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'فاتورة #${sale.id}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                    Text(
                                      DateFormat(
                                        'dd/MM/yyyy',
                                      ).format(DateTime.parse(sale.date)),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'المبلغ: ${NumberFormat("#,##0", "ar_SA").format(sale.netAmount)} ريال',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                // Show medicine details
                                ...sale.items.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Text(
                                      '• ${item.medicineName} - ${item.quantity} × ${NumberFormat("#,##0", "ar_SA").format(item.unitPrice)} = ${NumberFormat("#,##0", "ar_SA").format(item.totalPrice)} ريال',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (sale.patientName != null &&
                                        sale.patientName!.isNotEmpty)
                                      Expanded(
                                        child: Text(
                                          'المريض: ${sale.patientName}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                            fontFamily: 'Cairo',
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () async {
                                            try {
                                              final bytes =
                                                  await PrintService.generateSaleInvoicePdfBytes(
                                                    sale,
                                                  );
                                              if (mounted) {
                                                await Printing.layoutPdf(
                                                  onLayout:
                                                      (format) async => bytes,
                                                );
                                              }
                                            } catch (e) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'تعذر طباعة الفاتورة: $e',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: isDark 
                                                  ? AppColors.darkSurfaceVariant
                                                  : const Color(0xFFE5E7EB),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Center(
                                              child: Icon(
                                                Icons.print,
                                                color: isDark ? AppColors.darkTextSecondary : Colors.grey,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () => _confirmDeleteSale(sale),
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: Colors.red.withOpacity(
                                                0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Center(
                                              child: Icon(
                                                Icons.delete,
                                                color: Colors.red,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                  );
                },
              ),
            ] else ...[
              // Payments
              FutureBuilder<List<Payment>>(
                future: _paymentsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  final payments = snapshot.data ?? [];

                  if (payments.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد دفعات',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    );
                  }

                  return Column(
                    children:
                        payments.map((payment) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark ? [
                                  AppColors.darkCardBackground,
                                  AppColors.darkSurfaceVariant,
                                ] : [
                                  AppColors.cardBackground,
                                  AppColors.surfaceVariant,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? AppColors.darkBorder : AppColors.border,
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark 
                                      ? Colors.black.withOpacity(0.2)
                                      : Colors.grey.withOpacity(0.05),
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat(
                                        'dd/MM/yyyy HH:mm',
                                      ).format(DateTime.parse(payment.date)),
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          '${NumberFormat("#,##0", "ar_SA").format(payment.amount)} ريال',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF1dc962),
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap: () async {
                                            try {
                                              final db =
                                                  Provider.of<DatabaseService>(
                                                    context,
                                                    listen: false,
                                                  );
                                              final customer = await db
                                                  .getCustomerById(
                                                    payment.customerId,
                                                  );
                                              final bytes =
                                                  await PrintService.generatePaymentReceiptPdfBytes(
                                                    payment,
                                                    customer: customer,
                                                  );
                                              if (mounted) {
                                                await Printing.layoutPdf(
                                                  onLayout:
                                                      (format) async => bytes,
                                                );
                                              }
                                            } catch (e) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'تعذر طباعة سند القبض: $e',
                                                  ),
                                                ),
                                              );
                                            }
                                          },
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: isDark 
                                                  ? AppColors.darkSurfaceVariant
                                                  : const Color(0xFFE5E7EB),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Center(
                                              child: Icon(
                                                Icons.print,
                                                color: isDark ? AppColors.darkTextSecondary : Colors.grey,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        GestureDetector(
                                          onTap:
                                              () =>
                                                  _showDeletePaymentConfirmation(
                                                    payment,
                                                  ),
                                          child: Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: Colors.red.withOpacity(
                                                0.1,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Center(
                                              child: Icon(
                                                Icons.delete,
                                                color: Colors.red,
                                                size: 20,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                if (payment.notes != null &&
                                    payment.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: isDark 
                                          ? AppColors.darkSurface.withOpacity(0.5)
                                          : Colors.grey.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'ملاحظة: ${payment.notes}',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                  );
                },
              ),
            ],
          ],
        ),
      ),
      floatingActionButton:
          _customer.currentDebt > 0
              ? FloatingActionButton(
                backgroundColor: const Color(0xFF1dc962),
                onPressed: _showPaymentDialog,
                child: const Icon(Icons.payments, color: Colors.white),
              )
              : null,
    );
      },
    );
  }
}
