class Purchase {
  final int? id;
  final String date;
  final int supplierId;
  final String supplierName;
  final List<PurchaseItem> items;
  final double totalAmount;
  final double discount;
  final double tax;
  final double netAmount;
  final double paidAmount;
  final double remainingAmount;

  Purchase({
    this.id,
    required this.date,
    required this.supplierId,
    required this.supplierName,
    required this.items,
    required this.totalAmount,
    required this.discount,
    required this.tax,
    required this.netAmount,
    required this.paidAmount,
    required this.remainingAmount,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'totalAmount': totalAmount,
      'discount': discount,
      'tax': tax,
      'netAmount': netAmount,
      'paidAmount': paidAmount,
      'remainingAmount': remainingAmount,
    };
  }

  factory Purchase.fromMap(Map<String, dynamic> map) {
    return Purchase(
      id: map['id'],
      date: map['date'],
      supplierId: map['supplierId'],
      supplierName: map['supplierName'],
      items: [], // Will be populated separately
      totalAmount: map['totalAmount'],
      discount: map['discount'],
      tax: map['tax'],
      netAmount: map['netAmount'],
      paidAmount: map['paidAmount'],
      remainingAmount: map['remainingAmount'],
    );
  }
}

class PurchaseItem {
  final int? id;
  final int purchaseId;
  final int medicineId;
  final String medicineName;
  final int quantity;
  final double cost;
  final double totalPrice;

  PurchaseItem({
    this.id,
    required this.purchaseId,
    required this.medicineId,
    required this.medicineName,
    required this.quantity,
    required this.cost,
    required this.totalPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'purchaseId': purchaseId,
      'medicineId': medicineId,
      'medicineName': medicineName,
      'quantity': quantity,
      'cost': cost,
      'totalPrice': totalPrice,
    };
  }

  factory PurchaseItem.fromMap(Map<String, dynamic> map) {
    return PurchaseItem(
      id: map['id'],
      purchaseId: map['purchaseId'],
      medicineId: map['medicineId'],
      medicineName: map['medicineName'],
      quantity: map['quantity'],
      cost: map['cost'],
      totalPrice: map['totalPrice'],
    );
  }
}
