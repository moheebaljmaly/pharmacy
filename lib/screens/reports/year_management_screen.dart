import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/database_service.dart';
import '../../services/theme_service.dart';
import '../../models/closed_year.dart';
import '../../utils/constants.dart';

class YearManagementScreen extends StatefulWidget {
  const YearManagementScreen({super.key});

  @override
  State<YearManagementScreen> createState() => _YearManagementScreenState();
}

class _YearManagementScreenState extends State<YearManagementScreen> {
  late Future<List<ClosedYear>> _closedYearsFuture;

  @override
  void initState() {
    super.initState();
    _closedYearsFuture = _loadClosedYears();
  }

  Future<List<ClosedYear>> _loadClosedYears() async {
    final databaseService = Provider.of<DatabaseService>(context, listen: false);
    return await databaseService.getAllClosedYears();
  }

  Future<void> _viewYearDetails(ClosedYear closedYear) async {
    final databaseService = Provider.of<DatabaseService>(context, listen: false);
    
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );
    
    try {
      final archivedSales = await databaseService.getArchivedSalesForYear(closedYear.year);
      final archivedPayments = await databaseService.getArchivedPaymentsForYear(closedYear.year);
      
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      // Show year details dialog
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => Consumer<ThemeService>(
            builder: (context, themeService, child) {
              final isDark = themeService.isDarkMode;
              return AlertDialog(
                backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
                title: Text(
                  'تفاصيل سنة ${closedYear.year}',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                  ),
                ),
                content: SizedBox(
                  width: double.maxFinite,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الملخص المالي:',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow('إجمالي المبيعات', '${NumberFormat("#,##0", "ar_SA").format(closedYear.totalSales)} ريال', isDark),
                        _buildDetailRow('إجمالي الربح', '${NumberFormat("#,##0", "ar_SA").format(closedYear.totalProfit)} ريال', isDark),
                        _buildDetailRow('إجمالي الإيرادات', '${NumberFormat("#,##0", "ar_SA").format(closedYear.totalRevenue)} ريال', isDark),
                        _buildDetailRow('عدد المعاملات', '${closedYear.totalTransactions}', isDark),
                        const SizedBox(height: 16),
                        Text(
                          'البيانات المؤرشفة:',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildDetailRow('عدد الفواتير', '${archivedSales.length}', isDark),
                        _buildDetailRow('عدد سندات القبض', '${archivedPayments.length}', isDark),
                        const SizedBox(height: 8),
                        Text(
                          'تم الإغلاق: ${DateFormat('dd/MM/yyyy - hh:mm a', 'ar_SA').format(closedYear.closedAt)}',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'إغلاق',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: isDark ? AppColors.darkPrimary : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      }
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء تحميل البيانات: $e',
              style: const TextStyle(fontFamily: 'Cairo'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildDetailRow(String label, String value, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _closeYear() async {
    final now = DateTime.now();
    final currentYear = now.year;
    
    // Check if it's the last day of the year
    final lastDayOfYear = DateTime(currentYear, 12, 31);
    final isLastDayOfYear = now.year == lastDayOfYear.year &&
        now.month == lastDayOfYear.month &&
        now.day == lastDayOfYear.day;
    
    if (!isLastDayOfYear) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'يمكن إغلاق السنة في آخر يوم من السنة فقط (31 ديسمبر)',
              style: TextStyle(fontFamily: 'Cairo'),
            ),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ),
        );
      }
      return;
    }
    
    // Check if year is already closed
    final databaseService = Provider.of<DatabaseService>(context, listen: false);
    final existingClosedYear = await databaseService.getClosedYear(currentYear);
    
    if (existingClosedYear != null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'السنة $currentYear مغلقة بالفعل',
              style: const TextStyle(fontFamily: 'Cairo'),
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return Consumer<ThemeService>(
          builder: (context, themeService, child) {
            final isDark = themeService.isDarkMode;
            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : AppColors.surface,
              title: Text(
                'إغلاق السنة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              content: Text(
                'هل أنت متأكد من إغلاق سنة $currentYear؟\n\n'
                '• سيتم حفظ جميع المبيعات والفواتير والمدفوعات\n'
                '• سيتم حذف جميع العمليات من قاعدة البيانات الحالية\n'
                '• سيتم الاحتفاظ بالأصناف والعملاء\n'
                '• يمكنك الرجوع لبيانات السنة المغلقة في أي وقت',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'إلغاء',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'إغلاق السنة',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: CircularProgressIndicator(),
          ),
        );
      }

      try {
        // Get year data
        final sales = await databaseService.getSalesForYear(currentYear);
        final payments = await databaseService.getPaymentsForYear(currentYear);
        
        double totalSales = 0;
        double totalProfit = 0;
        for (var sale in sales) {
          totalSales += sale.netAmount;
          for (var item in sale.items) {
            totalProfit += item.profit;
          }
        }
        
        double totalRevenue = totalSales;
        for (var payment in payments) {
          totalRevenue += payment.amount;
        }

        final closedYear = ClosedYear(
          year: currentYear,
          closedAt: DateTime.now(),
          totalSales: totalSales,
          totalProfit: totalProfit,
          totalRevenue: totalRevenue,
          totalTransactions: sales.length + payments.length,
          notes: 'تم إغلاق السنة في ${DateFormat('dd/MM/yyyy', 'ar_SA').format(DateTime.now())}',
        );

        // Save closed year data
        await databaseService.insertClosedYear(closedYear);
        
        // Archive sales and payments to closed year
        await databaseService.archiveSalesToClosedYear(currentYear, sales);
        await databaseService.archivePaymentsToClosedYear(currentYear, payments);
        
        // Delete current year's sales and payments
        await databaseService.deleteSalesForYear(currentYear);
        await databaseService.deletePaymentsForYear(currentYear);

        // Close loading dialog
        if (mounted) {
          Navigator.of(context).pop();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم إغلاق سنة $currentYear بنجاح\nتم حفظ ${sales.length} فاتورة و ${payments.length} سند قبض',
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
              backgroundColor: const Color(0xFF1dc962),
              duration: const Duration(seconds: 4),
            ),
          );
          
          setState(() {
            _closedYearsFuture = _loadClosedYears();
          });
        }
      } catch (e) {
        // Close loading dialog
        if (mounted) {
          Navigator.of(context).pop();
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'حدث خطأ أثناء إغلاق السنة: $e',
                style: const TextStyle(fontFamily: 'Cairo'),
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      }
    }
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
              'إدارة السنوات',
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
            actions: [
              IconButton(
                onPressed: _closeYear,
                icon: Icon(
                  Icons.lock,
                  color: isDark ? AppColors.darkPrimary : AppColors.primary,
                ),
                tooltip: 'إغلاق السنة الحالية',
              ),
            ],
          ),
          body: FutureBuilder<List<ClosedYear>>(
            future: _closedYearsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'حدث خطأ: ${snapshot.error}',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                );
              }

              final closedYears = snapshot.data ?? [];

              if (closedYears.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 64,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'لا توجد سنوات مغلقة',
                        style: TextStyle(
                          fontSize: 18,
                          fontFamily: 'Cairo',
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'يمكنك إغلاق السنة الحالية من زر القفل في الأعلى',
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: 'Cairo',
                          color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: closedYears.length,
                itemBuilder: (context, index) {
                  final closedYear = closedYears[index];
                  return Container(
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
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: () {
                        _viewYearDetails(closedYear);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'سنة ${closedYear.year}',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                                    fontFamily: 'Cairo',
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1dc962),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'مغلقة',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      fontFamily: 'Cairo',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'تم الإغلاق: ${DateFormat('dd/MM/yyyy - hh:mm', 'ar_SA').format(closedYear.closedAt)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                                fontFamily: 'Cairo',
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    'إجمالي المبيعات',
                                    NumberFormat("#,##0.00", "ar_SA").format(closedYear.totalSales),
                                    'ريال',
                                    isDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatCard(
                                    'إجمالي الربح',
                                    NumberFormat("#,##0.00", "ar_SA").format(closedYear.totalProfit),
                                    'ريال',
                                    isDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatCard(
                                    'إجمالي الإيرادات',
                                    NumberFormat("#,##0.00", "ar_SA").format(closedYear.totalRevenue),
                                    'ريال',
                                    isDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatCard(
                                    'عدد المعاملات',
                                    closedYear.totalTransactions.toString(),
                                    'معاملة',
                                    isDark,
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
        );
      },
    );
  }

  Widget _buildStatCard(String label, String value, String unit, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              fontFamily: 'Cairo',
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$value $unit',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              fontFamily: 'Cairo',
            ),
          ),
        ],
      ),
    );
  }
}
