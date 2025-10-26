import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../widgets/custom_app_bar.dart';
import '../../services/database_service.dart';
import '../../models/purchase.dart';

class PurchaseReportScreen extends StatefulWidget {
  const PurchaseReportScreen({super.key});

  @override
  State<PurchaseReportScreen> createState() => _PurchaseReportScreenState();
}

class _PurchaseReportScreenState extends State<PurchaseReportScreen> {
  List<Purchase> _allPurchases = [];
  List<Purchase> _filteredPurchases = [];
  DateTime? _startDate;
  DateTime? _endDate;
  String _filterType = 'all'; // all, paid, partial, unpaid

  @override
  void initState() {
    super.initState();
    _loadPurchases();
  }

  Future<void> _loadPurchases() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final purchases = await databaseService.getAllPurchases();
      setState(() {
        _allPurchases = purchases;
        _filteredPurchases = purchases;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تحميل المشتريات: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredPurchases =
          _allPurchases.where((purchase) {
            // Date filter
            if (_startDate != null &&
                DateTime.parse(purchase.date).isBefore(_startDate!)) {
              return false;
            }
            if (_endDate != null &&
                DateTime.parse(purchase.date).isAfter(_endDate!)) {
              return false;
            }

            // Payment status filter
            if (_filterType != 'all') {
              final paidRatio = purchase.paidAmount / purchase.netAmount;
              switch (_filterType) {
                case 'paid':
                  return paidRatio >= 1.0;
                case 'partial':
                  return paidRatio > 0.0 && paidRatio < 1.0;
                case 'unpaid':
                  return paidRatio <= 0.0;
              }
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
    if (picked != null) {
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
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
      _applyFilters();
    }
  }

  double get _totalPurchases =>
      _filteredPurchases.fold(0.0, (sum, purchase) => sum + purchase.netAmount);
  double get _totalPaid => _filteredPurchases.fold(
    0.0,
    (sum, purchase) => sum + purchase.paidAmount,
  );
  double get _totalRemaining => _filteredPurchases.fold(
    0.0,
    (sum, purchase) => sum + purchase.remainingAmount,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'تقرير المشتريات',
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
                              _buildCustomButton(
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
                              _buildCustomButton(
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
                    const Text('حالة الدفع:'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildFilterChip('الكل', 'all'),
                        _buildFilterChip('مدفوعة', 'paid'),
                        _buildFilterChip('جزئياً', 'partial'),
                        _buildFilterChip('غير مدفوعة', 'unpaid'),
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
                          'إجمالي المشتريات',
                          '${_totalPurchases.toStringAsFixed(2)} ريال',
                        ),
                        _buildSummaryItem(
                          'المدفوع',
                          '${_totalPaid.toStringAsFixed(2)} ريال',
                        ),
                        _buildSummaryItem(
                          'المتبقي',
                          '${_totalRemaining.toStringAsFixed(2)} ريال',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Purchases list
            const Text(
              'تفاصيل المشتريات',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Purchase>>(
                future: Future.value(_filteredPurchases),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  if (_filteredPurchases.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد مشتريات مطابقة للفلاتر',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: _filteredPurchases.length,
                    itemBuilder: (context, index) {
                      final purchase = _filteredPurchases[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            'فاتورة رقم: ${purchase.id}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'التاريخ: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(purchase.date))}',
                              ),
                              Text('المورد: ${purchase.supplierName}'),
                              Text(
                                'الحالة: ${_getPaymentStatus(purchase.paidAmount, purchase.netAmount)}',
                              ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${purchase.netAmount.toStringAsFixed(2)} ريال',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                '${purchase.paidAmount.toStringAsFixed(2)} / ${purchase.netAmount.toStringAsFixed(2)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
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

  String _getPaymentStatus(double paid, double total) {
    final ratio = paid / total;
    if (ratio >= 1.0) return 'مدفوعة';
    if (ratio > 0.0) return 'مدفوعة جزئياً';
    return 'غير مدفوعة';
  }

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
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16, color: Colors.blue)),
      ],
    );
  }

  Widget _buildCustomButton({
    required String text,
    required VoidCallback onPressed,
    double? width,
  }) {
    return SizedBox(
      width: width,
      height: 40,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: Text(text),
      ),
    );
  }
}
