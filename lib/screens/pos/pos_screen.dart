import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
// import 'package:share_plus/share_plus.dart';
import '../../services/database_service.dart';
import '../../services/theme_service.dart';
import '../../services/print_service.dart';
import '../../models/medicine.dart';
import '../../models/sale.dart';
import '../../models/customer.dart'; // Add this import
import '../../utils/constants.dart';
import '../inventory/medicine_details_screen.dart';

class POSScreen extends StatefulWidget {
  const POSScreen({super.key});

  @override
  State<POSScreen> createState() => _POSScreenState();
}

class _POSScreenState extends State<POSScreen> {
  final _searchController = TextEditingController();
  final _patientNameController =
      TextEditingController(); // Add patient name controller
  final _discountController = TextEditingController(); // Add discount controller
  final List<CartItem> _cartItems = [];
  List<Customer> _customers = []; // Add customers list
  int? _selectedCustomerId; // Add selected customer ID
  double _discountAmount = 0.0; // Add discount amount

  // Live search lists
  List<Medicine> _allMedicines = [];
  List<Medicine> _filteredMedicines = []; // Add filtered medicines list

  @override
  void initState() {
    super.initState();
    _loadMedicines();
    _loadCustomers(); // Load customers
  }

  @override
  void dispose() {
    _searchController.dispose();
    _patientNameController.dispose(); // Dispose patient name controller
    _discountController.dispose(); // Dispose discount controller
    super.dispose();
  }

  Future<void> _loadMedicines() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final meds = await databaseService.getAllMedicines();
      setState(() {
        _allMedicines = meds;
        _filteredMedicines = meds; // Initialize filtered list
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء تحميل الأدوية: $e')),
        );
      }
    }
  }

  Future<void> _loadCustomers() async {
    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );
      final customers = await databaseService.getAllCustomers();
      setState(() {
        _customers = customers;
      });
    } catch (e) {
      // Handle error silently or show a message
    }
  }

  void _onSearchChanged(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filteredMedicines = _allMedicines;
      });
      return;
    }

    final q = query.toLowerCase();
    setState(() {
      _filteredMedicines =
          _allMedicines
              .where(
                (m) =>
                    m.name.toLowerCase().contains(q) ||
                    m.barcode.contains(query) ||
                    (m.drugType != null && m.drugType!.toLowerCase().contains(q)) ||
                    (m.category != null && m.category!.toLowerCase().contains(q)),
              )
              .toList();
    });
  }

  void _addToCart(Medicine medicine) {
    final existingIndex = _cartItems.indexWhere(
      (item) => item.medicine.id == medicine.id,
    );
    if (existingIndex != -1) {
      final updatedItem = CartItem(
        medicine: medicine,
        quantity: _cartItems[existingIndex].quantity + 1,
        totalPrice: medicine.price * (_cartItems[existingIndex].quantity + 1),
      );
      setState(() {
        _cartItems[existingIndex] = updatedItem;
      });
    } else {
      setState(() {
        _cartItems.add(
          CartItem(medicine: medicine, quantity: 1, totalPrice: medicine.price),
        );
      });
    }
    // Clear search but don't add automatically
    _searchController.clear();
    setState(() {
      _filteredMedicines = _allMedicines;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم إضافة ${medicine.name} إلى السلة'),
        backgroundColor: const Color(0xFF1dc962),
      ),
    );
  }

  void _clearCart() {
    setState(() {
      _cartItems.clear();
      _selectedCustomerId = null; // Reset selected customer
      _patientNameController.clear(); // Clear patient name
      _discountController.clear(); // Clear discount
      _discountAmount = 0.0; // Reset discount amount
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إفراغ السلة'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Future<void> _processPayment(bool isCredit) async {
    if (_cartItems.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('السلة فارغة')));
      return;
    }

    // For credit sales, check if customer is selected
    if (isCredit && _selectedCustomerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار العميل للبيع الآجل')),
      );
      return;
    }

    try {
      final databaseService = Provider.of<DatabaseService>(
        context,
        listen: false,
      );

      final saleItems = <SaleItem>[];
      for (var cartItem in _cartItems) {
        // حساب الربح: (سعر البيع - سعر الشراء) × الكمية
        final profit = (cartItem.medicine.price - cartItem.medicine.cost) * cartItem.quantity;
        
        saleItems.add(
          SaleItem(
            saleId: 0,
            medicineId: cartItem.medicine.id!,
            medicineName: cartItem.medicine.name,
            quantity: cartItem.quantity,
            unitPrice: cartItem.medicine.price,
            totalPrice: cartItem.totalPrice,
            profit: profit,
          ),
        );
      }

      final sale = Sale(
        date: DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now()),
        items: saleItems,
        totalAmount: _subtotal,
        discount: _discountAmount,
        tax: 0.0,
        netAmount: _totalAmount,
        paymentType: isCredit ? 'credit' : 'cash',
        customerId: _selectedCustomerId, // Use selected customer ID
        patientName:
            _patientNameController.text.isEmpty
                ? null
                : _patientNameController.text, // Add patient name
      );

      final insertedSaleId = await databaseService.insertSale(sale);
      
      // Update sale with the inserted ID
      final insertedSale = Sale(
        id: insertedSaleId,
        customerId: sale.customerId,
        patientName: sale.patientName,
        items: sale.items,
        totalAmount: sale.totalAmount,
        discount: sale.discount,
        tax: sale.tax,
        netAmount: sale.netAmount,
        paymentType: sale.paymentType,
        date: sale.date,
      );

      if (mounted) {
      _clearCart();

        // Show success dialog with actions
        _showSaleSuccessDialog(insertedSale);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء عملية البيع: $e')),
        );
      }
    }
  }

  void _scanBarcode() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: const BoxDecoration(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            color: Colors.white,
          ),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'مسح الباركود',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Cairo',
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: MobileScanner(
                  onDetect: (capture) {
                    final List<Barcode> barcodes = capture.barcodes;
                    if (barcodes.isNotEmpty) {
                      final String code = barcodes.first.rawValue ?? '';
                      if (code.isNotEmpty) {
                        _searchController.text = code;
                        Navigator.pop(context);
                        _onSearchChanged(_searchController.text);
                      }
                    }
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1dc962),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'إلغاء',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _updateQuantity(int index, int quantity) {
    if (quantity <= 0) return;

    setState(() {
      _cartItems[index] = CartItem(
        medicine: _cartItems[index].medicine,
        quantity: quantity,
        totalPrice: _cartItems[index].medicine.price * quantity,
      );
    });
  }

  void _removeFromCart(int index) {
    setState(() {
      _cartItems.removeAt(index);
    });
  }

  double get _subtotal {
    return _cartItems.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  double get _totalAmount {
    return _subtotal - _discountAmount;
  }

  void _updateDiscount() {
    final discountText = _discountController.text;
    if (discountText.isNotEmpty) {
      final discount = double.tryParse(discountText) ?? 0.0;
      setState(() {
        _discountAmount = discount;
      });
    } else {
      setState(() {
        _discountAmount = 0.0;
      });
    }
  }

  void _showMedicineDetails(Medicine medicine) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MedicineDetailsScreen(medicine: medicine),
      ),
    );
  }

  void _showSaleSuccessDialog(Sale sale) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Consumer<ThemeService>(
          builder: (context, themeService, child) {
            final isDark = themeService.isDarkMode;
            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: const Color(0xFF1dc962),
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'تمت عملية البيع بنجاح',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'رقم الفاتورة: #${sale.id}',
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المبلغ الإجمالي: ${NumberFormat("#,##0.00", "ar_SA").format(sale.netAmount)} ريال',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'اختر الإجراء التالي:',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            await PrintService.printSaleInvoice(context, sale);
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('تعذر طباعة الفاتورة: $e')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text(
                          'طباعة',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1dc962),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          try {
                            // TODO: Implement sharing when share_plus is available
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('ميزة المشاركة قيد التطوير'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('تعذر مشاركة الفاتورة: $e')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text(
                          'مشاركة',
                          style: TextStyle(fontFamily: 'Cairo'),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop(); // Close dialog
                      Navigator.of(context).pop(); // Go back to home
                    },
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text(
                      'إغلاق',
                      style: TextStyle(fontFamily: 'Cairo'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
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
          'فاتورة جديدة',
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
      ),
      body: Column(
        children: [
          // Header section with search and patient info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: isDark ? Colors.black.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Search field
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                  ),
                  child: TextField(
                    controller: _searchController,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'ابحث عن دواء أو امسح الباركود',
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
                      prefixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.qr_code_scanner,
                              color: Color(0xFF1dc962),
                            ),
                            onPressed: _scanBarcode,
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.search, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                          const SizedBox(width: 16),
                        ],
                      ),
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(height: 12),
                // Patient name and customer selection row
                Row(
                  children: [
                    // Patient name field
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                        ),
                        child: TextField(
                          controller: _patientNameController,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'اسم المريض',
                            labelStyle: TextStyle(
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              fontSize: 12,
                              fontFamily: 'Cairo',
                            ),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Customer selection
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: _selectedCustomerId,
                            hint: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                'اختيار عميل',
                                style: TextStyle(
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                  fontSize: 12,
                                  fontFamily: 'Cairo',
                                ),
                              ),
                            ),
                            icon: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Icon(
                                Icons.person,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                size: 20,
                              ),
                            ),
                            isExpanded: true,
                            items:
                                _customers.map((customer) {
                                  return DropdownMenuItem<int?>(
                                    value: customer.id,
                                    child: Text(
                                      customer.name,
                                      style: TextStyle(
                                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        fontSize: 12,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                  );
                                }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCustomerId = value;
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Discount field
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
                  ),
                  child: TextField(
                    controller: _discountController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      labelText: 'الخصم (ريال)',
                      labelStyle: TextStyle(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: 'Cairo',
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) => _updateDiscount(),
                  ),
                ),
              ],
            ),
          ),
          // Search results
          if (_searchController.text.isNotEmpty &&
              _filteredMedicines.isNotEmpty)
            Container(
              constraints: const BoxConstraints(maxHeight: 300),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ListView.builder(
                itemCount: _filteredMedicines.length,
                itemBuilder: (context, index) {
                  final medicine = _filteredMedicines[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isDark ? AppColors.darkSurface : AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                        width: 1,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => _addToCart(medicine),
                      onLongPress: () => _showMedicineDetails(medicine),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Medicine name and drug type
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                        medicine.name,
                                    style: TextStyle(
                          fontFamily: 'Cairo',
                          fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (medicine.drugType != null && medicine.drugType!.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isDark ? AppColors.darkPrimary.withValues(alpha: 0.1) : AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      medicine.drugType!,
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 10,
                                        color: isDark ? AppColors.darkPrimary : AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            // Price and quantity info
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'السعر',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                        '${NumberFormat("#,##0.00", "ar_SA").format(medicine.price)} ريال',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'الكمية',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Icon(
                                            medicine.quantity > 0 ? Icons.check_circle : Icons.warning,
                                            size: 16,
                                            color: medicine.quantity > 0 
                                                ? (isDark ? AppColors.darkPrimary : AppColors.primary)
                                                : Colors.orange,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${medicine.quantity}',
                                            style: TextStyle(
                                              fontFamily: 'Cairo',
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                              color: medicine.quantity > 0 
                                                  ? (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary)
                                                  : Colors.orange,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'الباركود',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                      ),
                                      Text(
                                        medicine.barcode,
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            // Hint for long press
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline,
                                    size: 12,
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'اضغط مطولاً لعرض التفاصيل',
                                    style: TextStyle(
                                      fontFamily: 'Cairo',
                                      fontSize: 10,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Expiry date
                            if (medicine.expiryDate.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 14,
                                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'انتهاء الصلاحية: ${medicine.expiryDate}',
                                      style: TextStyle(
                                        fontFamily: 'Cairo',
                                        fontSize: 12,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          // Cart items
          Expanded(
            child:
                _cartItems.isEmpty
                    ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_cart_outlined,
                            size: 64,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'السلة فارغة',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      ),
                    )
                    : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: _cartItems.length,
                      itemBuilder: (context, index) {
                        final item = _cartItems[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkSurface : AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: isDark ? Colors.black.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.1),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Medicine info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.medicine.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        fontSize: 16,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'السعر: ${NumberFormat("#,##0.00", "ar_SA").format(item.medicine.price)} ريال',
                                      style: TextStyle(
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                        fontSize: 14,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Quantity controls
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap:
                                        item.quantity > 1
                                            ? () => _updateQuantity(
                                              index,
                                              item.quantity - 1,
                                            )
                                            : () => _removeFromCart(index),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE5E7EB),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '-',
                                          style: TextStyle(
                                            color: Color(0xFF374151),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    '${item.quantity}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                      fontFamily: 'Cairo',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  GestureDetector(
                                    onTap:
                                        () => _updateQuantity(
                                          index,
                                          item.quantity + 1,
                                        ),
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE5E7EB),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          '+',
                                          style: TextStyle(
                                            color: Color(0xFF374151),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              // Total price
                              SizedBox(
                                width: 80,
                                child: Text(
                                  '${NumberFormat("#,##0.00", "ar_SA").format(item.totalPrice)} ريال',
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    fontSize: 16,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black12,
              blurRadius: 8,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Subtotal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'المجموع الفرعي',
                  style: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    fontSize: 14,
                    fontFamily: 'Cairo',
                  ),
                ),
                Text(
                  '${NumberFormat("#,##0.00", "ar_SA").format(_subtotal)} ريال',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontFamily: 'Cairo',
                  ),
                ),
              ],
            ),
            // Discount
            if (_discountAmount > 0) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الخصم',
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontFamily: 'Cairo',
                    ),
                  ),
                  Text(
                    '-${NumberFormat("#,##0.00", "ar_SA").format(_discountAmount)} ريال',
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.red,
                      fontFamily: 'Cairo',
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            // Total amount
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'الإجمالي',
                  style: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Cairo',
                  ),
                ),
                Text(
                  '${NumberFormat("#,##0.00", "ar_SA").format(_totalAmount)} ريال',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontFamily: 'Cairo',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Payment buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                        _cartItems.isNotEmpty
                            ? () => _processPayment(true)
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1dc962),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(
                          color: Color(0xFF1dc962),
                          width: 2,
                        ),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.payments, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'دفع آجل',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed:
                        _cartItems.isNotEmpty
                            ? () => _processPayment(false)
                            : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1dc962),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.local_atm, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'دفع نقدي',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            fontFamily: 'Cairo',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}

class CartItem {
  final Medicine medicine;
  final int quantity;
  final double totalPrice;

  CartItem({
    required this.medicine,
    required this.quantity,
    required this.totalPrice,
  });
}
