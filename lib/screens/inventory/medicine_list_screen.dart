import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/database_service.dart';
import '../../services/theme_service.dart';
import '../../models/medicine.dart';
import '../../utils/constants.dart';
import 'add_medicine_screen.dart';
import 'add_quantity_screen.dart';
import 'medicine_details_screen.dart';

class MedicineListScreen extends StatefulWidget {
  const MedicineListScreen({super.key});

  @override
  State<MedicineListScreen> createState() => _MedicineListScreenState();
}

class _MedicineListScreenState extends State<MedicineListScreen> {
  late Future<List<Medicine>> _medicinesFuture;
  final TextEditingController _searchController = TextEditingController();
  String _selectedExpiryFilter = 'الكل';
  String _selectedQuantityFilter = 'الكل';
  String _selectedProfitFilter = 'الكل';

  @override
  void initState() {
    super.initState();
    _medicinesFuture = _loadMedicines();
  }

  Future<List<Medicine>> _loadMedicines() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    final meds = await databaseService.getAllMedicines();
    return meds;
  }

  // Check for low stock/expiry alerts with user settings respected
  Future<void> _checkLowStockAlerts(List<Medicine> medicines) async {
    final prefs = await SharedPreferences.getInstance();

    final notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
    if (!notificationsEnabled) return;

    final lowStockAlerts = prefs.getBool('lowStockAlerts') ?? true;
    final expiryAlerts = prefs.getBool('expiryAlerts') ?? true;
    final lowStockThreshold = prefs.getInt('lowStockThreshold') ?? 10;

    final lowStockMedicines =
        lowStockAlerts
            ? medicines
                .where((m) => m.quantity <= lowStockThreshold && m.quantity > 0)
                .toList()
            : <Medicine>[];

    final outOfStockMedicines =
        lowStockAlerts
            ? medicines.where((m) => m.quantity == 0).toList()
            : <Medicine>[];

    final expiredMedicines =
        expiryAlerts
            ? medicines.where((medicine) {
              try {
                final expiryDate = DateFormat(
                  'yyyy-MM-dd',
                ).parse(medicine.expiryDate);
                final today = DateTime.now();
                return expiryDate.isBefore(today);
              } catch (e) {
                return false;
              }
            }).toList()
            : <Medicine>[];

    final nearlyExpiredMedicines =
        expiryAlerts
            ? medicines.where((medicine) {
              try {
                final expiryDate = DateFormat(
                  'yyyy-MM-dd',
                ).parse(medicine.expiryDate);
                final today = DateTime.now();
                final difference = expiryDate.difference(today).inDays;
                return difference <= 30 && difference > 0; // Within 30 days
              } catch (e) {
                return false;
              }
            }).toList()
            : <Medicine>[];

    if (lowStockMedicines.isEmpty &&
        outOfStockMedicines.isEmpty &&
        expiredMedicines.isEmpty &&
        nearlyExpiredMedicines.isEmpty) {
      return;
    }

    String alertMessage = '';
    if (outOfStockMedicines.isNotEmpty) {
      alertMessage += 'يوجد ${outOfStockMedicines.length} دواء منفقة.\n';
    }
    if (lowStockMedicines.isNotEmpty) {
      alertMessage +=
          'يوجد ${lowStockMedicines.length} دواء بنواقص في المخزون.\n';
    }
    if (expiredMedicines.isNotEmpty) {
      alertMessage += 'يوجد ${expiredMedicines.length} دواء منتهية الصلاحية.\n';
    }
    if (nearlyExpiredMedicines.isNotEmpty) {
      alertMessage +=
          'يوجد ${nearlyExpiredMedicines.length} دواء ستنتهي صلاحيتها خلال 30 يوماً.\n';
    }

    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(alertMessage.trim()),
              backgroundColor: Colors.orange,
              duration: const Duration(seconds: 10),
            ),
          );
        }
      });
    }
  }

  String _getExpiryStatus(Medicine medicine) {
    try {
      final expiryDate = DateFormat('yyyy-MM-dd').parse(medicine.expiryDate);
      final today = DateTime.now();
      final difference = expiryDate.difference(today).inDays;

      if (difference < 0) {
        return 'منتهية الصلاحية';
      } else if (difference <= 30) {
        return 'تنتهي قريباً';
      } else {
        return 'صالح';
      }
    } catch (e) {
      return 'صالح';
    }
  }

  Color _getExpiryColor(Medicine medicine) {
    try {
      final expiryDate = DateFormat('yyyy-MM-dd').parse(medicine.expiryDate);
      final today = DateTime.now();
      final difference = expiryDate.difference(today).inDays;

      if (difference < 0) {
        return Colors.red; // Expired
      } else if (difference <= 30) {
        return Colors.orange; // Expiring soon
      } else if (medicine.quantity <= 10 && medicine.quantity > 0) {
        return Colors.yellow.shade800; // Low stock
      } else if (medicine.quantity == 0) {
        return Colors.red; // Out of stock
      } else {
        return Colors.green; // Good
      }
    } catch (e) {
      return Colors.green;
    }
  }

  Color _getExpiryBgColor(Medicine medicine) {
    try {
      final expiryDate = DateFormat('yyyy-MM-dd').parse(medicine.expiryDate);
      final today = DateTime.now();
      final difference = expiryDate.difference(today).inDays;

      if (difference < 0) {
        return Colors.red.withAlpha(25); // Expired
      } else if (difference <= 30) {
        return Colors.orange.withAlpha(25); // Expiring soon
      } else if (medicine.quantity <= 10 && medicine.quantity > 0) {
        return Colors.yellow.withAlpha(25); // Low stock
      } else if (medicine.quantity == 0) {
        return Colors.red.withAlpha(25); // Out of stock
      } else {
        return Colors.green.withAlpha(25); // Good
      }
    } catch (e) {
      return Colors.green.withAlpha(25);
    }
  }

  double _calculateProfit(Medicine medicine) {
    return (medicine.price - medicine.cost) * medicine.quantity;
  }

  Future<void> _showDeleteConfirmation(Medicine medicine) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'تأكيد الحذف',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من حذف الدواء "${medicine.name}"؟\nهذا الإجراء لا يمكن التراجع عنه.',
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
              await _deleteMedicine(medicine);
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

  Future<void> _deleteMedicine(Medicine medicine) async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      
      await databaseService.deleteMedicine(medicine.id!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف الدواء بنجاح'),
            backgroundColor: Color(0xFF1dc962),
          ),
        );
        
        // Refresh the data
        setState(() {
          _medicinesFuture = _loadMedicines();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء حذف الدواء: $e')),
        );
      }
    }
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('خيارات التصفية'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Expiry date filter
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'تاريخ الصلاحية',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedExpiryFilter,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items:
                          ['الكل', 'تنتهي قريباً', 'منتهية الصلاحية'].map((
                            String value,
                          ) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(
                                value,
                                style: const TextStyle(fontFamily: 'Cairo'),
                              ),
                            );
                          }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedExpiryFilter = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    // Quantity filter
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'الكمية المتوفرة',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedQuantityFilter,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items:
                          ['الكل', 'كمية قليلة', 'نفذت'].map((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(
                                value,
                                style: const TextStyle(fontFamily: 'Cairo'),
                              ),
                            );
                          }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedQuantityFilter = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    // Profit margin filter
                    const Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'هامش الربح',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedProfitFilter,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                      ),
                      items:
                          ['الكل', 'الأعلى ربحاً', 'الأقل ربحاً'].map((
                            String value,
                          ) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(
                                value,
                                style: const TextStyle(fontFamily: 'Cairo'),
                              ),
                            );
                          }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedProfitFilter = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(fontFamily: 'Cairo', color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // Apply filters would go here
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1dc962),
                  ),
                  child: const Text(
                    'تطبيق',
                    style: TextStyle(fontFamily: 'Cairo', color: Colors.white),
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
          body: Column(
            children: [
              // Search and filter section
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Search bar
                    Row(
                      children: [
                        Expanded(
                          child: Container(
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
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark ? AppColors.darkBorder : AppColors.border,
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: isDark
                                      ? AppColors.darkPrimary.withAlpha(25)
                                      : AppColors.primary.withAlpha(20),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              style: TextStyle(
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontFamily: 'Cairo',
                              ),
                              decoration: InputDecoration(
                                hintText: 'ابحث بالاسم، الباركود، التصنيف...',
                                hintStyle: TextStyle(
                                  fontFamily: 'Cairo',
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                ),
                                prefixIcon: Icon(Icons.search, color: isDark ? AppColors.darkTextSecondary : Colors.grey),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.all(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark ? [
                                AppColors.darkPrimary.withAlpha(51),
                                AppColors.darkPrimary.withAlpha(25),
                              ] : [
                                AppColors.primary.withAlpha(38),
                                AppColors.primary.withAlpha(20),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkPrimary.withAlpha(76)
                                  : AppColors.primary.withAlpha(51),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isDark
                                    ? AppColors.darkPrimary.withAlpha(51)
                                    : AppColors.primary.withAlpha(38),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: Icon(
                              Icons.filter_list_rounded,
                              color: isDark ? AppColors.darkPrimary : AppColors.primary,
                              size: 22,
                            ),
                            onPressed: _showFilterDialog,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Medicine list
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<List<Medicine>>(
                    future: _medicinesFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
    
                      if (snapshot.hasError) {
                        return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                      }
    
                      final medicines = snapshot.data ?? [];
    
                      // Check for alerts
                      if (medicines.isNotEmpty && mounted) {
                        _checkLowStockAlerts(medicines);
                      }
    
                      if (medicines.isEmpty) {
                        return const Center(
                          child: Text(
                            'لا توجد أدوية مسجلة',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        );
                      }
    
                      return ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: medicines.length,
                        itemBuilder: (context, index) {
                          final medicine = medicines[index];
                          final profit = _calculateProfit(medicine);
                          final expiryStatus = _getExpiryStatus(medicine);
                          final expiryColor = _getExpiryColor(medicine);
                          final expiryBgColor = _getExpiryBgColor(medicine);
    
                          return InkWell(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MedicineDetailsScreen(medicine: medicine),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                              margin: const EdgeInsets.only(bottom: 16),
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
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark
                                      ? AppColors.darkBorder
                                      : AppColors.border,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isDark
                                        ? AppColors.darkPrimary.withAlpha(25)
                                        : AppColors.primary.withAlpha(20),
                                    blurRadius: 15,
                                    offset: const Offset(0, 4),
                                    spreadRadius: 1,
                                  ),
                                  BoxShadow(
                                    color: isDark
                                        ? Colors.black.withAlpha(51)
                                        : Colors.black.withAlpha(8),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  children: [
                                    // Medicine name and status
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            medicine.name,
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                              fontFamily: 'Cairo',
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: expiryBgColor,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            expiryStatus,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: expiryColor,
                                              fontFamily: 'Cairo',
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    // Quantity, price, and profit info
                                    Row(
                                      children: [
                                        // Quantity
                                        Expanded(
                                          child: Column(
                                            children: [
                                              Text(
                                                'الكمية',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                              Text(
                                                '${medicine.quantity}',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Price
                                        Expanded(
                                          child: Column(
                                            children: [
                                              Text(
                                                'سعر البيع',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                              Text(
                                                '${NumberFormat("#,##0", "ar_SA").format(medicine.price)} ريال',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Profit
                                        Expanded(
                                          child: Column(
                                            children: [
                                              Text(
                                                'الربح',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                              Text(
                                                '${NumberFormat("#,##0", "ar_SA").format(profit)} ريال',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),
                                    // Action buttons
                                    const Divider(color: Color(0xFFE5E7EB)),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Delete button
                                        TextButton(
                                          onPressed: () => _showDeleteConfirmation(medicine),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'حذف',
                                                style: TextStyle(
                                                  color: AppColors.error,
                                                  fontWeight: FontWeight.bold,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                              SizedBox(width: 4),
                                              Icon(
                                                Icons.delete_outline,
                                                color: AppColors.error,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Add quantity button
                                        TextButton(
                                          onPressed: () async {
                                            final result = await Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder:
                                                    (context) => AddQuantityScreen(
                                                      medicine: medicine,
                                                    ),
                                              ),
                                            );
                                            if (result != null &&
                                                result == true &&
                                                mounted) {
                                              setState(() {
                                                _medicinesFuture = _loadMedicines();
                                              });
                                            }
                                          },
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'إضافة كمية',
                                                style: TextStyle(
                                                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                                                  fontWeight: FontWeight.bold,
                                                  fontFamily: 'Cairo',
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.add_circle_outline,
                                                color: isDark ? AppColors.darkPrimary : AppColors.primary,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddMedicineScreen()),
          );
          if (result != null && result == true && mounted) {
            setState(() {
              _medicinesFuture = _loadMedicines();
            });
          }
        },
        child: const Icon(
          Icons.add_rounded, 
          color: Colors.white,
          size: 28,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  },
);
}
}
