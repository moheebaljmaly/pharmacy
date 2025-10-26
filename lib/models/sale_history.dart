class SaleHistory {
  final int? id;
  final int customerId;
  final int saleId;
  final double amount;
  final String date;

  SaleHistory({
    this.id,
    required this.customerId,
    required this.saleId,
    required this.amount,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'saleId': saleId,
      'amount': amount,
      'date': date,
    };
  }

  factory SaleHistory.fromMap(Map<String, dynamic> map) {
    return SaleHistory(
      id: map['id'],
      customerId: map['customerId'],
      saleId: map['saleId'],
      amount: map['amount'],
      date: map['date'],
    );
  }
}
