class Sale {
  final int? id;
  final String date;
  final List<SaleItem> items;
  final double totalAmount;
  final double discount;
  final double tax;
  final double netAmount;
  final String paymentType; // cash or credit
  final int? customerId; // for credit sales
  final String? patientName; // for patient name
  final String? notes; // for sale notes

  Sale({
    this.id,
    required this.date,
    required this.items,
    required this.totalAmount,
    required this.discount,
    required this.tax,
    required this.netAmount,
    required this.paymentType,
    this.customerId,
    this.patientName, // Add patient name parameter
    this.notes, // Add notes parameter
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'totalAmount': totalAmount,
      'discount': discount,
      'tax': tax,
      'netAmount': netAmount,
      'paymentType': paymentType,
      'customerId': customerId,
      'patientName': patientName, // Add patient name to map
      'notes': notes, // Add notes to map
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'],
      date: map['date'],
      items: [], // Will be populated separately
      totalAmount: map['totalAmount'],
      discount: map['discount'],
      tax: map['tax'],
      netAmount: map['netAmount'],
      paymentType: map['paymentType'],
      customerId: map['customerId'],
      patientName: map['patientName'], // Add patient name from map
      notes: map['notes'], // Add notes from map
    );
  }
}

class SaleItem {
  final int? id;
  final int saleId;
  final int medicineId;
  final String medicineName;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final double profit; // ربح هذا الصنف

  SaleItem({
    this.id,
    required this.saleId,
    required this.medicineId,
    required this.medicineName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.profit,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'saleId': saleId,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'totalPrice': totalPrice,
      'profit': profit,
    };
  }

  factory SaleItem.fromMap(Map<String, dynamic> map) {
    return SaleItem(
      id: map['id'],
      saleId: map['saleId'],
      medicineId: map['medicineId'],
      medicineName: map['medicineName'],
      quantity: map['quantity'],
      unitPrice: map['unitPrice'],
      totalPrice: map['totalPrice'],
      profit: map['profit'] ?? 0.0,
    );
  }
}
