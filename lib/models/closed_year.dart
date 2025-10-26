class ClosedYear {
  final int? id;
  final int year;
  final DateTime closedAt;
  final double totalSales;
  final double totalProfit;
  final double totalRevenue;
  final int totalTransactions;
  final String? notes;

  ClosedYear({
    this.id,
    required this.year,
    required this.closedAt,
    required this.totalSales,
    required this.totalProfit,
    required this.totalRevenue,
    required this.totalTransactions,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'year': year,
      'closedAt': closedAt.toIso8601String(),
      'totalSales': totalSales,
      'totalProfit': totalProfit,
      'totalRevenue': totalRevenue,
      'totalTransactions': totalTransactions,
      'notes': notes,
    };
  }

  factory ClosedYear.fromMap(Map<String, dynamic> map) {
    return ClosedYear(
      id: map['id'],
      year: map['year'],
      closedAt: DateTime.parse(map['closedAt']),
      totalSales: map['totalSales'],
      totalProfit: map['totalProfit'],
      totalRevenue: map['totalRevenue'],
      totalTransactions: map['totalTransactions'],
      notes: map['notes'],
    );
  }
}
