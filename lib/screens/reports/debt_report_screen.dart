import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../services/database_service.dart';
import '../../models/customer.dart';
import '../../models/sale.dart';

class DebtReportScreen extends StatefulWidget {
  const DebtReportScreen({super.key});

  @override
  State<DebtReportScreen> createState() => _DebtReportScreenState();
}

class _DebtReportScreenState extends State<DebtReportScreen> {
  List<Customer> _allCustomers = [];
  List<Customer> _filteredCustomers = [];
  String _filterType = 'all'; // all, indebted, overdue
  Map<int, List<Sale>> _customerInvoices = {};

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final customers = await databaseService.getAllCustomers();
      final sales = await databaseService.getAllSales();
      
      // Group sales by customer ID
      Map<int, List<Sale>> customerInvoices = {};
      for (var sale in sales) {
        if (sale.customerId != null && sale.paymentType == 'credit') {
          customerInvoices.putIfAbsent(sale.customerId!, () => []).add(sale);
        }
      }
      
      setState(() {
        _allCustomers = customers;
        _filteredCustomers = customers;
        _customerInvoices = customerInvoices;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تحميل العملاء: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredCustomers =
          _allCustomers.where((customer) {
            switch (_filterType) {
              case 'indebted':
                return customer.currentDebt > 0;
              case 'overdue':
                // For simplicity, we'll consider customers with debt > 80% of credit limit as overdue
                return customer.currentDebt > 0 &&
                    (customer.currentDebt / customer.creditLimit) > 0.8;
              default:
                return true;
            }
          }).toList();
    });
  }

  double get _totalDebt =>
      _allCustomers.fold(0.0, (sum, customer) => sum + customer.currentDebt);
  int get _indebtedCustomers =>
      _allCustomers.where((c) => c.currentDebt > 0).length;
  List<Customer> get _topIndebtedCustomers =>
      _allCustomers.where((c) => c.currentDebt > 0).toList()
        ..sort((a, b) => b.currentDebt.compareTo(a.currentDebt));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'تقرير الديون',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                          'إجمالي الديون',
                          '${_totalDebt.toStringAsFixed(2)} ريال',
                        ),
                        _buildSummaryItem(
                          'عدد المدينين',
                          '$_indebtedCustomers',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'أكبر المدينين',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (_topIndebtedCustomers.isEmpty)
                      const Text('لا يوجد عملاء مدينون')
                    else
                      Column(
                        children:
                            _topIndebtedCustomers.take(3).map((customer) {
                              return ListTile(
                                title: Text(customer.name),
                                trailing: Text(
                                  '${customer.currentDebt.toStringAsFixed(2)} ريال',
                                ),
                              );
                            }).toList(),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                    Wrap(
                      spacing: 8,
                      children: [
                        _buildFilterChip('الكل', 'all'),
                        _buildFilterChip('مدينون', 'indebted'),
                        _buildFilterChip('متأخرون', 'overdue'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Customers list
            const Text(
              'تفاصيل الديون',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Customer>>(
                future: Future.value(_filteredCustomers),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  if (_filteredCustomers.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد عملاء مطابقة للفلاتر',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: _filteredCustomers.length,
                    itemBuilder: (context, index) {
                      final customer = _filteredCustomers[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            customer.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الهاتف: ${customer.phone}'),
                              Text(
                                'الحد الائتماني: ${customer.creditLimit.toStringAsFixed(2)} ريال',
                              ),
                              if (_customerInvoices.containsKey(customer.id))
                                Text(
                                  'عدد الفواتير: ${_customerInvoices[customer.id]!.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.blue,
                                  ),
                                ),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${customer.currentDebt.toStringAsFixed(2)} ريال',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      customer.currentDebt > 0
                                          ? Colors.red
                                          : Colors.green,
                                ),
                              ),
                              Text(
                                '${((customer.currentDebt / customer.creditLimit) * 100).toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _getDebtColor(
                                    customer.currentDebt,
                                    customer.creditLimit,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => _showCustomerInvoices(customer),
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

  Color _getDebtColor(double debt, double creditLimit) {
    final percentage = debt / creditLimit;
    if (percentage > 0.8) return Colors.red;
    if (percentage > 0.5) return Colors.orange;
    return Colors.green;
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

  void _showCustomerInvoices(Customer customer) {
    final invoices = _customerInvoices[customer.id] ?? [];
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('فواتير ${customer.name}'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: invoices.isEmpty
              ? const Center(child: Text('لا توجد فواتير'))
              : ListView.builder(
                  itemCount: invoices.length,
                  itemBuilder: (context, index) {
                    final invoice = invoices[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text('فاتورة رقم: ${invoice.id}'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('التاريخ: ${invoice.date}'),
                            Text('المبلغ: ${invoice.netAmount.toStringAsFixed(2)} ريال'),
                          ],
                        ),
                        trailing: Text(
                          '${invoice.netAmount.toStringAsFixed(2)} ريال',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إغلاق'),
          ),
        ],
      ),
    );
  }
}
