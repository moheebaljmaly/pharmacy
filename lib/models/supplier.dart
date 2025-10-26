class Supplier {
  final int? id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final double totalDebt;

  Supplier({
    this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.totalDebt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'address': address,
      'totalDebt': totalDebt,
    };
  }

  factory Supplier.fromMap(Map<String, dynamic> map) {
    return Supplier(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      email: map['email'],
      address: map['address'],
      totalDebt: map['totalDebt'],
    );
  }
}
