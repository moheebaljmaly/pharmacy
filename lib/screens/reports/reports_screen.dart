import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/database_service.dart';
import '../../services/theme_service.dart';
import '../../services/print_service.dart';
import '../../models/sale.dart';
import '../../models/medicine.dart';
import '../../models/payment.dart';
import '../../utils/constants.dart';
import 'year_management_screen.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _selectedPeriod = 'الكل';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Scaffold(
          backgroundColor: isDark ? AppColors.darkBackground : AppColors.background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Period selector
                Container(
                  padding: const EdgeInsets.all(8),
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
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildPeriodButton('الكل', _selectedPeriod == 'الكل', isDark),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildPeriodButton('اليوم', _selectedPeriod == 'اليوم', isDark),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildPeriodButton('الشهر', _selectedPeriod == 'الشهر', isDark),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildPeriodButton('السنة', _selectedPeriod == 'السنة', isDark),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                
                // Date Range Selector (only show for year period)
                if (_selectedPeriod == 'السنة')
                  Container(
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
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اختيار الفترة الزمنية',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _selectStartDate(),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.darkSurface : AppColors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark ? AppColors.darkBorder : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today,
                                        size: 20,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _startDate != null 
                                            ? DateFormat('dd/MM/yyyy', 'ar_SA').format(_startDate!)
                                            : 'من تاريخ',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: InkWell(
                                onTap: () => _selectEndDate(),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark ? AppColors.darkSurface : AppColors.surface,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark ? AppColors.darkBorder : AppColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.calendar_today,
                                        size: 20,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _endDate != null 
                                            ? DateFormat('dd/MM/yyyy', 'ar_SA').format(_endDate!)
                                            : 'إلى تاريخ',
                                        style: TextStyle(
                                          fontFamily: 'Cairo',
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_startDate != null && _endDate != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () => _applyDateRange(),
                                    icon: const Icon(Icons.search, size: 18),
                                    label: const Text(
                                      'بحث في الفترة',
                                      style: TextStyle(fontFamily: 'Cairo'),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _clearDateRange(),
                                  icon: const Icon(Icons.clear, size: 18),
                                  label: const Text(
                                    'مسح',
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
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                if (_selectedPeriod == 'السنة') const SizedBox(height: 16),
                
                // Filter buttons
                Row(
                  children: [
                    Expanded(
                      child: _buildFilterButton('نقدي', _selectedPeriod == 'نقدي', isDark),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterButton('آجل', _selectedPeriod == 'آجل', isDark),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Search bar
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.border,
                      width: 1,
                    ),
                  ),
                  child: TextField(
                        controller: _searchController,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                        style: TextStyle(
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                      fontFamily: 'Cairo',
                        ),
                        decoration: InputDecoration(
                          hintText: 'البحث في الفواتير...',
                          hintStyle: TextStyle(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontFamily: 'Cairo',
                          ),
                      border: InputBorder.none,
                          prefixIcon: Icon(
                            Icons.search, 
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Reports content
                FutureBuilder<Map<String, dynamic>>(
                  future: _loadReportData(context),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                    }

                    final data = snapshot.data!;
                    final reportData = data['reportData'] as ReportData;
                    final medicines = data['medicines'] as List<Medicine>;

                    return Column(
                      children: [
                        // First row of summary cards
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryCard(
                                'إجمالي المبيعات',
                                '${NumberFormat("#,##0", "ar_SA").format(reportData.totalSales)} ريال',
                                Icons.shopping_cart,
                                isDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'صافي الربح',
                                '${NumberFormat("#,##0", "ar_SA").format(reportData.totalProfit)} ريال',
                                Icons.trending_up,
                                isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        // Second row of summary cards
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryCard(
                                'إجمالي الإيرادات',
                                '${NumberFormat("#,##0", "ar_SA").format(reportData.totalRevenue)} ريال',
                                Icons.account_balance_wallet,
                                isDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildSummaryCard(
                                'متوسط الفاتورة',
                                '${NumberFormat("#,##0", "ar_SA").format(reportData.averageInvoiceAmount)} ريال',
                                Icons.receipt,
                                isDark,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Sales chart
                        Container(
                          height: 250,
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
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                      Text(
                                'مبيعات الأسبوع',
                                        style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8, right: 8),
                                  child: BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: reportData.salesData.isNotEmpty 
                                          ? reportData.salesData.map((e) => e.barRods.first.toY).reduce((a, b) => a > b ? a : b) * 1.2
                                          : 100,
                                      barTouchData: BarTouchData(
                                        enabled: false,
                                      ),
                                      titlesData: FlTitlesData(
                                        show: true,
                                        rightTitles: AxisTitles(
                                          sideTitles: SideTitles(showTitles: false),
                                        ),
                                        topTitles: AxisTitles(
                                          sideTitles: SideTitles(showTitles: false),
                                        ),
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 30,
                                            getTitlesWidget: (double value, TitleMeta meta) {
                                              final style = TextStyle(
                                                color: isDark ? AppColors.darkTextSecondary : Colors.grey,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                                fontFamily: 'Cairo',
                                              );
                                              Widget text;
                                              switch (value.toInt()) {
                                                case 0:
                                                  text = Text('الأحد', style: style);
                                                  break;
                                                case 1:
                                                  text = Text('الاثنين', style: style);
                                                  break;
                                                case 2:
                                                  text = Text('الثلاثاء', style: style);
                                                  break;
                                                case 3:
                                                  text = Text('الأربعاء', style: style);
                                                  break;
                                                case 4:
                                                  text = Text('الخميس', style: style);
                                                  break;
                                                case 5:
                                                  text = Text('الجمعة', style: style);
                                                  break;
                                                case 6:
                                                  text = Text('السبت', style: style);
                                                  break;
                                                default:
                                                  text = Text('', style: style);
                                                  break;
                                              }
                                              return SideTitleWidget(
                                                axisSide: meta.axisSide,
                                                space: 8,
                                                child: text,
                                              );
                                            },
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(showTitles: false),
                                        ),
                                      ),
                                      gridData: FlGridData(
                                        show: true,
                                        drawVerticalLine: false,
                                        horizontalInterval: reportData.salesData.isNotEmpty 
                                            ? (reportData.salesData.map((e) => e.barRods.first.toY).reduce((a, b) => a > b ? a : b) * 1.2) / 5
                                            : 20,
                                        getDrawingHorizontalLine: (value) {
                                          return FlLine(
                                            color: isDark 
                                                ? AppColors.darkBorder.withOpacity(0.3)
                                                : AppColors.border.withOpacity(0.3),
                                            strokeWidth: 1,
                                          );
                                        },
                                      ),
                                      borderData: FlBorderData(
                                        show: false,
                                      ),
                                      barGroups: reportData.salesData,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Recent sales and payments - improved layout
                        Column(
                          children: [
                            // Latest invoices section
                            Container(
                              width: double.infinity,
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
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? AppColors.darkBorder : AppColors.border,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'أحدث الفواتير',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                      Text(
                                        '${reportData.recentSales.length} فاتورة',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (reportData.recentSales.isEmpty)
                                    Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Text(
                                          'لا توجد فواتير حديثة',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    ...reportData.recentSales.take(3).map((sale) => _buildInvoiceCard(
                                      _getSaleDescription(sale),
                                      sale.id.toString(),
                                      _formatDate(sale.date),
                                      '${NumberFormat("#,##0", "ar_SA").format(sale.netAmount)} ريال',
                                      sale.paymentType,
                                      'فاتورة',
                                    )),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Latest payments section
                            Container(
                              width: double.infinity,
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
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isDark ? AppColors.darkBorder : AppColors.border,
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'أحدث المدفوعات',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                      Text(
                                        '${reportData.payments.length} دفعة',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                          fontFamily: 'Cairo',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (reportData.payments.isEmpty)
                                    Center(
                                      child: Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Text(
                                          'لا توجد مدفوعات حديثة',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                            fontFamily: 'Cairo',
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    ...reportData.payments.take(3).map((payment) => _buildPaymentCard(
                                      'سند قبض #${payment.id}',
                                      payment.id.toString(),
                                      _formatDate(payment.date),
                                      '${NumberFormat("#,##0", "ar_SA").format(payment.amount)} ريال',
                                      payment.notes,
                                      payment,
                                    )),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Most profitable products
                        Container(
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
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.border,
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'أكثر الأدوية ربحية',
                                      style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                        fontFamily: 'Cairo',
                                      ),
                                    ),
                              const SizedBox(height: 16),
                              _buildMostProfitableProducts(medicines, reportData.recentSales),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const YearManagementScreen(),
                ),
              );
            },
            backgroundColor: isDark ? AppColors.darkPrimary : AppColors.primary,
            icon: const Icon(Icons.calendar_today, color: Colors.white),
            label: const Text(
              'إدارة السنوات',
              style: TextStyle(
                fontFamily: 'Cairo',
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _selectStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('ar', 'SA'),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('ar', 'SA'),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  void _applyDateRange() {
    if (_startDate != null && _endDate != null) {
      setState(() {
        // Trigger rebuild to apply date range filter
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تم تطبيق البحث من ${DateFormat('dd/MM/yyyy', 'ar_SA').format(_startDate!)} إلى ${DateFormat('dd/MM/yyyy', 'ar_SA').format(_endDate!)}',
          ),
          backgroundColor: const Color(0xFF1dc962),
        ),
      );
    }
  }

  void _clearDateRange() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم مسح الفترة الزمنية'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Widget _buildPeriodButton(String period, bool isSelected, bool isDark) {
    return GestureDetector(
      onTap: () => _setFilter(period),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark ? [
                    AppColors.darkPrimary,
                    AppColors.darkPrimaryDark,
                  ] : [
                    AppColors.primary,
                    AppColors.primaryDark,
                  ],
                )
              : null,
          color: isSelected ? null : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
        child: Text(
          period,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
            fontWeight: FontWeight.bold,
            fontFamily: 'Cairo',
          ),
        ),
      ),
    );
  }

  Widget _buildFilterButton(String filter, bool isSelected, bool isDark) {
    return GestureDetector(
      onTap: () => _setFilter(filter),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          gradient: isSelected
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark ? [
                    AppColors.darkPrimary,
                    AppColors.darkPrimaryDark,
                  ] : [
                    AppColors.primary,
                    AppColors.primaryDark,
                  ],
                )
              : null,
          color: isSelected ? null : (isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.border,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              filter == 'نقدي' ? Icons.money : Icons.credit_card,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              filter,
              style: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? AppColors.darkTextPrimary : AppColors.textPrimary),
                fontWeight: FontWeight.bold,
                fontFamily: 'Cairo',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setFilter(String filter) {
    setState(() {
      _selectedPeriod = filter;
    });
  }

  Future<void> _showDeleteConfirmation(String invoiceNumber) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف الفاتورة رقم $invoiceNumber؟'),
          actions: <Widget>[
          TextButton(
              child: const Text('إلغاء'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('حذف'),
              onPressed: () {
              Navigator.of(context).pop();
                _deleteSale(int.parse(invoiceNumber));
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteSale(int saleId) async {
    try {
      final databaseService = Provider.of<DatabaseService>(context, listen: false);
      await databaseService.deleteSale(saleId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف الفاتورة بنجاح')),
        );

        // Refresh the data
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء حذف الفاتورة: $e')),
        );
      }
    }
  }

  Future<void> _showDeletePaymentConfirmation(Payment payment) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('تأكيد الحذف'),
          content: Text('هل أنت متأكد من حذف سند القبض رقم ${payment.id}؟'),
          actions: <Widget>[
          TextButton(
              child: const Text('إلغاء'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('حذف'),
              onPressed: () {
              Navigator.of(context).pop();
                _deletePayment(payment);
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deletePayment(Payment payment) async {
    try {
      final databaseService = Provider.of<DatabaseService>(context, listen: false);
      await databaseService.deletePayment(payment.id!);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم حذف سند القبض بنجاح')),
        );

        // Refresh the data
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('حدث خطأ أثناء حذف سند القبض: $e')),
        );
      }
    }
  }


  Widget _buildSummaryCard(String title, String value, IconData icon, bool isDark) {
        return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: isDark ? AppColors.darkPrimary : AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontFamily: 'Cairo',
            ),
          ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductProfitRow(String productName, String profit) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                productName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  fontFamily: 'Cairo',
                ),
              ),
              Text(
                profit,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                  fontFamily: 'Cairo',
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInvoiceCard(
    String productName,
    String invoiceNumber,
    String date,
    String amount,
    String paymentType,
    String type,
  ) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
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
      child: Row(
        children: [
              Container(
                width: 40,
                height: 40,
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
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  type == 'فاتورة' ? Icons.receipt_long : Icons.payment,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                      'رقم الفاتورة: $invoiceNumber',
                  style: TextStyle(
                        fontSize: 14,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    fontFamily: 'Cairo',
                  ),
                ),
                    const SizedBox(height: 2),
                    Text(
                      'التاريخ: $date',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontFamily: 'Cairo',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'المبلغ: $amount',
                    style: TextStyle(
                        fontSize: 14,
                      fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkPrimary : AppColors.primary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                    const SizedBox(height: 2),
              Text(
                      'نوع الدفع: $paymentType',
                style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  fontFamily: 'Cairo',
                ),
              ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'delete') {
                    await _showDeleteConfirmation(invoiceNumber);
                  } else if (value == 'print') {
                    try {
                      final databaseService = Provider.of<DatabaseService>(
                        context,
                        listen: false,
                      );
                      final saleId = int.tryParse(invoiceNumber);
                      if (saleId != null) {
                    final sales = await databaseService.getAllSales();
                        final sale = sales.where((s) => s.id == saleId).firstOrNull;
                        if (sale != null) {
                    if (sale.items.isEmpty) {
                      sale.items.addAll(await databaseService.getSaleItems(saleId));
                    }
                    if (!mounted) return;
                          // Implement actual printing
                          try {
                            await PrintService.printSaleInvoice(context, sale);
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('تعذر طباعة الفاتورة: $e')),
                              );
                            }
                          }
                        }
                      }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تعذر طباعة الفاتورة: $e')),
                      );
                      }
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.more_vert,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    size: 20,
                  ),
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'print',
                    child: Row(
                      children: [
                        Icon(Icons.print),
                        SizedBox(width: 8),
                        Text('طباعة'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('حذف', style: TextStyle(color: Colors.red)),
                      ],
                ),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }

  Widget _buildPaymentCard(
    String description,
    String paymentNumber,
    String date,
    String amount,
    String? notes,
    Payment payment,
  ) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final isDark = themeService.isDarkMode;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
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
      child: Row(
        children: [
              Container(
                width: 40,
                height: 40,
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
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.payment,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    fontFamily: 'Cairo',
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                      'رقم السند: $paymentNumber',
                  style: TextStyle(
                        fontSize: 14,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    fontFamily: 'Cairo',
                  ),
                ),
                    const SizedBox(height: 2),
                  Text(
                      'التاريخ: $date',
                    style: TextStyle(
                        fontSize: 14,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                    const SizedBox(height: 2),
                    Text(
                      'المبلغ: $amount',
                    style: TextStyle(
                        fontSize: 14,
                      fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkPrimary : AppColors.primary,
                      fontFamily: 'Cairo',
                    ),
                  ),
                    if (notes != null && notes.isNotEmpty) ...[
                      const SizedBox(height: 2),
              Text(
                        'ملاحظات: $notes',
                style: TextStyle(
                          fontSize: 14,
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  fontFamily: 'Cairo',
                ),
              ),
                    ],
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'delete') {
                    await _showDeletePaymentConfirmation(payment);
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurfaceVariant : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                    child: Icon(
                    Icons.more_vert,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      size: 20,
                    ),
                  ),
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('حذف', style: TextStyle(color: Colors.red)),
                      ],
                ),
              ),
            ],
          ),
        ],
      ),
        );
      },
    );
  }

  Future<Map<String, dynamic>> _loadReportData(BuildContext context) async {
    final databaseService = Provider.of<DatabaseService>(
      context,
      listen: false,
    );

    final sales = await databaseService.getAllSales();
    final medicines = await databaseService.getAllMedicines();
    final allPayments = await databaseService.getAllPayments();

    for (var sale in sales) {
      if (sale.items.isEmpty) {
        sale.items.addAll(await databaseService.getSaleItems(sale.id!));
      }
    }

    List<Sale> filteredSales = [];
    List<Payment> filteredPayments = [];

    if (_selectedPeriod == 'اليوم') {
      final today = DateTime.now();
      filteredSales = sales.where((sale) {
        try {
          final saleDate = DateTime.parse(sale.date);
          return saleDate.year == today.year &&
              saleDate.month == today.month &&
              saleDate.day == today.day;
        } catch (e) {
          return false;
        }
      }).toList();
      
      // Filter payments for today only
      filteredPayments = allPayments.where((payment) {
        try {
          final paymentDate = DateTime.parse(payment.date);
          return paymentDate.year == today.year &&
              paymentDate.month == today.month &&
              paymentDate.day == today.day;
        } catch (e) {
          return false;
        }
      }).toList();
    } else if (_selectedPeriod == 'الشهر') {
      final today = DateTime.now();
      filteredSales = sales.where((sale) {
        try {
          final saleDate = DateTime.parse(sale.date);
          return saleDate.year == today.year &&
              saleDate.month == today.month;
        } catch (e) {
          return false;
        }
      }).toList();
      
      // Filter payments for this month
      filteredPayments = allPayments.where((payment) {
        try {
          final paymentDate = DateTime.parse(payment.date);
          return paymentDate.year == today.year &&
              paymentDate.month == today.month;
        } catch (e) {
          return false;
        }
      }).toList();
    } else if (_selectedPeriod == 'السنة') {
      if (_startDate != null && _endDate != null) {
        // Use custom date range
        filteredSales = sales.where((sale) {
          try {
            final saleDate = DateTime.parse(sale.date);
            return saleDate.isAfter(_startDate!.subtract(const Duration(days: 1))) &&
                saleDate.isBefore(_endDate!.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        
        // Filter payments for date range
        filteredPayments = allPayments.where((payment) {
          try {
            final paymentDate = DateTime.parse(payment.date);
            return paymentDate.isAfter(_startDate!.subtract(const Duration(days: 1))) &&
                paymentDate.isBefore(_endDate!.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
      } else {
        // Use current year
        final today = DateTime.now();
        filteredSales = sales.where((sale) {
          try {
            final saleDate = DateTime.parse(sale.date);
            return saleDate.year == today.year;
          } catch (e) {
            return false;
          }
        }).toList();
        
        // Filter payments for this year
        filteredPayments = allPayments.where((payment) {
          try {
            final paymentDate = DateTime.parse(payment.date);
            return paymentDate.year == today.year;
          } catch (e) {
            return false;
          }
        }).toList();
      }
    } else if (_selectedPeriod == 'نقدي') {
      filteredSales = sales.where((sale) => sale.paymentType == 'نقدي').toList();
      filteredPayments = List.from(allPayments);
    } else if (_selectedPeriod == 'آجل') {
      filteredSales = sales.where((sale) => sale.paymentType == 'credit').toList();
      filteredPayments = List.from(allPayments);
    } else {
      filteredSales = List.from(sales);
      filteredPayments = List.from(allPayments);
    }

    if (_searchQuery.isNotEmpty) {
        final searchLower = _searchQuery.toLowerCase();
      filteredSales = filteredSales.where((sale) {
        return (sale.patientName?.toLowerCase().contains(searchLower) ?? false) ||
            (sale.customerId?.toString().contains(searchLower) ?? false) ||
            (sale.id?.toString().contains(searchLower) ?? false);
      }).toList();
    }

    filteredSales.sort((a, b) => b.date.compareTo(a.date));
    filteredPayments.sort((a, b) => b.date.compareTo(a.date));
    
    final recentSales = filteredSales.take(5).toList();
    final recentPayments = filteredPayments.take(5).toList();

    double totalSales = 0;
    for (var sale in filteredSales) {
      totalSales += sale.netAmount;
    }

    double totalProfit = 0;
    for (var sale in filteredSales) {
      for (var item in sale.items) {
        totalProfit += item.profit;
      }
    }

    double totalPayments = 0;
    for (var payment in filteredPayments) {
      totalPayments += payment.amount;
    }

    double totalRevenue = totalSales + totalPayments;

    double averageInvoiceAmount = 0;
    int totalTransactions = filteredSales.length + filteredPayments.length;
    if (totalTransactions > 0) {
      averageInvoiceAmount = totalRevenue / totalTransactions;
    }

    return {
      'reportData': ReportData(
        totalSales: totalSales,
        totalProfit: totalProfit,
        totalRevenue: totalRevenue,
        totalPayments: totalPayments,
        averageInvoiceAmount: averageInvoiceAmount,
        salesData: _generateSalesData(filteredSales),
        recentSales: recentSales,
        payments: recentPayments,
      ),
      'medicines': medicines,
    };
  }

  List<BarChartGroupData> _generateSalesData(List<Sale> sales) {
    final Map<int, double> salesByDay = {};

    for (var i = 0; i < 7; i++) {
      salesByDay[i] = 0.0;
    }

    for (var sale in sales) {
      try {
        final date = DateTime.parse(sale.date);
        final dayOfWeek = date.weekday % 7;
        salesByDay[dayOfWeek] = (salesByDay[dayOfWeek] ?? 0) + sale.netAmount;
      } catch (e) {
        // Ignore parsing errors
      }
    }

    return salesByDay.entries.map((entry) {
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            toY: entry.value,
            color: const Color(0xFF1dc962),
          ),
        ],
      );
    }).toList();
  }

  String _getSaleDescription(Sale sale) {
    if (sale.patientName != null && sale.patientName!.isNotEmpty) {
      return 'فاتورة - ${sale.patientName}';
    } else if (sale.customerId != null) {
      return 'فاتورة عميل #${sale.customerId}';
    } else {
      return 'فاتورة نقدية';
    }
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date).inDays;

      if (difference == 0) {
        return 'اليوم';
      } else if (difference == 1) {
        return 'أمس';
      } else if (difference < 7) {
        return 'منذ $difference أيام';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildMostProfitableProducts(
    List<Medicine> medicines,
    List<Sale> recentSales,
  ) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        final medicineProfits = <String, double>{};
        
        for (var sale in recentSales) {
          for (var item in sale.items) {
            medicineProfits[item.medicineName] =
                (medicineProfits[item.medicineName] ?? 0) + item.profit;
          }
        }

        final sortedMedicines = medicineProfits.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return Column(
          children: sortedMedicines.take(5).map((entry) {
            return _buildProductProfitRow(
              entry.key,
              '${NumberFormat("#,##0", "ar_SA").format(entry.value)} ريال',
            );
          }).toList(),
        );
      },
    );
  }
}

class ReportData {
  final double totalSales;
  final double totalProfit;
  final double totalRevenue;
  final double totalPayments;
  final double averageInvoiceAmount;
  final List<BarChartGroupData> salesData;
  final List<Sale> recentSales;
  final List<Payment> payments;

  ReportData({
    required this.totalSales,
    required this.totalProfit,
    required this.totalRevenue,
    required this.totalPayments,
    required this.averageInvoiceAmount,
    required this.salesData,
    required this.recentSales,
    required this.payments,
  });

  factory ReportData.empty() {
    return ReportData(
      totalSales: 0.0,
      totalProfit: 0.0,
      totalRevenue: 0.0,
      totalPayments: 0.0,
      averageInvoiceAmount: 0.0,
      salesData: [],
      recentSales: [],
      payments: [],
    );
  }
}
