import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/database_service.dart';
import '../../services/theme_service.dart';
import '../../models/customer.dart';
import '../../utils/constants.dart';
import 'add_customer_screen.dart';
import 'customer_details_screen.dart';

class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({super.key});

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  late Future<List<Customer>> _customersFuture;
  final TextEditingController _searchController = TextEditingController();
  List<Customer> _filteredCustomers = [];
  List<Customer> _allCustomers = [];
  bool _showDebtOnly = false;

  @override
  void initState() {
    super.initState();
    _customersFuture = _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Customer>> _loadCustomers() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );
    final customers = await databaseService.getAllCustomers();
    setState(() {
      _allCustomers = customers;
      _filteredCustomers = customers;
    });
    return customers;
  }

  void _filterCustomers(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredCustomers = _allCustomers;
      } else {
        _filteredCustomers =
            _allCustomers.where((customer) {
              return customer.name.toLowerCase().contains(
                    query.toLowerCase(),
                  ) ||
                  customer.phone.contains(query);
            }).toList();
      }

      // Apply debt filter if needed
      if (_showDebtOnly) {
        _filteredCustomers =
            _filteredCustomers
                .where((customer) => customer.currentDebt > 0)
                .toList();
      }
    });
  }

  void _toggleDebtFilter() {
    setState(() {
      _showDebtOnly = !_showDebtOnly;
      if (_showDebtOnly) {
        _filteredCustomers =
            _filteredCustomers
                .where((customer) => customer.currentDebt > 0)
                .toList();
      } else {
        _filteredCustomers =
            _searchController.text.isEmpty
                ? _allCustomers
                : _allCustomers.where((customer) {
                  return customer.name.toLowerCase().contains(
                        _searchController.text.toLowerCase(),
                      ) ||
                      customer.phone.contains(_searchController.text);
                }).toList();
      }
    });
  }

  Future<void> _showDeleteConfirmation(Customer customer) async {
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'تأكيد الحذف',
          style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.bold),
        ),
        content: Text(
          'هل أنت متأكد من حذف العميل "${customer.name}"؟\nهذا الإجراء لا يمكن التراجع عنه.',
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
              await _deleteCustomer(customer);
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

  Future<void> _deleteCustomer(Customer customer) async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      
      await databaseService.deleteCustomer(customer.id!);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حذف العميل بنجاح'),
            backgroundColor: Color(0xFF1dc962),
          ),
        );
        
        // Refresh the data
        setState(() {
          _customersFuture = _loadCustomers();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء حذف العميل: $e')),
        );
      }
    }
  }

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    // Split on any whitespace and remove empty parts
    final words = trimmed.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final first = words.isNotEmpty ? words[0] : '';
    final second = words.length > 1 ? words[1] : '';
    final firstInitial = first.isNotEmpty ? first[0] : '';
    final secondInitial = second.isNotEmpty ? second[0] : '';
    final initials = (firstInitial + secondInitial).trim();
    return initials.isNotEmpty ? initials : '?';
  }

  Color _getAvatarColor(String initials) {
    final hashCode = initials.hashCode;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.yellow,
      Colors.orange,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    return colors[hashCode % colors.length].withValues(alpha: 0.1);
  }

  Color _getAvatarTextColor(String initials) {
    final hashCode = initials.hashCode;
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.yellow,
      Colors.orange,
      Colors.teal,
      Colors.indigo,
      Colors.pink,
    ];
    return colors[hashCode % colors.length];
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
              // Search field
              Padding(
                padding: const EdgeInsets.all(16.0),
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
                            ? AppColors.darkPrimary.withValues(alpha: 0.1)
                            : AppColors.primary.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن عميل بالاسم أو رقم الهاتف...',
                      hintStyle: TextStyle(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontSize: 14,
                        fontFamily: 'Cairo',
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                  ),
                  border: InputBorder.none,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(right: 16, left: 8),
                        child: Icon(
                          Icons.search, 
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                ),
                onChanged: _filterCustomers,
              ),
            ),
          ),
          // Filter buttons
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Center(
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
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark 
                          ? AppColors.darkPrimary.withValues(alpha: 0.1)
                          : AppColors.primary.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          _showDebtOnly = false;
                          _filterCustomers(_searchController.text);
                        });
                      },
                      style: TextButton.styleFrom(
                        backgroundColor:
                            _showDebtOnly
                                ? Colors.transparent
                                : (isDark ? AppColors.darkPrimary : AppColors.primary),
                        foregroundColor:
                            _showDebtOnly 
                                ? (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary) 
                                : Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'الكل',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _toggleDebtFilter();
                      },
                      style: TextButton.styleFrom(
                        backgroundColor:
                            _showDebtOnly
                                ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                                : Colors.transparent,
                        foregroundColor:
                            _showDebtOnly 
                                ? Colors.white 
                                : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'عليهم ديون',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Customer list
          Expanded(
            child: FutureBuilder<List<Customer>>(
              future: _customersFuture,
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
                      'لا توجد عملاء مسجلين',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _filteredCustomers.length,
                  itemBuilder: (context, index) {
                    final customer = _filteredCustomers[index];
                    final initials = _getInitials(customer.name);
                    final hasDebt = customer.currentDebt > 0;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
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
                          color: isDark ? AppColors.darkBorder : AppColors.border,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark 
                                ? AppColors.darkPrimary.withValues(alpha: 0.1)
                                : AppColors.primary.withValues(alpha: 0.08),
                            blurRadius: 15,
                            offset: const Offset(0, 4),
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: isDark 
                                ? Colors.black.withValues(alpha: 0.2)
                                : Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Avatar
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: _getAvatarColor(initials),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Center(
                              child: Text(
                                initials,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _getAvatarTextColor(initials),
                                  fontFamily: 'Cairo',
                                ),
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
                                  customer.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  customer.phone,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  hasDebt
                                      ? 'مديون: ${NumberFormat("#,##0.00", "ar_SA").format(customer.currentDebt)} ريال'
                                      : 'لا توجد ديون',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: hasDebt 
                                        ? AppColors.error 
                                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Action buttons
                          Column(
                            children: [
                              if (hasDebt)
                                ElevatedButton(
                                  onPressed: () {
                                    // Handle payment
                                  },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: (isDark ? AppColors.darkPrimary : AppColors.primary).withValues(alpha: 0.1),
                                      foregroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.payments, size: 16),
                                      SizedBox(width: 4),
                                      Text(
                                        'تسديد',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder:
                                              (context) => CustomerDetailsScreen(
                                                customer: customer,
                                              ),
                                        ),
                                      ).then(
                                        (_) => setState(() {
                                          _customersFuture = _loadCustomers();
                                        }),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                                      foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.receipt_long, size: 16),
                                        SizedBox(width: 4),
                                        Text(
                                          'كشف',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => _showDeleteConfirmation(customer),
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: Colors.red.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Center(
                                        child: Icon(Icons.delete, color: Colors.red, size: 20),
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
                  },
                );
              },
            ),
          ),
        ],
      ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddCustomerScreen()),
              ).then(
                (_) => setState(() {
                  _customersFuture = _loadCustomers();
                }),
              );
            },
            child: const Icon(Icons.add, color: Colors.white),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        );
      },
    );
  }
}
