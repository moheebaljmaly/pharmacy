import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../services/database_service.dart';
import '../../models/sale.dart';

class SalesReportScreen extends StatefulWidget {
  const SalesReportScreen({super.key});

  @override
  State<SalesReportScreen> createState() => _SalesReportScreenState();
}

class _SalesReportScreenState extends State<SalesReportScreen> {
  List<Sale> _allSales = [];
  List<Sale> _filteredSales = [];
  DateTime? _startDate;
  DateTime? _endDate;
  String _filterType = 'all'; // all, cash, credit

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final sales = await databaseService.getAllSales();
      if (mounted) {
        setState(() {
          _allSales = sales;
          _filteredSales = sales;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تحميل المبيعات: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredSales =
          _allSales.where((sale) {
            // Date filter
            if (_startDate != null &&
                DateTime.parse(sale.date).isBefore(_startDate!)) {
              return false;
            }
            if (_endDate != null &&
                DateTime.parse(sale.date).isAfter(_endDate!)) {
              return false;
            }

            // Payment type filter
            if (_filterType != 'all' && sale.paymentType != _filterType) {
              return false;
            }

            return true;
          }).toList();
    });
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() {
        _startDate = picked;
      });
      _applyFilters();
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && mounted) {
      setState(() {
        _endDate = picked;
      });
      _applyFilters();
    }
  }

  double get _totalSales =>
      _filteredSales.fold(0.0, (sum, sale) => sum + sale.netAmount);
  int get _totalItems =>
      _filteredSales.fold(0, (sum, sale) => sum + sale.items.length);
  int get _cashSales =>
      _filteredSales.where((sale) => sale.paymentType == 'cash').length;
  int get _creditSales =>
      _filteredSales.where((sale) => sale.paymentType == 'credit').length;

  Widget _buildFilterChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _filterType == value,
      onSelected: (selected) {
        setState(() {
          _filterType = selected ? value : 'all';
        });
        _applyFilters();
      },
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'تقرير المبيعات',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Filters
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'الفلاتر',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('من تاريخ:'),
                              const SizedBox(height: 8),
                              CustomButton(
                                text:
                                    _startDate == null
                                        ? 'اختر تاريخ البداية'
                                        : DateFormat(
                                          'yyyy-MM-dd',
                                        ).format(_startDate!),
                                onPressed: _selectStartDate,
                                width: double.infinity,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('إلى تاريخ:'),
                              const SizedBox(height: 8),
                              CustomButton(
                                text:
                                    _endDate == null
                                        ? 'اختر تاريخ النهاية'
                                        : DateFormat(
                                          'yyyy-MM-dd',
                                        ).format(_endDate!),
                                onPressed: _selectEndDate,
                                width: double.infinity,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text('نوع الدفع:'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildFilterChip('الكل', 'all'),
                        const SizedBox(width: 8),
                        _buildFilterChip('نقدي', 'cash'),
                        const SizedBox(width: 8),
                        _buildFilterChip('آجل', 'credit'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Summary
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'الملخص',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildSummaryItem(
                          'إجمالي المبيعات',
                          '${_totalSales.toStringAsFixed(2)} ريال',
                        ),
                        _buildSummaryItem(
                          'عدد الفواتير',
                          '${_filteredSales.length}',
                        ),
                        _buildSummaryItem('عدد الأصناف', '$_totalItems'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildSummaryItem('المبيعات النقدية', '$_cashSales'),
                        _buildSummaryItem('المبيعات الآجلة', '$_creditSales'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Sales list
            const Text(
              'تفاصيل المبيعات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Sale>>(
                future: Future.value(_filteredSales),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  if (_filteredSales.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد مبيعات مطابقة للفلاتر',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: _filteredSales.length,
                    itemBuilder: (context, index) {
                      final sale = _filteredSales[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            'فاتورة رقم: ${sale.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'التاريخ: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(sale.date))}',
                              ),
                              Text(
                                'النوع: ${sale.paymentType == 'cash' ? 'نقدي' : 'آجل'}',
                              ),
                              Text('عدد الأصناف: ${sale.items.length}'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${sale.netAmount.toStringAsFixed(2)} ريال',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _showDeleteConfirmation(sale),
                                tooltip: 'حذف الفاتورة',
                              ),
                            ],
                          ),
                          onTap: () async {
                            // Show detailed sale information
                            await _showSaleDetails(sale);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSaleDetails(Sale sale) async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    final saleItems = await databaseService.getSaleItems(sale.id!);

    final customer =
        sale.customerId != null
            ? await databaseService.getCustomerById(sale.customerId!)
            : null;

    if (!mounted) return; // guard context after async gaps

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('تفاصيل الفاتورة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('رقم الفاتورة: ${sale.id}'),
                const SizedBox(height: 8),
                Text(
                  'التاريخ: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.parse(sale.date))}',
                ),
                const SizedBox(height: 8),
                Text(
                  'الوقت: ${DateFormat('hh:mm a').format(DateTime.parse(sale.date))}',
                ),
                const SizedBox(height: 8),
                Text('النوع: ${sale.paymentType == 'cash' ? 'نقدي' : 'آجل'}'),
                const SizedBox(height: 8),
                if (customer != null) ...[
                  Text('العميل: ${customer.name}'),
                  const SizedBox(height: 8),
                  Text('هاتف العميل: ${customer.phone}'),
                  const SizedBox(height: 8),
                ],
                Text(
                  'إجمالي المبلغ: ${sale.totalAmount.toStringAsFixed(2)} ريال',
                ),
                const SizedBox(height: 8),
                Text('الخصم: ${sale.discount.toStringAsFixed(2)} ريال'),
                const SizedBox(height: 8),
                Text('الضريبة: ${sale.tax.toStringAsFixed(2)} ريال'),
                const SizedBox(height: 8),
                Text('الصافي: ${sale.netAmount.toStringAsFixed(2)} ريال'),
                const SizedBox(height: 16),
                const Text(
                  'المنتجات المباعة:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...saleItems.map((item) {
                  return ListTile(
                    title: Text(item.medicineName),
                    subtitle: Text(
                      '${item.quantity} × ${item.unitPrice.toStringAsFixed(2)} = ${item.totalPrice.toStringAsFixed(2)} ريال',
                    ),
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: const Text('إغلاق'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showDeleteConfirmation(Sale sale) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'تأكيد الحذف',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من حذف الفاتورة رقم ${sale.id}؟\nهذا الإجراء لا يمكن التراجع عنه.',
          style: const TextStyle(fontFamily: 'Cairo'),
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
              await _deleteSale(sale);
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

  Future<void> _deleteSale(Sale sale) async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      
      await databaseService.deleteSale(sale.id!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف الفاتورة بنجاح'),
            backgroundColor: Color(0xFF1dc962),
          ),
        );
        
        // Refresh the sales list
        _loadSales();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء حذف الفاتورة: $e')),
        );
      }
    }
  }
}
