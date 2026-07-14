class FinancialGoalModel {
  final int? id;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String currency;
  final DateTime? deadline;
  final String category; // 'ahorro', 'viaje', 'emergencia', 'inversion', 'deuda', 'otro'
  final String? notes;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime updatedAt;

  FinancialGoalModel({
    this.id,
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0,
    this.currency = 'USD',
    this.deadline,
    this.category = 'ahorro',
    this.notes,
    this.isCompleted = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  double get progress =>
      targetAmount > 0 ? (currentAmount / targetAmount).clamp(0.0, 1.0) : 0;
  double get remaining => targetAmount - currentAmount;
  bool get isAchieved => currentAmount >= targetAmount;

  int? get daysLeft {
    if (deadline == null) return null;
    return deadline!.difference(DateTime.now()).inDays;
  }

  double get monthlyNeeded {
    if (deadline == null || remaining <= 0) return 0;
    final months = deadline!.difference(DateTime.now()).inDays / 30;
    if (months <= 0) return remaining;
    return remaining / months;
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'targetAmount': targetAmount,
        'currentAmount': currentAmount,
        'currency': currency,
        'deadline': deadline?.toIso8601String(),
        'category': category,
        'notes': notes,
        'isCompleted': isCompleted ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory FinancialGoalModel.fromMap(Map<String, dynamic> map) =>
      FinancialGoalModel(
        id: map['id'] as int?,
        name: map['name'] as String,
        targetAmount: (map['targetAmount'] as num).toDouble(),
        currentAmount: (map['currentAmount'] as num? ?? 0).toDouble(),
        currency: map['currency'] as String? ?? 'USD',
        deadline: map['deadline'] != null
            ? DateTime.parse(map['deadline'] as String)
            : null,
        category: map['category'] as String? ?? 'ahorro',
        notes: map['notes'] as String?,
        isCompleted: (map['isCompleted'] as int?) == 1,
        createdAt: DateTime.parse(map['createdAt'] as String),
        updatedAt: DateTime.parse(map['updatedAt'] as String),
      );

  FinancialGoalModel copyWith({
    double? currentAmount,
    bool? isCompleted,
    String? notes,
  }) =>
      FinancialGoalModel(
        id: id,
        name: name,
        targetAmount: targetAmount,
        currentAmount: currentAmount ?? this.currentAmount,
        currency: currency,
        deadline: deadline,
        category: category,
        notes: notes ?? this.notes,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}
