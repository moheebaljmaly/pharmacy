import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../../services/database_service.dart';
import '../../models/supplier.dart';
import 'add_supplier_screen.dart';
import 'supplier_details_screen.dart';

class SupplierListScreen extends StatefulWidget {
  const SupplierListScreen({super.key});

  @override
  State<SupplierListScreen> createState() => _SupplierListScreenState();
}

class _SupplierListScreenState extends State<SupplierListScreen> {
  late Future<List<Supplier>> _suppliersFuture;

  @override
  void initState() {
    super.initState();
    _suppliersFuture = _loadSuppliers();
  }

  Future<List<Supplier>> _loadSuppliers() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    return await databaseService.getAllSuppliers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'إدارة الموردين',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            CustomButton(
              text: 'إضافة مورد جديد',
              icon: Icons.add,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AddSupplierScreen(),
                  ),
                ).then(
                  (_) => setState(() {
                    _suppliersFuture = _loadSuppliers();
                  }),
                );
              },
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Supplier>>(
                future: _suppliersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  final suppliers = snapshot.data ?? [];

                  if (suppliers.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد موردين مسجلين',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: suppliers.length,
                    itemBuilder: (context, index) {
                      final supplier = suppliers[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            supplier.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الهاتف: ${supplier.phone}'),
                              if (supplier.email.isNotEmpty)
                                Text('البريد الإلكتروني: ${supplier.email}'),
                              Text(
                                'الدين الحالي: ${supplier.totalDebt.toStringAsFixed(2)} ريال',
                              ),
                            ],
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  supplier.totalDebt > 0
                                      ? Colors.red.withValues(alpha: 0.1)
                                      : Colors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              supplier.totalDebt > 0 ? 'مدين' : 'لا دين',
                              style: TextStyle(
                                color:
                                    supplier.totalDebt > 0
                                        ? Colors.red
                                        : Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => SupplierDetailsScreen(
                                      supplier: supplier,
                                    ),
                              ),
                            ).then(
                              (_) => setState(() {
                                _suppliersFuture = _loadSuppliers();
                              }),
                            );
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
}
