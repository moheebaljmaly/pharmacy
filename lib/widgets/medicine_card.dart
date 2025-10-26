import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/medicine.dart';
import '../screens/inventory/medicine_details_screen.dart';
import '../utils/constants.dart';

class MedicineCard extends StatelessWidget {
  final Medicine medicine;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const MedicineCard({
    super.key,
    required this.medicine,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final profit = (medicine.price - medicine.cost) * medicine.quantity;
    String expiryStatus = 'صالح';
    Color expiryColor = Colors.green;
    Color expiryBgColor = Colors.green.withValues(alpha: 0.1);

    try {
      final expiryDate = DateFormat('yyyy-MM-dd').parse(medicine.expiryDate);
      final today = DateTime.now();
      final difference = expiryDate.difference(today).inDays;

      if (difference < 0) {
        expiryStatus = 'منتهية الصلاحية';
        expiryColor = Colors.red;
        expiryBgColor = Colors.red.withValues(alpha: 0.1);
      } else if (difference <= 30) {
        expiryStatus = 'تنتهي قريباً';
        expiryColor = Colors.orange;
        expiryBgColor = Colors.orange.withValues(alpha: 0.1);
      } else if (medicine.quantity <= 10 && medicine.quantity > 0) {
        expiryStatus = 'كمية قليلة';
        expiryColor = Colors.yellow.shade800;
        expiryBgColor = Colors.yellow.withValues(alpha: 0.1);
      } else if (medicine.quantity == 0) {
        expiryStatus = 'نفذت';
        expiryColor = Colors.red;
        expiryBgColor = Colors.red.withValues(alpha: 0.1);
      }
    } catch (e) {
      // Keep default values
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.cardBackground,
            AppColors.surfaceVariant,
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.border,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
            spreadRadius: 1,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    medicine.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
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
                            color: AppColors.textSecondary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        Text(
                          '${medicine.quantity}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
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
                            color: AppColors.textSecondary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        Text(
                          '${NumberFormat("#,##0", "ar_SA").format(medicine.price)} ريال',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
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
                            color: AppColors.textSecondary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                        Text(
                          '${NumberFormat("#,##0", "ar_SA").format(profit)} ريال',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                            fontFamily: 'Cairo',
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Add quantity button
            Divider(color: AppColors.divider),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                              MedicineDetailsScreen(medicine: medicine),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'إضافة كمية',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Cairo',
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.add_circle_outline,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
