import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../services/database_service.dart';
import '../../models/supplier.dart';
import '../../models/purchase.dart';

class SupplierDetailsScreen extends StatefulWidget {
  final Supplier supplier;

  const SupplierDetailsScreen({super.key, required this.supplier});

  @override
  State<SupplierDetailsScreen> createState() => _SupplierDetailsScreenState();
}

class _SupplierDetailsScreenState extends State<SupplierDetailsScreen> {
  late Future<List<Purchase>> _purchasesFuture;
  final _paymentController = TextEditingController();
  late Supplier _currentSupplier;

  @override
  void initState() {
    super.initState();
    _currentSupplier = widget.supplier;
    _purchasesFuture = _loadSupplierPurchases();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  Future<List<Purchase>> _loadSupplierPurchases() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );

    // Get all purchases for this supplier
    final allPurchases = await databaseService.getAllPurchases();
    return allPurchases
        .where((purchase) => purchase.supplierId == _currentSupplier.id)
        .toList();
  }

  Future<void> _recordPayment() async {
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

    if (amount > _currentSupplier.totalDebt) {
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

      // Update supplier debt
      final updatedSupplier = Supplier(
        id: _currentSupplier.id,
        name: _currentSupplier.name,
        phone: _currentSupplier.phone,
        email: _currentSupplier.email,
        address: _currentSupplier.address,
        totalDebt: _currentSupplier.totalDebt - amount,
      );

      await databaseService.updateSupplier(updatedSupplier);

      // Refresh data
      setState(() {
        _paymentController.clear();
        _currentSupplier = updatedSupplier;
        _purchasesFuture = _loadSupplierPurchases();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تسجيل السداد بنجاح'),
            backgroundColor: Colors.green,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'تفاصيل المورد',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Supplier info card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _currentSupplier.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color:
                                _currentSupplier.totalDebt > 0
                                    ? Colors.red.withValues(alpha: 0.1)
                                    : Colors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _currentSupplier.totalDebt > 0 ? 'مدين' : 'لا دين',
                            style: TextStyle(
                              color:
                                  _currentSupplier.totalDebt > 0
                                      ? Colors.red
                                      : Colors.green,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('الهاتف: ${_currentSupplier.phone}'),
                    const SizedBox(height: 8),
                    if (_currentSupplier.email.isNotEmpty)
                      Text('البريد الإلكتروني: ${_currentSupplier.email}'),
                    const SizedBox(height: 8),
                    if (_currentSupplier.address.isNotEmpty)
                      Text('العنوان: ${_currentSupplier.address}'),
                    const SizedBox(height: 8),
                    Text(
                      'الدين الحالي: ${_currentSupplier.totalDebt.toStringAsFixed(2)} ريال',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color:
                            _currentSupplier.totalDebt > 0
                                ? Colors.red
                                : Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Payment section
            if (_currentSupplier.totalDebt > 0) ...[
              const Text(
                'سداد دين',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _paymentController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'مبلغ السداد (ريال)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  CustomButton(
                    text: 'سداد',
                    onPressed: _recordPayment,
                    width: 100,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
            // Purchases history
            const Text(
              'سجل المشتريات',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Purchase>>(
                future: _purchasesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  final purchases = snapshot.data ?? [];

                  if (purchases.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد مشتريات سابقة',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: purchases.length,
                    itemBuilder: (context, index) {
                      final purchase = purchases[index];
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
                              Text('التاريخ: ${purchase.date}'),
                              Text(
                                'المبلغ الإجمالي: ${purchase.netAmount.toStringAsFixed(2)} ريال',
                              ),
                              Text(
                                'المدفوع: ${purchase.paidAmount.toStringAsFixed(2)} ريال',
                              ),
                              Text(
                                'المتبقي: ${purchase.remainingAmount.toStringAsFixed(2)} ريال',
                              ),
                            ],
                          ),
                          trailing: Text(
                            '${purchase.netAmount.toStringAsFixed(2)} ريال',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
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
}
