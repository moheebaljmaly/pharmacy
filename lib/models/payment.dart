class Payment {
  final int? id;
  final int customerId;
  final double amount;
  final String date;
  final String? notes;

  Payment({
    this.id,
    required this.customerId,
    required this.amount,
    required this.date,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'amount': amount,
      'date': date,
      'notes': notes,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'],
      customerId: map['customerId'],
      amount: map['amount'],
      date: map['date'],
      notes: map['notes'],
    );
  }
}
