class CashWithdrawalModel {
  final int? id;
  final double amount;
  final String currency;
  final DateTime date;
  final String? exchangeLocation;
  final String? notes;
  final DateTime createdAt;
  // Loaded separately
  final List<CashExpenseModel> expenses;

  CashWithdrawalModel({
    this.id,
    required this.amount,
    this.currency = 'USD',
    required this.date,
    this.exchangeLocation,
    this.notes,
    DateTime? createdAt,
    this.expenses = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  double get totalSpent => expenses.fold(0.0, (s, e) => s + e.amount);
  double get remaining => amount - totalSpent;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'amount': amount,
        'currency': currency,
        'date': date.toIso8601String(),
        'exchangeLocation': exchangeLocation,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory CashWithdrawalModel.fromMap(Map<String, dynamic> map) => CashWithdrawalModel(
        id: map['id'] as int?,
        amount: (map['amount'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        date: DateTime.parse(map['date'] as String),
        exchangeLocation: map['exchangeLocation'] as String?,
        notes: map['notes'] as String?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  CashWithdrawalModel copyWith({
    List<CashExpenseModel>? expenses,
    String? notes,
  }) =>
      CashWithdrawalModel(
        id: id,
        amount: amount,
        currency: currency,
        date: date,
        exchangeLocation: exchangeLocation,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        expenses: expenses ?? this.expenses,
      );
}

class CashExpenseModel {
  final int? id;
  final int withdrawalId;
  final double amount;
  final String category;
  final String? description;
  final DateTime date;
  final DateTime createdAt;

  CashExpenseModel({
    this.id,
    required this.withdrawalId,
    required this.amount,
    required this.category,
    this.description,
    required this.date,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'withdrawalId': withdrawalId,
        'amount': amount,
        'category': category,
        'description': description,
        'date': date.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory CashExpenseModel.fromMap(Map<String, dynamic> map) => CashExpenseModel(
        id: map['id'] as int?,
        withdrawalId: map['withdrawalId'] as int,
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] as String,
        description: map['description'] as String?,
        date: DateTime.parse(map['date'] as String),
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
