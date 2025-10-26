import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/theme_service.dart';
import '../models/medicine.dart';
import 'pos/pos_screen.dart';
import 'inventory/medicine_list_screen.dart';
import 'customers/customer_list_screen.dart';
import 'reports/reports_screen.dart';
import 'settings/settings_screen.dart';
import '../utils/constants.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  // Add PageController for proper navigation
  final PageController _pageController = PageController();


  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;

      // Animate to the selected page with smooth transition
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  // Handle page changes from swiping
  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Get the appropriate title for each page
  String _getPageTitle(int index) {
    switch (index) {
      case 0:
        return 'لوحة التحكم';
      case 1:
        return 'إدارة المنتجات';
      case 2:
        return 'العملاء';
      case 3:
        return 'التقارير';
      default:
        return 'لوحة التحكم';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }


  PreferredSizeWidget _buildHomeAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: 70,
      flexibleSpace: Consumer<ThemeService>(
        builder: (context, themeService, child) {
          final isDark = themeService.isDarkMode;
          return SafeArea(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark ? [
                    AppColors.darkPrimary.withValues(alpha: 0.15),
                    AppColors.darkSurface,
                    AppColors.darkPrimary.withValues(alpha: 0.08),
                  ] : [
                    AppColors.primary.withValues(alpha: 0.12),
                    AppColors.surface,
                    AppColors.primary.withValues(alpha: 0.06),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: isDark 
                        ? AppColors.darkPrimary.withValues(alpha: 0.2)
                        : AppColors.primary.withValues(alpha: 0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                    spreadRadius: 1,
                  ),
                  BoxShadow(
                    color: isDark 
                        ? Colors.black.withValues(alpha: 0.3)
                        : Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Pharmacy name
                    Expanded(
                      child: Text(
                        'عياده نبض الحياه',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    // Settings button
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark ? [
                            AppColors.darkCardBackground,
                            AppColors.darkSurfaceVariant,
                          ] : [
                            AppColors.surface,
                            AppColors.surfaceVariant,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark 
                              ? AppColors.darkBorder
                              : AppColors.border,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: isDark 
                                ? AppColors.darkPrimary.withValues(alpha: 0.15)
                                : AppColors.primary.withValues(alpha: 0.1),
                            blurRadius: 12,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(
                          Icons.settings_rounded, 
                          color: isDark ? AppColors.darkPrimary : AppColors.primary, 
                          size: 20
                        ),
                        padding: const EdgeInsets.all(8),
                        constraints: const BoxConstraints(),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const SettingsScreen()),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildOtherPagesAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      toolbarHeight: 80,
      flexibleSpace: Consumer<ThemeService>(
        builder: (context, themeService, child) {
          final isDark = themeService.isDarkMode;
          return SafeArea(
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark ? [
                    AppColors.darkPrimary.withValues(alpha: 0.1),
                    AppColors.darkSurface,
                    AppColors.darkPrimary.withValues(alpha: 0.05),
                  ] : [
                    AppColors.primary.withValues(alpha: 0.1),
                    AppColors.background,
                    AppColors.primary.withValues(alpha: 0.05),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Page title with icon
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primary,
                                  AppColors.primaryDark,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              _getPageIcon(_selectedIndex),
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _getPageTitle(_selectedIndex),
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontFamily: 'Cairo',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Settings button
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark ? [
                            AppColors.darkCardBackground,
                            AppColors.darkSurface,
                          ] : [
                            Colors.white,
                            const Color(0xFFF8F9FA),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon: Icon(Icons.settings, color: AppColors.primary, size: 22),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const SettingsScreen()),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _getPageIcon(int index) {
    switch (index) {
      case 1:
        return Icons.inventory_2;
      case 2:
        return Icons.group;
      case 3:
        return Icons.bar_chart;
      default:
        return Icons.dashboard;
    }
  }


  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
          appBar: _selectedIndex == 0 ? _buildHomeAppBar() : _buildOtherPagesAppBar(),
          body: PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            physics: const BouncingScrollPhysics(),
            children: const [
              HomeContent(), // Home screen content
              MedicineListScreen(), // Inventory screen
              CustomerListScreen(), // Customers screen
              ReportsScreen(), // Reports screen
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark ? [
                  AppColors.darkSurface,
                  AppColors.darkBackground,
                ] : [
                  AppColors.surface,
                  AppColors.background,
                ],
              ),
              border: Border(
                top: BorderSide(
                  color: isDark 
                      ? AppColors.darkBorder
                      : AppColors.border,
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark 
                      ? Colors.black.withValues(alpha: 0.3)
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: BottomNavigationBar(
              type: BottomNavigationBarType.fixed,
              backgroundColor: Colors.transparent,
              elevation: 0,
              currentIndex: _selectedIndex,
              selectedItemColor: isDark ? AppColors.darkPrimary : AppColors.primary,
              unselectedItemColor: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              selectedFontSize: 12,
              unselectedFontSize: 12,
              onTap: _onItemTapped,
              enableFeedback: true,
              items: [
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary),
                  label: 'الرئيسية',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.inventory_2_outlined),
                  activeIcon: Icon(Icons.inventory_2_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary),
                  label: 'المخزون',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.group_outlined),
                  activeIcon: Icon(Icons.group_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary),
                  label: 'العملاء',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.bar_chart_outlined),
                  activeIcon: Icon(Icons.bar_chart_rounded, color: isDark ? AppColors.darkPrimary : AppColors.primary),
                  label: 'التقارير',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Extract home content to a separate widget
class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  double _totalSales = 0.0;
  double _netProfit = 0.0;
  double _totalDebt = 0.0;
  String _doctorName = '';

  @override
  void initState() {
    super.initState();
    _loadProfileData();
    _loadDashboardData();
  }

  Future<void> _loadProfileData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _doctorName = prefs.getString('doctorName') ?? '';
    });
  }

  Future<void> _loadDashboardData() async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );

    // Load sales data
    final sales = await databaseService.getAllSales();
    final customers = await databaseService.getAllCustomers();
    final medicines = await databaseService.getAllMedicines();

    double totalSales = 0.0;
    double totalProfit = 0.0;
    double totalDebt = 0.0;

    // Calculate total sales from today only
    final today = DateTime.now();
    final todaySales = sales.where((sale) {
      final saleDate = DateTime.parse(sale.date);
      return saleDate.year == today.year &&
             saleDate.month == today.month &&
             saleDate.day == today.day;
    }).toList();

    for (var sale in todaySales) {
      totalSales += sale.netAmount;
    }

    // Calculate profit for today's sales
    for (var sale in todaySales) {
      final saleItems = await databaseService.getSaleItems(sale.id!);
      double saleCost = 0.0;
      
      for (var item in saleItems) {
        // Find the medicine to get actual cost
        final medicine = medicines.firstWhere(
          (m) => m.id == item.medicineId,
          orElse: () => Medicine.empty(),
        );
        saleCost += medicine.cost * item.quantity;
      }
      totalProfit += (sale.netAmount - saleCost);
    }

    // Calculate total debt from all customers
    for (var customer in customers) {
      totalDebt += customer.currentDebt;
    }

    setState(() {
      _totalSales = totalSales;
      _netProfit = totalProfit;
      _totalDebt = totalDebt;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              // Welcome message
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark ? [
                        AppColors.darkPrimary.withValues(alpha: 0.1),
                        AppColors.darkSurface,
                      ] : [
                        AppColors.primary.withValues(alpha: 0.08),
                        AppColors.surface,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark 
                          ? AppColors.darkPrimary.withValues(alpha: 0.2)
                          : AppColors.primary.withValues(alpha: 0.15),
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
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isDark ? [
                              AppColors.darkPrimary,
                              AppColors.darkPrimaryDark,
                            ] : [
                              AppColors.primary,
                              AppColors.primaryDark,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Icon(
                          Icons.waving_hand_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _doctorName.isNotEmpty
                                  ? 'مرحباً، د/ $_doctorName'
                                  : 'مرحباً بك في النظام',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'نتمنى لك يوماً مثمراً ومليئاً بالنجاح',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('EEEE, dd MMMM yyyy - hh:mm a', 'ar_SA').format(DateTime.now()),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Summary cards
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Summary cards in 2x2 grid
                    Row(
                      children: [
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                            padding: const EdgeInsets.all(20),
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
                        child: Column(
                          children: [
                            Text(
                              'مبيعات اليوم',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${NumberFormat("#,##0", "ar_SA").format(_totalSales)} ريال',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(20),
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
                        child: Column(
                          children: [
                            Text(
                              'أرباح اليوم',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${NumberFormat("#,##0", "ar_SA").format(_netProfit)} ريال',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Second row - single card for debts
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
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
                  child: Column(
                    children: [
                      Text(
                        'إجمالي الديون',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${NumberFormat("#,##0", "ar_SA").format(_totalDebt)} ريال',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
              // Enhanced "New Invoice" button
              const SizedBox(height: 40),
              Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const POSScreen()),
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark ? [
                          AppColors.darkPrimary,
                          AppColors.darkPrimaryDark,
                          AppColors.darkPrimaryLight,
                        ] : [
                          AppColors.primary,
                          AppColors.primaryDark,
                          AppColors.primaryAccent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(110),
                      border: Border.all(
                        color: isDark 
                            ? AppColors.darkPrimary.withValues(alpha: 0.3)
                            : AppColors.primary.withValues(alpha: 0.2),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isDark 
                              ? AppColors.darkPrimary.withValues(alpha: 0.4)
                              : AppColors.primary.withValues(alpha: 0.3),
                          blurRadius: 25,
                          offset: const Offset(0, 10),
                          spreadRadius: 3,
                        ),
                        BoxShadow(
                          color: isDark 
                              ? AppColors.darkPrimary.withValues(alpha: 0.2)
                              : AppColors.primary.withValues(alpha: 0.15),
                          blurRadius: 50,
                          offset: const Offset(0, 20),
                          spreadRadius: 5,
                        ),
                        BoxShadow(
                          color: isDark 
                              ? Colors.black.withValues(alpha: 0.3)
                              : Colors.black.withValues(alpha: 0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, color: Colors.white, size: 70),
                      SizedBox(height: 8),
                      Text(
                        'فاتورة جديدة',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'ابدأ عملية البيع',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white70,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ],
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
}

