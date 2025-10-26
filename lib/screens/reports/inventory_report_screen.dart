import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../../services/database_service.dart';
import '../../models/medicine.dart';

class InventoryReportScreen extends StatefulWidget {
  const InventoryReportScreen({super.key});

  @override
  State<InventoryReportScreen> createState() => _InventoryReportScreenState();
}

class _InventoryReportScreenState extends State<InventoryReportScreen> {
  List<Medicine> _allMedicines = [];
  List<Medicine> _filteredMedicines = [];
  String _filterType = 'all'; // all, low, expired

  @override
  void initState() {
    super.initState();
    _loadMedicines();
  }

  Future<void> _loadMedicines() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final medicines = await databaseService.getAllMedicines();
      setState(() {
        _allMedicines = medicines;
        _filteredMedicines = medicines;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تحميل الأدوية: $e')),
        );
      }
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredMedicines =
          _allMedicines.where((medicine) {
            switch (_filterType) {
              case 'low':
                return medicine.quantity > 0 && medicine.quantity <= 10;
              case 'expired':
                // Check if medicine is expired (simplified check)
                try {
                  final expiryDate = DateTime.parse(medicine.expiryDate);
                  return expiryDate.isBefore(DateTime.now());
                } catch (e) {
                  return false;
                }
              default:
                return true;
            }
          }).toList();
    });
  }

  int get _totalMedicines => _allMedicines.length;
  int get _lowStockMedicines =>
      _allMedicines.where((m) => m.quantity > 0 && m.quantity <= 10).length;
  int get _expiredMedicines =>
      _allMedicines.where((m) {
        try {
          final expiryDate = DateTime.parse(m.expiryDate);
          return expiryDate.isBefore(DateTime.now());
        } catch (e) {
          return false;
        }
      }).length;

  double get _totalInventoryValue => _allMedicines.fold(
    0.0,
    (sum, medicine) => sum + (medicine.price * medicine.quantity),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        title: 'تقرير المخزون',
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
                        _buildSummaryItem('إجمالي الأدوية', '$_totalMedicines'),
                        _buildSummaryItem(
                          'إجمالي القيمة',
                          '${_totalInventoryValue.toStringAsFixed(2)} ريال',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildSummaryItem(
                          'منتهية الصلاحية',
                          '$_expiredMedicines',
                        ),
                        _buildSummaryItem('نواقص', '$_lowStockMedicines'),
                      ],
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
                        _buildFilterChip('نواقص', 'low'),
                        _buildFilterChip('منتهية الصلاحية', 'expired'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Medicines list
            const Text(
              'تفاصيل المخزون',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Medicine>>(
                future: Future.value(_filteredMedicines),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                  }

                  if (_filteredMedicines.isEmpty) {
                    return const Center(
                      child: Text(
                        'لا توجد أدوية مطابقة للفلاتر',
                        style: TextStyle(fontSize: 18),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: _filteredMedicines.length,
                    itemBuilder: (context, index) {
                      final medicine = _filteredMedicines[index];
                      return Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          title: Text(
                            medicine.name,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('الباركود: ${medicine.barcode}'),
                              Text('الكمية: ${medicine.quantity}'),
                              Text('تاريخ الانتهاء: ${medicine.expiryDate}'),
                            ],
                          ),
                          trailing: Text(
                            '${(medicine.price * medicine.quantity).toStringAsFixed(2)} ريال',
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
}
