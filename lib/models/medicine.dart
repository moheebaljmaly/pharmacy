class Medicine {
  final int? id;
  final String name;
  final String barcode;
  final double price; // سعر البيع
  final int quantity;
  final String expiryDate;
  final String supplier;
  final double cost; // سعر الشراء
  final String? category;
  final String? drugType; // نوع الدواء

  Medicine({
    this.id,
    required this.name,
    required this.barcode,
    required this.price,
    required this.quantity,
    required this.expiryDate,
    required this.supplier,
    required this.cost,
    this.category,
    this.drugType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'price': price,
      'quantity': quantity,
      'expiryDate': expiryDate,
      'supplier': supplier,
      'cost': cost,
      'category': category,
      'drugType': drugType,
    };
  }

  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'],
      name: map['name'],
      barcode: map['barcode'],
      price: map['price'],
      quantity: map['quantity'],
      expiryDate: map['expiryDate'],
      supplier: map['supplier'],
      cost: map['cost'],
      category: map['category'],
      drugType: map['drugType'],
    );
  }

  factory Medicine.empty() {
    return Medicine(
      name: '',
      barcode: '',
      price: 0,
      quantity: 0,
      expiryDate: '',
      supplier: '',
      cost: 0,
    );
  }
}

// Drug types constants
class DrugTypes {
  static const List<String> types = [
    'أقراص',
    'كبسولات',
    'شراب',
    'أمبول / حقنة',
    'محلول',
    'تحاميل',
    'مرهم',
    'كريم',
    'جل',
    'بخاخ',
    'قطرات',
    'لاصقات دوائية',
    'مسحوق',
  ];
}
