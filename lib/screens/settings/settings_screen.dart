import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../../services/theme_service.dart';
import '../../utils/constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _lowStockAlerts = true;
  bool _expiryAlerts = true;
  int _lowStockThreshold = 10;
  String _currency = 'ريال';
  String _language = 'العربية';
  
  // Profile settings
  String _doctorName = '';
  String _pharmacyName = '';
  String _phoneNumber = '';

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      _lowStockAlerts = prefs.getBool('lowStockAlerts') ?? true;
      _expiryAlerts = prefs.getBool('expiryAlerts') ?? true;
      _lowStockThreshold = prefs.getInt('lowStockThreshold') ?? 10;
      _currency = prefs.getString('currency') ?? 'ريال';
      _language = prefs.getString('language') ?? 'العربية';
      
      // Load profile settings
      _doctorName = prefs.getString('doctorName') ?? '';
      _pharmacyName = prefs.getString('pharmacyName') ?? '';
      _phoneNumber = prefs.getString('phoneNumber') ?? '';
    });
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notificationsEnabled', _notificationsEnabled);
    await prefs.setBool('lowStockAlerts', _lowStockAlerts);
    await prefs.setBool('expiryAlerts', _expiryAlerts);
    await prefs.setInt('lowStockThreshold', _lowStockThreshold);
    await prefs.setString('currency', _currency);
    await prefs.setString('language', _language);
    
    // Save profile settings
    await prefs.setString('doctorName', _doctorName);
    await prefs.setString('pharmacyName', _pharmacyName);
    await prefs.setString('phoneNumber', _phoneNumber);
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
              'الإعدادات',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                fontFamily: 'Cairo',
              ),
            ),
            centerTitle: true,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios, color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Profile settings
                AnimatedContainer(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.person,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'الملف الشخصي',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Doctor name
                      TextField(
                        controller: TextEditingController(text: _doctorName),
                        decoration: InputDecoration(
                          labelText: 'اسم الدكتور',
                          hintText: 'أدخل اسم الدكتور',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.person_outline),
                        ),
                        style: const TextStyle(fontFamily: 'Cairo'),
                        onChanged: (value) {
                          _doctorName = value;
                          _savePrefs();
                        },
                      ),
                      const SizedBox(height: 16),
                      // Pharmacy name
                      TextField(
                        controller: TextEditingController(text: _pharmacyName),
                        decoration: InputDecoration(
                          labelText: 'اسم الصيدلية',
                          hintText: 'أدخل اسم الصيدلية',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.local_pharmacy),
                        ),
                        style: const TextStyle(fontFamily: 'Cairo'),
                        onChanged: (value) {
                          _pharmacyName = value;
                          _savePrefs();
                        },
                      ),
                      const SizedBox(height: 16),
                      // Phone number
                      TextField(
                        controller: TextEditingController(text: _phoneNumber),
                        decoration: InputDecoration(
                          labelText: 'رقم الهاتف',
                          hintText: 'أدخل رقم الهاتف',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          prefixIcon: const Icon(Icons.phone),
                        ),
                        style: const TextStyle(fontFamily: 'Cairo'),
                        keyboardType: TextInputType.phone,
                        onChanged: (value) {
                          _phoneNumber = value;
                          _savePrefs();
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // App preferences
                AnimatedContainer(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'تفضيلات التطبيق',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                  const SizedBox(height: 16),
                  // Dark mode toggle
                  Consumer<ThemeService>(
                    builder: (context, themeService, child) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الوضع الليلي',
                            style: TextStyle(
                              fontSize: 16,
                              color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          Switch(
                            value: themeService.isDarkMode,
                            onChanged: (value) {
                              themeService.toggleTheme();
                            },
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  // Language selection
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'اللغة',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            'العربية',
                            style: TextStyle(
                              fontSize: 16,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                              fontFamily: 'Cairo',
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: Icon(
                              Icons.chevron_left,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                            onPressed: () {
                              // TODO: Implement language selection
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
                const SizedBox(height: 16),
                // Notifications
                AnimatedContainer(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الإشعارات',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                  const SizedBox(height: 16),
                  // Sales notifications
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'إشعارات المبيعات',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      Switch(
                        value: _notificationsEnabled,
                        onChanged: (value) {
                          setState(() {
                            _notificationsEnabled = value;
                          });
                          _savePrefs();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Inventory notifications
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'إشعارات قرب انتهاء المخزون',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      Switch(
                        value: _lowStockAlerts,
                        onChanged:
                            _notificationsEnabled
                                ? (value) {
                                  setState(() {
                                    _lowStockAlerts = value;
                                  });
                                  _savePrefs();
                                }
                                : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Expiry notifications
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'إشعارات قرب انتهاء صلاحية الأدوية',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                      Switch(
                        value: _expiryAlerts,
                        onChanged:
                            _notificationsEnabled
                                ? (value) {
                                  setState(() {
                                    _expiryAlerts = value;
                                  });
                                  _savePrefs();
                                }
                                : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
                const SizedBox(height: 16),
                // Contact information
                AnimatedContainer(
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'معلومات التواصل',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                  const SizedBox(height: 16),
                  // Phone
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Center(
                          child: Icon(Icons.call, color: isDark ? AppColors.darkTextSecondary : Colors.grey, size: 20),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '+967771672158',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // WhatsApp
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkSurface : const Color(0xFFE5E7EB),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Center(
                          child: Icon(
                            FontAwesomeIcons.whatsapp,
                            color: Color(0xFF25D366),
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Text(
                        '+967771672158',
                        style: TextStyle(
                          fontSize: 16,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          fontFamily: 'Cairo',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Developer credit
                  Center(
                    child: Text(
                      'تطوير م/ مهيب الجمالي',
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                        fontFamily: 'Cairo',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
      },
    );
  }
}
