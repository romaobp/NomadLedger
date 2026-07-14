class BudgetModel {
  final int? id;
  final String name;
  final String category;
  final double budgetedAmount;
  final String currency;
  final String period; // 'mensual', 'semanal', 'anual', 'viaje'
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Runtime — not stored, computed by comparing with transactions
  final double spentAmount;

  BudgetModel({
    this.id,
    required this.name,
    required this.category,
    required this.budgetedAmount,
    this.currency = 'USD',
    this.period = 'mensual',
    required this.startDate,
    this.endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.spentAmount = 0,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  double get remainingAmount => budgetedAmount - spentAmount;
  double get progress => budgetedAmount > 0 ? (spentAmount / budgetedAmount).clamp(0.0, 1.0) : 0;
  bool get isOverBudget => spentAmount > budgetedAmount;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'category': category,
        'budgetedAmount': budgetedAmount,
        'currency': currency,
        'period': period,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory BudgetModel.fromMap(Map<String, dynamic> map) => BudgetModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        category: map['category'] as String,
        budgetedAmount: (map['budgetedAmount'] as num).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        period: map['period'] as String? ?? 'mensual',
        startDate: DateTime.parse(map['startDate'] as String),
        endDate: map['endDate'] != null ? DateTime.parse(map['endDate'] as String) : null,
        createdAt: DateTime.parse(map['createdAt'] as String),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
      );

  BudgetModel copyWith({double? spentAmount, double? budgetedAmount, String? name}) =>
      BudgetModel(
        id: id,
        name: name ?? this.name,
        category: category,
        budgetedAmount: budgetedAmount ?? this.budgetedAmount,
        currency: currency,
        period: period,
        startDate: startDate,
        endDate: endDate,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        spentAmount: spentAmount ?? this.spentAmount,
      );
}
