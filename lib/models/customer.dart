import '../models/sale_history.dart'; // Import sale history model

class Customer {
  final int? id;
  final String name;
  final String phone;
  final String? notes; // Make notes nullable
  final double creditLimit;
  final double currentDebt;
  final List<SaleHistory> saleHistory; // Add sale history

  Customer({
    this.id,
    required this.name,
    required this.phone,
    this.notes, // Allow notes to be null
    required this.creditLimit,
    required this.currentDebt,
    this.saleHistory = const [], // Initialize sale history
  });

  // Method to calculate total debt from sale history
  double get totalDebt => currentDebt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'notes': notes,
      'creditLimit': creditLimit,
      'currentDebt': currentDebt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      notes: map['notes'],
      creditLimit: map['creditLimit'],
      currentDebt: map['currentDebt'],
      saleHistory: [], // Will be populated separately
    );
  }
}
